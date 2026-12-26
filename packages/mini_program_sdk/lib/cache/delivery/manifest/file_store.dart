import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../atomic_write.dart';
import '../storage_key_codec.dart';
import '../recent_entries.dart';
import 'entry.dart';
import 'store.dart';

class FileManifestCache implements ManifestCache {
  FileManifestCache({
    required Directory directory,
    int maxEntries = 32,
    this.maxDiskBytes = 4 * 1024 * 1024,
  }) : _directory = directory,
       _entries = RecentEntries(maxEntries) {
    if (maxDiskBytes <= 0) {
      throw ArgumentError.value(maxDiskBytes, 'maxDiskBytes');
    }
  }
  final int maxDiskBytes;

  final Directory _directory;
  final RecentEntries<CachedManifestEntry> _entries;

  @override
  Future<CachedManifestEntry?> read(String miniProgramId) async {
    final hit = _entries[miniProgramId];
    if (hit != null) return hit;
    final file = _fileFor(miniProgramId);
    if (!await file.exists()) {
      return null;
    }

    try {
      if (await file.length() > maxDiskBytes) {
        await _safeDelete(file);
        return null;
      }
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map) {
        await _safeDelete(file);
        return null;
      }

      final entry = CachedManifestEntry.fromJson(
        decoded.map((key, value) => MapEntry(key.toString(), value)),
      );
      _entries[miniProgramId] = entry;
      return entry;
    } catch (_) {
      await _safeDelete(file);
      return null;
    }
  }

  @override
  Future<void> write(CachedManifestEntry entry) async {
    await writeBoundedEntry(
      maxDiskBytes,
      _fileFor(entry.miniProgramId),
      jsonEncode(entry.toJson()),
    );
    _entries[entry.miniProgramId] = entry;
  }

  @override
  Future<void> remove(String miniProgramId) async {
    _entries.remove(miniProgramId);
    await _safeDelete(_fileFor(miniProgramId));
  }

  @override
  Future<void> clear() async {
    _entries.clear();
    if (await _directory.exists()) {
      await _directory.delete(recursive: true);
    }
  }

  File _fileFor(String miniProgramId) {
    return File(
      p.join(_directory.path, '${encodeDeliveryCacheKey(miniProgramId)}.json'),
    );
  }

  Future<void> _safeDelete(File file) async {
    if (await file.exists()) {
      await file.delete();
    }
  }
}
