import 'package:flutter/foundation.dart';

/// Platform identity used by host providers.
///
/// This value describes the Flutter host. It does not grant a native
/// capability. Hosts must still register each accepted capability through
/// [CapabilityRegistry].
enum MiniProgramHostPlatform {
  android,
  ios,
  web,
  windows,
  macos,
  linux,
  fuchsia,
  unknown,
}

/// Resolves the host platform without making provider code depend on a
/// platform-specific plugin. This is intentionally small so it can be used by
/// shared Android and iOS provider adapters and tested on Windows.
abstract final class MiniProgramPlatform {
  /// Returns the current Flutter host platform.
  static MiniProgramHostPlatform current() {
    return fromTargetPlatform(
      targetPlatform: defaultTargetPlatform,
      isWeb: kIsWeb,
    );
  }

  /// Converts Flutter platform flags into the shared host-platform value.
  static MiniProgramHostPlatform fromTargetPlatform({
    required TargetPlatform targetPlatform,
    required bool isWeb,
  }) {
    if (isWeb) {
      return MiniProgramHostPlatform.web;
    }
    return switch (targetPlatform) {
      TargetPlatform.android => MiniProgramHostPlatform.android,
      TargetPlatform.iOS => MiniProgramHostPlatform.ios,
      TargetPlatform.windows => MiniProgramHostPlatform.windows,
      TargetPlatform.macOS => MiniProgramHostPlatform.macos,
      TargetPlatform.linux => MiniProgramHostPlatform.linux,
      TargetPlatform.fuchsia => MiniProgramHostPlatform.fuchsia,
    };
  }
}

extension MiniProgramHostPlatformX on MiniProgramHostPlatform {
  /// Whether the host is one of the primary mobile targets.
  bool get isPrimaryMobile =>
      this == MiniProgramHostPlatform.android ||
      this == MiniProgramHostPlatform.ios;

  /// Whether a provider can use the shared Flutter mobile lifecycle.
  bool get usesMobileLifecycle => isPrimaryMobile;
}
