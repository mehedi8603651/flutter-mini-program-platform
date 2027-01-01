part of '../mini_program_discovery.dart';

/// Resolves list-level availability without fully opening the mini-program UI.
class MiniProgramDiscoveryResolver {
  const MiniProgramDiscoveryResolver({DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  Future<MiniProgramDiscoveryState> resolve({
    required String miniProgramId,
    required MiniProgramSource source,
    String? sdkVersion,
    CapabilityRegistry? capabilityRegistry,
    FeatureFlagEvaluator featureFlagEvaluator =
        const AllowAllFeatureFlagEvaluator(),
    MiniProgramCompatibilityPolicy compatibility =
        const MiniProgramCompatibilityPolicy(),
    required ManifestCache manifestCache,
    required ScreenCache screenCache,
    required MiniProgramDiscoverySourceKind sourceKind,
  }) async {
    MiniProgramDiscoveryState blocked(MiniProgramFailure failure) {
      final availability = MiniProgramAvailability.fromFailure(failure);
      return MiniProgramDiscoveryState(
        miniProgramId: miniProgramId,
        status: MiniProgramDiscoveryStatus.unavailable,
        availability: availability,
        errorCode: failure.errorCode,
        message: availability.label,
      );
    }

    final denied = compatibility.denied(miniProgramId);
    if (denied != null) return blocked(denied);
    Future<MiniProgramManifest> check(
      MiniProgramManifest m, {
      bool offline = false,
    }) async {
      final rejection = compatibility.denied(miniProgramId, m.version);
      if (rejection != null) throw MiniProgramLoadException(rejection);
      if (sdkVersion == null && capabilityRegistry == null) return m;
      return ManifestLoader(compatibility: compatibility).selectRelease(
        latest: m,
        miniProgramId: miniProgramId,
        source: source,
        sdkVersion: sdkVersion ?? MpRuntime.current,
        capabilityRegistry: capabilityRegistry ?? CapabilityRegistry(const []),
        featureFlagEvaluator: featureFlagEvaluator,
        logger: const DebugPrintSdkLogger(),
        allowFallback: !offline,
      );
    }

    CachedManifestEntry? stored;
    try {
      stored = await manifestCache.read(miniProgramId);
    } catch (_) {
      /* A cache miss can use the live source. */
    }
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
      final latest = await source.loadManifest(miniProgramId);
      if (latest.id != miniProgramId) return mismatch();
      final manifest = await check(latest);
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
    } on MiniProgramLoadException catch (e) {
      return blocked(e.failure);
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
        try {
          await check(offlineState.manifest!, offline: true);
        } on MiniProgramLoadException catch (e) {
          return blocked(e.failure);
        }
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
