# Runtime compatibility and resilience

A package update changes the Dart code in the host. The public runtime version
describes the JSON features it implements. A publisher release has its own
immutable version. The document schema identifies how screens are parsed.
Do not copy a pub package version into a manifest's `sdkVersionRange`.

## Publisher workflow

Use `MpRuntime.current` as the default host runtime (currently 2.1.0). For a
schema 2 screen declare a range such as `>=2.0.0 <3.0.0`. A narrower range
such as `>=2.5.0 <3.0.0` is valid but excludes today's runtime. The compiler
checks every screen, detects registered widgets, properties and actions, and
intersects their runtime floor with the publisher range. A disjoint range
fails the build. Preview and immutable release manifests use the narrowed
range. The source manifest stays untouched.

The compatibility table lives in `mini_program_contracts/lib/runtime_compatibility.dart`.
Schema 1 is the baseline. Schema 2 and named routes require 2.0.0.
Responsive image maps require 2.1.0. Register new wire features in this
table when adding them, including action prefixes or property names as
appropriate. The scanner cannot infer introduction dates for unknown future
extensions or validate an arbitrary native provider. Keep required host
permissions in the manifest and declare optional renderers when needed.

To keep the original minimum, use a build-time alternative.

```dart
MpCompatible(
  feature: MpRuntimeFeature.responsiveImage,
  child: MpResponsiveImage.asset(
    'images/hero.png',
    preferred: MpImageVariant.medium,
  ),
  fallback: MpText('Today’s specials'),
)
```

A target range including 2.0.0 emits the fallback. A target starting at
2.1.0 emits the image. Only the selected subtree enters the artifact and
only that branch requests image processing. Publish separate immutable
versions to serve different outputs. Direct JSON export skips the CLI step.
A fallback is presentation only. It cannot grant a capability or relax
host policy. Schema 1 presentation aliases include text/heading
`text → data`, `fontSize → size`, button `title → label`, and
`ui.toast` `text → message`. Ambiguous aliases fail normal validation.
Schema 2 stays strict. An adapter never overrides an explicit upper bound.

## Host rollout

Pass a new immutable policy instance on changes. Use the same runtime,
capability registry, feature evaluator and policy in discovery and launch.

```dart
final policy = MiniProgramCompatibilityPolicy(
  maintenance: const {'travel'},
  removed: const {'retired_shop'},
  revoked: const {'food': {'1.0.0'}},
  approvedFallbacks: const {'food': {'1.2.0', '1.4.0'}},
  onUpdate: (id) => openHostStorePage(),
  onClose: (id) => closeMiniApp(id),
);
final launch = MiniProgramLaunchPolicy(compatibility: policy);
```

Supply `launchPolicy: launch` to `MiniProgramPage` or `MiniProgramHost`.
Use host-owned callbacks for trusted store navigation and closing embedded
panels. When a host does not provide an update callback the SDK never opens
a store link. Back uses the surrounding navigator when possible.
`MiniProgramHost.errorBuilder` still overrides the default safe view.
Use the logger for diagnostics. Never show raw publisher messages, stack
traces, URLs or permission names to users.

For list badges pass `compatibility: policy`, `sdkVersion: runtime.sdkVersion`,
`capabilityRegistry: runtime.capabilityRegistry` and
`featureFlagEvaluator: runtime.featureFlagEvaluator` to
`MiniProgramDiscoveryResolver.resolve` with the existing source and caches.
Inspect `canOpen`, `badgeLabel` and `availability`. Omitting runtime and
registry preserves the earlier transport-only discovery mode. A list check
cannot prove that every later screen or network operation will succeed.

Maintenance and removal block access before a launch request. Revocations
also apply to cached UI. The SDK tries the latest manifest first and only
consults the same endpoint's catalog on compatibility failure when the host
explicitly approves older versions. It checks up to eight approved stable
versions newest first. A pinned request, invalid identity, invalid range,
revoked current release or malformed catalog cannot authorize a downgrade.
The chosen manifest must pass host validation and exact ID/version checks.
A selected older version never replaces the cached latest manifest.
Custom sources implement `MiniProgramReleaseSource` to participate.
Refresh host policy when withdrawing a version. Removing it from a server
alone cannot invalidate an offline device's cache.

## Pre-release audit

Run against a downloaded static site root catalog with an `apps` array
or an individual `artifacts/<appId>/catalog.json`. Keep all referenced
artifact directories beside the catalog in their original layout.

```sh
miniprogram host compatibility check --runtime 2.1.0 --catalog catalog.json --capability render.latex
miniprogram host compatibility check --runtime 3.0.0 --catalog catalog.json --approve food@1.4.0 --revoke food@1.0.0 --maintenance travel --disabled-flag beta --json
```

The command checks artifact integrity, screen identity, registered feature
requirements, version ranges, declared capabilities and disabled flags.
It assumes no capabilities unless provided. Results distinguish compatible,
legacy schema, approved fallback and blocked apps. Exit 1 means at least
one app was blocked. Invalid arguments use the CLI usage error.
Run this check before widening rollout and run device tests for actual native
providers, rendering, network failure, back navigation and checkout flows.
