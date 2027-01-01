import 'dart:convert';
import 'dart:io';

import 'models.dart';

Future<Map<String, int>> encodeImages(
  String root,
  Map<String, Object?> plan,
) async {
  const help =
      'Automatic images require Python 3.10+ with Pillow and WebP support (python -m pip install Pillow).';
  final executable =
      Platform.environment['MP_PYTHON'] ??
      (Platform.isWindows ? 'python' : 'python3');
  try {
    final process = await Process.start(executable, [
      '-I',
      '-c',
      _worker,
    ], workingDirectory: root);
    final output = process.stdout.transform(utf8.decoder).join();
    final errors = process.stderr.transform(utf8.decoder).join();
    process.stdin.add(utf8.encode(jsonEncode(plan)));
    await process.stdin.close();
    final status = await process.exitCode;
    if (status != 0) {
      final error = (await errors).trim();
      throw MiniProgramBuildException('Image build failed: $error\n$help');
    }
    return Map<String, int>.from(jsonDecode(await output) as Map);
  } on ProcessException {
    throw MiniProgramBuildException(help);
  }
}

// Embedded so globally activated and compiled CLIs need no external script.
// One isolated process per build. No project code is imported by Python.
const _worker = r'''
import hashlib, io, json, os, shutil, sys, tempfile
from pathlib import Path
from PIL import Image, ImageOps, features

def require(ok, message):
    if not ok:
        raise ValueError(message)

def safe(path):
    require(not path.is_symlink() and path.absolute() == path.resolve(),
            f"Links are not allowed: {path}")
    return path

def digest(data):
    return hashlib.sha256(data).hexdigest()

def encode(source, targets, plan, cache, stage, stats):
    require(source.stat().st_size <= 32 * 1024**2, f"Image exceeds 32 MiB: {source}")
    data = source.read_bytes()
    stats['originalBytes'] += len(data)
    fmt = plan['format']
    settings = [1, Image.__version__, features.version('webp'), fmt, plan['quality'], plan['widths']]
    key = digest(data + json.dumps(settings, sort_keys=True).encode())
    folder = safe(cache / key)
    folder.mkdir(exist_ok=True)
    record = safe(folder / 'hashes.json')
    files = {name: safe(folder / name) for name in targets}
    try:
        hashes = json.loads(record.read_text())
        hit = all(file.stat().st_size <= 64 * 1024**2 and digest(file.read_bytes()) == hashes[name]
                  for name, file in files.items())
    except (OSError, ValueError, TypeError, KeyError):
        hit = False
    if hit:
        stats['cacheHits'] += 1
    else:
        with Image.open(io.BytesIO(data), formats=['JPEG','PNG','WEBP']) as raw:
            require(raw.width * raw.height <= 24000000 and max(raw.size) <= 16384,
                    f"Image exceeds 24 MP or 16384px per side: {source}")
            require(getattr(raw, 'n_frames', 1) == 1, f"Animated image: {source}")
            oriented = ImageOps.exif_transpose(raw)
            alpha = oriented.has_transparency_data
            require(not (alpha and fmt == 'jpeg'), f"Use PNG or WebP for transparent image: {source}")
            image = oriented.convert('RGBA' if alpha else 'RGB')
            image.info.clear()
        hashes = {}
        for name, file in files.items():
            width = min(plan['widths'][name], image.width)
            height = max(1, round(image.height * width / image.width))
            variant = image.resize((width, height), Image.Resampling.LANCZOS)
            options = {} if fmt == 'png' else {'quality': plan['quality']}
            buf = io.BytesIO()
            variant.save(buf, format=fmt.upper(), **options)
            payload = buf.getvalue()
            require(len(payload) <= 64 * 1024**2, f"Encoded variant too large: {source}")
            hashes[name] = digest(payload)
            file.write_bytes(payload)
        record.write_text(json.dumps(hashes))
    for name, file in files.items():
        target = stage / targets[name]
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(file, target)
        stats['variantBytes'] += target.stat().st_size
        stats['variants'] += 1

def run(plan):
    root = Path.cwd()
    assets = safe(root / 'assets')
    output = safe(root / 'mp' / '.build')
    cache = safe(root / '.dart_tool' / 'mp_images')
    cache.mkdir(parents=True, exist_ok=True)
    jobs = plan['jobs']
    stats = dict(originalBytes=0, variantBytes=0, variants=0, cacheHits=0, originals=len(jobs))
    files = {}
    for item in assets.rglob('*'):
        safe(item)
        if item.is_file():
            files[item.relative_to(assets).as_posix()] = item
    names = {name.casefold() for name in files}
    for name, targets in jobs.items():
        require(name in files, f"Missing image: assets/{name}")
        for target in targets.values():
            require(target.casefold() not in names, f"Image output collision: {target}")
            names.add(target.casefold())
    dest = safe(output / 'assets')
    marker = safe(output / '.generated-images')
    require(not dest.exists() or marker.is_file(), f"Refusing to replace unmanaged {dest}")
    with tempfile.TemporaryDirectory(dir=output) as tmp:
        stage = Path(tmp) / 'assets'
        stage.mkdir()
        for name, source in files.items():
            if name in jobs:
                encode(source, jobs[name], plan, cache, stage, stats)
            else:
                target = stage / name
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(source, target)
        if dest.exists():
            dest.rename(Path(tmp) / 'previous')
        stage.rename(dest)
        marker.touch()
    print(json.dumps(stats))

try:
    run(json.load(sys.stdin.buffer))
except Exception as error:
    sys.exit(str(error))
''';
