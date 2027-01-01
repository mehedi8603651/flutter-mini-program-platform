part of '../manifest_loader.dart';

// A late refresh must never publish an older release over a newer launch.
final _latestLoads = Expando<Map<String, Object>>();

extension _ManifestLoadingPipeline on ManifestLoader {
  Future<LoadedMiniProgram> _loadMiniProgram({
    required String miniProgramId,
    required String sdkVersion,
    required MiniProgramSource source,
    required ManifestCache manifestCache,
    required ScreenCache screenCache,
    required CapabilityRegistry capabilityRegistry,
    required FeatureFlagEvaluator featureFlagEvaluator,
    required SdkLogger logger,
  }) async {
    final denied = compatibility.denied(miniProgramId);
    if (denied != null) throw MiniProgramLoadException(denied);
    final owners = _latestLoads[manifestCache] ??= {};
    final token = Object();
    owners[miniProgramId] = token;
    bool current() => identical(owners[miniProgramId], token);
    try {
      final manifestResult = await _loadManifestWithCache(
        miniProgramId: miniProgramId,
        source: source,
        manifestCache: manifestCache,
        logger: logger,
      );
      var manifest = manifestResult.manifest;
      _checkIdentity(miniProgramId, manifest);
      if (current() &&
          !manifestResult.usedStaleCache &&
          (!manifest.allowsManifestStaleCache ||
              !manifest.allowsEntryScreenStaleCache)) {
        await manifestCache.remove(miniProgramId);
      }
      void validateHost() => _validateManifestForHost(
        manifest: manifest,
        sdkVersion: sdkVersion,
        capabilityRegistry: capabilityRegistry,
        featureFlagEvaluator: featureFlagEvaluator,
        logger: logger,
      );
      manifest = await selectRelease(
        latest: manifest,
        miniProgramId: miniProgramId,
        source: source,
        sdkVersion: sdkVersion,
        capabilityRegistry: capabilityRegistry,
        featureFlagEvaluator: featureFlagEvaluator,
        logger: logger,
        allowFallback: !manifestResult.usedStaleCache,
      );
      final selectedOlder = manifest.version != manifestResult.manifest.version;
      late final _ScreenLoadResult screenResult;
      var staleManifest = manifestResult.usedStaleCache;
      try {
        screenResult = await _loadScreenWithCache(
          miniProgramId: miniProgramId,
          manifest: manifest,
          screenId: manifest.entry,
          source: source,
          screenCache: screenCache,
          logger: logger,
        );
      } on MiniProgramLoadException catch (error) {
        final cause = error.failure.cause;
        if (selectedOlder ||
            staleManifest ||
            !manifest.allowsManifestStaleCache ||
            !manifest.allowsEntryScreenStaleCache ||
            cause is! MiniProgramSourceException ||
            !_canUseStaleCache(cause)) {
          rethrow;
        }
        final previous = await manifestCache.read(miniProgramId);
        if (previous == null ||
            previous.deliveryScope != deliveryScopeOf(source, miniProgramId) ||
            previous.miniProgramId != miniProgramId ||
            previous.manifest.version == manifest.version ||
            !previous.manifest.allowsManifestStaleCache ||
            !previous.manifest.allowsEntryScreenStaleCache ||
            !_isWithinMaxStaleAge(
              cachedAt: previous.cachedAt,
              maxStaleAge: previous.manifest.manifestMaxStaleAge,
            )) {
          rethrow;
        }
        manifest = previous.manifest;
        _checkIdentity(miniProgramId, manifest);
        validateHost();
        final entry = await screenCache.read(
          miniProgramId: miniProgramId,
          version: manifest.version,
          screenId: manifest.entry,
        );
        if (entry == null ||
            entry.deliveryScope != deliveryScopeOf(source, miniProgramId) ||
            entry.miniProgramId != miniProgramId ||
            entry.version != manifest.version ||
            entry.screenId != manifest.entry ||
            !_isWithinMaxStaleAge(
              cachedAt: entry.cachedAt,
              maxStaleAge: manifest.entryScreenMaxStaleAge,
            )) {
          rethrow;
        }
        screenResult = _ScreenLoadResult(
          screenJson: entry.screenJson,
          usedStaleCache: true,
        );
        staleManifest = true;
      }
      _validateScreen(manifest, manifest.entry, screenResult.screenJson);
      final routes = screenResult.screenJson['routes'];
      if (routes is Map<String, dynamic> &&
          MpRouteRegistry.fromJson(routes).entry['screenId'] !=
              manifest.entry) {
        throw const FormatException(
          'Mp initialRoute must match the manifest entry.',
        );
      }
      final (
        publisherBackendContract,
        unavailable,
      ) = await _loadPublisherBackendContract(
        miniProgramId: miniProgramId,
        manifest: manifest,
        source: source,
        logger: logger,
      );

      // The manifest is the commit marker for a fully validated entry.
      try {
        if (current() && !screenResult.usedStaleCache) {
          await _commitScreen(
            source: source,
            miniProgramId: miniProgramId,
            manifest: manifest,
            screenId: manifest.entry,
            screenJson: screenResult.screenJson,
            screenCache: screenCache,
          );
        }
        if (current() &&
            !selectedOlder &&
            !staleManifest &&
            manifest.allowsManifestStaleCache) {
          await manifestCache.write(
            CachedManifestEntry(
              deliveryScope: deliveryScopeOf(source, miniProgramId),
              miniProgramId: miniProgramId,
              manifest: manifest,
              cachedAt: DateTime.now(),
            ),
          );
        }
      } catch (_) {
        logger.warn('Release cache write failed.');
      }
      return LoadedMiniProgram(
        manifest: manifest,
        entryScreenJson: screenResult.screenJson,
        publisherBackendContract: publisherBackendContract,
        publisherBackendUnavailable: unavailable,
        usedStaleManifestCache: staleManifest,
        usedStaleEntryScreenCache: screenResult.usedStaleCache,
      );
    } finally {
      if (current()) {
        owners.remove(miniProgramId);
      }
    }
  }

  Future<LoadedMiniProgramScreen> _loadResolvedScreen({
    required String miniProgramId,
    required MiniProgramManifest manifest,
    required String screenId,
    required MiniProgramSource source,
    required ScreenCache screenCache,
    required SdkLogger logger,
  }) async {
    _checkIdentity(miniProgramId, manifest);
    final denied = compatibility.denied(miniProgramId, manifest.version);
    if (denied != null) throw MiniProgramLoadException(denied);
    final screenResult = await _loadScreenWithCache(
      miniProgramId: miniProgramId,
      manifest: manifest,
      screenId: screenId,
      source: source,
      screenCache: screenCache,
      logger: logger,
    );

    _validateScreen(manifest, screenId, screenResult.screenJson);
    try {
      if (!screenResult.usedStaleCache) {
        await _commitScreen(
          source: source,
          miniProgramId: miniProgramId,
          manifest: manifest,
          screenId: screenId,
          screenJson: screenResult.screenJson,
          screenCache: screenCache,
        );
      }
    } catch (_) {
      logger.warn('Route cache write failed.');
    }
    return LoadedMiniProgramScreen(
      screenId: screenId,
      screenJson: screenResult.screenJson,
      usedStaleCache: screenResult.usedStaleCache,
    );
  }
}
