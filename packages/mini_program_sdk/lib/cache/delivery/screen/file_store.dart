import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../atomic_write.dart';
import '../storage_key_codec.dart';
import '../recent_entries.dart';
import 'entry.dart';
import 'keys.dart';
import 'store.dart';

class FileScreenCache implements ScreenCache {
  FileScreenCache({
    required Directory directory,
    int maxEntries = 64,
    this.maxDiskBytes = 32 * 1024 * 1024,
  }) : _directory = directory,
       _entries = RecentEntries(maxEntries) {
    if (maxDiskBytes <= 0) {
      throw ArgumentError.value(maxDiskBytes, 'maxDiskBytes');
    }
  }
  final int maxDiskBytes;

  final Directory _directory;
  final RecentEntries<CachedScreenEntry> _entries;

  @override
  Future<CachedScreenEntry?> read({
    required String miniProgramId,
    required String version,
    required String screenId,
  }) async {
    final cacheKey = buildScreenCacheKey(
      miniProgramId: miniProgramId,
      version: version,
      screenId: screenId,
    );
    final hit = _entries[cacheKey];
    if (hit != null) return hit;
    final file = _fileFor(cacheKey);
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

      final entry = CachedScreenEntry.fromJson(
        decoded.map((key, value) => MapEntry(key.toString(), value)),
      );
      _entries[cacheKey] = entry;
      return entry;
    } catch (_) {
      await _safeDelete(file);
      return null;
    }
  }

  @override
  Future<void> write(CachedScreenEntry entry) async {
    await writeBoundedEntry(
      maxDiskBytes,
      _fileFor(entry.cacheKey),
      jsonEncode(entry.toJson()),
    );
    _entries[entry.cacheKey] = entry;
  }

  @override
  Future<void> remove({
    required String miniProgramId,
    required String version,
    required String screenId,
  }) async {
    final cacheKey = buildScreenCacheKey(
      miniProgramId: miniProgramId,
      version: version,
      screenId: screenId,
    );
    _entries.remove(cacheKey);
    await _safeDelete(_fileFor(cacheKey));
  }

  @override
  Future<void> clear() async {
    _entries.clear();
    if (await _directory.exists()) {
      await _directory.delete(recursive: true);
    }
  }

  File _fileFor(String cacheKey) {
    return File(
      p.join(_directory.path, '${encodeDeliveryCacheKey(cacheKey)}.json'),
    );
  }

  Future<void> _safeDelete(File file) async {
    if (await file.exists()) {
      await file.delete();
    }
  }
}
