import 'performance/resources.dart';
import 'package:flutter/material.dart';
import 'mini_program_routing.dart';
import 'mini_program_launch_policy.dart';

import 'mini_program_host.dart';
import 'mini_program_runtime.dart';
import 'mini_program_visibility.dart';
import 'widgets/sdk_error_view.dart';
import 'widgets/sdk_loading_view.dart';

/// High-level embedded page wrapper for existing Flutter apps.
class MiniProgramPage extends StatelessWidget {
  const MiniProgramPage({
    super.key,
    required this.miniProgramId,
    this.routing,
    this.launchPolicy = const MiniProgramLaunchPolicy(),
    this.title,
    this.runtime,
    this.visibility = MiniProgramVisibility.foreground,
    this.showAppBar = true,
    this.backgroundColor = const Color(0xFFF8FAFC),
  });

  final MiniProgramRoutingPolicy? routing;
  final MiniProgramLaunchPolicy launchPolicy;
  final String miniProgramId;
  final String? title;
  final MiniProgramRuntime? runtime;
  final MiniProgramVisibility visibility;
  final bool showAppBar;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    final resolvedRuntime = runtime ?? MiniProgramRuntimeScope.of(context);
    final resolvedTitle = title ?? _defaultTitle(miniProgramId);

    final page = Scaffold(
      appBar: showAppBar ? AppBar(title: Text(resolvedTitle)) : null,
      backgroundColor: backgroundColor,
      body: MiniProgramHost(
        launchPolicy: launchPolicy,
        routing: routing,
        miniProgramId: miniProgramId,
        sdkVersion: resolvedRuntime.sdkVersion,
        source: resolvedRuntime.source,
        hostBridge: resolvedRuntime.hostBridge,
        capabilityRegistry: resolvedRuntime.capabilityRegistry,
        latexRenderer: resolvedRuntime.latexRenderer,
        imagePolicy: resolvedRuntime.imagePolicy,
        visibility: visibility,
        interactionController: resolvedRuntime.interactionController,
        backendConnector: resolvedRuntime.backendConnector,
        locationProvider: resolvedRuntime.locationProvider,
        fileTransferProvider: resolvedRuntime.fileTransferProvider,
        displayBrightnessProvider: resolvedRuntime.displayBrightnessProvider,
        cameraProvider: resolvedRuntime.cameraProvider,
        galleryProvider: resolvedRuntime.galleryProvider,
        microphoneProvider: resolvedRuntime.microphoneProvider,
        mediaProvider: resolvedRuntime.mediaProvider,
        mediaPlaybackProvider: resolvedRuntime.mediaPlaybackProvider,
        flashlightProvider: resolvedRuntime.flashlightProvider,
        qrScannerProvider: resolvedRuntime.qrScannerProvider,
        clipboardProvider: resolvedRuntime.clipboardProvider,
        vibrationProvider: resolvedRuntime.vibrationProvider,
        phoneProvider: resolvedRuntime.phoneProvider,
        mapsProvider: resolvedRuntime.mapsProvider,
        bluetoothProvider: resolvedRuntime.bluetoothProvider,
        nfcProvider: resolvedRuntime.nfcProvider,
        shareProvider: resolvedRuntime.shareProvider,
        authController: resolvedRuntime.authController,
        featureFlagEvaluator: resolvedRuntime.featureFlagEvaluator,
        assetCache: resolvedRuntime.cacheBundle.assetCache,
        manifestCache: resolvedRuntime.cacheBundle.manifestCache,
        screenCache: resolvedRuntime.cacheBundle.screenCache,
        cacheManager: resolvedRuntime.cacheBundle.runtimeCache,
        logger: resolvedRuntime.logger,
        renderers: resolvedRuntime.renderers,
        loadingBuilder: (context) {
          return SdkLoadingView(
            title: 'Loading $resolvedTitle',
            message: 'Fetching the latest mini-program release.',
          );
        },
        errorBuilder: (context, failure) {
          return SdkErrorView(failure: failure);
        },
      ),
    );

    final isForeground = visibility == MiniProgramVisibility.foreground;
    final surface = TickerMode(
      enabled: isForeground,
      child: Offstage(offstage: !isForeground, child: page),
    );
    final resources = launchPolicy.resources;
    if (resources == null || resources.maxSuspendedSessions == null) {
      return surface;
    }
    return _RetainedPage(
      key: ValueKey((miniProgramId, resources)),
      active: isForeground,
      resources: resources,
      onLifecycle: launchPolicy.onLifecycle,
      child: surface,
    );
  }

  String _defaultTitle(String rawMiniProgramId) {
    final words = rawMiniProgramId
        .split('_')
        .where((segment) => segment.isNotEmpty)
        .map(
          (segment) =>
              '${segment[0].toUpperCase()}${segment.substring(1).toLowerCase()}',
        );
    return words.isEmpty ? rawMiniProgramId : words.join(' ');
  }
}

// Retaining a hidden widget preserves route, form and scroll state. Only
// explicit host opt-in permits unmounting it under pressure or LRU overflow.
class _RetainedPage extends StatefulWidget {
  const _RetainedPage({
    super.key,
    required this.active,
    required this.resources,
    required this.child,
    this.onLifecycle,
  });
  final bool active;
  final MiniProgramResources resources;
  final Widget child;
  final ValueChanged<MiniProgramLifecycle>? onLifecycle;
  @override
  State<_RetainedPage> createState() => _RetainedPageState();
}

class _RetainedPageState extends State<_RetainedPage> {
  bool _resident = false;
  int _epoch = 0;
  @override
  void initState() {
    super.initState();
    _resident = widget.active;
  }

  @override
  void didUpdateWidget(_RetainedPage old) {
    super.didUpdateWidget(old);
    if (old.active == widget.active) return;
    final epoch = ++_epoch;
    if (widget.active) {
      widget.resources.resume(this);
      _resident = true;
      return;
    }
    widget.resources.suspend(this, () {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || widget.active || _epoch != epoch) return;
        try {
          widget.onLifecycle?.call(MiniProgramLifecycle.evicted);
        } catch (_) {}
        setState(() => _resident = false);
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    });
  }

  @override
  void dispose() {
    widget.resources.resume(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _resident ? widget.child : const SizedBox.shrink();
}
