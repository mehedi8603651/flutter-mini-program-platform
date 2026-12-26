import 'dart:convert';
import 'dart:io';

/// Rename only a fully flushed file over the previous offline entry.
Future<void> writeDeliveryEntry(File target, String contents) async {
  await target.parent.create(recursive: true);
  final stage = await target.parent.createTemp('.write-');
  try {
    final file = File.fromUri(stage.uri.resolve('entry.json'));
    await file.writeAsString(contents, flush: true);
    await file.rename(target.path);
  } finally {
    await stage.delete(recursive: true);
  }
}

// Serialize scans and replacements per directory even during parallel prefetch.
final _writes = <String, Future<void>>{};
Future<void> writeBoundedEntry(int limit, File target, String contents) {
  final key = target.parent.absolute.path;
  final previous = _writes[key] ?? Future<void>.value();
  late final Future<void> next;
  next = previous
      .catchError((Object _) {})
      .then((_) => _write(limit, target, contents))
      .whenComplete(() {
        if (identical(_writes[key], next)) {
          _writes.remove(key);
        }
      });
  _writes[key] = next;
  return next;
}

/// Disk uses oldest-write-first eviction. Only encoded SDK entry files qualify.
Future<void> _write(int limit, File target, String contents) async {
  final bytes = utf8.encode(contents).length;
  if (bytes > limit) {
    throw const FileSystemException('Entry exceeds delivery quota');
  }
  final directory = target.parent;
  await directory.create(recursive: true);
  final files = <(File, FileStat)>[];
  var total = bytes;
  await for (final file in directory.list(followLinks: false)) {
    if (file is! File ||
        file.path == target.path ||
        !RegExp(
          r'^[A-Za-z0-9_-]+=*\.json$',
        ).hasMatch(file.uri.pathSegments.last)) {
      continue;
    }
    final stat = await file.stat();
    if (stat.type != FileSystemEntityType.file) continue;
    total += stat.size;
    files.add((file, stat));
  }
  files.sort((a, b) => a.$2.modified.compareTo(b.$2.modified));
  await writeDeliveryEntry(target, contents);
  for (final (file, stat) in files) {
    if (total <= limit) break;
    try {
      if ((await file.stat()).modified == stat.modified) {
        await file.delete();
        total -= stat.size;
      }
    } on FileSystemException {
      continue;
    }
  }
}
