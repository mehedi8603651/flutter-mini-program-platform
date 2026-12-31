# Mini-Program Authoring

New mini-programs should use the platform-owned Mp JSON engine. Authors write
pure Dart with [widget constructors](milestone-16.md), build deterministic JSON, validate it, then
preview or publish through the same provider-neutral delivery layout used by
all delivery targets.

## Quick Start

Create a new Mp mini-program:

```powershell
cd D:\
miniprogram create first_miniprogram
cd first_miniprogram
miniprogram build
miniprogram validate
miniprogram preview -d chrome
```

The default scaffold writes:

- `manifest.json`
- `mp/program.dart`
- `mp/screens/<id>_home.dart`
- `tool/build_mp.dart`
- `pubspec.yaml`
- `assets/`

The manifest includes:

```json
{
  "screenFormat": "mp",
  "screenSchemaVersion": 1
}
```

Build output is generated under:

```text
mp/.build/screens/<screenId>.json
```

Do not edit `mp/.build` directly. Edit `mp/program.dart` and
`mp/screens/*.dart`, then run `miniprogram build`.

## Mp Source Pattern

Register screens explicitly:

```dart
import 'package:mini_program_ui/mini_program_ui.dart';

import 'screens/coupon_details.dart';
import 'screens/coupon_home.dart';

final miniProgram = MpProgram(
  screens: <String, MpScreenBuilder>{
    'coupon_home': buildCouponHome,
    'coupon_details': buildCouponDetails,
  },
);
```

Author UI with platform components:

```dart
MpNode buildCouponHome() {
  return MpColumn(
    children: <MpNode>[
      MpHeading('Coupon Center'),
      MpText('Portable rewards for every host app.'),
      MpCard(
        child: MpText('Rendered by the SDK Mp renderer.'),
      ),
      MpPrimaryButton(
        label: 'Open details',
        onPressed: MpNavigation.openScreen('coupon_details'),
      ),
    ],
  );
}
```

The SDK owns the visual system. Authors should not write Material, Cupertino,
or host app widgets inside mini-program source.

## Auth

Use publisher-owned email auth through the SDK auth controller:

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

Tokens are never available through bindings. Use safe bindings such as
`{{auth.authenticated}}`, `{{auth.user.uid}}`, and `{{auth.user.email}}`.

## Backend Data

Use `MpBackendBuilder` for one backend response:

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

Use `MpLazy.chunk` for repeated, large, dynamic data that comes from a
Publisher API or database and needs pagination or manual Load more:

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
  itemTemplate: MpCard(
    child: MpColumn(
      children: <MpNode>[
        MpHeading('{{item.title}}'),
        MpText('{{item.description}}'),
      ],
    ),
  ),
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

Use it for product lists, search results, news feeds, comments, reviews,
notifications, messages, order history, file/document lists, activity logs,
marketplace lists, and similar backend-driven repeated data. Do not use it for
login pages, small settings pages, static about pages, single product/profile
details, payment forms, fixed menus, or small local JSON lists.

`MpPagedBackendBuilder` is still supported for direct paged backend lists:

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

Middle-server paginated routes should return:

```json
{
  "items": [],
  "nextCursor": null,
  "hasMore": false
}
```

Runtime errors should return a JSON envelope that the UI can bind into error state:

```json
{
  "errorCode": "validation_failed",
  "message": "Validation failed",
  "traceId": "trace-error"
}
```

## Navigation

Prefer internal mini-program navigation for portable page-to-page flows:

```dart
MpPrimaryButton(
  label: 'Details',
  onPressed: MpNavigation.openScreen('coupon_details'),
);

MpSecondaryButton(
  label: 'Back',
  onPressed: MpNavigation.popScreen(),
);
```

Native host screens should remain behind approved host bridge contracts. Do not
download Dart, JavaScript, or arbitrary expressions.

## Current Location

Use current location only from an explicit user action. Version 1 supports one
approximate foreground snapshot:

```dart
MpLocation.getCurrent(
  accuracy: 'approximate',
  timeout: const Duration(seconds: 10),
  targetState: 'location.current',
  statusState: 'location.status',
  errorState: 'location.error',
);
```

The partner handoff must request `permissions.location`, and the host must both
accept it and install a `MiniProgramLocationProvider`. Always retain a useful
manual or offline fallback when location is denied or unavailable.

## Publisher File Transfers

Use `MpFile.upload`, `MpFile.download`, and `MpFile.cancel` for large files.
Endpoints must be relative paths on the artifact-declared Publisher API. The
host streams bytes outside the JSON connector and writes only progress and
sanitized metadata to live state.

```dart
MpFile.upload(
  endpoint: 'files/upload',
  mimeTypes: const <String>['application/pdf'],
  progressState: 'files.progress',
  targetState: 'files.result',
  errorState: 'files.error',
);

MpFile.download(
  endpoint: 'files/download',
  request: const <String, Object?>{'fileId': 'file-1'},
  destination: 'downloads',
  suggestedName: 'document.pdf',
  progressState: 'files.progress',
  targetState: 'files.result',
);
```

The partner handoff must request `permissions.files`; the host must accept its
directions, MIME types, destinations, and limits and install a platform file
provider. Native paths and content URIs are never available to mini-programs.

## Build, Validate, Publish

Normal flow:

```powershell
miniprogram build
miniprogram validate
miniprogram artifact build
miniprogram artifact verify
```

Static publish writes the public artifact layout:

```text
artifacts/<appId>/latest.json
artifacts/<appId>/catalog.json
artifacts/<appId>/<version>/manifest.json
artifacts/<appId>/<version>/release.json
artifacts/<appId>/<version>/checksums.json
artifacts/<appId>/<version>/screens/<screenId>.json
artifacts/<appId>/<version>/assets/
```

## Practical Guidance

- Keep the default `analytics` capability until the flow needs more.
- Add `auth` only when using `MpAuthBuilder` or auth actions.
- Use Publisher API routes for business data, not static screen JSON.
- Use paged backend lists for large collections.
- Keep images on HTTPS URLs or bundled assets.
- Use `workflow status --json` to confirm `screenFormat: mp`,
  `screenSchemaVersion: 1`, entry readiness, and backend/auth/paged usage.
