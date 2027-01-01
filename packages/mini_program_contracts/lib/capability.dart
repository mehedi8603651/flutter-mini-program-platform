// ignore_for_file: deprecated_member_use_from_same_package

import 'package:json_annotation/json_annotation.dart';

/// Stable wire ID for a host capability.
typedef CapabilityId = String;

/// Standard capability IDs used by published mini-program manifests.
abstract final class CapabilityIds {
  static const CapabilityId bluetoothBle = 'bluetooth.ble';
  static const CapabilityId nfcRead = 'nfc.read';
  static const CapabilityId clipboardRead = 'clipboard.read';
  static const CapabilityId clipboardWrite = 'clipboard.write';
  static const CapabilityId vibration = 'vibration';
  static const CapabilityId mapsOpenLocation = 'maps.open_location';
  static const CapabilityId mapsOpenDirections = 'maps.open_directions';

  static const CapabilityId phoneDialer = 'phone.dialer';

  /// Host can provide publisher-owned or host-owned authentication support.
  static const CapabilityId auth = 'auth';

  /// Host can receive analytics events from the mini-program runtime.
  static const CapabilityId analytics = 'analytics';

  /// Host can proxy allowlisted secure API calls.
  static const CapabilityId secureApi = 'secure_api';

  /// Host can open agreed native routes from mini-program actions.
  static const CapabilityId nativeNavigation = 'native_navigation';

  /// Host opted into video playback feature support.
  static const CapabilityId mediaVideo = 'media.video';

  /// Host opted into foreground streamed audio playback support.
  static const CapabilityId mediaAudio = 'media.audio';

  /// Host opted into PDF or document viewing feature support.
  static const CapabilityId documentPdf = 'document.pdf';

  /// Host opted into embedded browser or webview feature support.
  static const CapabilityId browserWebview = 'browser.webview';

  /// Host can provide an explicitly requested one-time current location.
  static const CapabilityId locationCurrent = 'location.current';

  /// Host can stream a user-selected file to an accepted Publisher API.
  static const CapabilityId fileUpload = 'file.upload';

  /// Host can stream a Publisher API response to user-visible storage.
  static const CapabilityId fileDownload = 'file.download';

  /// Host can delegate one-time still-photo capture to the device camera UI.
  static const CapabilityId cameraCapturePhoto = 'camera.capture_photo';

  /// Host can select gallery photos through trusted, user-initiated UI.
  static const CapabilityId galleryImages = 'gallery.images';

  /// Host can record foreground voice notes after explicit user consent.
  static const CapabilityId microphoneRecord = 'microphone.record';

  /// Host can render app-owned opaque temporary media references.
  static const CapabilityId mediaPreview = 'media.preview';

  /// Host can control the device torch while a mini-program is foregrounded.
  static const CapabilityId flashlightControl = 'flashlight.control';

  /// Host can scan QR codes through an explicitly installed scanner UI.
  static const CapabilityId qrScanner = 'qr.scanner';

  /// Host can open the platform share chooser for accepted inert content.
  static const CapabilityId systemShare = 'share.system';

  /// Host can temporarily override the active mini-program window brightness.
  static const CapabilityId displayBrightness = 'display.brightness';

  /// Host accepts foreground WSS connections to an approved Publisher API.
  static const CapabilityId realtime = 'network.realtime';

  /// Host can typeset math through an installed LaTeX renderer.
  static const CapabilityId renderLatex = 'render.latex';

  /// Stable ordering used by scaffolds and human-readable output.
  static const List<CapabilityId> standardValues = <CapabilityId>[
    auth,
    analytics,
    secureApi,
    nativeNavigation,
    mediaVideo,
    mediaAudio,
    documentPdf,
    browserWebview,
    locationCurrent,
    fileUpload,
    fileDownload,
    cameraCapturePhoto,
    galleryImages,
    microphoneRecord,
    mediaPreview,
    flashlightControl,
    qrScanner,
    systemShare,
    displayBrightness,
    clipboardRead,
    clipboardWrite,
    vibration,
    phoneDialer,
    mapsOpenLocation,
    mapsOpenDirections,
    bluetoothBle,
    nfcRead,
    renderLatex,
    realtime,
  ];

  static final RegExp _capabilityIdPattern = RegExp(
    r'^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)*$',
  );

  /// Returns whether [value] is a valid capability ID.
  static bool isValid(CapabilityId value) {
    final normalized = value.trim();
    return normalized.isNotEmpty && _capabilityIdPattern.hasMatch(normalized);
  }

  /// Normalizes and validates a string capability ID.
  static CapabilityId normalize(CapabilityId value) {
    final normalized = value.trim();
    if (!isValid(normalized)) {
      throw FormatException('Invalid capability ID "$value".');
    }
    return normalized;
  }

  /// Normalizes either a new string ID or a deprecated [Capability] value.
  static CapabilityId normalizeObject(Object? value) {
    if (value is Capability) {
      return value.wireValue;
    }
    if (value is String) {
      return normalize(value);
    }
    throw FormatException('Expected a capability ID string, got "$value".');
  }

  /// Normalizes a list of capability values for constructors and JSON.
  static List<CapabilityId> normalizeAll(Iterable<Object?> values) =>
      values.map(normalizeObject).toList(growable: false);
}

/// JSON converter that validates manifest capability IDs.
class CapabilityIdListConverter
    implements JsonConverter<List<CapabilityId>, Object?> {
  /// Creates a capability ID list converter.
  const CapabilityIdListConverter();

  @override
  List<CapabilityId> fromJson(Object? json) {
    if (json == null) {
      return const <CapabilityId>[];
    }
    if (json is Iterable) {
      return CapabilityIds.normalizeAll(json);
    }
    throw const FormatException('Expected a capability ID array.');
  }

  @override
  Object toJson(List<CapabilityId> object) =>
      CapabilityIds.normalizeAll(object);
}

/// Deprecated enum kept for existing source compatibility.
///
/// New code should use [CapabilityId] strings and [CapabilityIds].
@Deprecated('Use CapabilityId strings and CapabilityIds instead.')
@JsonEnum()
enum Capability {
  /// Authentication capability.
  @JsonValue('auth')
  auth,

  /// Analytics capability.
  @JsonValue('analytics')
  analytics,

  /// Secure API capability.
  @JsonValue('secure_api')
  secureApi,

  /// Native navigation capability.
  @JsonValue('native_navigation')
  nativeNavigation,
}

/// Deprecated compatibility helpers for old enum-based code.
@Deprecated('Use CapabilityId strings and CapabilityIds instead.')
extension CapabilityX on Capability {
  /// Stable wire value used in manifests and compatibility checks.
  String get wireValue => switch (this) {
    Capability.auth => 'auth',
    Capability.analytics => 'analytics',
    Capability.secureApi => 'secure_api',
    Capability.nativeNavigation => 'native_navigation',
  };
}
