part of '../mini_program_host.dart';

final _ready = Expando<bool>();
final _initialized = Expando<Future<void>>();
Future<void> _initialize(MiniProgramScreenRenderer renderer, SdkLogger logger) {
  if (_ready[renderer] == true) return Future.value();
  return _initialized[renderer] ??= renderer
      .ensureInitialized(logger: logger)
      .then<void>(
        (_) {
          _ready[renderer] = true;
          _initialized[renderer] = null;
        },
        onError: (Object e, StackTrace st) {
          _initialized[renderer] = null;
          Error.throwWithStackTrace(e, st);
        },
      );
}

extension _MiniProgramHostLoading on _MiniProgramHostState {
  Future<void> _loadMiniProgram(int generation) async {
    final timer = Stopwatch()..start();
    final host = widget;
    bool current() => mounted && generation == _loadGeneration;
    final miniProgramId = host.miniProgramId;
    final manifestCache = widget.manifestCache ?? _delivery.$1;
    final screenCache = _screens;
    final unsupported = <CapabilityId>{
      if (host.latexRenderer == null) CapabilityIds.renderLatex,
      if (host.realtime?.apps[miniProgramId] == null) CapabilityIds.realtime,
    };
    final registered = host.capabilityRegistry.supportedCapabilities;
    final capabilityRegistry = registered.any(unsupported.contains)
        ? CapabilityRegistry(
            registered.where((id) => !unsupported.contains(id)),
          )
        : host.capabilityRegistry;

    final loader = _manifestLoader;
    final pool = _resources;
    final owner = _workOwner;
    Future<LoadedMiniProgram> refresh({bool background = false}) =>
        pool.schedule(
          miniProgramId,
          () => loader.load(
            miniProgramId: miniProgramId,
            sdkVersion: host.sdkVersion,
            source: host.source,
            manifestCache: manifestCache,
            screenCache: screenCache,
            capabilityRegistry: capabilityRegistry,
            featureFlagEvaluator: host.featureFlagEvaluator,
            logger: host.logger,
          ),
          priority: background
              ? MiniProgramPriority.refresh
              : MiniProgramPriority.screen,
          owner: background ? owner : null,
        );
    final cached = host.launchPolicy.cacheFirst
        ? await _manifestLoader.warmLaunch(
            miniProgramId: miniProgramId,
            sdkVersion: host.sdkVersion,
            source: host.source,
            manifestCache: manifestCache,
            screenCache: screenCache,
            capabilityRegistry: capabilityRegistry,
            featureFlagEvaluator: host.featureFlagEvaluator,
            logger: host.logger,
          )
        : null;
    if (!current()) return;
    _metric(cached == null ? 'launchMiss' : 'launchHit', timer);
    final loadedMiniProgram = cached ?? await refresh();
    if (!current()) return;
    final renderer = _rendererRegistry.resolve(loadedMiniProgram.manifest);
    await _initialize(renderer, host.logger);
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
      // A warm launch can paint before the Publisher API contract is ready.
      // Only the accepted contract path may supply the WebSocket origin.
      Uri? realtimeBase;
      MiniProgramBackendConnector? resolve(LoadedMiniProgram loaded) =>
          current()
          ? _backendConnectorFor(
              loaded,
              onAccepted: (uri) => realtimeBase = uri,
            )
          : null;
      if (cached != null &&
          host.source is MiniProgramPublisherBackendContractSource) {
        final pending = _manifestLoader
            .resolveCachedBackend(cached, host.source, host.logger)
            .then(resolve);
        final deferred = _PendingConnector(pending, host.backendConnector);
        _setActiveBackendConnector(deferred);
        _installRealtime(
          deferred.ready.then((_) => current() ? realtimeBase : null),
        );
      } else {
        _setActiveBackendConnector(resolve(loadedMiniProgram));
        _installRealtime(Future.value(realtimeBase));
      }
      final restore = host.authController?.restore(
        miniProgramId: miniProgramId,
        connector: _activeBackendConnector,
      );
      if (restore != null) {
        final gated =
            registry == null ||
            host.routing != null ||
            _hierarchy(
              registry,
              initialScreen.routeParams,
            ).any((r) => registry.byName(r['name'])['guard'] != null);
        if (gated) {
          await restore;
        } else {
          _restoringAuth = restore.then<void>(
            (_) {},
            onError: (Object _, StackTrace __) {
              host.logger.warn('Public session restore failed.');
            },
          );
        }
      }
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
    if (registry != null) {
      final guard = _blocked(registry, initialScreen.routeParams);
      if (guard != null) {
        await _mpRouterGo(guard['redirect'], const {}, null);
        if (!current()) return;
        if (_blocked(registry, _screenStack.last.routeParams) != null) {
          throw const FormatException('Entry guard rejected.');
        }
      }
      await _startRouting();
    }
    if (!current()) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!current()) return;
      _metric('firstFrame', timer);
      if (cached != null && _shouldKeepForegroundResources) {
        // Pin this session. A validated update takes effect on the next open.
        unawaited(
          refresh(background: true).then<void>(
            (fresh) {
              if (!current()) return;
              _metric(fresh.usedStaleCache ? 'offline' : 'refreshed', timer);
              if (fresh.usedStaleCache) {
                _updateState(() => _usedStaleManifestCache = true);
              }
            },
            onError: (Object error, StackTrace _) {
              if (!current()) return;
              _metric('refreshFailure', timer);
              host.logger.warn('Background release validation failed.');
            },
          ),
        );
      }
      if (registry != null) {
        unawaited(
          _bestEffort(
            _prefetchNearbyRoutes(loadedMiniProgram.manifest, registry),
          ),
        );
      }
    });
  }

  void _metric(String event, Stopwatch timer) {
    try {
      widget.launchPolicy.onMetric?.call(event, timer.elapsed);
    } catch (_) {
      /* Telemetry is optional. */
    }
  }

  bool _canWarm(MiniProgramManifest manifest) =>
      widget.launchPolicy.cacheFirst &&
      manifest.cachePolicy.entryScreen.mode ==
          MiniProgramCacheMode.cacheFirst &&
      manifest.cachePolicy.manifest.mode == MiniProgramCacheMode.cacheFirst;
  Future<void> _prefetchNearbyRoutes(
    MiniProgramManifest manifest,
    MpRouteRegistry registry, {
    String? after,
  }) async {
    if (!_canWarm(manifest)) return;
    final policy = widget.launchPolicy;
    final owner = _workOwner, pool = _resources, loader = _manifestLoader;
    final source = widget.source, cache = _screens, logger = widget.logger;
    bool current() =>
        mounted &&
        identical(_manifest, manifest) &&
        (after == null ||
            (_screenStack.isNotEmpty && _screenStack.last.screenId == after)) &&
        _shouldKeepForegroundResources;
    if (policy.prefetchLimit <= 0 || policy.prefetchConcurrency <= 0) return;
    final small =
        registry.entries.length <= policy.smallProgramScreenLimit.clamp(0, 12);
    if (after != null && small) return;
    final start = after == null
        ? -1
        : registry.entries.indexWhere((e) => e['screenId'] == after);
    if (after != null && start < 0) return;
    final eligible = registry.entries
        .skip(start + 1)
        .where(
          (e) =>
              e['screenId'] != manifest.entry &&
              e['guard'] == null &&
              e['parent'] == null,
        );
    final limit = small
        ? registry.entries.length
        : policy.prefetchLimit.clamp(0, 12);
    final ids = <String>{
      if (after != null)
        for (final e in eligible) e['screenId'] as String,
      for (final name in policy.priorityRoutes.take(12))
        for (final e in eligible)
          if (e['name'] == name) e['screenId'] as String,
      for (final e in eligible)
        if (_branch != null && e['branch'] == _branch) e['screenId'] as String,
      for (final branch in registry.branches)
        for (final e in eligible)
          if (e['path'] == branch['initialRoute']) e['screenId'] as String,
      for (final e in eligible) e['screenId'] as String,
    }.take(limit).iterator;
    Future<void> worker() async {
      while (current() && ids.moveNext()) {
        final id = ids.current;
        final timer = Stopwatch()..start();
        try {
          final hit = await _manifestLoader.loadScreenCached(
            deliveryScope: deliveryScopeOf(widget.source, manifest.id),
            miniProgramId: manifest.id,
            manifest: manifest,
            screenId: id,
            screenCache: cache,
            logger: logger,
          );
          if (!current()) return;
          if (hit != null) continue;
          await pool.schedule(
            manifest.id,
            () => loader.loadScreen(
              miniProgramId: manifest.id,
              manifest: manifest,
              screenId: id,
              source: source,
              screenCache: cache,
              logger: logger,
            ),
            priority: MiniProgramPriority.prefetch,
            owner: owner,
            key: (manifest.version, id),
          );
          if (current()) _metric('prefetched', timer);
        } on MiniProgramTaskCancelled {
          return;
        } catch (_) {
          if (current()) _metric('prefetchFailure', timer);
        }
      }
    }

    await Future.wait(
      List.generate(policy.prefetchConcurrency.clamp(0, 3), (_) => worker()),
    );
  }
}
