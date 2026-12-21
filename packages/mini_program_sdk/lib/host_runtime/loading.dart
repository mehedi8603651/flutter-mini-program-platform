part of '../mini_program_host.dart';

extension _MiniProgramHostLoading on _MiniProgramHostState {
  Future<void> _loadMiniProgram(int generation) async {
    final miniProgramId = widget.miniProgramId;
    final loadedMiniProgram = await _manifestLoader.load(
      miniProgramId: miniProgramId,
      sdkVersion: widget.sdkVersion,
      source: widget.source,
      manifestCache: widget.manifestCache ?? InMemoryManifestCache.shared,
      screenCache: widget.screenCache ?? InMemoryScreenCache.shared,
      capabilityRegistry:
          widget.latexRenderer == null &&
              widget.capabilityRegistry.supports(CapabilityIds.renderLatex)
          ? CapabilityRegistry(
              widget.capabilityRegistry.supportedCapabilities.where(
                (capability) => capability != CapabilityIds.renderLatex,
              ),
            )
          : widget.capabilityRegistry,
      featureFlagEvaluator: widget.featureFlagEvaluator,
      logger: widget.logger,
    );
    final renderer = _rendererRegistry.resolve(loadedMiniProgram.manifest);
    await renderer.ensureInitialized(logger: widget.logger);

    final routes = loadedMiniProgram.entryScreenJson['routes'];
    final registry = routes is Map<String, dynamic>
        ? MpRouteRegistry.fromJson(routes)
        : null;
    if (registry != null &&
        registry.entry['screenId'] != loadedMiniProgram.manifest.entry) {
      throw const FormatException(
        'Mp initialRoute must match the manifest entry.',
      );
    }
    final initialScreen = _RenderedMiniProgramScreen.content(
      screenId: loadedMiniProgram.manifest.entry,
      screenJson: loadedMiniProgram.entryScreenJson,
      routeParams: registry?.resolve(registry.initialRoute) ?? const {},
      usedStaleCache: loadedMiniProgram.usedStaleEntryScreenCache,
      cachedAssetCount: loadedMiniProgram.cachedAssetCount,
      downloadedAssetCount: loadedMiniProgram.downloadedAssetCount,
      failedAssetCount: loadedMiniProgram.failedAssetCount,
    );

    if (!mounted || generation != _loadGeneration) {
      return;
    }

    final cachePolicy = _cachePolicyFor(miniProgramId);
    final liveStatePolicy = _liveStatePolicyFor(miniProgramId);
    _stateManager.updatePolicy(liveStatePolicy);
    final manager = _cacheManager;
    await manager.openApp(miniProgramId, policy: cachePolicy);
    if (!mounted || generation != _loadGeneration) {
      await manager.closeApp(miniProgramId, policy: cachePolicy);
      return;
    }
    // Register ownership before the asynchronous restore so restart/dispose
    // can release both resources even when authentication is still pending.
    _activeCacheAppId = miniProgramId;
    _activeCachePolicy = cachePolicy;
    try {
      _setActiveBackendConnector(_backendConnectorFor(loadedMiniProgram));
      await widget.authController?.restore(
        miniProgramId: miniProgramId,
        connector: _activeBackendConnector,
      );
    } catch (_) {
      if (mounted && generation == _loadGeneration) {
        _closeActiveCacheApp();
        _disposeOwnedBackendConnector();
      }
      rethrow;
    }
    if (!mounted || generation != _loadGeneration) return;
    _updateState(() {
      _manifest = loadedMiniProgram.manifest;
      _routeRegistry = registry;
      _branch = registry?.entry['branch'] as String?;
      _usedStaleManifestCache = loadedMiniProgram.usedStaleManifestCache;
      _screenStack = <_RenderedMiniProgramScreen>[initialScreen];
    });
    _scheduleForegroundLifecycle();
    if (registry != null) await _startRouting();
  }
}
