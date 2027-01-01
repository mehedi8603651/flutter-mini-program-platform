import 'package:mini_program_contracts/runtime_compatibility.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'cache/mini_program_cache_bundle.dart';
import 'camera/mini_program_camera.dart';
import 'gallery/mini_program_gallery.dart';
import 'microphone/mini_program_microphone.dart';
import 'auth/mini_program_auth.dart';
import 'capability_registry.dart';
import 'feature_flag_evaluator.dart';
import 'file/mini_program_file.dart';
import 'display/mini_program_display.dart';
import 'flashlight/mini_program_flashlight.dart';
import 'host_bridge.dart';
import 'interaction/mini_program_interaction.dart';
import 'location/mini_program_location.dart';
import 'media/mini_program_media.dart';
import 'media_playback/mini_program_media_playback.dart';
import 'network/mini_program_backend_connector.dart';
import 'network/mini_program_source.dart';
import 'observability/sdk_logger.dart';
import 'qr/mini_program_qr.dart';
import 'rendering/mini_program_latex_renderer.dart';
import 'image/mini_program_image_policy.dart';
import 'realtime/mini_program_realtime.dart';
import 'share/mini_program_share.dart';
import 'system/mini_program_system.dart';
import 'maps/mini_program_maps.dart';
import 'bluetooth/mini_program_bluetooth.dart';
import 'nfc/mini_program_nfc.dart';
import 'rendering/mini_program_screen_renderer.dart';

/// Shared embedded runtime that existing apps configure once, then reuse to
/// open many mini-programs by ID.
@immutable
class MiniProgramRuntime {
  const MiniProgramRuntime({
    this.sdkVersion = MpRuntime.current,
    required this.source,
    required this.hostBridge,
    required this.capabilityRegistry,
    required this.cacheBundle,
    this.backendConnector,
    this.interactionController,
    this.latexRenderer,
    this.imagePolicy,
    this.realtime,
    this.locationProvider,
    this.fileTransferProvider,
    this.displayBrightnessProvider,
    this.cameraProvider,
    this.galleryProvider,
    this.microphoneProvider,
    this.mediaProvider,
    this.mediaPlaybackProvider,
    this.flashlightProvider,
    this.qrScannerProvider,
    this.clipboardProvider,
    this.vibrationProvider,
    this.phoneProvider,
    this.mapsProvider,
    this.bluetoothProvider,
    this.nfcProvider,
    this.shareProvider,
    this.authController,
    this.disposeAuthController = false,
    this.featureFlagEvaluator = const AllowAllFeatureFlagEvaluator(),
    this.logger = const DebugPrintSdkLogger(),
    this.disposeSource = false,
    this.renderers = const <MiniProgramScreenRenderer>[],
  });

  final String sdkVersion;
  final MiniProgramSource source;
  final HostBridge hostBridge;
  final CapabilityRegistry capabilityRegistry;
  final MiniProgramBackendConnector? backendConnector;
  final MiniProgramInteractionController? interactionController;
  final MiniProgramLatexRenderer? latexRenderer;
  final MiniProgramImagePolicy? imagePolicy;
  final MiniProgramRealtimeConfig? realtime;
  final MiniProgramLocationProvider? locationProvider;
  final MiniProgramFileTransferProvider? fileTransferProvider;
  final MiniProgramDisplayBrightnessProvider? displayBrightnessProvider;
  final MiniProgramCameraProvider? cameraProvider;
  final MiniProgramGalleryProvider? galleryProvider;
  final MiniProgramMicrophoneProvider? microphoneProvider;
  final MiniProgramMediaProvider? mediaProvider;
  final MiniProgramMediaPlaybackProvider? mediaPlaybackProvider;
  final MiniProgramFlashlightProvider? flashlightProvider;
  final MiniProgramQrScannerProvider? qrScannerProvider;
  final MiniProgramClipboardProvider? clipboardProvider;
  final MiniProgramVibrationProvider? vibrationProvider;
  final MiniProgramPhoneProvider? phoneProvider;
  final MiniProgramMapsProvider? mapsProvider;
  final MiniProgramBluetoothProvider? bluetoothProvider;
  final MiniProgramNfcProvider? nfcProvider;
  final MiniProgramShareProvider? shareProvider;
  final MiniProgramAuthController? authController;
  final bool disposeAuthController;
  final FeatureFlagEvaluator featureFlagEvaluator;
  final MiniProgramCacheBundle cacheBundle;
  final SdkLogger logger;
  final bool disposeSource;
  final List<MiniProgramScreenRenderer> renderers;

  MiniProgramRuntime copyWith({
    String? sdkVersion,
    MiniProgramSource? source,
    HostBridge? hostBridge,
    CapabilityRegistry? capabilityRegistry,
    MiniProgramBackendConnector? backendConnector,
    MiniProgramInteractionController? interactionController,
    MiniProgramLatexRenderer? latexRenderer,
    MiniProgramImagePolicy? imagePolicy,
    MiniProgramRealtimeConfig? realtime,
    MiniProgramLocationProvider? locationProvider,
    MiniProgramFileTransferProvider? fileTransferProvider,
    MiniProgramDisplayBrightnessProvider? displayBrightnessProvider,
    MiniProgramCameraProvider? cameraProvider,
    MiniProgramGalleryProvider? galleryProvider,
    MiniProgramMicrophoneProvider? microphoneProvider,
    MiniProgramMediaProvider? mediaProvider,
    MiniProgramMediaPlaybackProvider? mediaPlaybackProvider,
    MiniProgramFlashlightProvider? flashlightProvider,
    MiniProgramQrScannerProvider? qrScannerProvider,
    MiniProgramClipboardProvider? clipboardProvider,
    MiniProgramVibrationProvider? vibrationProvider,
    MiniProgramPhoneProvider? phoneProvider,
    MiniProgramMapsProvider? mapsProvider,
    MiniProgramBluetoothProvider? bluetoothProvider,
    MiniProgramNfcProvider? nfcProvider,
    MiniProgramShareProvider? shareProvider,
    MiniProgramAuthController? authController,
    bool? disposeAuthController,
    FeatureFlagEvaluator? featureFlagEvaluator,
    MiniProgramCacheBundle? cacheBundle,
    SdkLogger? logger,
    bool? disposeSource,
    List<MiniProgramScreenRenderer>? renderers,
  }) {
    return MiniProgramRuntime(
      sdkVersion: sdkVersion ?? this.sdkVersion,
      source: source ?? this.source,
      hostBridge: hostBridge ?? this.hostBridge,
      capabilityRegistry: capabilityRegistry ?? this.capabilityRegistry,
      latexRenderer: latexRenderer ?? this.latexRenderer,
      imagePolicy: imagePolicy ?? this.imagePolicy,
      realtime: realtime ?? this.realtime,
      backendConnector: backendConnector ?? this.backendConnector,
      interactionController:
          interactionController ?? this.interactionController,
      locationProvider: locationProvider ?? this.locationProvider,
      fileTransferProvider: fileTransferProvider ?? this.fileTransferProvider,
      displayBrightnessProvider:
          displayBrightnessProvider ?? this.displayBrightnessProvider,
      cameraProvider: cameraProvider ?? this.cameraProvider,
      galleryProvider: galleryProvider ?? this.galleryProvider,
      microphoneProvider: microphoneProvider ?? this.microphoneProvider,
      mediaProvider: mediaProvider ?? this.mediaProvider,
      mediaPlaybackProvider:
          mediaPlaybackProvider ?? this.mediaPlaybackProvider,
      flashlightProvider: flashlightProvider ?? this.flashlightProvider,
      qrScannerProvider: qrScannerProvider ?? this.qrScannerProvider,
      clipboardProvider: clipboardProvider ?? this.clipboardProvider,
      vibrationProvider: vibrationProvider ?? this.vibrationProvider,
      phoneProvider: phoneProvider ?? this.phoneProvider,
      mapsProvider: mapsProvider ?? this.mapsProvider,
      bluetoothProvider: bluetoothProvider ?? this.bluetoothProvider,
      nfcProvider: nfcProvider ?? this.nfcProvider,
      shareProvider: shareProvider ?? this.shareProvider,
      authController: authController ?? this.authController,
      disposeAuthController:
          disposeAuthController ?? this.disposeAuthController,
      featureFlagEvaluator: featureFlagEvaluator ?? this.featureFlagEvaluator,
      cacheBundle: cacheBundle ?? this.cacheBundle,
      logger: logger ?? this.logger,
      disposeSource: disposeSource ?? this.disposeSource,
      renderers: renderers ?? this.renderers,
    );
  }

  void dispose() {
    if (disposeSource && source is DisposableMiniProgramSource) {
      (source as DisposableMiniProgramSource).dispose();
    }
    final connector = backendConnector;
    if (connector is DisposableMiniProgramBackendConnector) {
      connector.dispose();
    }
    if (disposeAuthController) {
      authController?.dispose();
    }
  }
}

/// Inherited scope that exposes a configured [MiniProgramRuntime] to embedded
/// mini-program pages in an existing app.
class MiniProgramRuntimeScope extends InheritedWidget {
  const MiniProgramRuntimeScope({
    super.key,
    required this.runtime,
    required super.child,
  });

  final MiniProgramRuntime runtime;

  static MiniProgramRuntime of(BuildContext context) {
    final scope = maybeOf(context);
    if (scope == null) {
      throw FlutterError.fromParts(<DiagnosticsNode>[
        ErrorSummary('MiniProgramRuntimeScope not found in context.'),
        ErrorDescription(
          'MiniProgramPage requires either an explicit MiniProgramRuntime or '
          'a MiniProgramRuntimeScope ancestor.',
        ),
      ]);
    }

    return scope.runtime;
  }

  static MiniProgramRuntimeScope? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<MiniProgramRuntimeScope>();
  }

  @override
  bool updateShouldNotify(MiniProgramRuntimeScope oldWidget) {
    return runtime.sdkVersion != oldWidget.runtime.sdkVersion ||
        runtime.source != oldWidget.runtime.source ||
        runtime.hostBridge != oldWidget.runtime.hostBridge ||
        runtime.capabilityRegistry != oldWidget.runtime.capabilityRegistry ||
        runtime.latexRenderer != oldWidget.runtime.latexRenderer ||
        runtime.imagePolicy != oldWidget.runtime.imagePolicy ||
        runtime.realtime != oldWidget.runtime.realtime ||
        runtime.backendConnector != oldWidget.runtime.backendConnector ||
        runtime.locationProvider != oldWidget.runtime.locationProvider ||
        runtime.fileTransferProvider !=
            oldWidget.runtime.fileTransferProvider ||
        runtime.displayBrightnessProvider !=
            oldWidget.runtime.displayBrightnessProvider ||
        runtime.cameraProvider != oldWidget.runtime.cameraProvider ||
        runtime.galleryProvider != oldWidget.runtime.galleryProvider ||
        runtime.microphoneProvider != oldWidget.runtime.microphoneProvider ||
        runtime.mediaProvider != oldWidget.runtime.mediaProvider ||
        runtime.mediaPlaybackProvider !=
            oldWidget.runtime.mediaPlaybackProvider ||
        runtime.flashlightProvider != oldWidget.runtime.flashlightProvider ||
        runtime.qrScannerProvider != oldWidget.runtime.qrScannerProvider ||
        runtime.clipboardProvider != oldWidget.runtime.clipboardProvider ||
        runtime.vibrationProvider != oldWidget.runtime.vibrationProvider ||
        runtime.phoneProvider != oldWidget.runtime.phoneProvider ||
        runtime.mapsProvider != oldWidget.runtime.mapsProvider ||
        runtime.bluetoothProvider != oldWidget.runtime.bluetoothProvider ||
        runtime.nfcProvider != oldWidget.runtime.nfcProvider ||
        runtime.shareProvider != oldWidget.runtime.shareProvider ||
        runtime.authController != oldWidget.runtime.authController ||
        runtime.disposeAuthController !=
            oldWidget.runtime.disposeAuthController ||
        runtime.featureFlagEvaluator !=
            oldWidget.runtime.featureFlagEvaluator ||
        runtime.cacheBundle != oldWidget.runtime.cacheBundle ||
        runtime.logger != oldWidget.runtime.logger ||
        runtime.disposeSource != oldWidget.runtime.disposeSource ||
        !listEquals(runtime.renderers, oldWidget.runtime.renderers);
  }
}
