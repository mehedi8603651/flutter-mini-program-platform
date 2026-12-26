part of '../mini_program_discovery.dart';

extension _MiniProgramDiscoveryCache on MiniProgramDiscoveryResolver {
  Future<void> _updateManifestCache({
    required String miniProgramId,
    required MiniProgramManifest manifest,
    required ManifestCache manifestCache,
  }) async {
    // Discovery reports availability only. A successful load promotes the entry.
    if (manifest.allowsManifestStaleCache &&
        manifest.allowsEntryScreenStaleCache) {
      return;
    }
    await manifestCache.remove(miniProgramId);
  }

  bool _isWithinMaxStaleAge({
    required DateTime cachedAt,
    required Duration maxStaleAge,
  }) {
    final age = _now().difference(cachedAt);
    return !age.isNegative && age <= maxStaleAge;
  }
}
