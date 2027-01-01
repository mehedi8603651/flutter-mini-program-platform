part of '../mini_program_host.dart';

extension _MiniProgramHostNavigation on _MiniProgramHostState {
  Future<HostActionResult> _openMiniProgramScreen(
    OpenMiniProgramScreenActionPayload payload,
    String? requestId,
  ) => _navigate(
    'push',
    ActionNames.openMiniProgramScreen,
    requestId,
    screenId: payload.screenId,
  );
  Future<HostActionResult> _replaceMiniProgramScreen(
    ReplaceMiniProgramScreenActionPayload payload,
    String? requestId,
  ) => _navigate(
    'replace',
    ActionNames.replaceMiniProgramScreen,
    requestId,
    screenId: payload.screenId,
  );
  Future<HostActionResult> _resetMiniProgramStack(
    ResetMiniProgramStackActionPayload payload,
    String? requestId,
  ) => _navigate(
    'reset',
    ActionNames.resetMiniProgramStack,
    requestId,
    screenId: payload.screenId,
  );
  Future<HostActionResult> _popMiniProgramScreen(
    PopMiniProgramScreenActionPayload payload,
    String? requestId,
  ) => _navigate('pop', ActionNames.popMiniProgramScreen, requestId);
  Future<HostActionResult> _popToMiniProgramRoot(
    PopToMiniProgramRootActionPayload payload,
    String? requestId,
  ) => _navigate('root', ActionNames.popToMiniProgramRoot, requestId);
  Future<HostActionResult> _popToMiniProgramScreen(
    PopToMiniProgramScreenActionPayload payload,
    String? requestId,
  ) => _navigate(
    'backTo',
    ActionNames.popToMiniProgramScreen,
    requestId,
    screenId: payload.screenId,
  );
  Future<HostActionResult> _mpRouterPush(
    String screenId,
    Map<String, dynamic> data,
    String? requestId,
  ) => _navigate(
    'push',
    'router.push',
    requestId,
    screenId: screenId,
    data: data,
  );
  Future<HostActionResult> _mpRouterReplace(
    String screenId,
    Map<String, dynamic> data,
    String? requestId,
  ) => _navigate(
    'replace',
    'router.replace',
    requestId,
    screenId: screenId,
    data: data,
  );
  Future<HostActionResult> _mpRouterReset(
    String screenId,
    Map<String, dynamic> data,
    String? requestId,
  ) => _navigate(
    'reset',
    'router.reset',
    requestId,
    screenId: screenId,
    data: data,
  );
  Future<HostActionResult> _mpRouterPop(
    Map<String, dynamic> data,
    String? requestId,
  ) => _navigate('pop', 'router.pop', requestId, data: data);
  Future<HostActionResult> _mpRouterPopToRoot(
    Map<String, dynamic> data,
    String? requestId,
  ) => _navigate('root', 'router.popToRoot', requestId, data: data);
  Future<HostActionResult> _mpRouterPopToScreen(
    String screenId,
    Map<String, dynamic> data,
    String? requestId,
  ) => _navigate(
    'backTo',
    'router.popToScreen',
    requestId,
    screenId: screenId,
    data: data,
  );
  Future<HostActionResult> _mpRouterGoNamed(
    String name,
    Map<String, dynamic> path,
    Map<String, dynamic> query,
    Map<String, dynamic> extra,
    String? requestId,
  ) => _navigate(
    'go',
    'router.goNamed',
    requestId,
    target: (r) => r.named(name, path: path, query: query, extra: extra),
  );
  Future<HostActionResult> _mpRouterPushNamed(
    String name,
    Map<String, dynamic> path,
    Map<String, dynamic> query,
    Map<String, dynamic> extra,
    String? requestId,
  ) => _navigate(
    'push',
    'router.pushNamed',
    requestId,
    target: (r) => r.named(name, path: path, query: query, extra: extra),
  );
  Future<HostActionResult> _mpRouterReplaceNamed(
    String name,
    Map<String, dynamic> path,
    Map<String, dynamic> query,
    Map<String, dynamic> extra,
    String? requestId,
  ) => _navigate(
    'replace',
    'router.replaceNamed',
    requestId,
    target: (r) => r.named(name, path: path, query: query, extra: extra),
  );
  Future<HostActionResult> _mpRouterGo(
    String location,
    Map<String, dynamic> extra,
    String? requestId,
  ) => _navigate(
    'go',
    'router.go',
    requestId,
    target: (r) => r.resolve(location, extra: extra),
  );
  Future<HostActionResult> _mpRouterGoBranch(
    String branch,
    String? requestId,
  ) => _navigate('branch', 'router.goBranch', requestId, branch: branch);
  Future<HostActionResult> _mpRouterResume() async {
    final target = _pendingRoute;
    if (target == null ||
        _screenStack.isEmpty ||
        !identical(_pendingLogin, _screenStack.last.navigationIdentity)) {
      return HostActionResult.cancelled(
        actionName: 'router.resume',
        message: 'The redirect is no longer active.',
      );
    }
    return _navigate('replace', 'router.resume', null, target: (_) => target);
  }

  /// Flatten a validated hierarchy from root to leaf, supplying only declared
  /// parent parameters from the already-normalized child values.
  List<Map<String, dynamic>> _hierarchy(
    MpRouteRegistry registry,
    Map<String, dynamic> target,
  ) {
    final chain = [target];
    var route = registry.byName(target['name']);
    final values = <String, dynamic>{...target['path'], ...target['query']};
    while (route.containsKey('parent')) {
      route = registry.byName(route['parent']);
      final keys = (route['path'] as String)
          .split('/')
          .where((part) => part.startsWith(':'))
          .map((part) => part.substring(1))
          .toSet();
      chain.insert(
        0,
        registry.named(
          route['name'],
          path: {
            for (final key in keys)
              if (values.containsKey(key)) key: values[key],
          },
          query: {
            for (final key in (route['parameters'] as Map? ?? const {}).keys)
              if (!keys.contains(key) && values.containsKey(key))
                key: values[key],
          },
        ),
      );
    }
    return chain;
  }

  Map<String, dynamic>? _blocked(
    MpRouteRegistry registry,
    Map<String, dynamic> target,
  ) {
    for (final item in _hierarchy(registry, target)) {
      final guard = registry.byName(item['name'])['guard'] as Map?;
      if (guard == null) continue;
      final auth = widget.authController?.snapshot(widget.miniProgramId);
      final key = guard['key'] as String?;
      final allowed = switch (guard['kind']) {
        'authenticated' => auth?.authenticated == true,
        'guest' => auth == null || auth.signedOut,
        'state' || 'onboarding' => _stateManager.get<Object?>(key!) == true,
        'capability' =>
          widget.capabilityRegistry.supports(key!) &&
              (key != CapabilityIds.renderLatex ||
                  widget.latexRenderer != null),
        'featureFlag' => widget.featureFlagEvaluator.isEnabled(key!),
        _ => false,
      };
      if (!allowed) return Map<String, dynamic>.from(guard);
    }
    return null;
  }

  /// All entry points, including legacy actions, Android Back, host links and
  /// branch switches, stage a new history and commit it once under generation.
  Future<HostActionResult> _navigate(
    String mode,
    String action,
    String? requestId, {
    String? screenId,
    String? branch,
    Map<String, dynamic> data = const {},
    Map<String, dynamic> Function(MpRouteRegistry)? target,
  }) async {
    HostActionResult failure(String code, String message) =>
        HostActionResult.failed(
          actionName: action,
          requestId: requestId,
          message: message,
          errorCode: code,
        );
    HostActionResult cancelled() => HostActionResult.cancelled(
      actionName: action,
      requestId: requestId,
      message: 'No change to the current mini-program route.',
    );
    HostActionResult superseded() => failure(
      'navigation_superseded',
      'Mini-program navigation was superseded.',
    );
    final manifest = _manifest;
    if (manifest == null || _screenStack.isEmpty || _hostDisposed) {
      return failure('routes_unavailable', 'Navigation is unavailable.');
    }
    if (_confirmingExit) return cancelled();
    final timer = Stopwatch()..start();
    final generation = ++_navigationGeneration;
    bool current() => _navigationCurrent(manifest, generation);
    final registry = _routeRegistry;
    if (_restoringAuth != null && registry != null) {
      await _restoringAuth;
      if (!current()) return superseded();
      _restoringAuth = null;
    }
    final previous = _screenStack.last;
    var active = _branch;
    final stacks = {..._branches};
    final history = [..._branchHistory];
    var stack = [..._screenStack];
    Map<String, dynamic>? pending;
    final reverse = const {'pop', 'root', 'backTo'}.contains(mode);
    final wasBack = reverse;
    var result = <String, dynamic>{};
    try {
      if (_hasExitGuard && !await _allowExit()) return cancelled();
      if (!current()) return superseded();
      var returnToBranch = false;
      String? resetBranch;
      Map<String, dynamic>? destination;
      if (reverse) {
        if (mode == 'pop' && stack.length == 1 && history.isNotEmpty) {
          branch = history.removeLast();
          mode = 'branch';
          returnToBranch = true;
        } else {
          final index = switch (mode) {
            'root' => 0,
            'backTo' => stack.lastIndexWhere(
              (e) =>
                  e.screenId == screenId || e.routeParams['name'] == screenId,
            ),
            _ => stack.length - 2,
          };
          if (index < 0) {
            if (mode == 'backTo') {
              return failure(
                'screen_not_in_stack',
                'The requested screen is not in this history.',
              );
            }
            return cancelled();
          }
          if (index == stack.length - 1) return cancelled();
          if (data.isNotEmpty) {
            result = registry?.result(previous.screenId, data) ?? data;
          }
          stack = stack.take(index + 1).toList();
          stack.last = stack.last.withRouteResult(result);
          if (registry != null) destination = stack.last.routeParams;
        }
      }

      if (mode == 'branch') {
        if (registry == null) {
          throw const FormatException('No shell configured.');
        }
        final config = registry.branch(branch!);
        if (active == branch) {
          if (config['preserveOnReselect'] == true || stack.length == 1) {
            return cancelled();
          }
          resetBranch = branch;
          stack = [stack.first.withRouteResult({})];
          destination = stack.last.routeParams;
        } else {
          if (active != null) {
            stacks[active] = stack;
            if (!returnToBranch) {
              history.remove(active);
              history.add(active);
            }
          }
          history.remove(branch);
          active = branch;
          stack = stacks.remove(branch) ?? [];
          if (stack.isEmpty) {
            mode = 'go';
            destination = registry.resolve(config['initialRoute']);
          } else {
            stack.last = stack.last.withRouteResult({});
            destination = stack.last.routeParams;
          }
        }
      } else if (!reverse) {
        if (target != null) {
          if (registry == null) {
            throw const FormatException('No declarative route registry.');
          }
          destination = target(registry);
        } else if (registry != null) {
          final route = registry.byScreen(screenId!);
          final keys = (route['path'] as String)
              .split('/')
              .where((p) => p.startsWith(':'))
              .map((p) => p.substring(1))
              .toSet();
          final path = {
            for (final key in keys)
              if (data.containsKey(key)) key: data[key],
          };
          final query = <String, dynamic>{
            for (final key in (route['parameters'] as Map? ?? const {}).keys)
              if (data.containsKey(key) && !keys.contains(key)) key: data[key],
          };
          destination = {
            ...data,
            ...registry.named(
              route['name'],
              path: path,
              query: query,
              extra: data,
            ),
          }..remove('result');
        } else {
          destination = data;
        }
      }

      if (registry != null && destination != null) {
        for (var redirects = 0; ; redirects++) {
          final guard = _blocked(registry, destination!);
          if (guard == null) break;
          if (redirects >= 8) {
            return failure('route_redirect_loop', 'Too many route redirects.');
          }
          if (guard['kind'] == 'authenticated' &&
              guard['resumeAfterLogin'] == true) {
            pending = destination;
          }
          destination = registry.resolve(guard['redirect']);
          if (mode == 'branch' || reverse) mode = 'replace';
        }
      }

      if (!const {'branch', 'pop', 'root', 'backTo'}.contains(mode)) {
        final next = destination!;
        final newBranch = next['branch'] as String?;
        if (newBranch != null && newBranch != active) {
          if (active != null) {
            stacks[active] = stack;
            history.remove(active);
            history.add(active);
          }
          active = newBranch;
          history.remove(active);
          stack = stacks.remove(active) ?? [];
        }
        if (mode == 'reset' || mode == 'go') stack = [];
        if (mode == 'replace' && stack.isNotEmpty) stack.removeLast();
        final chain = mode == 'go' && registry != null
            ? _hierarchy(registry, next)
            : [next];
        for (final params in chain) {
          if (stack.length >= 32 ||
              stack.length +
                      stacks.values.fold<int>(0, (n, b) => n + b.length) >=
                  64) {
            return failure('route_limit', 'Route history is full.');
          }
          final id = registry == null
              ? screenId!
              : registry.byName(params['name'])['screenId'] as String;
          final loaded = await _loadNavigationScreen(
            generation: generation,
            manifest: manifest,
            screenId: id,
            routeParams: params,
          );
          if (!current() || loaded == null) return superseded();
          if (registry != null && _blocked(registry, params) != null) {
            return failure(
              'route_guard_rejected',
              'Access changed while loading the route.',
            );
          }
          stack.add(loaded);
          if (loaded.failure != null) break;
        }
      }
      if (!current()) return superseded();
      final screen = stack.last;
      if (registry != null) {
        final retained = {
          for (final entry in [
            ...stack,
            ...stacks.values.expand((items) => items),
          ])
            entry.navigationIdentity,
        };
        final retainedOld = retained.contains(previous.navigationIdentity);
        _emitRouteEvent('onLeave', previous);
        if (retainedOld) _emitRouteEvent('onPause', previous);
        if (!current()) return superseded();
        for (final old in [
          ..._screenStack,
          ..._branches.values.expand((items) => items),
        ]) {
          final key = old.navigationIdentity;
          if (!retained.contains(key)) {
            _emitRouteEvent('onDispose', old);
            _routeStates.remove(key)?.dispose();
            _enteredRoutes.remove(key);
          }
        }
        if (retainedOld) {
          _routeStates[previous.navigationIdentity]?.active = false;
        }
        if (resetBranch != null) {
          _stateManager.remove('branch.$resetBranch');
        }
        _routeState(screen).active = true;
        _routeContext = null;
        final declaredMotion =
            registry.byScreen(
                  wasBack ? previous.screenId : screen.screenId,
                )['transition']
                as Map<String, dynamic>?;
        // A route may override this. The platform default keeps ordinary
        // pushes and Back actions readable without requiring every author to
        // repeat the same transition declaration. Branch changes are kept
        // calm because a full slide suggests a new navigation stack.
        _motion =
            declaredMotion ??
            <String, dynamic>{
              'type': mode == 'branch'
                  ? 'fade'
                  : wasBack
                  ? 'slideRight'
                  : 'slideLeft',
              'durationMs': 220,
              'curve': 'easeOutCubic',
            };
        _reverseMotion = wasBack;
        _pendingRoute = pending;
        _pendingLogin = pending == null ? null : screen.navigationIdentity;
      }
      _updateState(() {
        _branches
          ..clear()
          ..addAll(stacks);
        _branchHistory
          ..clear()
          ..addAll(history);
        _branch = active;
        _screenStack = stack;
      });
      if (screen.failure == null) {
        _metric(wasBack ? 'backReady' : 'routeReady', timer);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!current()) return;
          _metric(wasBack ? 'backFrame' : 'routeFrame', timer);
          final registry = _routeRegistry;
          if (!wasBack &&
              registry != null &&
              widget.launchPolicy.prefetchOnNavigation) {
            unawaited(
              _bestEffort(
                _prefetchNearbyRoutes(
                  manifest,
                  registry,
                  after: screen.screenId,
                ),
              ),
            );
          }
        });
      }
      if (wasBack && screen.failure == null) {
        return HostActionResult.success(
          requestId: requestId,
          actionName: action,
          message: 'Returned to previous route.',
          data: {'screenId': screen.screenId, 'result': result},
        );
      }
      return _routerResult(
        requestId: requestId,
        actionName: action,
        screen: screen,
      );
    } on FormatException catch (error) {
      return failure('route_invalid', error.message);
    } on ArgumentError {
      return failure('route_invalid', 'Invalid route data.');
    }
  }

  HostActionResult _routerResult({
    required String? requestId,
    required String actionName,
    required _RenderedMiniProgramScreen screen,
  }) {
    return screen.failure == null
        ? HostActionResult.success(
            requestId: requestId,
            actionName: actionName,
            message: 'Opened mini-program screen "${screen.screenId}".',
            data: <String, dynamic>{
              'screenId': screen.screenId,
              'params': screen.routeParams,
            },
          )
        : HostActionResult.failed(
            requestId: requestId,
            actionName: actionName,
            message: screen.failure!.message,
            errorCode: screen.failure!.errorCode,
            data: <String, dynamic>{
              'screenId': screen.screenId,
              ...screen.failure!.details,
            },
          );
  }

  bool _navigationCurrent(MiniProgramManifest manifest, int generation) =>
      mounted &&
      generation == _navigationGeneration &&
      identical(_manifest, manifest) &&
      widget.miniProgramId == manifest.id;

  Future<_RenderedMiniProgramScreen?> _loadNavigationScreen({
    required int generation,
    required MiniProgramManifest manifest,
    required String screenId,
    Map<String, dynamic> routeParams = const <String, dynamic>{},
  }) async {
    try {
      final timer = Stopwatch()..start();
      final screenCache = _screens;
      final cachedScreen = _canWarm(manifest)
          ? await _manifestLoader.loadScreenCached(
              deliveryScope: deliveryScopeOf(widget.source, manifest.id),
              miniProgramId: manifest.id,
              manifest: manifest,
              screenId: screenId,
              screenCache: screenCache,
              logger: widget.logger,
            )
          : null;
      if (!_navigationCurrent(manifest, generation)) return null;
      _metric(cachedScreen == null ? 'routeMiss' : 'routeHit', timer);
      if (cachedScreen == null) {
        _updateState(() => _pendingNavigation = generation);
      }
      final loader = _manifestLoader, pool = _resources;
      final source = widget.source, logger = widget.logger;
      Future<LoadedMiniProgramScreen> fetch() => loader.loadScreen(
        miniProgramId: manifest.id,
        manifest: manifest,
        screenId: screenId,
        source: source,
        screenCache: screenCache,
        logger: logger,
      );
      final loadedScreen =
          cachedScreen ??
          await pool.schedule<LoadedMiniProgramScreen>(manifest.id, () {
            if (!_navigationCurrent(manifest, generation)) {
              throw const MiniProgramTaskCancelled();
            }
            return fetch();
          });
      if (!_navigationCurrent(manifest, generation)) return null;
      if (cachedScreen != null && !widget.launchPolicy.immutableScreens) {
        // Keep navigation responsive while validating the immutable release.
        // The next visit will consume the refreshed entry if it changed.
        final refreshKey = '${manifest.id}/${manifest.version}/$screenId';
        if (!_screenRefreshes.containsKey(refreshKey)) {
          final refresh = pool.schedule(
            manifest.id,
            fetch,
            priority: MiniProgramPriority.refresh,
            owner: _workOwner,
            key: (manifest.version, screenId),
          );
          _screenRefreshes[refreshKey] = refresh;
          unawaited(
            _bestEffort(refresh).whenComplete(() {
              if (identical(_screenRefreshes[refreshKey], refresh)) {
                _screenRefreshes.remove(refreshKey);
              }
            }),
          );
        }
      }
      if (!_navigationCurrent(manifest, generation)) return null;
      final resolvedAssets = await _assetResolver.resolveScreenAssets(
        manifest: manifest,
        screenId: screenId,
        screenJson: loadedScreen.screenJson,
        assetCache: widget.assetCache ?? NoOpAssetCache.shared,
        logger: widget.logger,
      );

      return _RenderedMiniProgramScreen.content(
        screenId: screenId,
        screenJson: resolvedAssets.screenJson,
        routeParams: routeParams,
        usedStaleCache: loadedScreen.usedStaleCache,
        cachedAssetCount: resolvedAssets.cachedAssetCount,
        downloadedAssetCount: resolvedAssets.downloadedAssetCount,
        failedAssetCount: resolvedAssets.failedAssetCount,
      );
    } catch (error, stackTrace) {
      if (!_navigationCurrent(manifest, generation)) return null;
      final failure = _toFailure(
        error,
        stackTrace,
        manifest: manifest,
        screenId: screenId,
      );

      return _RenderedMiniProgramScreen.failure(
        screenId: screenId,
        failure: failure,
        routeParams: routeParams,
      );
    } finally {
      if (mounted && _pendingNavigation == generation) {
        _updateState(() => _pendingNavigation = null);
      }
    }
  }
}
