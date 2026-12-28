import 'camera/mini_program_camera.dart';
import 'gallery/mini_program_gallery.dart';
import 'microphone/mini_program_microphone.dart';
import 'display/mini_program_display.dart';
import 'file/mini_program_file.dart';
import 'flashlight/mini_program_flashlight.dart';
import 'location/mini_program_location.dart';
import 'media/mini_program_media.dart';
import 'media_playback/mini_program_media_playback.dart';
import 'qr/mini_program_qr.dart';
import 'share/mini_program_share.dart';
import 'system/mini_program_system.dart';
import 'maps/mini_program_maps.dart';
import 'bluetooth/mini_program_bluetooth.dart';
import 'nfc/mini_program_nfc.dart';
import 'rendering/mini_program_latex_renderer.dart';
import 'interaction/mini_program_interaction.dart';
import 'auth/mini_program_auth.dart';

/// Optional host-owned providers grouped in one platform adapter bundle.
///
/// Hosts can keep Android and iOS implementations in separate files and pass
/// one bundle to [MiniProgramConfig]. Individual configuration fields remain
/// supported for source compatibility. When both are supplied, the individual
/// field takes precedence.
class MiniProgramHostProviders {
  const MiniProgramHostProviders({
    this.interactionController,
    this.latexRenderer,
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
  });

  final MiniProgramInteractionController? interactionController;
  final MiniProgramLatexRenderer? latexRenderer;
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
}
