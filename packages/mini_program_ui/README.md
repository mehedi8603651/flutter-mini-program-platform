# mini_program_ui

Compose MpStatelessWidget trees with typed fields, buttons and MpRouteTarget. Screen builders now return MpWidget. Use .toNode() when a caller needs a serialized node. See the [Milestone 16 migration guide](../../docs/milestone-16.md) for local setup and examples. These features require the matching local packages.

Pure-Dart authoring helpers for the Mp JSON mini-program engine.

Builds reject screens above 1 MiB of JSON, 2,000 nodes, 64 levels of nodes or 500 direct children. Use paged data and repeated templates to keep large menus within these limits.

This package intentionally has no Flutter, Stac, Material, Cupertino,
analyzer, or build_runner dependency. Mini-program authors write widget constructor
source, then `mini_program_tooling` runs `tool/build_mp.dart` and writes
versioned JSON for the SDK renderer.

## Supported Import

Mini-program source should use only the package barrel:

```dart
import 'package:mini_program_ui/mini_program_ui.dart';
```

Files below `lib/src/` are implementation details. The implementation is
organized into dependency-free core values, program assembly, and
feature-owned node/action builders. The temporary legacy `src` compatibility
re-exports were removed in `0.2.0`; direct internal imports are unsupported.

## Responsive artifact images

For automatic resizing put the original at `assets/images/hero.png`. Add
`images.yaml` next to `manifest.json` and enable the optional Pillow encoder
on the machine that runs the CLI.

```yaml
images:
  autoResize: true
  format: webp
  quality: 85
  variants: {thumb: 128, medium: 640, full: 1920}
```

```dart
MpResponsiveImage.asset(
  'images/hero.png',
  preferred: MpImageVariant.medium,
  fit: MpImageFit.cover,
  semanticLabel: 'Today’s specials',
)
```

Use `miniprogram build` or `miniprogram artifact build` to resolve these
build-only requests. The CLI replaces the original in the output with
generated variants. Keep a separate file for uses requiring the original.
Directly exporting widget JSON skips generation. The selected name must
exist in the configuration.

### Manual variants

Place the files under your project's `assets/images/` directory. Choose a
variant per use, for example `thumb` in a list and `full` in a detail view.

```dart
MpResponsiveImage(
  variants: const {
    MpImageVariant.thumb: 'images/hero.thumb.webp',
    MpImageVariant.medium: 'images/hero.medium.webp',
    MpImageVariant.full: 'images/hero.full.webp',
  },
  preferred: MpImageVariant.medium,
  fit: MpImageFit.cover,
  semanticLabel: 'Today’s specials',
  error: MpText('Image unavailable'),
)
```

Paths are static and relative to the versioned artifact's `assets/` directory.
The SDK requests only the preferred file. Layout breakpoints can change the
display size without switching files. The host needs a media asset source
and an image policy permitting the public artifact origin. A missing file
or denied request uses the image error UI. No host credentials are forwarded.
Ordinary `MpImage` with `MpImageSource.asset` still uses the Flutter bundle.

## Drawers, sheets, and dialogs

`MpDrawer.left/right`, `MpSheet.bottom/top`, and `MpDialog.custom` open
custom content through existing actions. Each namespace provides `close()`;
`MpDialog.show(...)` supports optional button
callbacks. Content uses the same pure-Dart nodes, state, and actions.
See the [panel guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/drawers_sheets_dialogs.md).
Requires UI `0.3.2`, SDK `0.7.2`, and contracts `0.3.19` or newer compatible versions.

## Bottom navigation

`MpBottomNavigationBar(...)` describes a standalone themed navigation bar
with 2–5 `MpBottomNavigationItem`s. Selection can bind to live state; destinations
run existing actions. It supports selected icons, disabled items, label visibility,
colors, and height. Place it below an expanded content area using existing layouts.
Requires UI `0.3.1` and SDK `0.7.1`; no new dependencies or native setup.
See the [bottom navigation guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/bottom_navigation_bars.md)
for a complete state-preserving section example.

## Mini-program design system

Wrap content in `MpTheme` to supply scoped colors, typography, spacing, and
corner radii. Put the theme in `MpPage(child: ...)` for a whole screen, or nest
one around a single component. Nested themes extend the parent by token, and
typography overrides extend the parent variant by property.

| Theme map | Control tokens |
| --- | --- |
| `colors` | `primary`, `onPrimary`, `primaryHover`, `primaryPressed`, `surface`, `surfaceMuted`, `text`, `textMuted`, `border`, `focus`, `danger` |
| Navigation colors | `navigationSurface`, `navigationIndicator`, `navigationSelected`, `navigationText`, `navigationShadow` |
| `typography` | `button`, `input`, `fieldLabel`, `fieldHint`, `fieldError`, `navigationLabel` (uses the navigation colors for its foreground) |
| `spacing` | `controlHorizontal`, `controlVertical`, `card`, `fieldGap`, `tabGap` |
| `radii` | `control`, `card`, `navigation` |

Explicit component properties take precedence over theme defaults. For example,
`MpCard(paddingAll: 20, borderRadius: 6, child: ...)` changes just one card.
Buttons accept `enabled: false` or a full boolean binding such as
`enabled: '{{state.ready}}'`. `MpTabBar` accepts two to eight `MpTabItem`s
with optional icons. Give each item an action and bind `selectedIndex` if your
selection lives in state. Tabs and bottom navigation share the same design tokens.

```dart
MpTheme(
  colors: {'primary': '#075E54', 'heroEnd': '#12675F'},
  radii: {'control': 14, 'card': 18},
  spacing: {'controlHorizontal': 16, 'card': 16},
  child: MpContainer(
    paddingAll: 24,
    borderRadius: 22,
    clip: true,
    gradient: const MpLinearGradient(
      colors: ['primary', 'heroEnd'],
      direction: MpGradientDirection.diagonal,
    ),
    shadows: const [MpBoxShadow(blurRadius: 14, offsetY: 6)],
    child: MpText('Studio overview', color: '#FFFFFF', fontSize: 26),
  ),
)
```

Gradients accept two to eight literal colors or theme color names. A surface
can have up to four shadows. Clipping shapes the contents and leaves the
exterior shadow visible. Use an SDK build with this design-system support to
render artifacts that use the new fields and tab nodes.

## Scroll sections and motion

Use `MpScrollSections` as a screen root or inside a bounded part of an
`MpPage`. Ordinary widgets become scrolling sections. Add
`MpPinnedHeader` for content that stays at the top, and `MpSliverList` or
`MpSliverGrid` to render rows or tiles on demand from a full list binding.
Use a different `scrollKey` for each viewport on the same screen. On Back,
the SDK restores the pixel offset of the previous mini-program route.

```dart
MpScrollSections(
  scrollKey: 'menu',
  sections: [
    MpHeading('Lunch menu'),
    MpPinnedHeader(child: categoryBar),
    MpSliverGrid(
      source: '{{state.menu.items}}',
      itemKeyPath: 'id',
      itemExtent: 144,
      columns: 2,
      limit: 200,
      itemTemplate: MpCard(child: MpText('{{item.name}}')),
      empty: MpText('No dishes in this category'),
    ),
  ],
)
```

Place pinned headers and lazy sections directly in `sections`. Give each
dynamic item a stable ID through `itemKeyPath` to keep a mounted row's UI
state when it moves. Use live state for edits that should survive when a row
scrolls out of the viewport. The grid takes a fixed row height and 1–6 columns.
Both lazy sections accept up to 500 items per section, with a default of 100.

`MpAnimatedOpacity` accepts a number from 0 to 1 or a full binding. A zero
target keeps the child's layout space and excludes it from taps, focus, and
accessibility. Wrap changing content in `MpAnimatedSize` to animate layout
changes, such as a cart summary appearing after the first item is added.
Both respect reduced-motion settings and accept durations from 0 to 1000 ms.

## Gestures and transforms

Wrap a component in `MpGesture` to attach long press, left or right swipe,
or a drag completion action. A swipe fires after release when the horizontal
distance reaches `swipeThreshold` (64 logical pixels by default). Otherwise
`onDragEnd` runs if supplied. Use `dragAxis: 'vertical'` for a vertical drag
handle. A vertical drag handle competes with a parent vertical scroll view.

```dart
MpGesture(
  onSwipeLeft: MpState.set('cart.show_remove', true),
  swipeLeftLabel: 'Show remove option',
  child: MpTransform(
    translateX: '{{gesture.delta}}',
    child: MpCard(child: MpText('Vegetable rice')),
  ),
)
```

`gesture.delta` is the signed distance along the drag axis in logical pixels.
It is available inside the gesture's child and to its actions.
`gesture.direction` is `left`, `right`, `up`, or `down` while moving.
On release or cancellation the child returns to its idle transform. To keep
a value after release, write it to live state from `onDragEnd`.

Long press exposes a standard accessibility action. Use `longPressHint`
to describe its result. Name swipe shortcuts with `swipeLeftLabel` and
`swipeRightLabel` so a screen-reader user can invoke the equivalent action.
Accessibility swipe shortcuts supply a direction and zero distance. Offer an
ordinary button for any action that requires a precise drag distance.

`MpTransform` applies uniform scale, clockwise rotation in degrees, then
translation in logical pixels. Rotation and scale use the selected alignment
as the pivot. Each numeric value can bind to gesture or live state. Painting and
hit testing use the transform while layout keeps the original bounds.

## Custom drawing

`MpCanvas` draws lines, rectangles, circles, arcs, and paths made of straight
segments. Coordinate values refer to the declared view size. The runtime scales
the view uniformly to fit its layout bounds and clips paint at the edges.
Leave `width` unset to use the available width, or give it a preferred width.
Use `MpCenter` when placing a smaller canvas in a stretching column.

```dart
MpCanvas(
  width: 140,
  semanticLabel: 'Delivery progress',
  semanticValue: '{{state.order.percent}}%',
  commands: [
    MpDraw.circle(x: 50, y: 50, radius: 40, stroke: '#DCE8E3', strokeWidth: 8),
    MpDraw.arc(
      x: 50,
      y: 50,
      radius: 40,
      startDegrees: -90,
      sweepDegrees: '{{state.order.sweep}}',
      stroke: 'primary',
      strokeWidth: 8,
    ),
  ],
)
```

Coordinates, stroke widths, and angles accept full bindings. Colors accept
hex values, scoped theme names, or full bindings to either. An arc starts at
the right at 0 degrees and positive angles run clockwise. Set the sweep to
270 and the percent to 75 to show three quarters of the ring. A command whose
numeric binding is missing or out of range is omitted until it resolves.
Use `MpGesture` and `MpTransform` around the canvas for interaction.

Commands paint in order. Lines and arcs use stroke. Rectangles, circles, and
closed paths may use fill, stroke, or both. Each canvas allows 64 commands and
512 path points in total, with up to 64 points per path. Use a semantic label
and value for an informative drawing. Omit both for decorative artwork.

## App bars

`MpAppBar(...)` lets mini-program developers own their header's title, leading
control, actions, colors, alignment, sizing, spacing, and elevation. It is a
standalone pure-Dart builder placed with the existing page and column layouts.
Use existing `MpAction`s for toolbar buttons. Uncolored text and icons inherit
toolbar defaults; explicit child styling takes priority.

UI `0.3.0` removes `MpTopBar` without an alias. Rebuild earlier test artifacts
and use SDK `0.7.0`. See the [app bar guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/app_bars.md)
for examples, layout bounds, and host setup.

## Floating action buttons

Standalone `MpFloatingActionButton(...)`, `.small`, `.large`, and `.extended`
builders dispatch existing `MpAction`s. Position them with `MpStack` and
`MpPositioned`. Icons, accessible labels, disabled state, and optional colors
are validated in pure Dart; no rendering framework dependency is added.
Requires SDK `0.6.17` or newer compatible versions. See the
[floating action button guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/floating_action_buttons.md).

## Program Shape

```dart
import 'package:mini_program_ui/mini_program_ui.dart';

final miniProgram = MpProgram(
  screens: <String, MpScreenBuilder>{
    'coupon_home': buildCouponHome,
    'coupon_details': buildCouponDetails,
  },
);
```

The build script is small and deterministic:

```dart
import 'package:mini_program_ui/mini_program_ui.dart';

import '../mp/program.dart';

Future<void> main(List<String> arguments) {
  return writeMpBuildOutput(miniProgram, arguments: arguments);
}
```

## Basic UI

```dart
MpNode buildCouponHome() {
  return MpPage(
    child: MpColumn(
      children: <MpNode>[
        MpAppBar(
          leading: MpIcon('coupon', semanticLabel: 'Coupons'),
          title: MpHeading('Coupon Center'),
          actions: <MpNode>[
            MpIconButton(
              'refresh',
              semanticLabel: 'Refresh coupons',
              onPressed: MpBackend.refresh(requestId: 'coupon-list'),
            ),
          ],
        ),
        MpExpanded(
          child: MpScrollView(
            child: MpColumn(
              children: <MpNode>[
                MpText('Portable rewards for host apps.'),
                MpImage(src: 'https://example.com/reward.png'),
                MpCard(child: MpText('SDK-owned component styling')),
                MpPrimaryButton(
                  label: 'Open details',
                  onPressed: MpNavigation.openScreen('coupon_details'),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
```

Use `MpPage` for new full-screen mini-program screens. It owns the safe area
and avoids legacy outer scroll padding. Keep `MpAppBar` outside the expanded
scrolling body so headers do not move or compress when the keyboard opens.

Configure responsive thresholds once at the screen root. Values are Flutter
logical pixels and may be adjusted for the mini-program's content:

```dart
MpPage(
  breakpoints: const MpResponsiveBreakpoints(
    mediumMinWidth: 600,
    expandedMinWidth: 840,
  ),
  child: MpConstrainedContent(
    maxWidth: 1200,
    child: MpResponsive(
      compact: compactLayout,
      medium: tabletLayout,
      expanded: largeLayout,
    ),
  ),
);
```

Missing medium or expanded variants fall back toward the compact layout. For
collections that only need more columns, prefer one adaptive grid instead of
duplicating the complete screen:

```dart
MpGrid(
  minItemWidth: 180,
  maxColumns: 4,
  spacing: 12,
  children: cards,
);
```

## Date and time selection

Use `MpDateTime.dateField`, `MpDateTime.timeField`, or
`MpDateTime.dateRangeField` with a `stateKey` and `label`. Optional initial
values use `YYYY-MM-DD`, `HH:mm`, or `{start, end}` dates. Fields integrate with
`MpForm`, support required/disabled controls, and preserve selections on cancel.
Authoring stays pure Dart; the host SDK uses Flutter's built-in pickers.
See [date/time fields](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/date_time_selection_fields.md) for complete
examples, date bounds, form names, and state/lifecycle behavior.

## Auth

```dart
MpAuthBuilder(
  loading: MpText('Checking session...'),
  signedOut: MpCard(
    child: MpColumn(
      children: <MpNode>[
        MpText('Sign in to continue.'),
        MpPrimaryButton(
          label: 'Sign in with email',
          onPressed: MpAuth.showEmailAuth(),
        ),
      ],
    ),
  ),
  signedIn: MpCard(
    child: MpColumn(
      children: <MpNode>[
        MpText('Signed in as {{auth.user.email}}'),
        MpSecondaryButton(label: 'Sign out', onPressed: MpAuth.signOut()),
      ],
    ),
  ),
  error: MpText('{{auth.message}}'),
);
```

Auth bindings never expose `idToken`, `refreshToken`, passwords, or backend
secrets.

## Backend Data

```dart
MpBackendBuilder(
  requestId: 'home',
  endpoint: 'home/bootstrap',
  loading: MpText('Loading...'),
  error: MpText('{{backend.home.message}}'),
  child: MpCard(
    child: MpColumn(
      children: <MpNode>[
        MpHeading('{{backend.home.data.title}}'),
        MpText('{{backend.home.data.message}}'),
      ],
    ),
  ),
);
```

## Artifact-Local Data And Visualization

Large immutable lookup data can stay under the mini-program's `assets/`
directory. The runtime validates it, persists it only in the host-approved
`data` cache, and keeps search indexes outside live state.

```dart
MpInitialize(
  actions: <MpAction>[
    MpData.loadJsonAsset(
      id: 'locations',
      asset: 'data/locations.json',
      statusState: 'location.resource_status',
      errorState: 'location.resource_error',
    ),
  ],
  child: MpColumn(
    children: <MpNode>[
      MpSearchField(
        stateKey: 'location.query',
        hint: 'Dhaka',
        onChanged: MpData.search(
          resourceId: 'locations',
          query: '{{state.location.query}}',
          fields: const <String>['name', 'district'],
          itemsPath: 'locations',
          targetState: 'location.results',
        ),
      ),
      MpLineChart(
        source: '{{state.forecast.hourly}}',
        valueField: 'temperature',
        labelField: 'timeLabel',
      ),
    ],
  ),
);
```

JSON data paths are artifact-relative and cannot be remote URLs. Use
`direction: 'horizontal'` with an explicit `height` on `MpListView` or
`MpRepeat` for horizontal collections. `MpRefreshIndicator` is supported
only as a screen root.

## Local Text Editing

Use a state-bound field for local drafts and editors that are not submitted as
a backend form. The SDK keeps its controller synchronized with live state, and
the host's live-state limits still apply.

```dart
MpStateTextField(
  stateKey: 'note.body',
  hint: 'Enter text...',
  maxLength: 4096,
  minLines: 8,
  maxLines: 30,
  keyboardType: 'multiline',
  textInputAction: 'newline',
);
```

Wrap custom visual content with `MpTap` when it needs one semantic action
without adopting button presentation.

## Paged Lists

Use `MpLazy.chunk` when repeated data is large, dynamic, comes from a
Publisher API, and needs pagination or manual Load more:

```dart
MpLazy.chunk(
  id: 'rewards_chunk',
  itemsState: 'rewards.items',
  cursorState: 'rewards.next_cursor',
  hasMoreState: 'rewards.has_more',
  statusState: 'rewards.status',
  cacheKeyPrefix: 'rewards_chunk',
  placeholder: MpText('Loading rewards...'),
  loadingMore: MpText('Loading more...'),
  empty: MpText('No rewards yet.'),
  end: MpText('No more rewards.'),
  error: MpText('Rewards failed to load.'),
  itemTemplate: MpCard(child: MpText('{{item.title}}')),
  initialActions: <MpAction>[
    MpBackend.loadMore(
      requestId: 'rewards',
      endpoint: 'coupons/page',
      limit: 20,
    ),
  ],
  loadMoreActions: <MpAction>[
    MpBackend.loadMore(
      requestId: 'rewards',
      endpoint: 'coupons/page',
      limit: 20,
    ),
  ],
  loadMore: MpSecondaryButton(
    label: 'Load more',
    onPressed: MpLazy.loadMore(id: 'rewards_chunk'),
  ),
);
```

Do not use `MpLazy.chunk` for login pages, small settings pages, static about
pages, single detail pages, payment forms, fixed menus, or small local JSON
lists.

`MpText('Visible rows: {{state.count}}')` updates when `count` changes.
Rendered properties that already accept state bindings subscribe to their
referenced keys automatically. `MpStateBuilder` still provides an explicit
subscription boundary when a whole subtree needs to track a set of keys.

Use `itemKeyPath: 'id'` on `MpRepeat`, `MpLazy.chunk`,
`MpBackendBuilder` with an item template, or `MpPagedBackendBuilder`
to preserve the local state and focus of rows that stay in the collection.
A nested item field such as `meta.id` also works. IDs must be unique nonempty
strings or integers. Missing and duplicate IDs render without reusing a row's
local widget state. A row removed from the collection is disposed, so keep any
data it needs after reinsertion in program state.

`MpPagedBackendBuilder` remains available for direct backend-bound paged
lists:

```dart
MpPagedBackendBuilder(
  requestId: 'rewards',
  endpoint: 'coupons/page',
  limit: 20,
  loading: MpText('Loading rewards...'),
  loadingMore: MpText('Loading more...'),
  empty: MpText('No rewards yet.'),
  end: MpText('No more rewards.'),
  error: MpText('{{backend.rewards.message}}'),
  itemTemplate: MpCard(
    child: MpColumn(
      children: <MpNode>[
        MpHeading('{{item.title}}'),
        MpText('{{item.description}}'),
      ],
    ),
  ),
  loadMore: MpSecondaryButton(
    label: 'Load more',
    onPressed: MpBackend.loadMore(requestId: 'rewards'),
  ),
);
```

Default provider-neutral response shape:

```json
{
  "items": [],
  "nextCursor": null,
  "hasMore": false
}
```

## Navigation

```dart
MpPrimaryButton(
  label: 'Open details',
  onPressed: MpNavigation.openScreen('coupon_details'),
);

MpSecondaryButton(
  label: 'Back',
  onPressed: MpNavigation.popScreen(),
);
```

## Control Flow And Timers

Conditions are strict booleans or full bindings. Countdown state contains the
remaining whole seconds, rounded up.

```dart
MpTimer.countdown(
  duration: const Duration(seconds: 10),
  running: '{{state.screen.running}}',
  restartToken: '{{state.screen.content_id}}',
  remainingState: 'screen.remaining_seconds',
  onComplete: MpAction.ifElse(
    condition: '{{state.screen.can_advance}}',
    thenAction: MpState.set('screen.status', 'advanced'),
    elseAction: MpState.set('screen.status', 'expired'),
  ),
  child: MpCondition(
    condition: '{{state.screen.ready}}',
    whenTrue: MpText('{{state.screen.remaining_seconds}} seconds'),
    whenFalse: MpText('Waiting'),
  ),
);
```

Setting `running` to false pauses the countdown. Changing `restartToken`
resets it to the configured duration. Timers are cancelled when their node is
disposed.

## Current Location

Mini-programs can request one foreground, approximate location through a host
provider. The host must separately accept the request and install the native
provider.

```dart
MpLocation.getCurrent(
  accuracy: 'approximate',
  timeout: const Duration(seconds: 10),
  targetState: 'location.current',
  statusState: 'location.status',
  errorState: 'location.error',
  requestId: 'current-location',
);
```

This API does not support background tracking, continuous updates, or precise
location.

## Camera And Flashlight

Camera capture delegates to the Android system camera. Bounds are optional;
when omitted, the camera's native output size is retained. The host returns an
opaque media reference and metadata rather than a path, URI, or image bytes.

```dart
MpCamera.capturePhoto(
  quality: 95,
  maxWidth: 1920,
  targetState: 'camera.photo',
  statusState: 'camera.status',
  errorState: 'camera.error',
);

MpCamera.cancel(statusState: 'camera.status');

MpFlashlight.toggle(
  targetState: 'flashlight.status',
  errorState: 'flashlight.error',
);
```

Camera and flashlight are separate host permissions. Camera does not provide a
live camera feed, video recording, or arbitrary camera access. A captured
photo can be rendered through the trusted host media provider without exposing
its path or bytes to mini-program state:

```dart
MpImage(
  src: '{{state.camera.photo.mediaRef}}',
  source: MpImageSource.hostMedia,
  alt: 'Captured photo',
);
```

## QR Codes

QR generation is a cross-platform renderer node and requires no host
permission. Scanning requires a trusted host provider, accepted
`permissions.qrScanner` policy, and an explicit user gesture.

```dart
MpQr.generate(
  value: '{{state.share.url}}',
  size: 240,
  errorCorrection: 'medium',
  semanticLabel: 'Share link QR code',
);

MpButton(
  text: 'Scan QR code',
  onPressed: MpQr.scan(
    allowTorch: true,
    timeout: const Duration(seconds: 60),
    targetState: 'qr.result',
    statusState: 'qr.status',
    errorState: 'qr.error',
  ),
);
```

The scan target contains `rawValue`, `format`, `valueType`, and
`scannedAtUtc`. Treat `rawValue` as untrusted text. The runtime never opens a
scanned URL or performs another action automatically.

## System Sharing

System sharing must run from an explicit button or other user gesture. A host
must install a platform provider and accept `permissions.share` for the app.

```dart
MpButton(
  text: 'Share note',
  onPressed: MpShare.open(
    title: 'Share note',
    text: '{{state.note.text}}',
    url: 'https://example.com/notes/42',
    mediaRefs: '{{state.note.mediaRefs}}',
    targetState: 'share.result',
    statusState: 'share.status',
    errorState: 'share.error',
  ),
);
```

`mediaRefs` are opaque temporary resources already owned by the mini-program,
such as delegated camera results. The result is
`{"chooserOpened": true}`; it does not indicate whether the user selected a
target or completed sharing. Native paths, content URIs, and raw bytes are
never accepted.

## Temporary Display Brightness

Use a lifecycle scope around content such as an on-screen QR code. The host
may deny or clamp the request and always owns restoration.

```dart
MpDisplay.brightnessScope(
  level: 1,
  statusState: 'invite.brightness_status',
  errorState: 'invite.brightness_error',
  child: MpQr.generate(
    value: '{{state.invite.url}}',
    size: 240,
    semanticLabel: 'Friend invitation QR code',
  ),
);
```

Do not pair this node with a manual brightness-off action. The SDK releases
the override when the child unmounts or the host leaves the foreground.

## Streamed Audio And Inline Video

Media sources are either immutable artifact assets or relative Publisher API
routes. Arbitrary URLs and device files are rejected. Audio is headless;
video is rendered inline in the authored layout.

```dart
MpAudio.play(
  audioId: 'answer-sound',
  source: MpAudioSource.publisher(endpoint: 'media/answer-sound'),
  cacheMode: 'temporary',
  statusState: 'audio.status',
  errorState: 'audio.error',
);

MpVideoView(
  playerId: 'product-demo',
  source: MpVideoSource.asset('video/product-demo.mp4'),
  poster: 'images/product-poster.webp',
  controls: true,
  onReady: MpState.set('video.ready', true),
  onEnded: MpState.increment('video.completedCount'),
  onError: MpState.set('video.failed', true),
  semanticLabel: 'Product demonstration',
);
```

Use `MpAudio.pause/seek/stop/setVolume/setSpeed/getStatus/release` and
`MpVideo.play/pause/seek/stop/setMuted/setVolume/setSpeed/enterFullscreen/
exitFullscreen/getStatus/release` for explicit controls. Temporary cache is
only a request; host-accepted media and cache policy remains authoritative.

## Publisher File Transfers

File actions use relative routes on the artifact-declared Publisher API. The
host must accept file policy and install a platform transfer provider. Files
are streamed by the host; mini-program state receives only progress and
sanitized result metadata.

```dart
MpFile.upload(
  endpoint: 'files/upload',
  mimeTypes: const <String>['image/*', 'application/pdf'],
  mediaRefs: const <String>['{{state.camera.photo.mediaRef}}'],
  multiple: true,
  metadata: const <String, Object?>{'folderId': 'inbox'},
  progressState: 'files.progress',
  targetState: 'files.uploadResult',
  statusState: 'files.status',
  errorState: 'files.error',
);

MpFile.download(
  endpoint: 'files/download',
  request: const <String, Object?>{'fileId': 'file-1'},
  destination: 'downloads',
  suggestedName: 'report.pdf',
  expectedMimeType: 'application/pdf',
  progressState: 'files.progress',
  targetState: 'files.downloadResult',
);

MpFile.cancel(
  transferId: '{{state.files.progress.transferId}}',
  statusState: 'files.status',
);

MpMedia.release(
  mediaRef: '{{state.camera.photo.mediaRef}}',
  statusState: 'camera.status',
);
```

Upload and download are network operations, not aliases for local pick/save.
The publisher server owns file IDs, folders, ACLs, and business metadata.
When `mediaRefs` is empty, upload opens the platform document picker. When it
is present, the host streams already-owned temporary media. Release media only
after upload succeeds or when the user discards it; host lifecycle cleanup is
the final fallback.

## Security Model

`mini_program_ui` only serializes declarative JSON. It does not execute host
code and it does not contain renderer logic. Runtime validation,
auth sessions, runtime API headers, and bridge dispatch are owned by
`mini_program_sdk`.

## Gallery photo selection

`MpGallery.pickImages(targetState: 'photos', maxImages: 3)` opens a
host-installed native photo picker after a user gesture. Optional
`statusState` and `errorState` bindings report progress. Cancellation keeps the
previous selection; `MpGallery.cancel()` logically cancels an active request.
Use `MpImage(source: MpImageSource.hostMedia, src: '{{state.photos.images.0.mediaRef}}')`
inside `MpStateBuilder(keys: const ['photos'], child: ...)` for a reactive
preview, and `MpMedia.release` when finished. File upload and system sharing
independently require host acceptance. See the
[Android gallery guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/android_gallery_photo_picker.md).

## Microphone voice notes

Use `MpMicrophone.record(targetState: 'voice.note', statusState: 'voice.status')`
from a user gesture. A separate `MpMicrophone.stop()` finalizes the pending
record action; `MpMicrophone.cancel()` discards partial audio and preserves the
previous target. Use `MpAudioSource.hostMedia('{{state.voice.note.mediaRef}}')`
for accepted audio playback and `MpMedia.release` for cleanup. See the
[Android microphone guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/android_microphone_recording.md).

## Clipboard, vibration and phone dialer

Use `MpClipboard.writeText(text: 'booking code')` and
`MpClipboard.readText(targetState: 'paste')` for explicit plain-text copy/paste,
`MpVibration.trigger(effect: MpVibrationEffect.success)` for short system
haptics, and `MpPhone.openDialer(number: '+15550101234')` to open a
user-controlled dialer. These actions require a user gesture, foreground
visibility, a host provider and accepted policy. Clipboard reads require
separate acceptance. See [Android setup and limits](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/android_clipboard_vibration_phone.md).


## Shop location and directions

`MpMaps.openLocation` displays a known shop; `MpMaps.openDirections` opens driving or walking route planning in a host-approved external map app. See the [Android shop location guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/android_shop_location_directions.md) for setup, host acceptance, coordinate systems and provider limits.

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

## Target older hosts

```dart
MpCompatible(
  feature: MpRuntimeFeature.responsiveImage,
  child: MpResponsiveImage.asset('images/hero.png', preferred: MpImageVariant.medium),
  fallback: MpText('Today’s specials'),
)
```

The CLI emits the fallback if the source manifest targets any runtime below
2.1.0. A target starting at 2.1.0 emits the responsive image. Build and
publish separate immutable versions for different targets.
