import 'package:flutter/widgets.dart';

import 'capability_registry.dart';
import 'auth/mini_program_auth.dart';
import 'cache/runtime_cache.dart';
import 'camera/mini_program_camera.dart';
import 'gallery/mini_program_gallery.dart';
import 'microphone/mini_program_microphone.dart';
import 'feature_flag_evaluator.dart';
import 'data/mini_program_data_resource.dart';
import 'host_bridge.dart';
import 'file/mini_program_file.dart';
import 'display/mini_program_display.dart';
import 'flashlight/mini_program_flashlight.dart';
import 'location/mini_program_location.dart';
import 'media/mini_program_media.dart';
import 'media_playback/mini_program_media_playback.dart';
import 'network/mini_program_backend_connector.dart';
import 'network/mini_program_backend_store.dart';
import 'network/mini_program_source.dart';
import 'observability/sdk_logger.dart';
import 'qr/mini_program_qr.dart';
import 'rendering/mini_program_latex_renderer.dart';
import 'image/mini_program_image_policy.dart';
import 'share/mini_program_share.dart';
import 'system/mini_program_system.dart';
import 'maps/mini_program_maps.dart';
import 'bluetooth/mini_program_bluetooth.dart';
import 'nfc/mini_program_nfc.dart';
import 'state/mp_state.dart';
import 'package:mini_program_contracts/mini_program_contracts.dart'
    hide MiniProgramCachePolicy;

typedef MiniProgramOpenScreenHandler =
    Future<HostActionResult> Function(
      OpenMiniProgramScreenActionPayload payload,
      String? requestId,
    );
typedef MiniProgramResetStackHandler =
    Future<HostActionResult> Function(
      ResetMiniProgramStackActionPayload payload,
      String? requestId,
    );
typedef MiniProgramReplaceScreenHandler =
    Future<HostActionResult> Function(
      ReplaceMiniProgramScreenActionPayload payload,
      String? requestId,
    );
typedef MiniProgramPopScreenHandler =
    Future<HostActionResult> Function(
      PopMiniProgramScreenActionPayload payload,
      String? requestId,
    );
typedef MiniProgramPopToRootHandler =
    Future<HostActionResult> Function(
      PopToMiniProgramRootActionPayload payload,
      String? requestId,
    );
typedef MiniProgramPopToScreenHandler =
    Future<HostActionResult> Function(
      PopToMiniProgramScreenActionPayload payload,
      String? requestId,
    );

/// Inherited runtime context used by SDK actions while a mini-program is active.
class MiniProgramSdkScope extends InheritedWidget {
  const MiniProgramSdkScope({
    super.key,
    required super.child,
    required this.miniProgramId,
    required this.hostBridge,
    required this.capabilityRegistry,
    this.latexRenderer,
    this.imagePolicy,
    this.allowImageCache = true,
    this.backendConnector,
    this.locationProvider,
    this.locationPolicy = const MiniProgramLocationPolicy(),
    this.fileTransferManager,
    this.displayBrightnessManager,
    this.displayBrightnessPolicy = const MiniProgramDisplayBrightnessPolicy(),
    this.filePolicy = const MiniProgramFilePolicy(),
    this.cameraManager,
    this.galleryManager,
    this.microphoneManager,
    this.galleryPolicy = const MiniProgramGalleryPolicy(),
    this.microphonePolicy = const MiniProgramMicrophonePolicy(),
    this.mediaManager,
    this.mediaPlaybackManager,
    this.mediaPlaybackPolicy = const MiniProgramMediaPlaybackPolicy(),
    this.mediaAssetSource,
    this.cameraPolicy = const MiniProgramCameraPolicy(),
    this.flashlightManager,
    this.flashlightPolicy = const MiniProgramFlashlightPolicy(),
    this.qrManager,
    this.qrPolicy = const MiniProgramQrPolicy(),
    this.clipboardProvider,
    this.clipboardPolicy = const MiniProgramClipboardPolicy(),
    this.vibrationProvider,
    this.vibrationPolicy = const MiniProgramVibrationPolicy(),
    this.phoneProvider,
    this.mapsProvider,
    this.bluetoothManager,
    this.nfcManager,
    this.bluetoothPolicy = const MiniProgramBluetoothPolicy(),
    this.nfcPolicy = const MiniProgramNfcPolicy(),
    this.phonePolicy = const MiniProgramPhonePolicy(),
    this.mapsPolicy = const MiniProgramMapsPolicy(),
    this.isForeground = true,
    this.shareManager,
    this.sharePolicy = const MiniProgramSharePolicy(),
    this.authController,
    required this.cacheManager,
    required this.cachePolicy,
    this.miniProgramVersion,
    this.dataResourceManager,
    this.jsonAssetSource,
    required this.backendStore,
    this.stateManager,
    this.router,
    this.routeParams = const <String, dynamic>{},
    required this.featureFlagEvaluator,
    required this.logger,
    required this.openMiniProgramScreen,
    required this.resetMiniProgramStack,
    required this.replaceMiniProgramScreen,
    required this.popMiniProgramScreen,
    required this.popToMiniProgramRoot,
    required this.popToMiniProgramScreen,
  });

  final String miniProgramId;
  final HostBridge hostBridge;
  final CapabilityRegistry capabilityRegistry;
  final MiniProgramLatexRenderer? latexRenderer;
  final MiniProgramImagePolicy? imagePolicy;
  final bool allowImageCache;
  final MiniProgramBackendConnector? backendConnector;
  final MiniProgramLocationProvider? locationProvider;
  final MiniProgramLocationPolicy locationPolicy;
  final MiniProgramFileTransferManager? fileTransferManager;
  final MiniProgramDisplayBrightnessManager? displayBrightnessManager;
  final MiniProgramDisplayBrightnessPolicy displayBrightnessPolicy;
  final MiniProgramFilePolicy filePolicy;
  final MiniProgramCameraManager? cameraManager;
  final MiniProgramGalleryManager? galleryManager;
  final MiniProgramMicrophoneManager? microphoneManager;
  final MiniProgramGalleryPolicy galleryPolicy;
  final MiniProgramMicrophonePolicy microphonePolicy;
  final MiniProgramMediaManager? mediaManager;
  final MiniProgramMediaPlaybackManager? mediaPlaybackManager;
  final MiniProgramMediaPlaybackPolicy mediaPlaybackPolicy;
  final MiniProgramMediaAssetSource? mediaAssetSource;
  final MiniProgramCameraPolicy cameraPolicy;
  final MiniProgramFlashlightManager? flashlightManager;
  final MiniProgramFlashlightPolicy flashlightPolicy;
  final MiniProgramQrManager? qrManager;
  final MiniProgramQrPolicy qrPolicy;
  final MiniProgramClipboardProvider? clipboardProvider;
  final MiniProgramClipboardPolicy clipboardPolicy;
  final MiniProgramVibrationProvider? vibrationProvider;
  final MiniProgramVibrationPolicy vibrationPolicy;
  final MiniProgramPhoneProvider? phoneProvider;
  final MiniProgramMapsProvider? mapsProvider;
  final MiniProgramBluetoothManager? bluetoothManager;
  final MiniProgramNfcManager? nfcManager;
  final MiniProgramBluetoothPolicy bluetoothPolicy;
  final MiniProgramNfcPolicy nfcPolicy;
  final MiniProgramPhonePolicy phonePolicy;
  final MiniProgramMapsPolicy mapsPolicy;
  final bool isForeground;
  final MiniProgramShareManager? shareManager;
  final MiniProgramSharePolicy sharePolicy;
  final MiniProgramAuthController? authController;
  final MiniProgramCacheManager cacheManager;
  final MiniProgramCachePolicy cachePolicy;
  final String? miniProgramVersion;
  final MiniProgramDataResourceManager? dataResourceManager;
  final MiniProgramJsonAssetSource? jsonAssetSource;
  final MiniProgramBackendStore backendStore;
  final MpStateManager? stateManager;
  final MpRouter? router;
  final Map<String, dynamic> routeParams;
  final FeatureFlagEvaluator featureFlagEvaluator;
  final SdkLogger logger;
  final MiniProgramOpenScreenHandler openMiniProgramScreen;
  final MiniProgramResetStackHandler resetMiniProgramStack;
  final MiniProgramReplaceScreenHandler replaceMiniProgramScreen;
  final MiniProgramPopScreenHandler popMiniProgramScreen;
  final MiniProgramPopToRootHandler popToMiniProgramRoot;
  final MiniProgramPopToScreenHandler popToMiniProgramScreen;

  static MiniProgramSdkScope of(BuildContext context) {
    final scope = maybeOf(context);
    assert(scope != null, 'MiniProgramSdkScope not found in context.');
    return scope!;
  }

  static MiniProgramSdkScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<MiniProgramSdkScope>();
  }

  @override
  bool updateShouldNotify(MiniProgramSdkScope oldWidget) {
    return miniProgramId != oldWidget.miniProgramId ||
        hostBridge != oldWidget.hostBridge ||
        capabilityRegistry != oldWidget.capabilityRegistry ||
        latexRenderer != oldWidget.latexRenderer ||
        imagePolicy != oldWidget.imagePolicy ||
        allowImageCache != oldWidget.allowImageCache ||
        backendConnector != oldWidget.backendConnector ||
        locationProvider != oldWidget.locationProvider ||
        locationPolicy != oldWidget.locationPolicy ||
        fileTransferManager != oldWidget.fileTransferManager ||
        displayBrightnessManager != oldWidget.displayBrightnessManager ||
        displayBrightnessPolicy != oldWidget.displayBrightnessPolicy ||
        filePolicy != oldWidget.filePolicy ||
        cameraManager != oldWidget.cameraManager ||
        galleryManager != oldWidget.galleryManager ||
        microphoneManager != oldWidget.microphoneManager ||
        galleryPolicy != oldWidget.galleryPolicy ||
        microphonePolicy != oldWidget.microphonePolicy ||
        mediaManager != oldWidget.mediaManager ||
        mediaPlaybackManager != oldWidget.mediaPlaybackManager ||
        mediaPlaybackPolicy != oldWidget.mediaPlaybackPolicy ||
        mediaAssetSource != oldWidget.mediaAssetSource ||
        cameraPolicy != oldWidget.cameraPolicy ||
        flashlightManager != oldWidget.flashlightManager ||
        flashlightPolicy != oldWidget.flashlightPolicy ||
        qrManager != oldWidget.qrManager ||
        qrPolicy != oldWidget.qrPolicy ||
        clipboardProvider != oldWidget.clipboardProvider ||
        clipboardPolicy != oldWidget.clipboardPolicy ||
        vibrationProvider != oldWidget.vibrationProvider ||
        vibrationPolicy != oldWidget.vibrationPolicy ||
        phoneProvider != oldWidget.phoneProvider ||
        mapsProvider != oldWidget.mapsProvider ||
        bluetoothManager != oldWidget.bluetoothManager ||
        nfcManager != oldWidget.nfcManager ||
        bluetoothPolicy != oldWidget.bluetoothPolicy ||
        nfcPolicy != oldWidget.nfcPolicy ||
        phonePolicy != oldWidget.phonePolicy ||
        mapsPolicy != oldWidget.mapsPolicy ||
        isForeground != oldWidget.isForeground ||
        shareManager != oldWidget.shareManager ||
        sharePolicy != oldWidget.sharePolicy ||
        authController != oldWidget.authController ||
        cacheManager != oldWidget.cacheManager ||
        cachePolicy != oldWidget.cachePolicy ||
        miniProgramVersion != oldWidget.miniProgramVersion ||
        dataResourceManager != oldWidget.dataResourceManager ||
        jsonAssetSource != oldWidget.jsonAssetSource ||
        backendStore != oldWidget.backendStore ||
        stateManager != oldWidget.stateManager ||
        router != oldWidget.router ||
        routeParams != oldWidget.routeParams ||
        featureFlagEvaluator != oldWidget.featureFlagEvaluator ||
        logger != oldWidget.logger ||
        openMiniProgramScreen != oldWidget.openMiniProgramScreen ||
        resetMiniProgramStack != oldWidget.resetMiniProgramStack ||
        replaceMiniProgramScreen != oldWidget.replaceMiniProgramScreen ||
        popMiniProgramScreen != oldWidget.popMiniProgramScreen ||
        popToMiniProgramRoot != oldWidget.popToMiniProgramRoot ||
        popToMiniProgramScreen != oldWidget.popToMiniProgramScreen;
  }
}
