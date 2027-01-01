import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:mini_program_contracts/mini_program_contracts.dart';
import 'package:mini_program_sdk/mini_program_sdk.dart';
import 'package:path_provider/path_provider.dart';

import 'catalog.dart';
import 'mini_program/app_android_camera_provider.dart';
import 'mini_program/app_android_clipboard_provider.dart';
import 'mini_program/app_android_location_provider.dart';
import 'mini_program/app_android_qr_scanner_provider.dart';
import 'mini_program/app_android_vibration_provider.dart';
import 'mini_program/app_host_bridge.dart';
import 'mini_program/app_latex_renderer.dart';

/// Only the gallery has a native test surface. The catalog cannot grant access.
class StoreSource extends HttpMiniProgramSource
    implements
        MiniProgramCameraPolicyProvider,
        MiniProgramQrPolicyProvider,
        MiniProgramVibrationPolicyProvider,
        MiniProgramClipboardPolicyProvider,
        MiniProgramLocationPolicyProvider {
  StoreSource(this.listing, [this._pack])
    : super(
        apiBaseUri: Uri.parse(site),
        enableLocalLoopbackFallback: false,
        requestTimeout: const Duration(seconds: 15),
        manifestRequestQueryParametersBuilder: (_) => {'v': listing.version},
      );
  final Listing listing;
  StorePack? _pack;
  Map<String, dynamic> _screens = const {};
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _pack?.close();
    _screens = const {};
    super.dispose();
  }

  // The public playground never connects to publisher business APIs.
  @override
  Future<MiniProgramPublisherBackendContract?> loadPublisherBackendContract({
    required String miniProgramId,
    required String version,
  }) async => null;

  @override
  Future<Map<String, dynamic>> loadScreen({
    required String miniProgramId,
    required String version,
    required String screenId,
  }) async {
    final screen = _screens[screenId];
    if (miniProgramId == listing.id &&
        version == listing.version &&
        screen is Map<String, dynamic>) {
      return screen;
    }
    return super.loadScreen(
      miniProgramId: miniProgramId,
      version: version,
      screenId: screenId,
    );
  }

  bool allowed(String id) => id == 'widget_gallery' && id == listing.id;
  @override
  String deliveryScopeFor(String appId) =>
      '${super.deliveryScopeFor(appId)}@${listing.version}';
  @override
  Future<MiniProgramManifest> loadManifest(String miniProgramId) async {
    if (listing.bundle && miniProgramId == listing.id) {
      try {
        final pack = _pack ??= StorePack(listing);
        final payload = await pack.result;
        _pack = null;
        if (payload == null) throw const FormatException();
        final json = jsonDecode(payload);
        final manifest = MiniProgramManifest.fromJson(json['manifest']);
        final screens = json['screens'];
        if (!_disposed &&
            manifest.id == listing.id &&
            manifest.version == listing.version &&
            screens is Map<String, dynamic> &&
            screens.length <= 10 &&
            screens[manifest.entry] is Map) {
          _screens = screens;
          return manifest;
        }
      } catch (_) {
        // Fall back to canonical delivery if the optional pack is unavailable.
      }
      if (_disposed) throw StateError('Store closed');
      _screens = const {};
    }
    final value = await super.loadManifest(miniProgramId);
    if (value.id != listing.id || value.version != listing.version) {
      throw const FormatException('Refresh the store to load this version.');
    }
    return value;
  }

  @override
  MiniProgramCameraPolicy cameraPolicyFor(String id) => MiniProgramCameraPolicy(
    enabled: allowed(id),
    allowPhotoCapture: allowed(id),
  );
  @override
  MiniProgramQrPolicy qrPolicyFor(String id) =>
      MiniProgramQrPolicy(enabled: allowed(id));
  @override
  MiniProgramLocationPolicy locationPolicyFor(String id) =>
      MiniProgramLocationPolicy(enabled: allowed(id));
  @override
  MiniProgramClipboardPolicy clipboardPolicyFor(String id) =>
      MiniProgramClipboardPolicy(enabled: allowed(id), allowWrite: allowed(id));
  @override
  MiniProgramVibrationPolicy vibrationPolicyFor(String id) =>
      MiniProgramVibrationPolicy(enabled: allowed(id));
}

Future<MiniProgramCacheBundle> storeCaches() async {
  try {
    final root = await getApplicationSupportDirectory();
    return MiniProgramCacheBundle.fileBacked(
      rootDirectory: Directory('${root.path}/pocket'),
    );
  } on Exception {
    return MiniProgramCacheBundle.inMemory();
  }
}

class ProgramView extends StatefulWidget {
  const ProgramView(
    this.item,
    this.cache,
    this.developer, {
    super.key,
    this.source,
    this.pack,
  });
  final Listing item;
  final MiniProgramCacheBundle cache;
  final bool developer;
  final MiniProgramSource? source;
  final StorePack? pack;
  @override
  State<ProgramView> createState() => _ProgramViewState();
}

class _ProgramViewState extends State<ProgramView> {
  late final source = widget.source ?? StoreSource(widget.item, widget.pack);
  static final _policies = Expando<MiniProgramImagePolicy>();
  MiniProgramImagePolicy get imagePolicy =>
      _policies[widget.cache] ??= MiniProgramImagePolicy(
        diskCache: widget.cache.imageCache,
        allowedDomains: {Uri.parse(site).host},
      );
  final counts = <String, int>{};
  final timings = <String, int>{};
  int epoch = 0;
  @override
  void dispose() {
    if (widget.source == null) (source as StoreSource).dispose();
    super.dispose();
  }

  void stats() => showModalBottomSheet<void>(
    context: context,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${widget.item.id}   v${widget.item.version}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              for (final e in timings.entries)
                Text('${e.key}   ${e.value / 1000} ms   (x${counts[e.key]})'),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  setState(() {
                    timings.clear();
                    counts.clear();
                    epoch++;
                  });
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Reload from network'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final gallery = widget.item.id == 'widget_gallery';
    const camera = AppAndroidCameraProvider();
    final generation = epoch;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Close mini-program',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(widget.item.title),
        actions: [
          if (widget.developer)
            IconButton(
              tooltip: 'Performance',
              icon: const Icon(Icons.speed),
              onPressed: stats,
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: MiniProgramHost(
          key: ValueKey(epoch),
          miniProgramId: widget.item.id,
          sdkVersion: MpRuntime.current,
          source: source,
          hostBridge: const AppHostBridge(),
          capabilityRegistry: CapabilityRegistry([
            if (gallery || widget.item.id == 'latex_demo')
              CapabilityIds.renderLatex,
            if (gallery) ...[
              CapabilityIds.cameraCapturePhoto,
              CapabilityIds.qrScanner,
              CapabilityIds.locationCurrent,
              CapabilityIds.clipboardWrite,
              CapabilityIds.vibration,
            ],
          ]),
          latexRenderer: buildMiniProgramLatex,
          cameraProvider: gallery ? camera : null,
          mediaProvider: gallery ? camera : null,
          locationProvider: gallery ? const AppAndroidLocationProvider() : null,
          vibrationProvider: gallery
              ? const AppAndroidVibrationProvider()
              : null,
          clipboardProvider: gallery
              ? const AppAndroidClipboardProvider()
              : null,
          qrScannerProvider: gallery
              ? const AppAndroidQrScannerProvider()
              : null,
          imagePolicy: imagePolicy,
          manifestCache: widget.cache.manifestCache,
          screenCache: widget.cache.screenCache,
          assetCache: widget.cache.assetCache,
          cacheManager: widget.cache.runtimeCache,
          launchPolicy: MiniProgramLaunchPolicy(
            cacheFirst: epoch == 0,
            prefetchLimit: 2,
            smallProgramScreenLimit: 10,
            priorityRoutes: const ['pack', 'bag'],
            immutableScreens: true,
            prefetchOnNavigation: true,
            trackFrames: widget.developer,
            onMetric: widget.developer
                ? (event, d) {
                    if (mounted && generation == epoch) {
                      counts[event] = (counts[event] ?? 0) + 1;
                      timings[event] = d.inMicroseconds;
                    }
                  }
                : null,
          ),
        ),
      ),
    );
  }
}
