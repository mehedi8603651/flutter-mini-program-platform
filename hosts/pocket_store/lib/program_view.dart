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
  StoreSource(this.listing)
    : super(
        apiBaseUri: Uri.parse(site),
        enableLocalLoopbackFallback: false,
        requestTimeout: const Duration(seconds: 15),
        manifestRequestQueryParametersBuilder: (_) => {'v': listing.version},
      );
  final Listing listing;
  bool allowed(String id) => id == 'widget_gallery' && id == listing.id;
  @override
  String deliveryScopeFor(String appId) =>
      '${super.deliveryScopeFor(appId)}@${listing.version}';
  @override
  Future<MiniProgramManifest> loadManifest(String miniProgramId) async {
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
  });
  final Listing item;
  final MiniProgramCacheBundle cache;
  final bool developer;
  final MiniProgramSource? source;
  @override
  State<ProgramView> createState() => _ProgramViewState();
}

class _ProgramViewState extends State<ProgramView> {
  late final source = widget.source ?? StoreSource(widget.item);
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
              Text('${e.key}   ${e.value / 1000} ms'),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () {
                Navigator.pop(context);
                setState(() {
                  timings.clear();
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
          sdkVersion: '2.0.0',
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
          imagePolicy: MiniProgramImagePolicy(
            allowedDomains: {Uri.parse(site).host},
          ),
          manifestCache: widget.cache.manifestCache,
          screenCache: widget.cache.screenCache,
          assetCache: widget.cache.assetCache,
          cacheManager: widget.cache.runtimeCache,
          launchPolicy: MiniProgramLaunchPolicy(
            cacheFirst: epoch == 0,
            prefetchLimit: 2,
            trackFrames: widget.developer,
            onMetric: widget.developer
                ? (event, d) {
                    if (mounted && generation == epoch) {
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
