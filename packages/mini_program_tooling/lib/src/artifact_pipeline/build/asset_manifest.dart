import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as path;

import '../shared/files.dart';
import '../shared/json_io.dart';

/// Writes deterministic metadata for public artifact assets.
///
/// The manifest is advisory metadata. Runtime hosts still enforce their own
/// URL, byte, decode and capability policies before using an asset.
Future<void> writeAssetManifest(String stagingPath) async {
  final assetsRoot = path.join(stagingPath, 'assets');
  final files = await listArtifactFiles(assetsRoot, recursive: true);
  final records = <Map<String, Object?>>[];
  final variants = <String, Map<String, String>>{};
  for (final file in files) {
    final relative = path
        .relative(file.path, from: assetsRoot)
        .replaceAll('\\', '/');
    final bytes = await file.readAsBytes();
    final extension = path.extension(relative).toLowerCase();
    final stem = path.withoutExtension(relative);
    final match = RegExp(
      r'^(.*)\.(thumb|small|medium|large|full)$',
    ).firstMatch(stem);
    if (match != null) {
      variants.putIfAbsent(match.group(1)!, () => {})[match.group(2)!] =
          relative;
    }
    records.add({
      'path': 'assets/$relative',
      'bytes': bytes.length,
      'sha256': sha256.convert(bytes).toString(),
      'mime': _mimeFor(extension),
      if (_isImage(extension)) 'kind': 'image',
    });
  }
  records.sort((a, b) => '${a['path']}'.compareTo('${b['path']}'));
  final variantRecords = <String, Map<String, String>>{
    for (final entry in variants.entries)
      entry.key: Map<String, String>.fromEntries(
        entry.value.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
      ),
  };
  await writeCanonicalArtifactJson(
    path.join(stagingPath, 'asset-manifest.json'),
    <String, Object?>{
      'schemaVersion': 1,
      'algorithm': 'sha256',
      'assets': records,
      if (variantRecords.isNotEmpty) 'imageVariants': variantRecords,
    },
  );
}

bool _isImage(String extension) => const {
  '.png',
  '.jpg',
  '.jpeg',
  '.webp',
  '.avif',
  '.gif',
  '.svg',
}.contains(extension);

String _mimeFor(String extension) => switch (extension) {
  '.png' => 'image/png',
  '.jpg' || '.jpeg' => 'image/jpeg',
  '.webp' => 'image/webp',
  '.avif' => 'image/avif',
  '.gif' => 'image/gif',
  '.svg' => 'image/svg+xml',
  '.json' => 'application/json',
  '.mp3' => 'audio/mpeg',
  '.m4a' => 'audio/mp4',
  '.mp4' => 'video/mp4',
  _ => 'application/octet-stream',
};
