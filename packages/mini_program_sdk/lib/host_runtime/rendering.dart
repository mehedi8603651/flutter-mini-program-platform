part of '../mini_program_host.dart';

Widget _routeTransition(
  String type,
  Widget child,
  Animation<double> animation,
) {
  final reversing = animation.status == AnimationStatus.reverse;
  Offset slide(Offset incoming) =>
      reversing ? Offset(-incoming.dx, -incoming.dy) : incoming;
  switch (type) {
    case 'slideLeft':
      return SlideTransition(
        position: Tween<Offset>(
          begin: slide(const Offset(1, 0)),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      );
    case 'slideRight':
      return SlideTransition(
        position: Tween<Offset>(
          begin: slide(const Offset(-1, 0)),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      );
    case 'slideUp':
      return SlideTransition(
        position: Tween<Offset>(
          begin: slide(const Offset(0, 1)),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      );
    case 'slideDown':
      return SlideTransition(
        position: Tween<Offset>(
          begin: slide(const Offset(0, -1)),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      );
    case 'scale':
      return ScaleTransition(
        scale: Tween<double>(begin: .92, end: 1).animate(animation),
        child: child,
      );
    case 'fadeScale':
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: .96, end: 1).animate(animation),
          child: child,
        ),
      );
    default:
      return FadeTransition(opacity: animation, child: child);
  }
}

extension _MiniProgramHostRendering on _MiniProgramHostState {
  Future<bool> _handleWillPop() async {
    if (!_canRouteBack) {
      if (!_hasExitGuard) return true;
      final generation = _navigationGeneration;
      if (await _allowExit() &&
          mounted &&
          _navigationGeneration == generation) {
        _updateState(() => _allowSystemExit = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _navigationGeneration != generation) return;
          unawaited(
            Navigator.of(context).maybePop().whenComplete(() {
              if (mounted) _updateState(() => _allowSystemExit = false);
            }),
          );
        });
      }
      return false;
    }

    await _mpRouterPop(const <String, dynamic>{}, null);
    return false;
  }

  Widget _buildHost(BuildContext context) {
    final handlesSystemBack =
        widget.visibility == MiniProgramVisibility.foreground;
    return FutureBuilder<void>(
      future: _loadFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return widget.loadingBuilder?.call(context) ?? const SdkLoadingView();
        }
        if (snapshot.hasError) {
          final failure = _toFailure(snapshot.error, snapshot.stackTrace);
          return _buildError(context, failure);
        }

        final manifest = _manifest;
        if (manifest == null || _screenStack.isEmpty) {
          return widget.loadingBuilder?.call(context) ?? const SdkLoadingView();
        }

        final currentScreen = _screenStack.last;
        final router = MpRuntimeRouter(
          push: _mpRouterPush,
          replace: _mpRouterReplace,
          reset: _mpRouterReset,
          pop: _mpRouterPop,
          popToRoot: _mpRouterPopToRoot,
          popToScreen: _mpRouterPopToScreen,
          go: _mpRouterGo,
          goNamed: _mpRouterGoNamed,
          pushNamed: _mpRouterPushNamed,
          replaceNamed: _mpRouterReplaceNamed,
          goBranch: _mpRouterGoBranch,
          resume: _mpRouterResume,
        );
        return MiniProgramSdkScope(
          miniProgramId: manifest.id,
          hostBridge: widget.hostBridge,
          capabilityRegistry: widget.capabilityRegistry,
          latexRenderer: widget.latexRenderer,
          imagePolicy: widget.imagePolicy,
          realtimeManager: _realtimeManager,
          managerAccess: _managers,
          resources: _resources,
          workOwner: _workOwner,
          allowImageCache: manifest.allowsEntryScreenStaleCache,
          backendConnector: _activeBackendConnector,
          locationProvider: widget.locationProvider,
          locationPolicy: _locationPolicyFor(manifest.id),
          displayBrightnessPolicy: _displayBrightnessPolicyFor(manifest.id),
          filePolicy: _filePolicyFor(manifest.id),
          galleryPolicy: _galleryPolicyFor(manifest.id),
          microphonePolicy: _microphonePolicyFor(manifest.id),
          mediaPlaybackPolicy: _mediaPlaybackPolicyFor(manifest.id),
          mediaAssetSource: widget.source is MiniProgramMediaAssetSource
              ? widget.source as MiniProgramMediaAssetSource
              : null,
          cameraPolicy: _cameraPolicyFor(manifest.id),
          flashlightPolicy: _flashlightPolicyFor(manifest.id),
          qrPolicy: _qrPolicyFor(manifest.id),
          clipboardProvider: widget.clipboardProvider,
          clipboardPolicy: _clipboardPolicyFor(manifest.id),
          vibrationProvider: widget.vibrationProvider,
          vibrationPolicy: _vibrationPolicyFor(manifest.id),
          phoneProvider: widget.phoneProvider,
          mapsProvider: widget.mapsProvider,
          bluetoothPolicy: _bluetoothPolicyFor(manifest.id),
          nfcPolicy: _nfcPolicyFor(manifest.id),
          phonePolicy: _phonePolicyFor(manifest.id),
          mapsPolicy: _mapsPolicyFor(manifest.id),
          isForeground: _shouldKeepForegroundResources,
          nativeOwnerCurrent: _captureNativeOwner(),
          sharePolicy: _sharePolicyFor(manifest.id),
          authController: widget.authController,
          cacheManager: _cacheManager,
          cachePolicy: _activeCachePolicy ?? _cachePolicyFor(manifest.id),
          miniProgramVersion: manifest.version,
          dataResourceManager: _dataResourceManager,
          jsonAssetSource: widget.source is MiniProgramJsonAssetSource
              ? widget.source as MiniProgramJsonAssetSource
              : null,
          backendStore: _backendStore,
          stateManager: _routeRegistry == null
              ? _stateManager
              : _routeState(currentScreen),
          router: router,
          routeParams: {
            ...currentScreen.routeParams,
            'canPop': _canRouteBack,
            if (_branch != null) 'branch': _branch,
            if (_branch != null)
              'branchIndex': _routeRegistry!.branches.indexWhere(
                (b) => b['name'] == _branch,
              ),
          },
          featureFlagEvaluator: widget.featureFlagEvaluator,
          logger: widget.logger,
          openMiniProgramScreen: _openMiniProgramScreen,
          resetMiniProgramStack: _resetMiniProgramStack,
          replaceMiniProgramScreen: _replaceMiniProgramScreen,
          popMiniProgramScreen: _popMiniProgramScreen,
          popToMiniProgramRoot: _popToMiniProgramRoot,
          popToMiniProgramScreen: _popToMiniProgramScreen,
          child: PopScope<void>(
            canPop:
                !handlesSystemBack ||
                _allowSystemExit ||
                (!_canRouteBack && !_hasExitGuard),
            onPopInvokedWithResult: (didPop, _) async {
              if (!didPop && handlesSystemBack) {
                await _handleWillPop();
              }
            },
            child: Builder(
              builder: (context) {
                if (currentScreen.failure != null) {
                  return _buildError(context, currentScreen.failure!);
                }

                _bindRoute(context, currentScreen);
                late Widget rendered;
                try {
                  rendered = KeyedSubtree(
                    key: ObjectKey(currentScreen.navigationIdentity),
                    child: PageStorage(
                      bucket: currentScreen.pageStorage,
                      child: _rendererRegistry
                          .resolve(manifest)
                          .render(
                            MiniProgramRenderRequest(
                              context: context,
                              manifest: manifest,
                              screenId: currentScreen.screenId,
                              screenJson: currentScreen.screenJson!,
                              resources: manifest.allowsEntryScreenStaleCache
                                  ? _resources
                                  : null,
                              logger: widget.logger,
                            ),
                          ),
                    ),
                  );
                } catch (error, stackTrace) {
                  return _buildError(
                    context,
                    _toFailure(
                      error,
                      stackTrace,
                      manifest: manifest,
                      screenId: currentScreen.screenId,
                    ),
                  );
                }

                final motion = _motion;
                if (motion != null &&
                    motion['type'] != 'none' &&
                    !MediaQuery.disableAnimationsOf(context)) {
                  final type = motion['type'] as String;
                  final effect = _reverseMotion
                      ? switch (type) {
                          'slideLeft' => 'slideRight',
                          'slideRight' => 'slideLeft',
                          'slideUp' => 'slideDown',
                          'slideDown' => 'slideUp',
                          _ => type,
                        }
                      : type;
                  final curve = switch (motion['curve']) {
                    'linear' => Curves.linear,
                    'easeIn' => Curves.easeIn,
                    'easeOut' => Curves.easeOut,
                    'easeOutCubic' => Curves.easeOutCubic,
                    'easeInCubic' => Curves.easeInCubic,
                    _ => Curves.easeInOut,
                  };
                  rendered = AnimatedSwitcher(
                    duration: Duration(
                      milliseconds:
                          (motion['durationMs'] as num?)?.toInt() ?? 220,
                    ),
                    reverseDuration: Duration(
                      milliseconds:
                          (motion['durationMs'] as num?)?.toInt() ?? 220,
                    ),
                    switchInCurve: curve,
                    switchOutCurve: curve,
                    layoutBuilder: (current, previous) => Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        ...previous,
                        if (current != null) current,
                      ],
                    ),
                    transitionBuilder: (child, animation) {
                      final transition = _routeTransition(
                        effect,
                        child,
                        CurvedAnimation(parent: animation, curve: curve),
                      );
                      return transition;
                    },
                    child: KeyedSubtree(
                      key: ObjectKey(currentScreen.navigationIdentity),
                      child: rendered,
                    ),
                  );
                }

                return Stack(
                  children: [
                    Positioned.fill(child: rendered),
                    if (_pendingNavigation != null)
                      const Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: IgnorePointer(
                          child: LinearProgressIndicator(minHeight: 2),
                        ),
                      ),
                    if (_usedStaleManifestCache || currentScreen.usedStaleCache)
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: IgnorePointer(
                          child: SdkOfflineNotice(
                            cachedAssetCount: currentScreen.resolvedAssetCount,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}
