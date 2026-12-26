part of '../mini_program_discovery.dart';

/// Resolves list-level availability without fully opening the mini-program UI.
class MiniProgramDiscoveryResolver {
  const MiniProgramDiscoveryResolver({DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  Future<MiniProgramDiscoveryState> resolve({
    required String miniProgramId,
    required MiniProgramSource source,
    required ManifestCache manifestCache,
    required ScreenCache screenCache,
    required MiniProgramDiscoverySourceKind sourceKind,
  }) async {
    final stored = await manifestCache.read(miniProgramId);
    final cachedManifest =
        stored != null &&
            stored.deliveryScope == deliveryScopeOf(source, miniProgramId)
        ? stored
        : null;

    MiniProgramDiscoveryState mismatch() => MiniProgramDiscoveryState(
      miniProgramId: miniProgramId,
      status: MiniProgramDiscoveryStatus.unavailable,
      errorCode: MiniProgramErrorCodes.manifestIdentityMismatch,
      message: 'Manifest app ID does not match the requested mini-program.',
    );
    try {
      final manifest = await source.loadManifest(miniProgramId);
      if (manifest.id != miniProgramId) return mismatch();
      if (sourceKind == MiniProgramDiscoverySourceKind.remote) {
        await _updateManifestCache(
          miniProgramId: miniProgramId,
          manifest: manifest,
          manifestCache: manifestCache,
        );
      }

      return MiniProgramDiscoveryState(
        miniProgramId: miniProgramId,
        status: switch (sourceKind) {
          MiniProgramDiscoverySourceKind.bundled =>
            MiniProgramDiscoveryStatus.cached,
          MiniProgramDiscoverySourceKind.remote =>
            MiniProgramDiscoveryStatus.live,
        },
        manifest: manifest,
      );
    } catch (error) {
      if (cachedManifest != null &&
          (cachedManifest.miniProgramId != miniProgramId ||
              cachedManifest.manifest.id != miniProgramId)) {
        return mismatch();
      }
      final sourceException = error is MiniProgramSourceException
          ? error
          : null;
      final offlineState = await _resolveOfflineDiscoveryState(
        miniProgramId: miniProgramId,
        sourceKind: sourceKind,
        sourceException: sourceException,
        cachedManifest: cachedManifest,
        screenCache: screenCache,
      );
      if (offlineState != null) {
        return offlineState;
      }

      return MiniProgramDiscoveryState(
        miniProgramId: miniProgramId,
        status: MiniProgramDiscoveryStatus.unavailable,
        manifest: cachedManifest?.manifest,
        errorCode: sourceException?.errorCode,
        manifestCachedAt: cachedManifest?.cachedAt,
        message: _unavailableMessage(sourceKind, sourceException),
        details: <String, dynamic>{
          if (cachedManifest != null) ...<String, dynamic>{
            'manifestCacheExpired': !_isWithinMaxStaleAge(
              cachedAt: cachedManifest.cachedAt,
              maxStaleAge: cachedManifest.manifest.manifestMaxStaleAge,
            ),
          },
          if (sourceException != null) ...sourceException.details,
        },
      );
    }
  }
}
