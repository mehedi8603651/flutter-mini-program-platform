# iOS readiness from Windows

The SDK keeps mini-program rendering, state, routing, cache, validation, and
capability contracts in shared Dart code. Native providers remain host-owned.
Windows development can therefore prepare the iOS boundary without claiming
that an iPhone or Xcode build has been verified.

## Shared platform identity

`mini_program_sdk` exposes `MiniProgramPlatform.current()` and
`MiniProgramPlatform.fromTargetPlatform(...)`. Provider adapters can use this
shared value instead of importing an Android or iOS plugin just to identify the
host. Platform identity does not grant a capability. Hosts still register every
accepted capability in `CapabilityRegistry`.

All optional providers can also be grouped in `MiniProgramHostProviders`. This
keeps an Android adapter and a future iOS adapter in one maintained registration
point while preserving the older individual `MiniProgramConfig` fields.

```dart
final config = MiniProgramConfig(
  sdkVersion: '2.0.0',
  source: source,
  hostBridge: bridge,
  capabilityRegistry: capabilities,
  providers: MiniProgramHostProviders(
    cameraProvider: camera,
    shareProvider: share,
  ),
);
```

```dart
final platform = MiniProgramPlatform.current();
if (platform == MiniProgramHostPlatform.ios) {
  // Select the iOS provider implementation supplied by the host.
}
```

## Windows work that is supported

- Shared provider interfaces and action contracts
- iOS fallback and unavailable states
- Renderer, routing, state, cache, and validation tests
- Conditional Dart code and platform identity tests
- Analyzer and package-level Flutter tests
- macOS CI configuration for a later `flutter build ios --no-codesign`

## Validation that still needs macOS or an iPhone

Xcode compilation, simulator execution, signing, permission dialogs, safe-area
behavior, keyboard behavior, and camera, microphone, Bluetooth, NFC, share, and
background lifecycle hardware flows require an Apple environment. These must be
reported as pending device validation until that environment is available.
