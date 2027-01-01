import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

/// Share one instance per dedicated, private directory. File names never
/// contain request URLs. The digest detects accidental cache corruption.
final class MiniProgramImageDiskCache {
  MiniProgramImageDiskCache({
    required this.directory,
    this.maxEntries = 128,
    this.maxBytes = 32 * 1024 * 1024,
  }) {
    if (maxEntries < 1 || maxBytes < 1) {
      throw ArgumentError('Positive cache limits required');
    }
  }
  final Directory directory;
  final int maxEntries, maxBytes;
  static const _header = 40;
  Future<void> _tail = Future.value();
  int _generation = 0;
  int get generation => _generation;

  Future<T?> _serial<T>(Future<T?> Function() run) {
    final task = _tail.then<T?>((_) async {
      try {
        return await run();
      } on Exception {
        return null;
      }
    });
    _tail = task.then<void>((_) {}, onError: (Object _) {});
    return task;
  }

  String key((String, String?) owner, String src, String? cacheKey) => sha256
      .convert(utf8.encode(jsonEncode([owner.$1, owner.$2, src, cacheKey])))
      .toString();
  File _file(String id) {
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(id)) throw const FormatException();
    return File(p.join(directory.path, '$id.img'));
  }

  Future<Uint8List?> read(String id, int limit) => _serial(() async {
    final file = _file(id);
    if (!await file.exists()) return null;
    final size = await file.length();
    if (size > _header && size <= limit + _header && size <= maxBytes) {
      final raw = await file.readAsBytes();
      if (raw.length == size) {
        final expiry = ByteData.sublistView(raw).getInt64(0);
        final data = Uint8List.sublistView(raw, _header);
        final now = DateTime.now();
        if (expiry > now.millisecondsSinceEpoch &&
            sha256.convert(data) == Digest(raw.sublist(8, _header))) {
          await file.setLastModified(now);
          return data;
        }
      }
    }
    await file.delete();
    return null;
  });

  Future<void> write(
    String id,
    Uint8List data,
    DateTime expiry,
    int generation,
  ) => _serial<void>(() async {
    final size = data.length + _header;
    if (generation != _generation ||
        size > maxBytes ||
        !expiry.isAfter(DateTime.now())) {
      return;
    }
    final file = _file(id);
    await directory.create(recursive: true);
    final entries = <(File, FileStat)>[];
    var total = size;
    await for (final other in _files()) {
      if (other.path == file.path) continue;
      final stat = await other.stat();
      entries.add((other, stat));
      total += stat.size;
    }
    entries.sort((a, b) => b.$2.modified.compareTo(a.$2.modified));
    while (entries.isNotEmpty &&
        (total > maxBytes || entries.length >= maxEntries)) {
      final (old, stat) = entries.removeLast();
      await old.delete();
      total -= stat.size;
    }
    final raw = Uint8List(size);
    ByteData.sublistView(raw).setInt64(0, expiry.millisecondsSinceEpoch);
    raw.setRange(8, _header, sha256.convert(data).bytes);
    raw.setRange(_header, size, data);
    final temp = File(p.join(directory.path, 'pending.tmp'));
    try {
      await temp.writeAsBytes(raw);
      await temp.rename(file.path);
    } finally {
      if (await temp.exists()) await temp.delete();
    }
  });

  Stream<File> _files() async* {
    await for (final file in directory.list(followLinks: false)) {
      if (file is File &&
          RegExp(r'^[0-9a-f]{64}\.img$').hasMatch(p.basename(file.path))) {
        yield file;
      }
    }
  }

  Future<void> remove(String key) => _serial<void>(() async {
    await _file(key).delete();
  });
  Future<void> clear() {
    _generation++;
    return _serial<void>(() async {
      await for (final file in _files()) {
        await file.delete();
      }
    });
  }
}
