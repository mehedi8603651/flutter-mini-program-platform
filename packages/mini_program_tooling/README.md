# mini_program_tooling

Add miniprogram analyze with JSON and editor modes, generate widget, and refresh preview for shared lib Dart files. See the [Milestone 15 guide](../../docs/milestone-15.md) for local setup and examples. These features require the matching local packages.

Command-line tooling for the Flutter mini-program platform.

Clean static publishing verifies a staged build before replacing the selected app. Use a new version for changed content. Avoid concurrent publishes into one output directory.

Tooling `0.8.0` generates mini-program projects against
`mini_program_ui: ^0.4.0` and Flutter host projects against
`mini_program_sdk: ^0.8.2` and `mini_program_contracts: ^0.3.23`.
Standard in-host navigation and optional `--android-separate-tasks` are supported.
Add `--ai-assistant` with separate tasks to generate a shared host-owned assistant.

Tooling `0.7.20` gives the keyboard, Flutter panels, and inner
mini-program screens priority on Back before returning to the retained host.
Refresh existing generated integrations with the updated CLI and
`embed init --android-separate-tasks --force` when adopting the
[drawer/sheet/dialog APIs](../../docs/drawers_sheets_dialogs.md).

The CLI supports the current MVP architecture:

- mini-program UI is built into public static artifact files
- host apps open mini-programs with `appId + artifactBaseUrl`
- runtime middle-server API calls are optional
- auth, database, payments, files, secrets, and business rules stay behind the publisher-owned API

For the beginner static-only walkthrough, start here:
[Quickstart: static mini-program to host app](../../docs/quickstart_static_miniprogram_to_host.md).

## Inspect a schema 2 mini-program

The development CLI builds schema 2 projects against the local UI package.
Use a host advertising runtime compatibility `2.0.0` and declare
`screenSchemaVersion: 2` and `sdkVersionRange: ">=2.0.0 <3.0.0"` in the
manifest. These runtime compatibility numbers are independent of package
release versions. Existing published directories stay immutable.

Run these commands from a trusted mini-program project with its Dart build
script. Each command builds the project before inspecting it.

```powershell
miniprogram routes list
miniprogram routes validate --json
miniprogram routes generate
miniprogram theme validate --json
```

Use `--mini-program-root <path>` from another directory. Use `--skip-pub-get`
when dependencies are already resolved. JSON reports use `valid` and, on
failure, `error`. The route table is stored on the entry screen. Route
validation checks destinations, parameters and branch hierarchy. Theme
validation checks scoped tokens and shared decoration, typography, layout
and animation limits. The same checks run in build and artifact verification.

Declare routes first, run `routes generate`, then import `mp/routes.g.dart`.
For a route named `product` with integer path parameter `id`, call
`MpRoutes.pushProduct(id: 42)`. Every helper returns an `MpAction`. A generated
file can be regenerated, but an existing handwritten file will be preserved.

## Install

```powershell
dart pub global activate mini_program_tooling
miniprogram doctor
miniprogram --help
```

On Windows, make sure the Dart pub global bin folder is on `PATH`:

```powershell
$env:Path += ";$env:LOCALAPPDATA\Pub\Cache\bin"
```

Use `miniprogram <command> --help` for exact command options:

```powershell
miniprogram publish --help
miniprogram host endpoint add --help
miniprogram publisher-api contract init --help
```

## How The CLI Works

The CLI has two main jobs:

1. Build and publish mini-program static artifacts.
2. Wire those artifacts into a Flutter host app.

The normal static flow is:

```text
create -> edit -> preview -> build -> validate -> artifact build -> artifact verify -> partner package -> embed/import host -> run host
```

Important terms:

- `mini-program root`: the folder with `manifest.json`, `mp/`, `tool/`, and `pubspec.yaml`
- `host project root`: the Flutter app folder with `pubspec.yaml`, `lib/`, and platform folders
- `artifacts`: the generated portable static artifact root to upload
- `artifactBaseUrl`: the public URL whose `artifacts/` child is hosted
- `partner package`: JSON handoff containing `appId`, title, and `artifactBaseUrl`
- `publisher API`: optional middle-server API for runtime data actions

Most commands can run from inside the relevant folder. Use explicit paths when
running from another directory:

```powershell
miniprogram build --mini-program-root D:\my_profile
miniprogram embed init --project-root D:\my_profile_host
```

## Static Mini-Program Workflow

Use this workflow when the mini-program is static UI or local/static data only.
It does not require a backend.

### 1. Create

Use when starting a new mini-program.

```powershell
cd D:\
miniprogram create my_profile --screen-format mp
cd D:\my_profile
```

Useful options:

```powershell
miniprogram create my_profile --title "My Profile" --description "Static profile demo."
miniprogram create my_profile --output-root D:\work
miniprogram create my_profile --force
```

What it creates:

```text
manifest.json
mp/program.dart
mp/screens/<app_id>_home.dart
mp/screens/<app_id>_details.dart
tool/build_mp.dart
pubspec.yaml
assets/
```

### 2. Preview

Use while editing UI. Preview builds the mini-program and runs it in a managed
Flutter preview host.

```powershell
miniprogram preview -d chrome
```

Other common devices:

```powershell
miniprogram preview -d edge
miniprogram preview -d windows
miniprogram preview -d emulator-5554
```

Use an explicit root when not inside the mini-program folder:

```powershell
miniprogram preview -d chrome --mini-program-root D:\my_profile
```

For optional runtime API testing, initialize an artifact-owned contract first:

```powershell
miniprogram publisher-api contract init `
  --publisher-api-url http://127.0.0.1:9090 `
  --permission-reason "Load preview data." `
  --allow-local-http
miniprogram preview -d chrome
```

Preview reads `publisher_backend.json` and automatically enables its Publisher
API permission. Static opening does not need the contract.

### 3. Build

Use before validation, publish, or CI checks.

```powershell
miniprogram build
```

Build writes deterministic Mp JSON under:

```text
mp/.build/screens/
```

Useful options:

```powershell
miniprogram build --mini-program-root D:\my_profile
miniprogram build --skip-pub-get
miniprogram build --mp-build-script D:\my_profile\tool\build_mp.dart
```

Do not edit `mp/.build` directly. Edit `mp/program.dart` and `mp/screens/*.dart`,
then rebuild.

### 4. Validate

Use before publishing or handing artifacts to a host app.

```powershell
miniprogram validate
```

Validation checks the manifest and generated screen JSON.

Use an explicit root when needed:

```powershell
miniprogram validate --mini-program-root D:\my_profile
```

### 5. Build Portable Artifacts

Use when the mini-program is ready to serve from GitHub Pages, CDN, object
storage, or any HTTPS static file host.

```powershell
miniprogram artifact build
miniprogram artifact verify
```

Use explicit paths:

```powershell
miniprogram artifact build `
  --mini-program-root D:\my_profile `
  --artifacts-root D:\my_profile\artifacts
```

Static output includes:

```text
artifacts/<appId>/latest.json
artifacts/<appId>/catalog.json
artifacts/<appId>/<version>/manifest.json
artifacts/<appId>/<version>/release.json
artifacts/<appId>/<version>/checksums.json
artifacts/<appId>/<version>/screens/<screenId>.json
artifacts/<appId>/<version>/assets/
```

Each artifact version also contains `asset-manifest.json`. It records the
SHA-256, byte count and MIME type of every copied asset. Image files named with
`.thumb`, `.small`, `.medium`, `.large` or `.full` before the extension are
grouped under `imageVariants`, allowing a host to select a bounded image size.
The manifest is descriptive metadata and does not grant runtime authority.

`miniprogram build`, `artifact build`, and `artifact verify` validate every
static `MpData.loadJsonAsset` reference. Referenced files must exist under the
mini-program `assets/` directory, use a relative `.json` path, parse to an
object or list, and remain within the runtime size, depth, and member limits.
Preview serves these files from its same-origin `/preview/assets/` route.

Upload or copy the generated `artifacts` directory to a public static host.

For GitHub Pages, a common URL is:

```text
https://<github-user>.github.io/my_profile_static/
```

That URL becomes the mini-program `artifactBaseUrl`.

## Optional build-time image resizing

Place originals in `assets/`. For example, reference `assets/images/hero.png`
as `MpResponsiveImage.asset('images/hero.png', preferred: MpImageVariant.medium)`.
Add `images.yaml` beside `manifest.json`. Only `autoResize` is required.
The remaining values below are defaults. A custom variants map replaces
the defaults and may contain any subset of these names.

```yaml
images:
  autoResize: true
  format: webp
  quality: 85
  variants:
    thumb: 128
    small: 320
    medium: 640
    large: 1080
    full: 1920
```

Use Python 3.10+ with Pillow 11+ and WebP support on the build machine.
For example, use a virtual environment and run `python -m pip install "Pillow>=11"`.
Set `MP_PYTHON` to that environment's interpreter if needed. The default is
`python` on Windows and `python3` elsewhere. The worker runs in isolated
mode, so user site packages are excluded. Pin the Python, Pillow and codec
versions in CI for reproducible bytes.

Run `miniprogram build` for preview or `miniprogram artifact build` for
deployment. The CLI resolves marked images into ordinary variant maps,
reports source bytes, total variant bytes and cache hits, and stages assets
in `mp/.build/assets/`. Do not edit this generated directory. Artifact
packaging hashes the generated files into `asset-manifest.json`. Only the
preferred file is requested per widget. Total output bytes can exceed the
input size when generating multiple sizes.

- Static JPEG, PNG and WebP inputs are limited to 32 MiB, 24 megapixels and
  16384 pixels per side. Variant widths are 1–4096 physical pixels. The
  encoder applies EXIF orientation, preserves proportions and never upscales.
- Outputs support `webp`, `jpeg` and `png`. Quality is 1–100 for lossy
  formats. PNG is lossless. Transparent inputs require PNG or WebP.
- Original files are untouched. Only marked originals are omitted from the
  bundle. Keep a separate asset if another feature needs the original.
  Unsafe paths, missing preferred sizes, links and filename collisions fail
  the build. Use a new artifact version when changing published bytes.
- The local `.dart_tool/mp_images/` cache keys encoded files by input bytes,
  encoder version and settings. Corrupt entries are regenerated. This cache
  can be removed between builds. Manual variants need no Python or YAML.
  Set `MP_TEST_IMAGES=1` to run encoder integration tests.

## Partner Package Workflow

Use a partner package when a publisher wants to hand a mini-program endpoint to
a host app developer.

```powershell
miniprogram partner package my_profile `
  --artifact-base-url https://<github-user>.github.io/my_profile_static/ `
  --output D:\my_profile\my_profile.partner.json
```

Use when:

- the static artifacts are already hosted
- the host app should import a small JSON handoff
- you want to avoid manual endpoint editing

The package contains only static-opening information: app ID, title, and
artifact base URL. It does not need backend credentials or provider config.

## Host App Workflow

Use these commands inside an existing Flutter app, or after `flutter create`.

### 1. Initialize Host Integration

Use once per host app.

```powershell
cd D:\my_profile_host
miniprogram embed init --project-root .
```

This standard setup opens mini-programs as Flutter pages inside the host. To
generate optional separate Android tasks instead, use:

```powershell
miniprogram embed init --project-root . --android-separate-tasks
```

For an already initialized host, add `--force`. This generates five reusable
native Activity/task slots, a retained entrypoint in `lib/main.dart`, and
`mini_program_android_tasks.dart`. Wire
`navigationDelegate: openMiniProgramInAndroidTask` on the host's
`MiniProgramScope`; normal SDK launch calls then open/resume Android tasks.
The standard flow remains available by omitting that delegate. Android setup
requires a Kotlin `MainActivity.kt`; it does not change Gradle versions.

Each task builds its own runtime through the created-once
`app_android_task_setup.dart` and the host's existing configuration. Capability
installers work before or after task setup. Back returns to the live host;
reopening an app resumes its task while Android keeps its Activity/process
alive. Task creation cannot guarantee visible Recent apps cards on every ROM.
See [separate Android task setup](../../docs/android_separate_tasks_setup.md)
for wiring, ownership, launch semantics, and verification.

What it does:

- adds `mini_program_sdk` and `mini_program_contracts` dependencies
- creates the complete design-neutral `lib/mini_program/` integration
- creates dynamic and registry-based launch helpers
- creates host-owned `buildHostMiniProgramConfig()` composition
- adds Android debug network files when Android exists

Generated folder shape:

```text
lib/mini_program/
  mini_program.dart
  mini_program_host_setup.dart
  mini_program_runtime_setup.dart
  mini_program_endpoints.dart
  mini_program_registry.dart
  mini_program_policy_resolver.dart
  mini_program_launcher.dart
  mini_program_policies.json
  app_host_bridge.dart
```

Use `--force` to refresh scaffold-generated runtime, launcher, barrel, and
README files. Host setup, bridge, policies, and endpoint-import output are
preserved:

```powershell
miniprogram embed init --project-root D:\my_profile_host --force
```

### 2. Import A Partner Package

Use when a mini-program publisher gives you a partner JSON file.

```powershell
miniprogram host endpoint import D:\my_profile\my_profile.partner.json --project-root .
```

This writes or updates generated routing and requested policy while preserving
host-owned accepted policy:

```text
lib/mini_program/mini_program_endpoints.dart
lib/mini_program/mini_program_registry.dart
lib/mini_program/mini_program_policy_resolver.dart
lib/mini_program/mini_program_policies.json
```

Partner handoff schema 3 may request approximate, foreground-only current
location under `requestedPermissions.location`. New requests are imported as
denied unless the host reviews and manually enables them or imports with
`--accept-requested-policy`. Policy acceptance alone does not access the
device.

The same handoff may request Publisher API file transfers under
`requestedPermissions.files`, including upload/download direction, MIME
types, download destinations, and recommended limits. New file requests also
default to denied. The host owns every accepted value and may reduce or reject
the request.

Install the reusable Android provider once per host app:

```powershell
miniprogram host capability init location `
  --platform android `
  --project-root .
```

The command adds only coarse, foreground, one-time location support. It is
idempotent, preserves recognized host code, and does not enable location for
any mini-program. Review each app under
`lib/mini_program/mini_program_policies.json` separately. Background tracking,
continuous updates, GPS/fine permission, and app-specific Weather behavior are
not installed.

Install the generic Android streaming file provider once per host app:

```powershell
miniprogram host capability init file `
  --platform android `
  --project-root .
```

This installs Android document picking, public Downloads/choose-destination
support, streaming Publisher API transport, progress, and cancellation. It
adds no broad storage permission and never enables an app policy. Files, paths,
and content URIs are not copied into mini-program state.

Install delegated system-camera capture and flashlight control independently:

```powershell
miniprogram host capability init camera --platform android --project-root .
miniprogram host capability init flashlight --platform android --project-root .
```

Camera uses Activity Result plus FileProvider private cache and does not add
CameraX. Flashlight uses CameraManager plus TorchCallback. Both commands are
idempotent and leave every mini-program denied until its accepted permission
is reviewed. Camera and file installers share an app-owned native media
registry, allowing captured photos to be previewed and streamed into uploads
without exposing a path or reopening the document picker.

A handoff may request `requestedPermissions.qrScanner` with `allowTorch`.
Import keeps a new accepted QR policy denied unless the host explicitly
accepts it. Install the reusable Android scanner once per host:

```powershell
miniprogram host capability init qr --platform android --project-root .
```

The installer adds the camera permission, CameraX preview/analysis, bundled ML
Kit QR-only detection, a host-owned MethodChannel adapter, and generated host
setup wiring. It is idempotent and does not accept policy for any app. The
scanner controls its own torch and never opens scanned URLs.

A handoff may request `requestedPermissions.share` with independent text, URL,
and app-owned media support plus a recommended media-item limit. New requests
default to denied. Install Android's platform chooser adapter once per host:

```powershell
miniprogram host capability init share --platform android --project-root .
```

The installer adds no Android permission or external dependency. It reuses the
shared opaque-media registry for camera results and other host-owned temporary
media, grants receiving apps temporary URI access through Android's chooser,
and never exposes those URIs to mini-program state. A successful result means
only that the chooser opened.

A handoff may request `requestedPermissions.displayBrightness` with a reason
and recommended maximum level. New requests default to denied. Install the
Android window adapter once per host:

```powershell
miniprogram host capability init display-brightness --platform android --project-root .
```

The installer adds no permission or dependency. It applies brightness only to
the active activity window and restores the system-controlled value whenever
the owning mini-program scope ends or the app leaves the foreground.

A handoff may independently request `requestedPermissions.audioPlayback` and
`requestedPermissions.videoPlayback`, plus `requestedCache.audio` or
`requestedCache.video`. All new permissions default to denied. Install the
shared Android playback adapter using either command:

```powershell
miniprogram host capability init audio --platform android --project-root .
miniprogram host capability init video --platform android --project-root .
```

Both commands install the same idempotent native Media3/ExoPlayer adapter. It
provides headless streamed audio, inline MP4/HLS video, native fullscreen,
audio focus, becoming-noisy handling, and host-lifecycle pausing. Temporary
mode uses app- and kind-isolated LRU range/HLS-segment caches constrained by
the accepted byte and TTL policy. It does not add background playback or
permanent offline downloads. Re-run either command to migrate an unmodified
generated Phase 1 provider; custom host-owned providers remain untouched.

All Android capability installers use this ownership boundary beneath the
host's Kotlin package:

```text
MainActivity.kt                         # Host-owned; one generated setup call
mini_program/
|-- README.md                           # Generated ownership guide
`-- generated/                          # Tooling-owned; do not add host code
    |-- MiniProgramNativeSetup.kt       # Deterministic capability registry
    |-- location/
    |-- file/
    |-- camera/
    |-- flashlight/
    |-- qr/
    |-- share/
    |-- media_playback/
    `-- shared/
```

QR and Media3 dependencies live in
`android/app/mini_program/mini_program_capabilities.gradle`, applied by
one stable block in the app Gradle file. Installation is order-independent
across location, files, camera, flashlight, QR, sharing, and media playback. Re-running
any capability atomically migrates recognized older generated sources and
inline dependency blocks, preserves unrelated host code, and rolls back a
failed multi-file update. Ambiguous or unrecognized legacy native files are
rejected for manual review instead of being overwritten.

### 3. Add An Endpoint Manually

Use when you know the `artifactBaseUrl` and do not have a partner JSON file.

```powershell
miniprogram host endpoint add my_profile `
  --artifact-base-url https://<github-user>.github.io/my_profile_static/ `
  --title "My Profile" `
  --project-root D:\my_profile_host
```

When the mini-program has `publisher_backend.json`, use `partner package` from
its root so the handoff requests Publisher API permission. Import with
`--accept-requested-policy` only after reviewing the request. The generated
host endpoint never stores a per-app Publisher API URL.

### 4. Run The Host

Use after importing an endpoint and wiring a host button.

```powershell
miniprogram host run -d chrome --project-root D:\my_profile_host
```

Other common devices:

```powershell
miniprogram host run -d windows --project-root D:\my_profile_host
miniprogram host run -d emulator-5554 --project-root D:\my_profile_host
```

The command wraps `flutter run` with the same device ID.

### 5. Open From Host UI

Import only the public barrel and use the registered helper from any host page:

```dart
import 'mini_program/mini_program.dart';

openRegisteredMiniProgram(
  context,
  MiniPrograms.myProfile,
);
```

For a fresh host app, wrap the app once:

```dart
final miniProgramConfig = await buildHostMiniProgramConfig();

MiniProgramScope(config: miniProgramConfig, child: const MyApp())
```

## Optional Local Static Artifact Host

Most beginners should use `publish --target static` and GitHub Pages. Use the
local artifact host only when you want a local static artifact server/workspace.

Initialize:

```powershell
miniprogram artifact-host init --root D:\mini_program_artifacts
```

Start:

```powershell
miniprogram artifact-host start --root D:\mini_program_artifacts --port 8080
```

Publish into that local artifact host:

```powershell
miniprogram publish my_profile --target local --root D:\mini_program_artifacts
```

Check status:

```powershell
miniprogram artifact-host status --root D:\mini_program_artifacts
miniprogram artifact-host status --root D:\mini_program_artifacts --json
```

Stop:

```powershell
miniprogram artifact-host stop
```

Reset local generated artifacts:

```powershell
miniprogram artifact-host reset-local --root D:\mini_program_artifacts --yes
```

`backend <command>` is a legacy alias for `artifact-host <command>`.

## Optional Publisher API Workflow

Use this only when the mini-program needs dynamic runtime behavior. It is not
needed for static opening.

For a concrete AWS Lambda/DynamoDB/JWT example, see
[Track 2: middle-server API with Lambda, DynamoDB, and JWT](../../docs/middle_server_api_lambda_dynamodb.md).

The publisher API is your middle-server. It can be implemented with any
provider/framework and owns database access, auth, payment, file storage,
secrets, external APIs, admin logic, and business rules.

### Local Mock API

Use when learning or testing runtime API widgets locally.

```powershell
miniprogram publisher-api scaffold --template mock --mini-program-root D:\my_profile
miniprogram publisher-api run --mini-program-root D:\my_profile --port 9090
```

Check status and URLs:

```powershell
miniprogram publisher-api status --mini-program-root D:\my_profile
miniprogram publisher-api urls --port 9090
```

Stop:

```powershell
miniprogram publisher-api stop --mini-program-root D:\my_profile
```

### Runtime API Contract

Use when the mini-program calls a real or mock middle-server.

```powershell
miniprogram publisher-api contract init `
  --mini-program-root D:\my_profile `
  --publisher-api-url http://127.0.0.1:9090 `
  --permission-reason "Load profile data." `
  --allow-local-http
```

Validate the contract:

```powershell
miniprogram publisher-api contract validate `
  --mini-program-root D:\my_profile `
  --allow-local-http
```

Smoke test the API:

```powershell
miniprogram publisher-api contract smoke `
  --mini-program-root D:\my_profile `
  --allow-local-http
```

For protected runtime API smoke checks:

```powershell
miniprogram publisher-api contract smoke `
  --mini-program-root D:\my_profile `
  --auth-token <token>
```

The command writes root `publisher_backend.json`. `artifact build` validates,
packages, references, and checksums it. Hosts accept or deny the requested
Publisher API permission without overriding its URL.

`publisher-backend <command>` is a legacy alias for `publisher-api <command>`.

Runtime API responses should be JSON:

```json
{ "data": { "ok": true }, "traceId": "trace-success" }
```

```json
{ "items": [], "nextCursor": null, "hasMore": false, "traceId": "trace-page" }
```

```json
{ "errorCode": "validation_failed", "message": "Validation failed", "traceId": "trace-error" }
```

## Diagnostics And Workflow Commands

### Doctor

Use after installing the CLI or when the environment is broken.

```powershell
miniprogram doctor
miniprogram doctor --json
```

### Capabilities

Use when authoring `manifest.json` capabilities or checking supported feature
IDs.

```powershell
miniprogram capabilities
miniprogram capabilities --json
```

### Workflow Status

Use to inspect a mini-program or host workspace.

```powershell
miniprogram workflow status --workspace D:\my_profile
miniprogram workflow status --workspace D:\my_profile --json
miniprogram workflow status --workspace D:\my_profile_host --json
```

This helps confirm build output, validation state, partner packages, generated
host files, endpoint files, and optional runtime API usage.

`--remote` is kept as a compatibility flag. Provider remote checks were removed
from the MVP static artifact flow.

### Environment Commands

Use only for legacy/local artifact workspace state. Most static GitHub Pages
workflows do not need environment commands.

```powershell
miniprogram env init
miniprogram env list
miniprogram env use local
miniprogram env status
miniprogram env status --json
```

## Command Cheat Sheet

| Command | Use when |
| --- | --- |
| `miniprogram create <appId>` | Start a new mini-program. |
| `miniprogram preview -d chrome` | Test UI quickly during editing. |
| `miniprogram build` | Generate Mp JSON from Dart authoring code. |
| `miniprogram validate` | Check manifest and generated screen JSON. |
| `miniprogram artifact build` | Create an immutable portable release bundle. |
| `miniprogram artifact verify` | Verify bundle structure, identity, and checksums. |
| `miniprogram partner package <appId>` | Create a JSON handoff for host apps. |
| `miniprogram embed init` | Add SDK integration files to a Flutter host. |
| `miniprogram host endpoint import` | Import a partner package into a host. |
| `miniprogram host endpoint add` | Add an endpoint manually by URL. |
| `miniprogram host capability init location --platform android` | Install generic one-time approximate Android location support. |
| `miniprogram host capability init file --platform android` | Install generic Android Publisher API file transfers. |
| `miniprogram host capability init camera --platform android` | Install delegated Android system-camera photo capture. |
| `miniprogram host capability init flashlight --platform android` | Install Android CameraManager flashlight control. |
| `miniprogram host capability init qr --platform android` | Install Android CameraX and bundled ML Kit QR-only scanning. |
| `miniprogram host capability init share --platform android` | Install Android system chooser sharing for accepted apps. |
| `miniprogram host capability init display-brightness --platform android` | Install lifecycle-owned Android window brightness for accepted apps. |
| `miniprogram host capability init audio --platform android` | Install shared Android Media3 audio/video playback. |
| `miniprogram host capability init video --platform android` | Install shared Android Media3 audio/video playback. |
| `miniprogram host run -d <device>` | Run the host app with Flutter. |
| `miniprogram artifact-host ...` | Manage a local static artifact host. |
| `miniprogram publisher-api ...` | Work with optional runtime middle-server APIs. |
| `miniprogram workflow status` | Inspect mini-program or host setup. |
| `miniprogram doctor` | Check tooling/environment health. |

## Common Problems

- `miniprogram` is not recognized: add Dart pub global bin to `PATH`.
- Host cannot open the mini-program: check `artifactBaseUrl` and verify
  `artifacts/<appId>/latest.json` opens in a browser.
- Static artifacts are missing on GitHub Pages: upload the generated
  `artifacts` directory without changing its internal paths.
- Android release build fails with disk errors: keep 5-8 GB free on `C:`.
- Android release build reports missing Cupertino icons: add
  `cupertino_icons: ^1.0.8` to the host app dependencies.
- Backend unreachable errors appear in static Track 1: remove runtime API
  actions/config or finish the optional Publisher API setup.

## Android gallery photo picker

```powershell
miniprogram host capability init gallery --platform android --project-root .
```

Installs Android's Photo Picker with document-picker fallback, single/multiple
selection, private normalized image copies, and a host-owned Dart adapter. No
broad storage/photo permissions are added. Each app's gallery policy remains
denied until the host accepts it. Installation works with standard embedding
and optional separate Android tasks. Existing hosts need SDK `^0.6.15` and
contracts `^0.3.17`. See the
[Android gallery guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/android_gallery_photo_picker.md).

## Android microphone recording

```powershell
miniprogram host capability init microphone --platform android --project-root .
```

Installs a foreground AAC/M4A recorder, runtime microphone permission, private
FileProvider, and host-owned Dart adapter. Mini-program permission remains
default-denied. Works with standard embedding and separate Android tasks. Run
`host capability init audio --platform android` to install or refresh native
playback support for opaque voice notes. Requires SDK `^0.6.15` and contracts
`^0.3.17`. See the [Android microphone guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/android_microphone_recording.md).

## Android clipboard, vibration and phone dialer

```powershell
miniprogram host capability init clipboard --platform android --project-root .
miniprogram host capability init vibration --platform android --project-root .
miniprogram host capability init phone --platform android --project-root .
```

These optional adapters need no additional Android permission or dependency.
They preserve host edits and separate-task setup. Installation does not accept
mini-program policy; review `accepted.permissions.clipboard`, `vibration`, and
`phone` and regenerate the policy resolver. Clipboard reading is independently
denied by default. See the [complete guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/android_clipboard_vibration_phone.md).


## Shop location and directions

See the [Android shop location guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/android_shop_location_directions.md) for setup, host acceptance, coordinate systems and provider limits.

## Optional Android Bluetooth BLE

Available with UI `0.3.3`, SDK `0.7.3`, contracts `0.3.20`, and tooling `0.7.21`.

Foreground BLE scanning, connection, GATT read/write, and latest-value notifications
use pure-Dart `MpBluetooth` actions and a host-installed native Android adapter.
The adapter needs no dedicated Bluetooth library. Hosts independently accept
service access, writes, and scan/value limits. See the [BLE setup and lifecycle guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/android_bluetooth_ble.md).

## Optional foreground NFC

Available with UI `0.3.3`, SDK `0.7.3`, contracts `0.3.20`, and tooling `0.7.21`.

Pure-Dart `MpNfc` actions read bounded standard NDEF Text and HTTPS URI records
through an optional native Android adapter. Hosts accept access and limits per
mini-program; task switches cancel reading while retaining UI state. Install with
`miniprogram host capability init nfc --platform android`. See the [NFC guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/android_nfc_ndef.md).

## Foreground AI interaction in Android tasks

SDK `0.7.4` supports an opt-in current-screen interaction controller. Tooling
`0.7.22` generates the process-local focused-Activity relay and binds a controller
provided in each task engine's `MiniProgramConfig`. Refresh with
`miniprogram embed init --project-root . --android-separate-tasks --force`.
No AI provider configuration or permission is generated by task-only setup. See the
[foreground interaction guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/foreground_ai_interaction.md).

## Optional shared host AI assistant

```powershell
miniprogram embed init --project-root . --android-separate-tasks --ai-assistant
```

Add `--force` for an existing integration. This installs the shared session,
draggable bubble, goal panel, Stop/Continue controls and task connection in one
transaction. The main host owns one model loop; mini-program tasks share its
status, draft and cancellation. Existing MaterialApp/router builders and host
Navigator keys remain intact. The generated runtime enables mini-program
interaction automatically; keep the normal separate-task navigation delegate.

Connect the host's own server or model in the created-once
`lib/mini_program/app_ai_setup.dart`. The default makes no AI requests and displays
a setup message. No provider, API key, extra host package, native permission or
Gradle dependency is installed. Register host buttons with `HostAiAction`;
ordinary mini-program controls use the SDK's current-screen interaction.

Regeneration preserves AI settings, accepted policy and endpoint imports. An
installed assistant survives plain force refresh. Conflicting source layouts
fail before any write. Currently requires Android/Kotlin separate tasks and one
MaterialApp or MaterialApp.router root under lib/. See the
[setup guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/host_ai_assistant_setup.md)
for server JSON, custom models, host actions and supported integration layouts.

## Host compatibility audit

Run `miniprogram host compatibility check --runtime 2.1.0 --catalog catalog.json --capability render.latex`
before rollout. Add `--json` for CI. A blocked app returns exit code 1. Only
host-approved older releases qualify via `--approve appId@version`.
The CLI computes feature floors across all screens and narrows the artifact
runtime range while preserving publisher upper bounds.
