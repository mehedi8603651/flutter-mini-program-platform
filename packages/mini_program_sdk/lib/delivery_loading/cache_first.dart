part of '../manifest_loader.dart';

// Share transport work only. Each consumer still validates its own host policy.
final _requests = Expando<Map<Object, Future<Object?>>>();
Future<T> _once<T>(
  MiniProgramSource source,
  Object key,
  Future<T> Function() fetch,
) {
  final pending = _requests[source] ??= {};
  final current = pending[key];
  if (current != null) return current as Future<T>;
  final result = Future<T>.sync(fetch).whenComplete(() {
    pending.remove(key);
  });
  pending[key] = result;
  return result;
}

final _contracts =
    Expando<Map<(String, String), MiniProgramPublisherBackendContract?>>();

/// Cache-first delivery helpers kept outside the public loader facade.
extension ManifestLoaderCacheFirst on ManifestLoader {
  Future<LoadedMiniProgram?> warmLaunch({
    required MiniProgramSource source,
    required String miniProgramId,
    required String sdkVersion,
    required ManifestCache manifestCache,
    required ScreenCache screenCache,
    required CapabilityRegistry capabilityRegistry,
    required FeatureFlagEvaluator featureFlagEvaluator,
    required SdkLogger logger,
  }) async {
    final cached = await loadCached(
      requireCacheFirst: true,
      deliveryScope: deliveryScopeOf(source, miniProgramId),
      miniProgramId: miniProgramId,
      sdkVersion: sdkVersion,
      manifestCache: manifestCache,
      screenCache: screenCache,
      capabilityRegistry: capabilityRegistry,
      featureFlagEvaluator: featureFlagEvaluator,
      logger: logger,
    );
    if (cached == null) return null;

    return cached;
  }

  /// Resolve authority independently from the cached public UI.
  Future<LoadedMiniProgram> resolveCachedBackend(
    LoadedMiniProgram cached,
    MiniProgramSource source,
    SdkLogger logger,
  ) async {
    final m = cached.manifest;
    final contracts = _contracts[source];
    final key = (m.id, m.version);
    final (
      contract,
      unavailable,
    ) = contracts != null && contracts.containsKey(key)
        ? (contracts[key], false)
        : await _loadPublisherBackendContract(
            miniProgramId: m.id,
            manifest: m,
            source: source,
            logger: logger,
          );
    return LoadedMiniProgram(
      manifest: m,
      entryScreenJson: cached.entryScreenJson,
      publisherBackendContract: contract,
      publisherBackendUnavailable: unavailable,
    );
  }

  /// Resolves a previously validated entry screen without contacting the
  /// delivery source. A caller should use [load] afterwards to revalidate it.
  Future<LoadedMiniProgram?> loadCached({
    bool requireCacheFirst = false,
    String? deliveryScope,
    required String miniProgramId,
    required String sdkVersion,
    required ManifestCache manifestCache,
    required ScreenCache screenCache,
    required CapabilityRegistry capabilityRegistry,
    required FeatureFlagEvaluator featureFlagEvaluator,
    required SdkLogger logger,
  }) async {
    try {
      final cachedManifest = await manifestCache.read(miniProgramId);
      if (cachedManifest == null ||
          cachedManifest.deliveryScope != deliveryScope ||
          cachedManifest.miniProgramId != miniProgramId ||
          cachedManifest.manifest.id != miniProgramId ||
          !cachedManifest.manifest.allowsManifestStaleCache ||
          !_isWithinMaxStaleAge(
            cachedAt: cachedManifest.cachedAt,
            maxStaleAge: cachedManifest.manifest.manifestMaxStaleAge,
          )) {
        return null;
      }

      final manifest = cachedManifest.manifest;
      if (requireCacheFirst &&
          (manifest.cachePolicy.manifest.mode !=
                  MiniProgramCacheMode.cacheFirst ||
              manifest.cachePolicy.entryScreen.mode !=
                  MiniProgramCacheMode.cacheFirst)) {
        return null;
      }
      _checkIdentity(miniProgramId, manifest);
      _validateManifestForHost(
        manifest: manifest,
        sdkVersion: sdkVersion,
        capabilityRegistry: capabilityRegistry,
        featureFlagEvaluator: featureFlagEvaluator,
        logger: logger,
      );
      final cachedScreen = await screenCache.read(
        miniProgramId: miniProgramId,
        version: manifest.version,
        screenId: manifest.entry,
      );
      if (cachedScreen == null ||
          cachedScreen.deliveryScope != deliveryScope ||
          cachedScreen.miniProgramId != miniProgramId ||
          cachedScreen.version != manifest.version ||
          cachedScreen.screenId != manifest.entry ||
          !manifest.allowsEntryScreenStaleCache ||
          !_isWithinMaxStaleAge(
            cachedAt: cachedScreen.cachedAt,
            maxStaleAge: manifest.entryScreenMaxStaleAge,
          )) {
        return null;
      }
      _validateScreen(manifest, manifest.entry, cachedScreen.screenJson);
      final routes = cachedScreen.screenJson['routes'];
      if (routes is Map<String, dynamic> &&
          MpRouteRegistry.fromJson(routes).entry['screenId'] !=
              manifest.entry) {
        return null;
      }
      return LoadedMiniProgram(
        manifest: manifest,
        entryScreenJson: cachedScreen.screenJson,
      );
    } on Object {
      logger.warn(
        'Ignoring invalid cached mini-program entry.',
        context: <String, Object?>{'miniProgramId': miniProgramId},
      );
      return null;
    }
  }

  /// Reads a validated route screen without waiting for the source.
  Future<LoadedMiniProgramScreen?> loadScreenCached({
    String? deliveryScope,
    required String miniProgramId,
    required MiniProgramManifest manifest,
    required String screenId,
    required ScreenCache screenCache,
    required SdkLogger logger,
  }) async {
    try {
      _checkIdentity(miniProgramId, manifest);
      final cached = await screenCache.read(
        miniProgramId: miniProgramId,
        version: manifest.version,
        screenId: screenId,
      );
      if (cached == null ||
          cached.deliveryScope != deliveryScope ||
          cached.miniProgramId != miniProgramId ||
          cached.version != manifest.version ||
          cached.screenId != screenId ||
          !manifest.allowsEntryScreenStaleCache ||
          !_isWithinMaxStaleAge(
            cachedAt: cached.cachedAt,
            maxStaleAge: manifest.entryScreenMaxStaleAge,
          )) {
        return null;
      }
      _validateScreen(manifest, screenId, cached.screenJson);
      return LoadedMiniProgramScreen(
        screenId: screenId,
        screenJson: cached.screenJson,
      );
    } on Object {
      logger.warn(
        'Ignoring invalid cached mini-program route.',
        context: <String, Object?>{
          'miniProgramId': miniProgramId,
          'screenId': screenId,
        },
      );
      return null;
    }
  }
}
