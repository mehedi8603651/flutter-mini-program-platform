import 'dart:convert';

import '../recent_entries.dart';
import 'entry.dart';
import 'keys.dart';
import 'store.dart';

class InMemoryScreenCache implements ScreenCache {
  InMemoryScreenCache({int maxEntries = 64, int maxBytes = 8 * 1024 * 1024})
    : _entries = RecentEntries(
        maxEntries,
        maxBytes: maxBytes,
        bytesOf: (entry) => jsonEncode(entry.toJson()).length * 2,
      );

  static final InMemoryScreenCache shared = InMemoryScreenCache();

  final RecentEntries<CachedScreenEntry> _entries;

  @override
  Future<CachedScreenEntry?> read({
    required String miniProgramId,
    required String version,
    required String screenId,
  }) async {
    return _entries[buildScreenCacheKey(
      miniProgramId: miniProgramId,
      version: version,
      screenId: screenId,
    )];
  }

  @override
  Future<void> write(CachedScreenEntry entry) async {
    _entries[entry.cacheKey] = entry;
  }

  @override
  Future<void> remove({
    required String miniProgramId,
    required String version,
    required String screenId,
  }) async {
    _entries.remove(
      buildScreenCacheKey(
        miniProgramId: miniProgramId,
        version: version,
        screenId: screenId,
      ),
    );
  }

  @override
  Future<void> clear() async {
    _entries.clear();
  }
}
