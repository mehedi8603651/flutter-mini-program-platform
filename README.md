# Flutter Mini Program Platform

[Try Pocket Store on Android](docs/milestone-17.md) · [Live mini-program catalog](https://mehedi8603651.github.io/flutter-mini-program-platform/)

[Milestone 16 migration](docs/milestone-16.md) · [Authoring examples](docs/ai/README.md) · [Widget reference](docs/api/widgets.json)

[Milestone 15 authoring guide](docs/milestone-15.md) • Typed widgets, reusable components, editor diagnostics and an AI coding workflow for the local checkout.

The platform uses static frontend artifact delivery for mini-program UI bundles, and a separate provider-neutral Publisher API backend for business logic and dynamic data.

See [typography](docs/typography.md) for responsive styles, fitting, nested rich text and host fonts.

See [responsive images and host security policy](docs/image-system.md) for image sizing, thumbnails and cache controls.

See the [stability report](docs/platform_stability_report.md) for runtime changes and measured results. The [Food Order demo](mini_programs/food_order/README.md) exercises cart recovery and checkout against a local mock.

Mini-program frontend artifacts are public static files. A host opens a mini-program with:

- `appId`
- `artifactBaseUrl`

The host fetches the current manifest and screen/static artifacts from `artifactBaseUrl`. Version selection, if any, belongs to the artifact host or publisher process, not host backend config.

Runtime business behavior is optional. When a mini-program needs dynamic data or user actions, it calls a publisher-owned HTTPS middle-server through runtime APIs such as `MpBackend.call`, `MpBackend.query`, `MpLazy.chunk`, search/load-more, and form submit. That middle-server owns auth, database access, payments, files, secrets, external APIs, admin logic, and business rules.

## Packages

- `mini_program_ui`: pure Dart authoring API for Mp JSON screens.
- `mini_program_contracts`: shared manifests, action contracts, and Publisher API runtime contract models.
- `mini_program_sdk`: Flutter runtime renderer, artifact loading, optional runtime API connector, cache, auth/session helpers, and host integration APIs.
- `mini_program_tooling`: CLI for create/build/validate/preview/static publish, partner packages, host endpoint import, local mock Publisher API, and workflow status.
- `mini_program_vscode`: VS Code helper extension for the same workflows.

## Install

Install the published CLI:

```powershell
dart pub global activate mini_program_tooling
miniprogram doctor
miniprogram --help
```

On Windows, make sure the Dart pub global bin folder is available on `PATH`:

```powershell
$env:Path += ";$env:LOCALAPPDATA\Pub\Cache\bin"
```

The VS Code Marketplace extension uses the same CLI. Configure `miniProgram.cliPath` only when `miniprogram` is not available on `PATH`.

## Current Flow

For the beginner static-only path, start with
[Quickstart: static mini-program to host app](docs/quickstart_static_miniprogram_to_host.md).

```powershell
miniprogram create coupon_demo --screen-format mp
miniprogram build --mini-program-root .\coupon_demo
miniprogram validate --mini-program-root .\coupon_demo
miniprogram artifact build --mini-program-root .\coupon_demo
miniprogram artifact verify --mini-program-root .\coupon_demo
```

Copy `coupon_demo/artifacts` to any public static file host. Building the same
version with different content is rejected; update the manifest version for a
new release.

Create a partner package for a host app:

```powershell
miniprogram partner package coupon_demo `
  --artifact-base-url https://static.example.com/coupon_demo/ `
  --output .\coupon_demo\coupon_demo.partner.json
```

Import it into a Flutter host:

```powershell
flutter create .\coupon_host
miniprogram embed init --project-root .\coupon_host
miniprogram host endpoint import .\coupon_demo\coupon_demo.partner.json --project-root .\coupon_host
miniprogram host run -d chrome --project-root .\coupon_host
```

For optional Android separate tasks with one shared host-owned AI assistant:

```powershell
miniprogram embed init --project-root .\coupon_host --android-separate-tasks --ai-assistant --force
```

Connect the host's own AI service in `lib/mini_program/app_ai_setup.dart` and
register host buttons with `HostAiAction`. The generator supplies the bubble,
Stop/Continue controls and mini-program task connection. See
[host AI assistant setup](docs/host_ai_assistant_setup.md).

When an imported app requests one-time approximate location, install the
generic Android host provider once, then review that app's accepted policy:

```powershell
miniprogram host capability init location --platform android --project-root .\coupon_host
```

Provider installation does not grant location to any mini-program.

For host-approved Publisher API uploads and downloads on Android, install the
generic streaming file provider once and review each app's accepted file
policy independently:

```powershell
miniprogram host capability init file --platform android --project-root .\coupon_host
```

The installer uses Android's document picker and public Downloads storage. It
does not add broad storage permission or expose native paths to mini-programs.

For host-approved system-camera capture and flashlight control, install each
generic Android provider once and review each app's accepted policy:

```powershell
miniprogram host capability init camera --platform android --project-root .\coupon_host
miniprogram host capability init flashlight --platform android --project-root .\coupon_host
```

Camera uses the system camera plus FileProvider private cache. Flashlight uses
CameraManager and requests Android camera permission only when it is enabled.
Installing providers does not grant either capability to a mini-program.
The camera/file adapters share an app-owned temporary media registry, so a
captured photo can be previewed and uploaded by opaque reference before it is
released. Native paths and bytes never enter mini-program state.

For host-approved QR scanning, install the Android scanner once and review
each app's accepted `permissions.qrScanner` policy:

```powershell
miniprogram host capability init qr --platform android --project-root .\coupon_host
```

The scanner uses CameraX with bundled ML Kit QR-only detection and owns its
torch while open. Scanned values are returned as inert data and are never
opened as URLs or executed automatically. QR generation needs no host
capability.

For host-approved Android system sharing, install the chooser adapter once and
review each app's accepted `permissions.share` policy:

```powershell
miniprogram host capability init share --platform android --project-root .\coupon_host
```

Mini-programs may share bounded text, one absolute HTTPS URL, and app-owned
opaque media references. The provider exposes no paths or content URIs and
reports only that Android opened the chooser, not that sharing completed.

For host-approved temporary display brightness, install the window adapter
once and review each app's accepted `permissions.displayBrightness` policy:

```powershell
miniprogram host capability init display-brightness --platform android --project-root .\coupon_host
```

`MpDisplay.brightnessScope` applies only while its child remains mounted. The
host clamps the requested level and restores system-controlled brightness on
unmount, backgrounding, app changes, and host disposal. No Android permission
or global brightness setting is used.

## Optional Runtime API

Publisher API Contract V1 is a runtime API standard only; host opening still uses `appId + artifactBaseUrl`.

For local runtime API testing:

```powershell
miniprogram publisher-api scaffold --template mock --mini-program-root .\coupon_demo
miniprogram publisher-api run --mini-program-root .\coupon_demo --port 9090
miniprogram publisher-api contract init --mini-program-root .\coupon_demo --publisher-api-url http://127.0.0.1:9090 --permission-reason "Load coupon offers." --allow-local-http
miniprogram publisher-api contract validate --mini-program-root .\coupon_demo --allow-local-http
miniprogram publisher-api contract smoke --mini-program-root .\coupon_demo --allow-local-http
miniprogram artifact build --mini-program-root .\coupon_demo
```

Use a real publisher middle-server in production. It can be written in any language or framework, as long as it exposes the agreed HTTPS API.

The contract is packaged inside the immutable artifact. A partner handoff made
from the mini-program root requests Publisher API permission, and the host can
accept it explicitly:

```powershell
miniprogram partner package coupon_demo `
  --artifact-base-url https://static.example.com/coupon_demo/ `
  --mini-program-root .\coupon_demo `
  --output .\coupon_demo\coupon_demo.partner.json

miniprogram host endpoint import .\coupon_demo\coupon_demo.partner.json `
  --project-root .\coupon_host `
  --accept-requested-policy
```

The host stores only the accepted `publisherApi.enabled` decision in
`lib/mini_program/mini_program_policies.json`. It does not duplicate or
override the publisher URL.

Recommended runtime response shapes:

```json
{ "data": { "ok": true }, "traceId": "trace-success" }
```

```json
{ "items": [], "nextCursor": null, "hasMore": false, "traceId": "trace-page" }
```

```json
{ "errorCode": "validation_failed", "message": "Validation failed", "traceId": "trace-error" }
```

## Architecture Rules

- Mini-program artifacts are public static UI bundles.
- Opening a mini-program must not require backend URLs, auth, database config, payment config, secrets, provider SDKs, or runtime API config.
- Runtime API URLs are optional and only used by runtime actions.
- Sensitive data and business logic stay behind the publisher middle-server.
- `mini_program_ui` remains core Dart only.
- `mini_program_sdk` remains provider-neutral.

## Docs

- [Quickstart: static mini-program to host app](docs/quickstart_static_miniprogram_to_host.md)
- [Track 2: middle-server API with Lambda, DynamoDB, and JWT](docs/middle_server_api_lambda_dynamodb.md)
- [Mini-program authoring](docs/mini_program_authoring.md)
- [Static artifact and runtime API E2E guide](docs/static_artifact_runtime_api_e2e_guide.md)
- [Publisher API runtime contract roadmap](docs/publisher_backend_https_api_roadmap.md)
- [Embedding an existing Flutter app](docs/embed_existing_flutter_app.md)
- [Optional separate Android task setup](docs/android_separate_tasks_setup.md)
- [Android native windows compatibility](docs/android_native_windows_compatibility.md)
- [Future one-window workspace design (deferred)](docs/android_in_app_workspace_future.md)

Android gallery photo selection is available through the optional
[`gallery` capability](docs/android_gallery_photo_picker.md), including native
Photo Picker selection, private photo copies, previews, and existing upload
and sharing integration.

Android foreground voice notes are available through the optional
[`microphone` capability](docs/android_microphone_recording.md), with Record,
Stop, Cancel, host policy limits, and app-owned playback/upload/share references.

Clipboard, short system haptic feedback, and the user-controlled Android dialer
are optional host capabilities. See [setup and authoring](docs/android_clipboard_vibration_phone.md).

For optional shop pins and external directions, see the [Android maps guide](docs/android_shop_location_directions.md).

## Optional Android Bluetooth BLE

Available with UI `0.3.3`, SDK `0.7.3`, contracts `0.3.20`, and tooling `0.7.21`.

Foreground BLE scanning, connection, GATT read/write, and latest-value notifications
use pure-Dart `MpBluetooth` actions and a host-installed native Android adapter.
The adapter needs no dedicated Bluetooth library. Hosts independently accept
service access, writes, and scan/value limits. See the [BLE setup and lifecycle guide](docs/android_bluetooth_ble.md).

## Optional foreground NFC

Available with UI `0.3.3`, SDK `0.7.3`, contracts `0.3.20`, and tooling `0.7.21`.

Pure-Dart `MpNfc` actions read bounded standard NDEF Text and HTTPS URI records
through an optional native Android adapter. Hosts accept access and limits per
mini-program; task switches cancel reading while retaining UI state. Install with
`miniprogram host capability init nfc --platform android`. See the [NFC guide](docs/android_nfc_ndef.md).

### Optional foreground AI interaction

Hosts can expose automatic metadata from the current mini-program screen to
their own AI server and execute existing UI operations through an opt-in
controller. Mini-program authors keep their pure-Dart UI and existing actions.
See [foreground AI interaction](docs/foreground_ai_interaction.md) for embedded
and separate Android task setup, limits, and the emulator/live-model test.

## Feature-first mini-programs

See [Milestone 12](docs/milestone-12.md) for scalable projects, typed application state, lifecycle ownership, generators and diagnostics. Food Order uses mp/app/router.dart and mp/features. Keep authoring pure Dart and compile events to validated actions.

## Instant mini-program launch

The SDK uses a minimal loading indicator. Apps that opt into `cacheFirst` for
both manifest and entryScreen can display validated cached content before
refreshing the delivery source. See [Milestone 13](docs/milestone-13.md)
for cache-first entry screens, route refresh deduplication, and nearby-route
prefetch behavior.

The SDK keeps iOS and Android provider boundaries in shared Dart code. See
[iOS readiness from Windows](docs/ios-windows-readiness.md) for the work that
can be completed without an Apple build environment.

Windows, macOS and Linux desktop runners are available for the reference host.
See [desktop platform support](docs/desktop-platform-support.md) for the
desktop route behavior and CI build matrix.

## Runtime performance

Milestone 14 adds bounded resource scheduling, parsed-screen reuse, lazy
bounded collections and lifecycle-aware image work. See
[runtime performance](docs/runtime-performance.md) for host configuration and
the opt-in performance lab.
