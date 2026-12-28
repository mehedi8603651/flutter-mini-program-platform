# Desktop platform support

The mini-program SDK keeps rendering, state, routing, delivery validation and
cache in shared Flutter code. `hosts/mp_only_host` now contains Windows,
macOS and Linux runners. Mobile hosts continue to use their native presentation
where configured, while desktop targets open a mini-program in an ordinary
Flutter route.

## Local commands

```powershell
cd hosts/mp_only_host
flutter run -d windows
flutter build windows --release
```

macOS and Linux builds must run on their native toolchains or in CI.

```bash
flutter config --enable-macos-desktop   # macOS
flutter config --enable-linux-desktop   # Linux
flutter run -d macos
flutter run -d linux
```

The repository workflow runs host analysis, tests and a debug build on both
`macos-14` and `ubuntu-22.04`.

The workflow also builds the same host for Web on `ubuntu-22.04`.

## Capability policy

Desktop hosts enable everyday capabilities through `CapabilityRegistry` and
leave mobile hardware capabilities optional. A missing provider returns the
existing typed unsupported result. It must not crash the renderer or expose a
native path to mini-program state.

| Capability group | Desktop default |
| --- | --- |
| UI, routing, state, cache, backend | supported |
| keyboard, mouse, scroll, resize | supported |
| file and clipboard | host provider |
| browser and map links | browser fallback |
| audio and video | host provider |
| camera, microphone, Bluetooth, NFC | optional provider |
| flashlight and mobile vibration | unavailable unless host supplies one |

Do not add platform-specific behavior to the shared renderer. Add it to the
desktop host provider bundle or to the platform-specific runner.
