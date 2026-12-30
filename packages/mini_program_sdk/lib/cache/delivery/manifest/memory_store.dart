import 'dart:convert';

import '../recent_entries.dart';
import 'entry.dart';
import 'store.dart';

class InMemoryManifestCache implements ManifestCache {
  InMemoryManifestCache({int maxEntries = 32, int maxBytes = 8 * 1024 * 1024})
    : _entries = RecentEntries(
        maxEntries,
        maxBytes: maxBytes,
        bytesOf: (entry) => jsonEncode(entry.toJson()).length * 2,
      );

  static final InMemoryManifestCache shared = InMemoryManifestCache();

  final RecentEntries<CachedManifestEntry> _entries;

  @override
  Future<CachedManifestEntry?> read(String miniProgramId) async {
    return _entries[miniProgramId];
  }

  @override
  Future<void> write(CachedManifestEntry entry) async {
    _entries[entry.miniProgramId] = entry;
  }

  @override
  Future<void> remove(String miniProgramId) async {
    _entries.remove(miniProgramId);
  }

  @override
  Future<void> clear() async {
    _entries.clear();
  }
}
