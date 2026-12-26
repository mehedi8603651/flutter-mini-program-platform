part of '../mini_program_host.dart';

/// Route-local keys share the application store and therefore its quota.
/// A per-instance view keeps inactive pages independent and rejects late writes.
class _RouteState extends MpStateManager {
  _RouteState(MpStateManager manager, this.prefix)
    : super(store: manager.store);
  final String prefix;
  bool active = true;
  bool closed = false;
  String key(String raw) {
    final rawKey = validateStateKey(raw);
    if (rawKey.startsWith('routelocal_')) {
      throw ArgumentError('Reserved state namespace.');
    }
    if (rawKey == 'local' || rawKey.startsWith('local.')) {
      return prefix + rawKey.substring(5);
    }
    return rawKey;
  }

  @override
  T? get<T>(String k) => closed ? null : super.get<T>(key(k));
  @override
  bool contains(String k) => !closed && super.contains(key(k));
  @override
  void set(String k, Object? value) {
    if (active && !closed) super.set(key(k), value);
  }

  @override
  void put(String k, Object? value) => set(k, value);
  @override
  void remove(String k) {
    if (active && !closed) super.remove(key(k));
  }

  @override
  void clear() {
    if (active && !closed) super.clear();
  }

  @override
  void batchUpdates(void Function() updates) {
    if (active && !closed) super.batchUpdates(updates);
  }

  @override
  ValueListenable<Object?> watch(String k) => super.watch(key(k));
  @override
  Map<String, dynamic> toBindingData() {
    final all = super.toBindingData();
    return {
      for (final e in all.entries)
        if (!e.key.startsWith('routelocal_')) e.key: e.value,
      if (all.containsKey(prefix)) 'local': all[prefix],
    };
  }

  void releaseOwned(String path) {
    if (!closed) super.remove(key(path));
  }

  @override
  void dispose() {
    if (closed) return;
    closed = true;
    super.remove(prefix);
  }
}

extension _MiniProgramRouteLifecycle on _MiniProgramHostState {
  void _listenForRoutes(MiniProgramHost host) {
    host.routing?.locationRequests?.addListener(_requestLocation);
    host.authController?.addListener(_authRouteChanged);
  }

  void _unlistenForRoutes(MiniProgramHost host) {
    host.routing?.locationRequests?.removeListener(_requestLocation);
    host.authController?.removeListener(_authRouteChanged);
  }

  void _clearRoutes() {
    _routeRegistry = null;
    _pendingRoute = null;
    _pendingLogin = null;
    _branch = null;
    _branches.clear();
    _branchHistory.clear();
    _enteredRoutes.clear();
    for (final view in _routeStates.values) {
      view.closed = true;
    }
    _routeStates.clear();
    _routeContext = null;
    _motion = null;
    _reverseMotion = false;
    _allowSystemExit = false;
  }

  _RouteState _routeState(_RenderedMiniProgramScreen screen) =>
      _routeStates.putIfAbsent(
        screen.navigationIdentity,
        () => _RouteState(_stateManager, 'routelocal_${++_nextRouteId}'),
      );
  bool get _canRouteBack =>
      _screenStack.length > 1 || _branchHistory.isNotEmpty;
  bool get _hasExitGuard =>
      _routeRegistry != null &&
      _screenStack.isNotEmpty &&
      _routeRegistry!.byScreen(_screenStack.last.screenId)['onExit'] != null;

  Future<bool> _allowExit() async {
    if (_confirmingExit) return false;
    if (!_hasExitGuard) return true;
    final current = _screenStack.last;
    final guard = _routeRegistry!.byScreen(current.screenId)['onExit'] as Map;
    final raw = guard['condition'] as String;
    final path = raw
        .substring(2, raw.length - 2)
        .replaceFirst(RegExp(r'^state\.'), '');
    if (_routeState(current).get<Object?>(path) != true) return true;
    _confirmingExit = true;
    try {
      return await showDialog<bool>(
            context: context,
            useRootNavigator: false,
            builder: (dialog) => AlertDialog(
              title: Text(guard['title'] as String),
              content: Text(guard['message'] as String),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialog).pop(false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(dialog).pop(true),
                  child: const Text('Discard'),
                ),
              ],
            ),
          ) ??
          false;
    } finally {
      _confirmingExit = false;
    }
  }

  /// Fire after the page is mounted in its own SDK scope. Supplying no gesture
  /// prevents lifecycle actions from synthesizing a user interaction.
  void _bindRoute(BuildContext local, _RenderedMiniProgramScreen screen) {
    if (_routeRegistry == null) return;
    if (_routeContext == local &&
        _enteredRoutes.contains(screen.navigationIdentity)) {
      return;
    }
    _routeContext = local;
    final generation = _loadGeneration;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          generation != _loadGeneration ||
          _screenStack.isEmpty ||
          !identical(_screenStack.last, screen) ||
          !local.mounted) {
        return;
      }
      final entered = _enteredRoutes.add(screen.navigationIdentity);
      _emitRouteEvent(entered ? 'onEnter' : 'onResume', screen);
      if (screen.routeParams.containsKey('result')) {
        _emitRouteEvent('onResult', screen);
      }
      _saveRoute(screen);
    });
  }

  void _emitRouteEvent(String event, _RenderedMiniProgramScreen screen) {
    final registry = _routeRegistry;
    final local = _routeContext;
    if (registry == null || local == null || !local.mounted) return;
    final action = registry.byScreen(screen.screenId)[event];
    if (action is! Map) return;
    if (event == 'onDispose') {
      if (action['type'] == 'state.remove') {
        final key = action['props']['key'];
        if (key is String) {
          _routeStates[screen.navigationIdentity]?.releaseOwned(key);
        }
      }
      return;
    }
    try {
      unawaited(
        const MpActionRunner()
            .run(local, Map<String, dynamic>.from(action))
            .then<void>((_) {}, onError: (Object _) {}),
      );
    } on Exception {
      widget.logger.warn(
        'Route lifecycle action rejected.',
        context: {'event': event, 'screenId': screen.screenId},
      );
    }
  }

  String get _restoreKey =>
      'mp.route.v2.${_manifest!.id}.${_manifest!.version}';
  String? _safeLocation(Map<String, dynamic> target) {
    final policy = widget.routing;
    final registry = _routeRegistry;
    if (policy == null || registry == null) return null;
    final name = target['name'] as String;
    final route = registry.byName(name);
    final permit = policy.restorableRoutes[name];
    if (route['restorable'] != true || permit == null) return null;
    final schema = route['parameters'] as Map? ?? const {};
    for (final segment in ['path', 'query']) {
      for (final key in (target[segment] as Map).keys) {
        if (!permit.contains(key) ||
            schema[key]?['safe'] != true ||
            RegExp(
              'password|token|secret|credential|authorization|checkout',
              caseSensitive: false,
            ).hasMatch(key)) {
          return null;
        }
      }
    }
    final location = target['location'] as String;
    return policy.allowLocation(widget.miniProgramId, location)
        ? location
        : null;
  }

  void _saveRoute(_RenderedMiniProgramScreen screen) {
    final policy = widget.routing;
    if (policy == null || _manifest == null) return;
    try {
      policy.onRouteChanged?.call(
        widget.miniProgramId,
        screen.routeParams['name'],
      );
      policy.saveLocation?.call(_restoreKey, _safeLocation(screen.routeParams));
    } on Exception {
      widget.logger.warn('Host route persistence failed.');
    }
  }

  Future<void> _startRouting() async {
    final policy = widget.routing;
    if (policy == null) return;
    try {
      final initial = policy.initialLocation;
      final location = initial ?? policy.readLocation?.call(_restoreKey);
      if (location == null) return;
      final target = _routeRegistry!.resolve(location);
      if (initial == null && _safeLocation(target) != location) return;
      if (policy.allowLocation(widget.miniProgramId, target['location']) &&
          target['location'] != _routeRegistry!.initialRoute) {
        await _mpRouterGo(location, const {}, null);
      }
    } on Exception {
      widget.logger.warn('Host route request rejected.');
    }
  }

  void _requestLocation() {
    final policy = widget.routing;
    final raw = policy?.locationRequests?.value;
    if (raw == null ||
        _routeRegistry == null ||
        _manifest == null ||
        !_shouldKeepForegroundResources) {
      return;
    }
    try {
      final target = _routeRegistry!.resolve(raw);
      if (policy!.allowLocation(widget.miniProgramId, target['location'])) {
        unawaited(_mpRouterGo(raw, const {}, null));
      }
    } on FormatException {
      widget.logger.warn('Invalid host route request.');
    }
  }

  void _authRouteChanged() {
    final auth = widget.authController?.snapshot(widget.miniProgramId);
    if (auth == null ||
        _routeRegistry == null ||
        _screenStack.isEmpty ||
        auth.loading ||
        auth.retryable) {
      return;
    }
    if (auth.authenticated && _pendingRoute != null) {
      scheduleMicrotask(() {
        if (mounted && _pendingRoute != null) unawaited(_mpRouterResume());
      });
    } else if (!auth.authenticated) {
      final route = _routeRegistry!.byScreen(_screenStack.last.screenId);
      if (route['guard']?['kind'] == 'authenticated') {
        unawaited(_mpRouterGo(route['guard']['redirect'], const {}, null));
      }
    }
  }
}
