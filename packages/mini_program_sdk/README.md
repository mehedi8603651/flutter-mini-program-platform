# mini_program_sdk

Flutter runtime SDK for rendering mini-program UI from static Mp JSON artifacts.

### Persistent public images

Keep one policy per host cache bundle. Pass it to MiniProgramHost.imagePolicy.

```dart
final policy = MiniProgramImagePolicy(
  allowedDomains: {'images.example.org'},
  diskCache: bundle.imageCache, // MiniProgramCacheBundle.fileBacked
);
```

Only enable this for public HTTPS origins. Requests with headers or query strings bypass disk. The server must provide a positive Cache-Control max-age. Private, no-cache, no-store, varying and cookie-setting responses bypass disk. Files are scoped to app, version, URL and cache key with a seven-day freshness cap. The default file cache retains up to 128 images and 32 MiB. Use bundle.imageCache?.clear() to clear encoded files. Flutter's decoded image cache has a separate lifecycle.

Handle `MiniProgramAuthStatus.temporarilyUnavailable` with a retry option. Static HTTP reads default to 256 KiB for metadata, 1 MiB per screen and 2 MiB per JSON data asset. The Publisher API GET cache defaults to 64 entries and 4 MiB per connector.

Host applications should use the supported package barrel:

```dart
import 'package:mini_program_sdk/mini_program_sdk.dart';
```

The `0.7.x` line adds mini-program-owned Material app bars and removes the old
`topBar` node. Rebuild those test artifacts with UI `0.3.0`. Historical public
SDK import paths remain supported.

New screens can use a root `MpPage` plus `MpAppBar` to opt into explicit
safe-area ownership and stable fixed headers. Existing artifacts retain the
legacy outer padding and scrolling behavior.

`MpPage` may also provide logical-pixel responsive breakpoints inherited by
`MpResponsive` descendants. Selection uses each node's available layout
width, while `MpConstrainedContent` and adaptive `MpGrid` keep tablet,
foldable, landscape, and resizable-window layouts bounded without exposing
viewport dimensions through live state.

The SDK stays provider-neutral:

- artifact opening uses `MiniProgramEndpoint.public(apiBaseUri: artifactBaseUrl)`
- optional runtime data uses the artifact-owned `publisher_backend.json`
- provider SDKs, database clients, payment clients, secrets, and business rules stay outside the host app

## Cache-first launch

Set both `cachePolicy.manifest.mode` and `cachePolicy.entryScreen.mode` to `cacheFirst` in the artifact manifest. The SDK validates cached UI before display and checks for updates in the background. A new release takes effect on the next launch. Use `MiniProgramLaunchOptions.launchPolicy` to pass a `MiniProgramLaunchPolicy` with prefetch limits, priority routes and an optional `onMetric` callback.

Reuse a cache bundle within one delivery context. For persistence across restarts, use `MiniProgramCacheBundle.fileBacked` with a dedicated app-private directory per context. Keep sensitive entry points on `noCache`.

## Drawers, sheets, and dialogs

The SDK renders custom side panels, top/bottom sheets, and dialogs as owned
Material routes while keeping the underlying screen mounted. Panels use the
current mini-program state and accepted host policies. Back, explicit close,
keyboard layout, and owner/lifecycle cleanup preserve route ownership.
No new dependencies or native permissions are needed. Existing separate-task
hosts must refresh generated Back handling with tooling `0.7.20` or newer;
standard embedded hosts need no setup change. See the
[panel guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/drawers_sheets_dialogs.md)
for setup. Requires UI `0.3.2`, SDK `0.7.2`, and contracts `0.3.19` or newer
compatible versions.

## Bottom navigation

The SDK validates and renders standalone `MpBottomNavigationBar` nodes using
Flutter's `NavigationBar` interaction behavior and mini-program theme defaults
for its colors, typography, indicator shape, and feedback. Only referenced
live-state paths rebuild the bar.
Item actions control selection and content; pending actions suppress duplicate
taps. Disabled destinations, selected icons, label visibility, scoped theme defaults,
and explicit colors are supported. Long labels truncate with accessible full
labels; very narrow layouts scroll horizontally to keep destinations usable.
Use UI `0.3.1` and SDK `0.7.1`. See the
[bottom navigation guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/bottom_navigation_bars.md).

`MpTabBar` uses the same selection actions and theme tokens for a scrollable
row of label-first tabs. Theme spacing and radii also style buttons, text
inputs, and cards. `MpContainer` supports bounded gradients and shadows plus
rounded clipping of its contents.

## App bars

The SDK validates and renders `MpAppBar` content using Flutter's Material
`AppBar`. Mini-programs choose their own title, leading control, action widgets,
and styling. The standalone node fits existing layouts, inherits host toolbar
defaults, and bounds long action groups with horizontal scrolling. Back and
drawer controls are explicit mini-program actions; the bar does not infer them
from a surrounding host Scaffold or Navigator.

For mini-program-owned headers, set `showAppBar: false` in the shared host launch
options (including separate Android tasks), or directly on `MiniProgramPage`.
See the [app bar guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/app_bars.md).

## Floating action buttons

The SDK renders the four standalone `MpFloatingActionButton` variants with
Material buttons, accessible names, disabled state, and existing action
dispatch. Positioning uses existing stack/positioned nodes. Extended labels
fit narrow bounds, pending actions ignore duplicate presses, and multiple
buttons coexist during navigation without default Hero tags. No new
dependency, native setup, or page parameter is required. See the
[floating action button guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/floating_action_buttons.md).
Requires UI `0.2.15` and SDK `0.6.17` or newer compatible versions.

## Date and time fields

The SDK renders `MpDateTime.dateField`, `timeField`, and `dateRangeField`
with Flutter's built-in Material dialogs, without new packages or native
permissions. Selections use canonical civil date/time values in app-owned state
and integrate with existing form validation/submission. Owned dialogs reject
stale results after backgrounding, disposal, owner changes, or external edits.
See [date/time fields](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/date_time_selection_fields.md) for setup and
behavior. This requires UI `0.2.14`, SDK `0.6.16`, and contracts `0.3.18` or newer.

## Static Opening

```dart
final config = MiniProgramConfig(
  source: EndpointRoutingMiniProgramSource(
    endpoints: {
      'coupon_demo': MiniProgramEndpoint.public(
        apiBaseUri: Uri.parse('https://static.example.com/coupon_demo/'),
      ),
    },
  ),
);
```

The host fetches manifest and screen/static artifact JSON from the artifact base URL. No runtime API URL is required to open the mini-program.

Artifact-local JSON resources are loaded through the optional
`MiniProgramJsonAssetSource` capability. `HttpMiniProgramSource` and
`EndpointRoutingMiniProgramSource` implement it for immutable files at
`artifacts/<appId>/<version>/assets/<path>`. Resources are constrained by the
host-accepted `data` cache policy and are never copied wholesale into live
state.

## Optional Runtime API

```json
{
  "schemaVersion": 1,
  "type": "mini_program_publisher_backend_contract",
  "contractVersion": "1",
  "appId": "coupon_demo",
  "backendBaseUrl": "https://publisher.example.com/api/coupon_demo/",
  "permissionReason": "Load current coupon offers.",
  "healthEndpoint": "health",
  "smokeTests": [
    {
      "id": "health",
      "method": "GET",
      "endpoint": "health",
      "expectedStatus": 200,
      "expectJsonObject": true
    }
  ]
}
```

Artifact tooling validates and packages this file. The generated endpoint sets
`publisherApiPolicy` from host-owned accepted policy. During loading, the SDK
reads the contract, checks that policy, and creates an app-scoped connector.
Denied calls fail with `publisher_api_disabled`.

Runtime APIs are used only by actions such as `MpBackend.call`,
`MpBackend.query`, `MpLazy.chunk`, search/load-more, and form submit.

## Host Rule

Opening a mini-program requires only `appId + artifactBaseUrl`. The publisher
owns the optional runtime API declaration; the host owns only permission to use
it.

## Android Native Mini-Program Windows

The current Android integration focuses on separate native windows: one host
task and one Activity/task for each opened mini-program. The reference
[`mp_only_host`](../../hosts/mp_only_host/README.md) uses this flow directly,
with five reusable mini-program slots. No presentation-mode build flag is
required. Reopening an app brings its existing task forward; Back and the
mini-program toolbar return to the host while retaining the mini-program.

Android Activity/task creation belongs to the host's Kotlin and manifest
integration. Importing the Dart SDK alone does not install native windows.
For generated host setup, run
`miniprogram embed init --project-root . --android-separate-tasks` and wire
`navigationDelegate: openMiniProgramInAndroidTask` on `MiniProgramScope`.
Plain `embed init` and the SDK's default navigation still open pages inside the
host. See [optional separate Android tasks](../../docs/android_separate_tasks_setup.md).
The SDK supplies rendering, app-scoped state, navigation, and capability
lifecycle handling inside each window. Existing `MiniProgramPage` embedding
and route-based APIs remain available.

`MiniProgramVisibility` remains an optional lifecycle signal for a host-owned
page. Marking a mounted page hidden pauses or releases foreground-only
resources without reloading its screen stack. Android lifecycle events also
suspend those resources when a native window enters the background. In-memory
state lasts while its Activity, Flutter engine, and process remain alive;
durable drafts need an explicit persistence policy.

Some OEM launchers filter separate Recent apps cards even when the tasks stay
alive. This was confirmed on the inspected Vivo S10 Pro launcher; no measured
worldwide affected-device percentage is established. See
[Android native windows compatibility](../../docs/android_native_windows_compatibility.md)
for device evidence and verification steps.

An SDK-provided scrollable in-app workspace and live transfer between native
and in-app presentation are deferred. Their requirements are recorded in the
[future one-window workspace design](../../docs/android_in_app_workspace_future.md).

## Optional Current Location

`location.getCurrent` is provider-neutral. A host opts in by accepting a
per-app `MiniProgramLocationPolicy`, installing a
`MiniProgramLocationProvider`, and advertising `CapabilityIds.locationCurrent`.
The SDK validates the host result and exposes only one approximate,
foreground, user-initiated snapshot to the requesting mini-program.

```dart
final config = MiniProgramConfig(
  source: source,
  locationProvider: appLocationProvider,
  capabilityRegistry: CapabilityRegistry(
    const <CapabilityId>{CapabilityIds.locationCurrent},
  ),
);
```

Missing providers and denied policy fail with stable location error codes;
they do not fall through to host bridge actions.

## Optional Camera And Flashlight

`camera.capturePhoto` delegates still-photo capture to a host
`MiniProgramCameraProvider`. The SDK enforces accepted camera policy, one
host-wide capture at a time, logical cancellation, opaque media references,
and temporary-media cleanup when the mini-program closes.

Captured media can be registered with `MiniProgramMediaManager`, rendered by
`hostMedia` images through a bounded trusted preview, supplied to file uploads
as opaque references, and released explicitly with `media.release`. Ownership
is checked again in both the SDK and native provider. Native paths, content
URIs, and raw bytes never enter live state.

Flashlight actions use `MiniProgramFlashlightProvider` under a separate
`MiniProgramFlashlightPolicy`. The manager prevents cross-app control and turns
the torch off when its owning mini-program closes. Neither capability exposes
camera identifiers, native paths, content URIs, or bytes to live state.

## Optional QR Scanning

`qrCode` nodes render locally on every supported Flutter platform. `qr.scan`
uses a host-installed `MiniProgramQrScannerProvider` and an accepted
`MiniProgramQrPolicy`; it is rejected unless dispatched from an explicit user
gesture. The manager permits one scanner session at a time and cancels it when
the mini-program closes.

Providers return `MiniProgramQrScanResult` as inert structured data. The SDK
validates its size, type, format, and UTC timestamp, but deliberately does not
open URLs, join Wi-Fi, add contacts, or execute any scanned content. Scanner
torch controls belong to the scanner session and are separate from
`MiniProgramFlashlightProvider`.

## Optional System Sharing

`share.open` invokes a host `MiniProgramShareProvider` only after an explicit
user gesture and accepted `MiniProgramSharePolicy`. The SDK validates bounded
text, one absolute HTTPS URL, and up to the accepted number of opaque media
references. Media ownership is revalidated against `MiniProgramMediaManager`
before the provider is called.

Providers return `MiniProgramShareResult(chooserOpened: true)` when platform
sharing UI opens. The SDK intentionally does not report share completion,
because Android's chooser does not provide a reliable completion result.
Native paths, content URIs, authorization data, and media bytes remain inside
the trusted host integration.

## Optional Publisher File Transfers

`file.upload`, `file.download`, and `file.cancel` use a separate streaming host
provider because the normal Publisher API connector is intentionally bounded
to JSON responses. The SDK still resolves only relative routes against the
validated artifact Publisher API and applies delivery and auth headers.

Hosts accept a per-app `MiniProgramFilePolicy` and install one
`MiniProgramFileTransferProvider`. Transfers are app-isolated, cancellable,
and constrained by accepted MIME types, destinations, concurrency, free-space
reserve, and an optional maximum file size. Live state contains only bounded
progress and sanitized result metadata; providers must never return native
paths or content URIs.

## Optional Media Playback

`MiniProgramMediaPlaybackProvider` supplies app-scoped foreground audio and
inline video sessions. The SDK resolves only artifact assets or relative
Publisher API routes, keeps URLs and authorization headers outside live state,
and releases every session when its mini-program closes.

Hosts decide audio and video independently through
`MiniProgramMediaPlaybackPolicy`. A `temporary` cache request also requires the
matching accepted audio/video cache policy. Providers receive app- and
kind-scoped byte and TTL limits. The generated Android Media3 adapter enforces
them with LRU range/HLS-segment cache directories, clears expired entries when
opening a cache, participates in audio focus, pauses when audio becomes noisy
or the host leaves the foreground, and supports native fullscreen video.
Permanent offline downloads and background playback are not part of this
release.

## Android gallery photos

Install optional native photo selection with
`miniprogram host capability init gallery --platform android`. Supply
`MiniProgramConfig.galleryProvider` and explicitly accept each app's
`MiniProgramEndpoint.galleryPolicy`. Generated adapters register capabilities
automatically; installation never accepts a mini-program permission.

Gallery metadata uses the existing opaque media registry for previews, uploads,
sharing, and release. Activity pauses and retained task switches keep selections;
app changes and disposal release owned copies. See the
[Android gallery guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/android_gallery_photo_picker.md).

## Android microphone recording

Install `miniprogram host capability init microphone --platform android`, then
supply `MiniProgramConfig.microphoneProvider` and explicitly accept each app
through `MiniProgramEndpoint.microphonePolicy`. Recording is gesture-gated,
foreground-only, and bounded by accepted duration/byte limits. Backgrounding
finalizes a voice note; cancellation/disposal discard partial capture. Opaque
references work with accepted local audio playback, uploads, sharing, and
explicit release. See the [Android microphone guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/android_microphone_recording.md).

## Clipboard, vibration and phone dialer

Optional `MiniProgramClipboardProvider`, `MiniProgramVibrationProvider`, and
`MiniProgramPhoneProvider` adapters can be passed to `MiniProgramConfig`. Each
endpoint has a separate denied-by-default policy. Clipboard read/write
acceptance is independent, haptics use short system effects, and the dialer
never places a call directly. Explicit gestures and foreground visibility are
required. See [Android installation, policies and behavior](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/android_clipboard_vibration_phone.md).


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

## Optional foreground AI interaction

Pass a host-owned `MiniProgramInteractionController` to `MiniProgramConfig` or
`MiniProgramHost`. Observe automatic metadata from the current live screen, send
it to your own AI server, and apply one revision-bound UI interaction at a time.
Existing buttons, fields, scroll areas, selection dialogs, and panels need no
per-action AI descriptions. The SDK adds no model client or provider dependency;
foreground lifecycle, host permissions, and native human-gesture requirements
remain enforced. Separate Android tasks can use `MiniProgramInteractionChannel`.
See the [foreground interaction guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/foreground_ai_interaction.md) for setup, limits, and emulator/live-model tests.

### Scroll sections and motion

`MpScrollSections` renders ordinary content, pinned headers, and lazy lists
or grids in one vertical viewport. Each SDK navigation entry owns its scroll
offset storage. State-bound `MpAnimatedOpacity` and `MpAnimatedSize` use
the host's Flutter accessibility settings for reduced motion.

### Artifact asset metadata

Static artifact hosts may use `asset-manifest.json` to select a responsive image variant before requesting `assets/<path>`. Hosts that own the transport can verify the selected record's SHA-256 after download. The SDK file-backed asset resolver stores explicitly extensioned downloaded images under their content hash, while remaining compatible with older source-keyed entries.

## Runtime upgrades

The default host runtime is `MpRuntime.current`. Use
`MiniProgramLaunchPolicy(compatibility: MiniProgramCompatibilityPolicy(...))`
for host maintenance, revocations, approved rollback versions, update and close
actions. Pass the same policy, runtime and capabilities to discovery. See the
[runtime compatibility guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/runtime-compatibility.md)
for rollout checks and the supported schema 1 aliases.
