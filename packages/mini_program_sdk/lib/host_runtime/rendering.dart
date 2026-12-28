part of '../mini_program_host.dart';

Widget _routeTransition(
  String type,
  Widget child,
  Animation<double> animation,
) {
  switch (type) {
    case 'slideLeft':
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      );
    case 'slideRight':
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(-1, 0),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      );
    case 'slideUp':
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      );
    case 'slideDown':
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, -1),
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
        final router = MpRouter(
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
          allowImageCache: manifest.allowsEntryScreenStaleCache,
          backendConnector: _activeBackendConnector,
          locationProvider: widget.locationProvider,
          locationPolicy: _locationPolicyFor(manifest.id),
          fileTransferManager: _fileTransferManager,
          displayBrightnessManager: _displayBrightnessManager,
          displayBrightnessPolicy: _displayBrightnessPolicyFor(manifest.id),
          filePolicy: _filePolicyFor(manifest.id),
          cameraManager: _cameraManager,
          galleryManager: _galleryManager,
          microphoneManager: _microphoneManager,
          galleryPolicy: _galleryPolicyFor(manifest.id),
          microphonePolicy: _microphonePolicyFor(manifest.id),
          mediaManager: _mediaManager,
          mediaPlaybackManager: _mediaPlaybackManager,
          mediaPlaybackPolicy: _mediaPlaybackPolicyFor(manifest.id),
          mediaAssetSource: widget.source is MiniProgramMediaAssetSource
              ? widget.source as MiniProgramMediaAssetSource
              : null,
          cameraPolicy: _cameraPolicyFor(manifest.id),
          flashlightManager: _flashlightManager,
          flashlightPolicy: _flashlightPolicyFor(manifest.id),
          qrManager: _qrManager,
          qrPolicy: _qrPolicyFor(manifest.id),
          clipboardProvider: widget.clipboardProvider,
          clipboardPolicy: _clipboardPolicyFor(manifest.id),
          vibrationProvider: widget.vibrationProvider,
          vibrationPolicy: _vibrationPolicyFor(manifest.id),
          phoneProvider: widget.phoneProvider,
          mapsProvider: widget.mapsProvider,
          bluetoothManager: _bluetoothManager,
          nfcManager: _nfcManager,
          bluetoothPolicy: _bluetoothPolicyFor(manifest.id),
          nfcPolicy: _nfcPolicyFor(manifest.id),
          phonePolicy: _phonePolicyFor(manifest.id),
          mapsPolicy: _mapsPolicyFor(manifest.id),
          isForeground: _shouldKeepForegroundResources,
          shareManager: _shareManager,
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
                  rendered = TweenAnimationBuilder<double>(
                    key: ObjectKey(currentScreen.navigationIdentity),
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: Duration(milliseconds: motion['durationMs']),
                    curve: switch (motion['curve']) {
                      'linear' => Curves.linear,
                      'easeIn' => Curves.easeIn,
                      'easeOut' => Curves.easeOut,
                      'easeOutCubic' => Curves.easeOutCubic,
                      'easeInCubic' => Curves.easeInCubic,
                      _ => Curves.easeInOut,
                    },
                    child: rendered,
                    builder: (context, value, child) => IgnorePointer(
                      ignoring: value < 1,
                      child: _routeTransition(
                        effect,
                        child!,
                        AlwaysStoppedAnimation(value),
                      ),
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
