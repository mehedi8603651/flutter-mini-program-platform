import 'host_integration/capabilities/dispatch.dart' as capabilities;
import 'host_integration/capabilities/models.dart';

export 'host_integration/capabilities/models.dart'
    show
        MiniProgramHostCapabilityException,
        MiniProgramHostCapabilityInitRequest,
        MiniProgramHostCapabilityInitResult;

/// Installs optional host-owned capability adapters without accepting
/// any mini-program permission policy.
class MiniProgramHostCapabilityInstaller {
  const MiniProgramHostCapabilityInstaller();

  static const String locationCapability = capabilities.locationCapability;
  static const String fileCapability = capabilities.fileCapability;
  static const String cameraCapability = capabilities.cameraCapability;
  static const String galleryCapability = capabilities.galleryCapability;
  static const String microphoneCapability = capabilities.microphoneCapability;
  static const String flashlightCapability = capabilities.flashlightCapability;
  static const String displayBrightnessCapability =
      capabilities.displayBrightnessCapability;
  static const String qrCapability = capabilities.qrCapability;
  static const String latexCapability = capabilities.latexCapability;
  static const String clipboardCapability = 'clipboard';
  static const String vibrationCapability = 'vibration';
  static const String phoneCapability = 'phone';
  static const String mapsCapability = 'maps';
  static const String bluetoothCapability = 'bluetooth';
  static const String nfcCapability = 'nfc';
  static const String shareCapability = capabilities.shareCapability;
  static const String audioCapability = capabilities.audioCapability;
  static const String videoCapability = capabilities.videoCapability;
  static const String androidPlatform = capabilities.androidPlatform;

  Future<MiniProgramHostCapabilityInitResult> initialize(
    MiniProgramHostCapabilityInitRequest request,
  ) => capabilities.dispatchHostCapability(request);
}
