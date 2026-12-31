# mini_program_ui

Compose MpStatelessWidget trees with typed fields, buttons and MpRouteTarget. Screen builders now return MpWidget. Use .toNode() when a caller needs a serialized node. See the [Milestone 15 guide](../../docs/milestone-15.md) for local setup and examples. These features require the matching local packages.

Pure-Dart authoring helpers for the Mp JSON mini-program engine.

Builds reject screens above 1 MiB of JSON, 2,000 nodes, 64 levels of nodes or 500 direct children. Use paged data and repeated templates to keep large menus within these limits.

This package intentionally has no Flutter, Stac, Material, Cupertino,
analyzer, or build_runner dependency. Mini-program authors write `Mp.*`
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

## Drawers, sheets, and dialogs

`Mp.drawer.left/right`, `Mp.sheet.bottom/top`, and `Mp.dialog.custom` open
custom content through existing actions. Each namespace provides `close()`;
`Mp.dialog(...)` preserves its existing call syntax and adds optional button
callbacks. Content uses the same pure-Dart nodes, state, and actions.
See the [panel guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/drawers_sheets_dialogs.md).
Requires UI `0.3.2`, SDK `0.7.2`, and contracts `0.3.19` or newer compatible versions.

## Bottom navigation

`Mp.bottomNavigationBar(...)` describes a standalone themed navigation bar
with 2–5 `MpBottomNavigationItem`s. Selection can bind to live state; destinations
run existing actions. It supports selected icons, disabled items, label visibility,
colors, and height. Place it below an expanded content area using existing layouts.
Requires UI `0.3.1` and SDK `0.7.1`; no new dependencies or native setup.
See the [bottom navigation guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/bottom_navigation_bars.md)
for a complete state-preserving section example.

## Mini-program design system

Wrap content in `Mp.theme` to supply scoped colors, typography, spacing, and
corner radii. Put the theme in `Mp.page(child: ...)` for a whole screen, or nest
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
`Mp.card(paddingAll: 20, borderRadius: 6, child: ...)` changes just one card.
Buttons accept `enabled: false` or a full boolean binding such as
`enabled: '{{state.ready}}'`. `Mp.tabBar` accepts two to eight `MpTabItem`s
with optional icons. Give each item an action and bind `selectedIndex` if your
selection lives in state. Tabs and bottom navigation share the same design tokens.

```dart
Mp.theme(
  colors: {'primary': '#075E54', 'heroEnd': '#12675F'},
  radii: {'control': 14, 'card': 18},
  spacing: {'controlHorizontal': 16, 'card': 16},
  child: Mp.container(
    paddingAll: 24,
    borderRadius: 22,
    clip: true,
    gradient: const MpLinearGradient(
      colors: ['primary', 'heroEnd'],
      direction: MpGradientDirection.diagonal,
    ),
    shadows: const [MpBoxShadow(blurRadius: 14, offsetY: 6)],
    child: Mp.text('Studio overview', color: '#FFFFFF', size: 26),
  ),
)
```

Gradients accept two to eight literal colors or theme color names. A surface
can have up to four shadows. Clipping shapes the contents and leaves the
exterior shadow visible. Use an SDK build with this design-system support to
render artifacts that use the new fields and tab nodes.

## Scroll sections and motion

Use `Mp.scrollSections` as a screen root or inside a bounded part of an
`Mp.page`. Ordinary widgets become scrolling sections. Add
`Mp.pinnedHeader` for content that stays at the top, and `Mp.sliverList` or
`Mp.sliverGrid` to render rows or tiles on demand from a full list binding.
Use a different `scrollKey` for each viewport on the same screen. On Back,
the SDK restores the pixel offset of the previous mini-program route.

```dart
Mp.scrollSections(
  scrollKey: 'menu',
  sections: [
    Mp.heading('Lunch menu'),
    Mp.pinnedHeader(child: categoryBar),
    Mp.sliverGrid(
      source: '{{state.menu.items}}',
      itemKeyPath: 'id',
      itemExtent: 144,
      columns: 2,
      limit: 200,
      itemTemplate: Mp.card(child: Mp.text('{{item.name}}')),
      empty: Mp.text('No dishes in this category'),
    ),
  ],
)
```

Place pinned headers and lazy sections directly in `sections`. Give each
dynamic item a stable ID through `itemKeyPath` to keep a mounted row's UI
state when it moves. Use live state for edits that should survive when a row
scrolls out of the viewport. The grid takes a fixed row height and 1–6 columns.
Both lazy sections accept up to 500 items per section, with a default of 100.

`Mp.animatedOpacity` accepts a number from 0 to 1 or a full binding. A zero
target keeps the child's layout space and excludes it from taps, focus, and
accessibility. Wrap changing content in `Mp.animatedSize` to animate layout
changes, such as a cart summary appearing after the first item is added.
Both respect reduced-motion settings and accept durations from 0 to 1000 ms.

## Gestures and transforms

Wrap a component in `Mp.gesture` to attach long press, left or right swipe,
or a drag completion action. A swipe fires after release when the horizontal
distance reaches `swipeThreshold` (64 logical pixels by default). Otherwise
`onDragEnd` runs if supplied. Use `dragAxis: 'vertical'` for a vertical drag
handle. A vertical drag handle competes with a parent vertical scroll view.

```dart
Mp.gesture(
  onSwipeLeft: Mp.state.set('cart.show_remove', true),
  swipeLeftLabel: 'Show remove option',
  child: Mp.transform(
    translateX: '{{gesture.delta}}',
    child: Mp.card(child: Mp.text('Vegetable rice')),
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

`Mp.transform` applies uniform scale, clockwise rotation in degrees, then
translation in logical pixels. Rotation and scale use the selected alignment
as the pivot. Each numeric value can bind to gesture or live state. Painting and
hit testing use the transform while layout keeps the original bounds.

## Custom drawing

`Mp.canvas` draws lines, rectangles, circles, arcs, and paths made of straight
segments. Coordinate values refer to the declared view size. The runtime scales
the view uniformly to fit its layout bounds and clips paint at the edges.
Leave `width` unset to use the available width, or give it a preferred width.
Use `Mp.center` when placing a smaller canvas in a stretching column.

```dart
Mp.canvas(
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
Use `Mp.gesture` and `Mp.transform` around the canvas for interaction.

Commands paint in order. Lines and arcs use stroke. Rectangles, circles, and
closed paths may use fill, stroke, or both. Each canvas allows 64 commands and
512 path points in total, with up to 64 points per path. Use a semantic label
and value for an informative drawing. Omit both for decorative artwork.

## App bars

`Mp.appBar(...)` lets mini-program developers own their header's title, leading
control, actions, colors, alignment, sizing, spacing, and elevation. It is a
standalone pure-Dart builder placed with the existing page and column layouts.
Use existing `MpAction`s for toolbar buttons. Uncolored text and icons inherit
toolbar defaults; explicit child styling takes priority.

UI `0.3.0` removes `Mp.topBar` without an alias. Rebuild earlier test artifacts
and use SDK `0.7.0`. See the [app bar guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/app_bars.md)
for examples, layout bounds, and host setup.

## Floating action buttons

Standalone `Mp.floatingActionButton(...)`, `.small`, `.large`, and `.extended`
builders dispatch existing `MpAction`s. Position them with `Mp.stack` and
`Mp.positioned`. Icons, accessible labels, disabled state, and optional colors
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
  return Mp.page(
    child: Mp.column(
      children: <MpNode>[
        Mp.appBar(
          leading: Mp.icon('coupon', semanticLabel: 'Coupons'),
          title: Mp.heading('Coupon Center'),
          actions: <MpNode>[
            Mp.iconButton(
              'refresh',
              semanticLabel: 'Refresh coupons',
              action: Mp.backend.refresh(requestId: 'coupon-list'),
            ),
          ],
        ),
        Mp.expanded(
          child: Mp.scrollView(
            child: Mp.column(
              children: <MpNode>[
                Mp.text('Portable rewards for host apps.'),
                Mp.image(src: 'https://example.com/reward.png'),
                Mp.card(child: Mp.text('SDK-owned component styling')),
                Mp.primaryButton(
                  label: 'Open details',
                  action: Mp.navigation.openScreen('coupon_details'),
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

Use `Mp.page` for new full-screen mini-program screens. It owns the safe area
and avoids legacy outer scroll padding. Keep `Mp.appBar` outside the expanded
scrolling body so headers do not move or compress when the keyboard opens.

Configure responsive thresholds once at the screen root. Values are Flutter
logical pixels and may be adjusted for the mini-program's content:

```dart
Mp.page(
  breakpoints: const MpResponsiveBreakpoints(
    mediumMinWidth: 600,
    expandedMinWidth: 840,
  ),
  child: Mp.constrainedContent(
    maxWidth: 1200,
    child: Mp.responsive(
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
Mp.grid(
  minItemWidth: 180,
  maxColumns: 4,
  spacing: 12,
  children: cards,
);
```

## Date and time selection

Use `Mp.dateTime.dateField`, `Mp.dateTime.timeField`, or
`Mp.dateTime.dateRangeField` with a `stateKey` and `label`. Optional initial
values use `YYYY-MM-DD`, `HH:mm`, or `{start, end}` dates. Fields integrate with
`Mp.form`, support required/disabled controls, and preserve selections on cancel.
Authoring stays pure Dart; the host SDK uses Flutter's built-in pickers.
See [date/time fields](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/date_time_selection_fields.md) for complete
examples, date bounds, form names, and state/lifecycle behavior.

## Auth

```dart
Mp.authBuilder(
  loading: Mp.text('Checking session...'),
  signedOut: Mp.card(
    child: Mp.column(
      children: <MpNode>[
        Mp.text('Sign in to continue.'),
        Mp.primaryButton(
          label: 'Sign in with email',
          action: Mp.auth.showEmailAuth(),
        ),
      ],
    ),
  ),
  signedIn: Mp.card(
    child: Mp.column(
      children: <MpNode>[
        Mp.text('Signed in as {{auth.user.email}}'),
        Mp.secondaryButton(label: 'Sign out', action: Mp.auth.signOut()),
      ],
    ),
  ),
  error: Mp.text('{{auth.message}}'),
);
```

Auth bindings never expose `idToken`, `refreshToken`, passwords, or backend
secrets.

## Backend Data

```dart
Mp.backendBuilder(
  requestId: 'home',
  endpoint: 'home/bootstrap',
  loading: Mp.text('Loading...'),
  error: Mp.text('{{backend.home.message}}'),
  child: Mp.card(
    child: Mp.column(
      children: <MpNode>[
        Mp.heading('{{backend.home.data.title}}'),
        Mp.text('{{backend.home.data.message}}'),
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
Mp.initialize(
  actions: <MpAction>[
    Mp.data.loadJsonAsset(
      id: 'locations',
      asset: 'data/locations.json',
      statusState: 'location.resource_status',
      errorState: 'location.resource_error',
    ),
  ],
  child: Mp.column(
    children: <MpNode>[
      Mp.searchField(
        stateKey: 'location.query',
        hint: 'Dhaka',
        onChanged: Mp.data.search(
          resourceId: 'locations',
          query: '{{state.location.query}}',
          fields: const <String>['name', 'district'],
          itemsPath: 'locations',
          targetState: 'location.results',
        ),
      ),
      Mp.lineChart(
        source: '{{state.forecast.hourly}}',
        valueField: 'temperature',
        labelField: 'timeLabel',
      ),
    ],
  ),
);
```

JSON data paths are artifact-relative and cannot be remote URLs. Use
`direction: 'horizontal'` with an explicit `height` on `Mp.listView` or
`Mp.repeat` for horizontal collections. `Mp.refreshIndicator` is supported
only as a screen root.

## Local Text Editing

Use a state-bound field for local drafts and editors that are not submitted as
a backend form. The SDK keeps its controller synchronized with live state, and
the host's live-state limits still apply.

```dart
Mp.stateTextField(
  stateKey: 'note.body',
  hint: 'Enter text...',
  maxLength: 4096,
  minLines: 8,
  maxLines: 30,
  keyboardType: 'multiline',
  textInputAction: 'newline',
);
```

Wrap custom visual content with `Mp.tap` when it needs one semantic action
without adopting button presentation.

## Paged Lists

Use `Mp.lazy.chunk` when repeated data is large, dynamic, comes from a
Publisher API, and needs pagination or manual Load more:

```dart
Mp.lazy.chunk(
  id: 'rewards_chunk',
  itemsState: 'rewards.items',
  cursorState: 'rewards.next_cursor',
  hasMoreState: 'rewards.has_more',
  statusState: 'rewards.status',
  cacheKeyPrefix: 'rewards_chunk',
  placeholder: Mp.text('Loading rewards...'),
  loadingMore: Mp.text('Loading more...'),
  empty: Mp.text('No rewards yet.'),
  end: Mp.text('No more rewards.'),
  error: Mp.text('Rewards failed to load.'),
  itemTemplate: Mp.card(child: Mp.text('{{item.title}}')),
  initialActions: <MpAction>[
    Mp.backend.loadMore(
      requestId: 'rewards',
      endpoint: 'coupons/page',
      limit: 20,
    ),
  ],
  loadMoreActions: <MpAction>[
    Mp.backend.loadMore(
      requestId: 'rewards',
      endpoint: 'coupons/page',
      limit: 20,
    ),
  ],
  loadMore: Mp.secondaryButton(
    label: 'Load more',
    action: Mp.lazy.loadMore(id: 'rewards_chunk'),
  ),
);
```

Do not use `Mp.lazy.chunk` for login pages, small settings pages, static about
pages, single detail pages, payment forms, fixed menus, or small local JSON
lists.

`Mp.text('Visible rows: {{state.count}}')` updates when `count` changes.
Rendered properties that already accept state bindings subscribe to their
referenced keys automatically. `Mp.stateBuilder` still provides an explicit
subscription boundary when a whole subtree needs to track a set of keys.

Use `itemKeyPath: 'id'` on `Mp.repeat`, `Mp.lazy.chunk`,
`Mp.backendBuilder` with an item template, or `Mp.pagedBackendBuilder`
to preserve the local state and focus of rows that stay in the collection.
A nested item field such as `meta.id` also works. IDs must be unique nonempty
strings or integers. Missing and duplicate IDs render without reusing a row's
local widget state. A row removed from the collection is disposed, so keep any
data it needs after reinsertion in program state.

`Mp.pagedBackendBuilder` remains available for direct backend-bound paged
lists:

```dart
Mp.pagedBackendBuilder(
  requestId: 'rewards',
  endpoint: 'coupons/page',
  limit: 20,
  loading: Mp.text('Loading rewards...'),
  loadingMore: Mp.text('Loading more...'),
  empty: Mp.text('No rewards yet.'),
  end: Mp.text('No more rewards.'),
  error: Mp.text('{{backend.rewards.message}}'),
  itemTemplate: Mp.card(
    child: Mp.column(
      children: <MpNode>[
        Mp.heading('{{item.title}}'),
        Mp.text('{{item.description}}'),
      ],
    ),
  ),
  loadMore: Mp.secondaryButton(
    label: 'Load more',
    action: Mp.backend.loadMore(requestId: 'rewards'),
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
Mp.primaryButton(
  label: 'Open details',
  action: Mp.navigation.openScreen('coupon_details'),
);

Mp.secondaryButton(
  label: 'Back',
  action: Mp.navigation.popScreen(),
);
```

## Control Flow And Timers

Conditions are strict booleans or full bindings. Countdown state contains the
remaining whole seconds, rounded up.

```dart
Mp.timer.countdown(
  duration: const Duration(seconds: 10),
  running: '{{state.screen.running}}',
  restartToken: '{{state.screen.content_id}}',
  remainingState: 'screen.remaining_seconds',
  onComplete: Mp.action.ifElse(
    condition: '{{state.screen.can_advance}}',
    thenAction: Mp.state.set('screen.status', 'advanced'),
    elseAction: Mp.state.set('screen.status', 'expired'),
  ),
  child: Mp.condition(
    condition: '{{state.screen.ready}}',
    whenTrue: Mp.text('{{state.screen.remaining_seconds}} seconds'),
    whenFalse: Mp.text('Waiting'),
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
Mp.location.getCurrent(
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
Mp.camera.capturePhoto(
  quality: 95,
  maxWidth: 1920,
  targetState: 'camera.photo',
  statusState: 'camera.status',
  errorState: 'camera.error',
);

Mp.camera.cancel(statusState: 'camera.status');

Mp.flashlight.toggle(
  targetState: 'flashlight.status',
  errorState: 'flashlight.error',
);
```

Camera and flashlight are separate host permissions. Camera does not provide a
live camera feed, video recording, or arbitrary camera access. A captured
photo can be rendered through the trusted host media provider without exposing
its path or bytes to mini-program state:

```dart
Mp.image(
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
Mp.qr.generate(
  value: '{{state.share.url}}',
  size: 240,
  errorCorrection: 'medium',
  semanticLabel: 'Share link QR code',
);

Mp.button(
  text: 'Scan QR code',
  action: Mp.qr.scan(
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
Mp.button(
  text: 'Share note',
  action: Mp.share.open(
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
Mp.display.brightnessScope(
  level: 1,
  statusState: 'invite.brightness_status',
  errorState: 'invite.brightness_error',
  child: Mp.qr.generate(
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
Mp.audio.play(
  audioId: 'answer-sound',
  source: MpAudioSource.publisher(endpoint: 'media/answer-sound'),
  cacheMode: 'temporary',
  statusState: 'audio.status',
  errorState: 'audio.error',
);

Mp.videoView(
  playerId: 'product-demo',
  source: MpVideoSource.asset('video/product-demo.mp4'),
  poster: 'images/product-poster.webp',
  controls: true,
  onReady: Mp.state.set('video.ready', true),
  onEnded: Mp.state.increment('video.completedCount'),
  onError: Mp.state.set('video.failed', true),
  semanticLabel: 'Product demonstration',
);
```

Use `Mp.audio.pause/seek/stop/setVolume/setSpeed/getStatus/release` and
`Mp.video.play/pause/seek/stop/setMuted/setVolume/setSpeed/enterFullscreen/
exitFullscreen/getStatus/release` for explicit controls. Temporary cache is
only a request; host-accepted media and cache policy remains authoritative.

## Publisher File Transfers

File actions use relative routes on the artifact-declared Publisher API. The
host must accept file policy and install a platform transfer provider. Files
are streamed by the host; mini-program state receives only progress and
sanitized result metadata.

```dart
Mp.file.upload(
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

Mp.file.download(
  endpoint: 'files/download',
  request: const <String, Object?>{'fileId': 'file-1'},
  destination: 'downloads',
  suggestedName: 'report.pdf',
  expectedMimeType: 'application/pdf',
  progressState: 'files.progress',
  targetState: 'files.downloadResult',
);

Mp.file.cancel(
  transferId: '{{state.files.progress.transferId}}',
  statusState: 'files.status',
);

Mp.media.release(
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

`Mp.gallery.pickImages(targetState: 'photos', maxImages: 3)` opens a
host-installed native photo picker after a user gesture. Optional
`statusState` and `errorState` bindings report progress. Cancellation keeps the
previous selection; `Mp.gallery.cancel()` logically cancels an active request.
Use `Mp.image(source: MpImageSource.hostMedia, src: '{{state.photos.images.0.mediaRef}}')`
inside `Mp.stateBuilder(keys: const ['photos'], child: ...)` for a reactive
preview, and `Mp.media.release` when finished. File upload and system sharing
independently require host acceptance. See the
[Android gallery guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/android_gallery_photo_picker.md).

## Microphone voice notes

Use `Mp.microphone.record(targetState: 'voice.note', statusState: 'voice.status')`
from a user gesture. A separate `Mp.microphone.stop()` finalizes the pending
record action; `Mp.microphone.cancel()` discards partial audio and preserves the
previous target. Use `MpAudioSource.hostMedia('{{state.voice.note.mediaRef}}')`
for accepted audio playback and `Mp.media.release` for cleanup. See the
[Android microphone guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/android_microphone_recording.md).

## Clipboard, vibration and phone dialer

Use `Mp.clipboard.writeText(text: 'booking code')` and
`Mp.clipboard.readText(targetState: 'paste')` for explicit plain-text copy/paste,
`Mp.vibration.trigger(effect: MpVibrationEffect.success)` for short system
haptics, and `Mp.phone.openDialer(number: '+15550101234')` to open a
user-controlled dialer. These actions require a user gesture, foreground
visibility, a host provider and accepted policy. Clipboard reads require
separate acceptance. See [Android setup and limits](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/android_clipboard_vibration_phone.md).


## Shop location and directions

`Mp.maps.openLocation` displays a known shop; `Mp.maps.openDirections` opens driving or walking route planning in a host-approved external map app. See the [Android shop location guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/android_shop_location_directions.md) for setup, host acceptance, coordinate systems and provider limits.

## Optional Android Bluetooth BLE

Available with UI `0.3.3`, SDK `0.7.3`, contracts `0.3.20`, and tooling `0.7.21`.

Foreground BLE scanning, connection, GATT read/write, and latest-value notifications
use pure-Dart `Mp.bluetooth` actions and a host-installed native Android adapter.
The adapter needs no dedicated Bluetooth library. Hosts independently accept
service access, writes, and scan/value limits. See the [BLE setup and lifecycle guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/android_bluetooth_ble.md).

## Optional foreground NFC

Available with UI `0.3.3`, SDK `0.7.3`, contracts `0.3.20`, and tooling `0.7.21`.

Pure-Dart `Mp.nfc` actions read bounded standard NDEF Text and HTTPS URI records
through an optional native Android adapter. Hosts accept access and limits per
mini-program; task switches cancel reading while retaining UI state. Install with
`miniprogram host capability init nfc --platform android`. See the [NFC guide](https://github.com/mehedi8603651/flutter-mini-program-platform/blob/main/docs/android_nfc_ndef.md).
