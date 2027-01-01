import 'package:mini_program_contracts/runtime_compatibility.dart';
import 'package:flutter/foundation.dart';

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
import 'location/mini_program_location.dart';
import 'media/mini_program_media.dart';
import 'media_playback/mini_program_media_playback.dart';
import 'mini_program_runtime.dart';
import 'mini_program_host_providers.dart';
import 'interaction/mini_program_interaction.dart';
import 'network/mini_program_backend_connector.dart';
import 'network/mini_program_source.dart';
import 'observability/sdk_logger.dart';
import 'qr/mini_program_qr.dart';
import 'share/mini_program_share.dart';
import 'system/mini_program_system.dart';
import 'maps/mini_program_maps.dart';
import 'bluetooth/mini_program_bluetooth.dart';
import 'nfc/mini_program_nfc.dart';
import 'rendering/mini_program_latex_renderer.dart';
import 'image/mini_program_image_policy.dart';
import 'realtime/mini_program_realtime.dart';
import 'rendering/mini_program_screen_renderer.dart';

@immutable
class MiniProgramConfig {
  const MiniProgramConfig({
    this.sdkVersion = MpRuntime.current,
    required this.source,
    required this.hostBridge,
    required this.capabilityRegistry,
    this.providers,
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
    this.cacheBundle,
    this.logger = const DebugPrintSdkLogger(),
    this.disposeSource = true,
    this.renderers = const <MiniProgramScreenRenderer>[],
  });

  /// Runtime compatibility version sent to mini-program artifact endpoints.
  ///
  /// This is not the pub package version of `mini_program_sdk`. It is compared
  /// with manifest `sdkVersionRange` values to decide whether a mini-program
  /// release can run in this host runtime.
  final String sdkVersion;
  final MiniProgramSource source;
  final HostBridge hostBridge;
  final CapabilityRegistry capabilityRegistry;

  /// Optional grouped Android/iOS host providers.
  final MiniProgramHostProviders? providers;
  final MiniProgramBackendConnector? backendConnector;

  /// Optional host-owned, foreground UI observation/interaction bridge.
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
  final MiniProgramCacheBundle? cacheBundle;
  final SdkLogger logger;
  final bool disposeSource;
  final List<MiniProgramScreenRenderer> renderers;

  MiniProgramRuntime createRuntime() {
    final grouped = providers;
    return MiniProgramRuntime(
      sdkVersion: sdkVersion,
      source: source,
      hostBridge: hostBridge,
      capabilityRegistry: capabilityRegistry,
      backendConnector: backendConnector,
      interactionController:
          interactionController ?? grouped?.interactionController,
      latexRenderer: latexRenderer ?? grouped?.latexRenderer,
      imagePolicy: imagePolicy,
      realtime: realtime,
      locationProvider: locationProvider ?? grouped?.locationProvider,
      fileTransferProvider:
          fileTransferProvider ?? grouped?.fileTransferProvider,
      displayBrightnessProvider:
          displayBrightnessProvider ?? grouped?.displayBrightnessProvider,
      cameraProvider: cameraProvider ?? grouped?.cameraProvider,
      galleryProvider: galleryProvider ?? grouped?.galleryProvider,
      microphoneProvider: microphoneProvider ?? grouped?.microphoneProvider,
      mediaProvider: mediaProvider ?? grouped?.mediaProvider,
      mediaPlaybackProvider:
          mediaPlaybackProvider ?? grouped?.mediaPlaybackProvider,
      flashlightProvider: flashlightProvider ?? grouped?.flashlightProvider,
      qrScannerProvider: qrScannerProvider ?? grouped?.qrScannerProvider,
      clipboardProvider: clipboardProvider ?? grouped?.clipboardProvider,
      vibrationProvider: vibrationProvider ?? grouped?.vibrationProvider,
      phoneProvider: phoneProvider ?? grouped?.phoneProvider,
      mapsProvider: mapsProvider ?? grouped?.mapsProvider,
      bluetoothProvider: bluetoothProvider ?? grouped?.bluetoothProvider,
      nfcProvider: nfcProvider ?? grouped?.nfcProvider,
      shareProvider: shareProvider ?? grouped?.shareProvider,
      authController: authController ?? grouped?.authController,
      disposeAuthController: disposeAuthController,
      featureFlagEvaluator: featureFlagEvaluator,
      cacheBundle: cacheBundle ?? MiniProgramCacheBundle.inMemory(),
      logger: logger,
      disposeSource: disposeSource,
      renderers: renderers,
    );
  }

  void disposeOwnedResources() {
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
