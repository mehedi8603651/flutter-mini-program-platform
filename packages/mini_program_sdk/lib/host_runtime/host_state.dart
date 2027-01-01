part of '../mini_program_host.dart';

class _MiniProgramHostState extends State<MiniProgramHost>
    with WidgetsBindingObserver {
  MiniProgramResources get _resources =>
      widget.launchPolicy.resources ?? MiniProgramResources.shared;
  ManifestLoader get _manifestLoader => ManifestLoader(
    resources: _resources,
    compatibility: widget.launchPolicy.compatibility,
  );
  final AssetResolver _assetResolver = AssetResolver();
  final MiniProgramBackendStore _backendStore = MiniProgramBackendStore();
  final MpStateManager _stateManager = MpStateManager();
  final MiniProgramDataResourceManager _dataResourceManager =
      MiniProgramDataResourceManager();
  MiniProgramFileTransferManager? _fileTransferManager;
  MiniProgramDisplayBrightnessManager? _displayBrightnessManager;
  MiniProgramMediaManager? _mediaManager;
  MiniProgramMediaPlaybackManager? _mediaPlaybackManager;
  MiniProgramCameraManager? _cameraManager;
  MiniProgramGalleryManager? _galleryManager;
  MiniProgramMicrophoneManager? _microphoneManager;
  MiniProgramFlashlightManager? _flashlightManager;
  MiniProgramQrManager? _qrManager;
  final MiniProgramNativeCapabilityCoordinator _nativeCoordinator =
      MiniProgramNativeCapabilityCoordinator.shared;
  MiniProgramShareManager? _shareManager;
  MiniProgramBluetoothManager? _bluetoothManager;
  MiniProgramNfcManager? _nfcManager;

  late _HostManagers _managers;
  Object _workOwner = Object();
  late MiniProgramScreenRendererRegistry _rendererRegistry;
  late MiniProgramCacheManager _cacheManager;
  late Future<void> _loadFuture;
  late MiniProgramVisibility _surfaceVisibility;
  Future<void> _foregroundLifecycleTail = Future<void>.value();
  int _loadGeneration = 0;
  int _navigationGeneration = 0;
  MiniProgramManifest? _manifest;
  MiniProgramRealtimeManager? _realtimeManager;
  VoidCallback? _detachRealtimeAuth;

  String? _activeCacheAppId;
  MiniProgramCachePolicy? _activeCachePolicy;
  MiniProgramBackendConnector? _activeBackendConnector;
  DisposableMiniProgramBackendConnector? _ownedBackendConnector;
  bool _usedStaleManifestCache = false;
  int? _pendingNavigation;
  Future<void>? _restoringAuth;
  static final _defaults = Expando<(ManifestCache, ScreenCache)>();
  (ManifestCache, ScreenCache) get _delivery => _defaults[widget.source] ??= (
    InMemoryManifestCache(),
    InMemoryScreenCache(),
  );
  ScreenCache get _screens => widget.screenCache ?? _delivery.$2;

  MpRouteRegistry? _routeRegistry;
  String? _branch;
  final _branches = <String, List<_RenderedMiniProgramScreen>>{};
  final _branchHistory = <String>[];
  final _routeStates = <Object, _RouteState>{};
  final _screenRefreshes = <String, Future<LoadedMiniProgramScreen>>{};
  final _enteredRoutes = <Object>{};
  int _nextRouteId = 0;
  bool _confirmingExit = false;
  bool _reverseMotion = false;
  bool _allowSystemExit = false;
  Map<String, dynamic>? _motion;
  Map<String, dynamic>? _pendingRoute;
  Object? _pendingLogin;
  BuildContext? _routeContext;

  List<_RenderedMiniProgramScreen> _screenStack =
      const <_RenderedMiniProgramScreen>[];
  bool _appIsForeground = true;
  int _surfaceEpoch = 0;
  int _foregroundEpoch = 0;
  bool _foregroundResourcesSuspended = false;
  bool _hostDisposed = false;
  MiniProgramLifecycle? _phase;
  void _transition(MiniProgramLifecycle phase) {
    if (_phase == phase) return;
    _phase = phase;
    try {
      widget.launchPolicy.onLifecycle?.call(phase);
    } catch (_) {
      /* Host telemetry is optional. */
    }
  }

  void _updatePhase() {
    if (_hostDisposed || _manifest == null) return;
    _transition(
      _surfaceVisibility == MiniProgramVisibility.hidden
          ? MiniProgramLifecycle.suspended
          : _appIsForeground
          ? MiniProgramLifecycle.active
          : MiniProgramLifecycle.background,
    );
  }

  void _frames(List<FrameTiming> frames) {
    if (_phase != MiniProgramLifecycle.active) return;
    for (final frame in frames) {
      try {
        widget.launchPolicy.onMetric?.call('frameBuild', frame.buildDuration);
        widget.launchPolicy.onMetric?.call('frameRaster', frame.rasterDuration);
      } catch (_) {
        /* Ignore optional diagnostics. */
      }
    }
  }

  @override
  void didHaveMemoryPressure() {
    _dataResourceManager.trimIndexes();
    _resources.handleMemoryPressure();
  }

  @override
  void initState() {
    super.initState();
    _transition(MiniProgramLifecycle.created);
    if (widget.launchPolicy.trackFrames) {
      WidgetsBinding.instance.addTimingsCallback(_frames);
    }
    _stateManager.store.onDiagnostics = widget.onStateDiagnostics;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _appIsForeground =
        lifecycle == null ||
        lifecycle == AppLifecycleState.resumed ||
        lifecycle == AppLifecycleState.inactive;
    _surfaceVisibility = widget.visibility;
    WidgetsBinding.instance.addObserver(this);
    _cacheManager = widget.cacheManager ?? MiniProgramCacheManager.inMemory();
    _rebuildRendererRegistry();
    _listenForRoutes(widget);
    _restartLoad();
  }

  @override
  void didUpdateWidget(covariant MiniProgramHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.launchPolicy.trackFrames != oldWidget.launchPolicy.trackFrames) {
      if (widget.launchPolicy.trackFrames) {
        WidgetsBinding.instance.addTimingsCallback(_frames);
      } else {
        WidgetsBinding.instance.removeTimingsCallback(_frames);
      }
    }
    if (widget.launchPolicy != oldWidget.launchPolicy) {
      (oldWidget.launchPolicy.resources ?? MiniProgramResources.shared)
          .cancelQueued(_workOwner);
    }
    _stateManager.store.onDiagnostics = widget.onStateDiagnostics;
    _unlistenForRoutes(oldWidget);
    _listenForRoutes(widget);

    if (widget.miniProgramId != oldWidget.miniProgramId ||
        widget.routing != oldWidget.routing ||
        widget.launchPolicy != oldWidget.launchPolicy ||
        widget.sdkVersion != oldWidget.sdkVersion ||
        widget.source != oldWidget.source ||
        widget.hostBridge != oldWidget.hostBridge ||
        widget.capabilityRegistry != oldWidget.capabilityRegistry ||
        widget.latexRenderer != oldWidget.latexRenderer ||
        widget.backendConnector != oldWidget.backendConnector ||
        widget.realtime != oldWidget.realtime ||
        widget.locationProvider != oldWidget.locationProvider ||
        widget.fileTransferProvider != oldWidget.fileTransferProvider ||
        widget.displayBrightnessProvider !=
            oldWidget.displayBrightnessProvider ||
        widget.cameraProvider != oldWidget.cameraProvider ||
        widget.galleryProvider != oldWidget.galleryProvider ||
        widget.microphoneProvider != oldWidget.microphoneProvider ||
        widget.mediaProvider != oldWidget.mediaProvider ||
        widget.mediaPlaybackProvider != oldWidget.mediaPlaybackProvider ||
        widget.flashlightProvider != oldWidget.flashlightProvider ||
        widget.qrScannerProvider != oldWidget.qrScannerProvider ||
        widget.clipboardProvider != oldWidget.clipboardProvider ||
        widget.vibrationProvider != oldWidget.vibrationProvider ||
        widget.phoneProvider != oldWidget.phoneProvider ||
        widget.mapsProvider != oldWidget.mapsProvider ||
        widget.bluetoothProvider != oldWidget.bluetoothProvider ||
        widget.nfcProvider != oldWidget.nfcProvider ||
        widget.shareProvider != oldWidget.shareProvider ||
        widget.authController != oldWidget.authController ||
        widget.assetCache != oldWidget.assetCache ||
        widget.manifestCache != oldWidget.manifestCache ||
        widget.screenCache != oldWidget.screenCache ||
        widget.cacheManager != oldWidget.cacheManager ||
        widget.featureFlagEvaluator != oldWidget.featureFlagEvaluator ||
        widget.logger != oldWidget.logger ||
        !listEquals(widget.renderers, oldWidget.renderers)) {
      if (widget.cacheManager != oldWidget.cacheManager) {
        _closeActiveCacheApp();
      }
      _cacheManager = widget.cacheManager ?? MiniProgramCacheManager.inMemory();
      if (widget.fileTransferProvider != oldWidget.fileTransferProvider) {
        unawaited(_fileTransferManager?.dispose());
        _fileTransferManager = null;
      }
      if (widget.displayBrightnessProvider !=
          oldWidget.displayBrightnessProvider) {
        unawaited(_displayBrightnessManager?.dispose());
        _displayBrightnessManager = null;
      }
      if (widget.cameraProvider != oldWidget.cameraProvider ||
          widget.galleryProvider != oldWidget.galleryProvider ||
          widget.microphoneProvider != oldWidget.microphoneProvider ||
          widget.mediaProvider != oldWidget.mediaProvider) {
        unawaited(_cameraManager?.dispose());
        unawaited(_galleryManager?.dispose());
        unawaited(_microphoneManager?.dispose());
        if (widget.mediaProvider != oldWidget.mediaProvider ||
            widget.galleryProvider != oldWidget.galleryProvider ||
            widget.microphoneProvider != oldWidget.microphoneProvider) {
          unawaited(_mediaManager?.dispose());
          _mediaManager = null;
        }
        _galleryManager = null;
        _microphoneManager = null;
        _cameraManager = null;
      }
      if (widget.flashlightProvider != oldWidget.flashlightProvider) {
        unawaited(_flashlightManager?.dispose());
        _flashlightManager = null;
      }
      if (widget.qrScannerProvider != oldWidget.qrScannerProvider) {
        unawaited(_qrManager?.dispose());
        _qrManager = null;
      }
      if (widget.shareProvider != oldWidget.shareProvider) {
        _shareManager?.dispose();
        _shareManager = null;
      }
      if (widget.mediaPlaybackProvider != oldWidget.mediaPlaybackProvider) {
        unawaited(_mediaPlaybackManager?.dispose());
        _mediaPlaybackManager = null;
      }
      if (widget.bluetoothProvider != oldWidget.bluetoothProvider) {
        unawaited(_bluetoothManager?.dispose());
        _bluetoothManager = null;
      }
      if (widget.nfcProvider != oldWidget.nfcProvider) {
        unawaited(_nfcManager?.dispose());
        _nfcManager = null;
      }
      _rebuildRendererRegistry();
      _restartLoad();
    }

    if (widget.visibility != oldWidget.visibility) {
      _surfaceVisibility = widget.visibility;
      _scheduleForegroundLifecycle();
    }
  }

  void _rebuildRendererRegistry() {
    _rendererRegistry = MiniProgramScreenRendererRegistry.withDefaults(
      widget.renderers,
    );
  }

  void _restartLoad() {
    _resources.cancelQueued(_workOwner);
    _workOwner = Object();
    _transition(MiniProgramLifecycle.loading);
    final activeAppId = _manifest?.id;
    if (activeAppId != null) {
      _shareManager?.releaseFor(activeAppId);
      unawaited(_fileTransferManager?.cancelAllFor(activeAppId));
      unawaited(_displayBrightnessManager?.releaseAllFor(activeAppId));
      unawaited(_cameraManager?.releaseAllFor(activeAppId));
      unawaited(_galleryManager?.releaseAllFor(activeAppId));
      unawaited(_microphoneManager?.releaseAllFor(activeAppId));
      unawaited(_mediaManager?.releaseAllFor(activeAppId));
      unawaited(_flashlightManager?.releaseFor(activeAppId));
      unawaited(_qrManager?.releaseFor(activeAppId));
      unawaited(_bluetoothManager?.releaseFor(activeAppId));
      unawaited(_nfcManager?.releaseFor(activeAppId));
      unawaited(_mediaPlaybackManager?.releaseAllFor(activeAppId));
    }
    _closeActiveCacheApp();
    _disposeOwnedBackendConnector();
    _navigationGeneration++;
    _loadGeneration++;
    _managers = _HostManagers(this, _loadGeneration);
    _manifest = null;
    _clearRoutes();
    _screenRefreshes.clear();
    _activeCacheAppId = null;
    _activeCachePolicy = null;
    _usedStaleManifestCache = false;
    _pendingNavigation = null;
    _restoringAuth = null;
    _screenStack = const <_RenderedMiniProgramScreen>[];
    _backendStore.clear();
    _stateManager.clear();
    _dataResourceManager.clear();
    _loadFuture = _loadMiniProgram(_loadGeneration);
    _foregroundResourcesSuspended = false;
    _scheduleForegroundLifecycle();
  }

  @override
  void dispose() {
    _unlistenForRoutes(widget);
    _clearRoutes();
    _hostDisposed = true;
    _resources.cancelQueued(_workOwner);
    if (widget.launchPolicy.trackFrames) {
      WidgetsBinding.instance.removeTimingsCallback(_frames);
    }
    _transition(MiniProgramLifecycle.disposed);
    WidgetsBinding.instance.removeObserver(this);
    _closeActiveCacheApp();
    _disposeOwnedBackendConnector();
    _backendStore.dispose();
    _stateManager.dispose();
    unawaited(_fileTransferManager?.dispose());
    unawaited(_displayBrightnessManager?.dispose());
    unawaited(_cameraManager?.dispose());
    unawaited(_galleryManager?.dispose());
    unawaited(_microphoneManager?.dispose());
    unawaited(_mediaManager?.dispose());
    unawaited(_flashlightManager?.dispose());
    unawaited(_qrManager?.dispose());
    unawaited(_bluetoothManager?.dispose());
    unawaited(_nfcManager?.dispose());
    _shareManager?.dispose();
    unawaited(_mediaPlaybackManager?.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!_appIsForeground) setState(() => _appIsForeground = true);
      _scheduleForegroundLifecycle();
      return;
    }
    if (state == AppLifecycleState.inactive) {
      // Permission dialogs and delegated camera activities temporarily make
      // Flutter inactive. Keep their pending native request alive.
      return;
    }
    final detached = state == AppLifecycleState.detached;
    if (!_appIsForeground && !detached) return;
    if (_appIsForeground) setState(() => _appIsForeground = false);
    _scheduleForegroundLifecycle(detached: detached);
  }

  bool Function(bool) _captureNativeOwner() {
    final surface = _surfaceEpoch;
    final foreground = _foregroundEpoch;
    final generation = _loadGeneration;
    return (delegated) =>
        !_hostDisposed &&
        generation == _loadGeneration &&
        surface == _surfaceEpoch &&
        _surfaceVisibility == MiniProgramVisibility.foreground &&
        (delegated || (foreground == _foregroundEpoch && _appIsForeground));
  }

  bool get _shouldKeepForegroundResources =>
      _appIsForeground &&
      _surfaceVisibility == MiniProgramVisibility.foreground;

  void _scheduleForegroundLifecycle({bool detached = false}) {
    _updatePhase();
    _realtimeManager?.setForeground(_shouldKeepForegroundResources);
    final appId = _manifest?.id;
    if (_shouldKeepForegroundResources) {
      if (appId != null) _mediaPlaybackManager?.resumeFor(appId);
    } else {
      _foregroundEpoch++;
      _resources.cancelQueued(_workOwner);
      final lostSurface =
          detached || _surfaceVisibility != MiniProgramVisibility.foreground;
      if (lostSurface) _surfaceEpoch++;
      // Invalidate immediately, even if a rapid resume beats queued cleanup.
      if (appId != null) {
        unawaited(_bestEffort(_bluetoothManager?.releaseFor(appId)));
        unawaited(_bestEffort(_nfcManager?.releaseFor(appId)));
        unawaited(
          _bestEffort(_microphoneManager?.stopFor(appId, background: true)),
        );
        unawaited(_bestEffort(_mediaPlaybackManager?.pauseAllFor(appId)));
        unawaited(_bestEffort(_flashlightManager?.releaseFor(appId)));
        if (lostSurface) {
          _shareManager?.releaseFor(appId);
          unawaited(_bestEffort(_galleryManager?.cancelFor(appId)));
          unawaited(_bestEffort(_fileTransferManager?.cancelAllFor(appId)));
        }
        // Android's delegated camera and scanner temporarily cover the host.
        if (lostSurface ||
            widget.cameraProvider is! MiniProgramDelegatedActivity) {
          unawaited(_bestEffort(_cameraManager?.cancelFor(appId)));
        }
        if (lostSurface ||
            widget.qrScannerProvider is! MiniProgramDelegatedActivity) {
          unawaited(_bestEffort(_qrManager?.releaseFor(appId)));
        }
      }
    }
    _foregroundLifecycleTail = _foregroundLifecycleTail
        .then<void>((_) => _applyForegroundLifecycle())
        .catchError((Object _, StackTrace __) {
          // Foreground cleanup must not surface provider errors to the host.
        });
  }

  Future<void> _applyForegroundLifecycle() async {
    if (_hostDisposed) {
      return;
    }
    if (_shouldKeepForegroundResources) {
      if (_foregroundResourcesSuspended) {
        _foregroundResourcesSuspended = false;
        await _bestEffort(_displayBrightnessManager?.resume());
      }
      return;
    }

    if (_foregroundResourcesSuspended) {
      return;
    }
    _foregroundResourcesSuspended = true;
    await _bestEffort(_displayBrightnessManager?.suspend());
  }

  Future<void> _bestEffort<T>(Future<T>? operation) async {
    if (operation == null) {
      return;
    }
    try {
      await operation;
    } on Object {
      // Foreground lifecycle cleanup is best effort.
    }
  }

  void _updateState(VoidCallback updates) {
    setState(updates);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.interactionController;
    final child = TickerMode(
      enabled: _shouldKeepForegroundResources,
      child: _buildHost(context),
    );
    if (controller == null) return child;
    return MiniProgramInteractionSurface(
      controller: controller,
      appId: widget.miniProgramId,
      screenId: _screenStack.isEmpty ? '' : _screenStack.last.screenId,
      screenIdProvider: () =>
          _screenStack.isEmpty ? '' : _screenStack.last.screenId,
      visibility: widget.visibility,
      revisionToken: () => Object.hash(
        _stateManager.store.revision,
        _backendStore.revision,
        _loadGeneration,
        _screenStack.isEmpty ? null : _screenStack.last.navigationIdentity,
      ),
      onBack: () async {
        if (!_canRouteBack) return false;
        await _handleWillPop();
        return true;
      },
      canGoBack: () => _canRouteBack,
      child: child,
    );
  }

  MiniProgramFileTransferManager? _managerFor(
    MiniProgramFileTransferProvider? provider,
  ) => provider == null ? null : MiniProgramFileTransferManager(provider);

  MiniProgramCameraManager? _cameraManagerFor(
    MiniProgramCameraProvider? provider,
    MiniProgramMediaManager? mediaManager,
  ) => provider == null
      ? null
      : MiniProgramCameraManager(
          provider,
          mediaManager: mediaManager,
          coordinator: _nativeCoordinator,
        );

  MiniProgramGalleryManager? _galleryManagerFor(
    MiniProgramGalleryProvider? provider,
    MiniProgramMediaManager? mediaManager,
  ) => provider == null || mediaManager == null
      ? null
      : MiniProgramGalleryManager(provider, mediaManager: mediaManager);

  MiniProgramMicrophoneManager? _microphoneManagerFor(
    MiniProgramMicrophoneProvider? provider,
    MiniProgramMediaManager? mediaManager,
  ) => provider == null || mediaManager == null
      ? null
      : MiniProgramMicrophoneManager(
          provider,
          mediaManager: mediaManager,
          coordinator: _nativeCoordinator,
        );

  MiniProgramDisplayBrightnessManager? _displayBrightnessManagerFor(
    MiniProgramDisplayBrightnessProvider? provider,
  ) => provider == null ? null : MiniProgramDisplayBrightnessManager(provider);

  MiniProgramMediaManager? _mediaManagerFor(
    MiniProgramMediaProvider? provider,
  ) => provider == null ? null : MiniProgramMediaManager(provider);

  MiniProgramFlashlightManager? _flashlightManagerFor(
    MiniProgramFlashlightProvider? provider,
  ) => provider == null
      ? null
      : MiniProgramFlashlightManager(provider, coordinator: _nativeCoordinator);

  MiniProgramQrManager? _qrManagerFor(MiniProgramQrScannerProvider? provider) =>
      provider == null
      ? null
      : MiniProgramQrManager(provider, coordinator: _nativeCoordinator);

  MiniProgramShareManager? _shareManagerFor(
    MiniProgramShareProvider? provider,
  ) => provider == null ? null : MiniProgramShareManager(provider);

  MiniProgramMediaPlaybackManager? _mediaPlaybackManagerFor(
    MiniProgramMediaPlaybackProvider? provider,
  ) => provider == null
      ? null
      : MiniProgramMediaPlaybackManager(
          provider,
          coordinator: _nativeCoordinator,
        );
}

class _HostManagers implements MiniProgramManagerAccess {
  _HostManagers(this.host, this.generation);
  final _MiniProgramHostState host;
  final int generation;
  bool get _current =>
      !host._hostDisposed && generation == host._loadGeneration;
  @override
  MiniProgramFileTransferManager? get fileTransferManager {
    if (!_current) return null;
    return host._fileTransferManager ??= host._managerFor(
      host.widget.fileTransferProvider,
    );
  }

  @override
  MiniProgramDisplayBrightnessManager? get displayBrightnessManager {
    if (!_current) return null;
    return host._displayBrightnessManager ??= host._displayBrightnessManagerFor(
      host.widget.displayBrightnessProvider,
    );
  }

  @override
  MiniProgramMediaManager? get mediaManager {
    if (!_current) return null;
    return host._mediaManager ??= host._mediaManagerFor(
      host.widget.mediaProvider ??
          host.widget.galleryProvider ??
          host.widget.microphoneProvider,
    );
  }

  @override
  MiniProgramGalleryManager? get galleryManager {
    if (!_current) return null;
    return host._galleryManager ??= host._galleryManagerFor(
      host.widget.galleryProvider,
      mediaManager,
    );
  }

  @override
  MiniProgramMicrophoneManager? get microphoneManager {
    if (!_current) return null;
    return host._microphoneManager ??= host._microphoneManagerFor(
      host.widget.microphoneProvider,
      mediaManager,
    );
  }

  @override
  MiniProgramMediaPlaybackManager? get mediaPlaybackManager {
    if (!_current) return null;
    return host._mediaPlaybackManager ??= host._mediaPlaybackManagerFor(
      host.widget.mediaPlaybackProvider,
    );
  }

  @override
  MiniProgramCameraManager? get cameraManager {
    if (!_current) return null;
    return host._cameraManager ??= host._cameraManagerFor(
      host.widget.cameraProvider,
      mediaManager,
    );
  }

  @override
  MiniProgramFlashlightManager? get flashlightManager {
    if (!_current) return null;
    return host._flashlightManager ??= host._flashlightManagerFor(
      host.widget.flashlightProvider,
    );
  }

  @override
  MiniProgramQrManager? get qrManager {
    if (!_current) return null;
    return host._qrManager ??= host._qrManagerFor(
      host.widget.qrScannerProvider,
    );
  }

  @override
  MiniProgramBluetoothManager? get bluetoothManager {
    if (!_current) return null;
    return host._bluetoothManager ??= host.widget.bluetoothProvider == null
        ? null
        : MiniProgramBluetoothManager(host.widget.bluetoothProvider!);
  }

  @override
  MiniProgramNfcManager? get nfcManager {
    if (!_current) return null;
    return host._nfcManager ??= host.widget.nfcProvider == null
        ? null
        : MiniProgramNfcManager(host.widget.nfcProvider!);
  }

  @override
  MiniProgramShareManager? get shareManager {
    if (!_current) return null;
    return host._shareManager ??= host._shareManagerFor(
      host.widget.shareProvider,
    );
  }
}
