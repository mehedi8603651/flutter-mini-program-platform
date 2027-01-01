# Flutter Mini-Program Platform Guide

This file is the persistent repository guide for maintainers and coding agents. Read it before changing code. It explains the architecture, source ownership, important paths, generated files, workflows, tests, security boundaries, release conventions, and unfinished work.

## Project Purpose

This repository provides a provider-neutral Flutter mini-program platform. A mini-program is authored in Dart with `mini_program_ui`, compiled into static JSON screens and assets, and rendered by a host Flutter app through `mini_program_sdk`.

The primary delivery model is:

```text
Mini-program Dart source
  -> miniprogram build
  -> static manifest, screens, and assets
  -> miniprogram artifact build
  -> immutable artifacts/<appId>/<version>/ bundle
  -> any public static storage
  -> host opens appId + artifactBaseUrl
  -> SDK validates and renders the JSON UI
```

A mini-program may optionally call its publisher's HTTPS middle-server at runtime. The static artifact host and runtime API are separate systems. The Flutter host must not become a proxy for publisher business logic.

## Current Package Set

These versions are the repository's current development/release line. Check each `pubspec.yaml` before publishing because this section can become stale after a version bump.

| Package | Current version | Role |
| --- | ---: | --- |
| `mini_program_contracts` | `0.3.23` | Shared wire models, action names, errors, capabilities, and manifest contracts |
| `mini_program_ui` | `0.4.0` | Pure-Dart authoring API that serializes UI and actions to JSON |
| `mini_program_sdk` | `0.8.3` | Flutter host runtime, renderer, state, cache, loading, and host integration |
| `mini_program_tooling` | `0.8.0` | `miniprogram` CLI, generators, validation, artifacts, preview, and host import |
| `mini_program_vscode` | `0.5.0` | VS Code workflows that invoke the CLI |

Dependency direction:

```text
mini_program_contracts
  <- mini_program_ui
  <- mini_program_sdk
  <- mini_program_tooling

mini_program_vscode -> invokes mini_program_tooling through the CLI
mini-program projects -> depend on mini_program_ui
host applications -> depend on mini_program_sdk
```

Do not make `mini_program_ui` depend on Flutter. It must remain usable by plain Dart build scripts.

## Architecture Rules

These are system invariants, not preferences:

1. A host opens a static mini-program using only `appId + artifactBaseUrl`.
2. Static mini-program artifacts are public, untrusted UI bundles. Never place secrets in them.
3. Runtime API configuration is optional and belongs to mini-program runtime actions.
4. Publisher middle-servers own authentication, databases, payments, files, secrets, external APIs, admin logic, and business rules.
5. Runtime API actions may call only the validated artifact-declared publisher middle-server URL after host acceptance.
6. `mini_program_ui` stays pure Dart.
7. SDK runtime and tooling remain provider-neutral. Provider examples belong in docs or example backends.
8. The host owns accepted permissions, cache policy, live-state limits, capabilities, and static artifact endpoint configuration.
9. A mini-program may declare one Publisher API in root `publisher_backend.json`; the host may enable or deny it but does not override its URL.
10. A publisher request is never runtime authority. Runtime uses host-accepted policy only.
11. Published version directories are immutable. A changed release gets a new version.
12. Mini-program JSON is strictly validated before rendering or dispatching actions.
13. Session, token, password, login data, and other sensitive host storage are never exposed as mini-program cache buckets.
14. Device location is an optional host capability: a mini-program may request
    one-time approximate foreground access, but runtime authority comes only
    from host-accepted policy and a host-installed provider.
15. File uploads and downloads are optional streaming host capabilities. They
    may use only relative routes on the accepted artifact Publisher API and
    must never expose native paths, content URIs, or raw file bytes to state.
16. Temporary host media uses opaque app-owned references. Preview bytes stay
    inside the trusted renderer, uploads revalidate ownership, and explicit or
    lifecycle release removes the native resource.
17. Camera and flashlight are separate optional host capabilities. Camera may
    delegate still-photo capture to the system camera and expose only opaque
    metadata; flashlight ownership is app-scoped and must be released when the
    mini-program leaves the foreground.
18. QR generation is local rendering. QR scanning is a separate optional host
    capability that requires accepted policy and an explicit user gesture;
    scan values remain inert and scanner-local torch state is not shared with
    the standalone flashlight capability.
19. Audio and video playback may resolve only artifact-relative assets or
    relative routes on the accepted Publisher API. Audio may also use an
    app-owned opaque host-media reference after ownership revalidation. Media
    URLs, authorization headers, native paths, and buffered bytes must never enter mini-program
    state; playback sessions and temporary cache ownership are app-scoped. The
    host independently accepts each media kind and owns playback, buffering,
    audio focus, foreground lifecycle, fullscreen, and cache enforcement.
20. System sharing is an optional host capability invoked only by an explicit
    user gesture. Mini-programs may provide bounded text, one absolute HTTPS
    URL, and app-owned opaque media references. The host owns accepted content
    types and limits; native paths, content URIs, bytes, and claims that the
    user completed sharing never enter mini-program state.
21. Temporary display brightness is an optional host capability owned by a
    mounted mini-program subtree. The host clamps the requested level and must
    restore normal system-controlled brightness on unmount, backgrounding,
    app changes, and host disposal; it never writes global brightness settings.

22. Gallery photo selection is an optional gesture-gated host capability.
    Only accepted host count/byte limits authorize it. Selected images are
    imported into private temporary storage and expose opaque app-owned media
    references only. Picker-induced activity pauses must not cancel selection;
    disposal, app changes, cancellation, and stale completion clean new resources.

23. Microphone recording is an optional gesture-gated foreground capability.
    Host-accepted duration/byte limits and a host provider authorize capture.
    Backgrounding finalizes audio; cancellation, disposal, app changes, stale
    completion, and rejected state updates clean partial/new recordings.
    Permission-dialog inactivity must not cancel recording. Results contain
    opaque app-owned AAC/M4A metadata only; no native paths, URIs, or bytes.

24. Clipboard reads and writes are separate optional host permissions and
    require an explicit foreground user gesture. Only bounded plain text crosses
    the runtime boundary; no URI/Intent coercion, monitoring, or history access.
25. Vibration uses short Android system haptics that honor device settings;
    arbitrary durations and repeating patterns are unavailable.
26. Phone support opens a user-controlled system dialer with an ordinary number.
    Never place calls directly or request CALL_PHONE; reject schemes, USSD/MMI,
    pauses, extensions, and control characters at every boundary.
27. External shop maps and directions require a foreground user gesture and
    host-accepted operation policy. Mini-programs supply bounded coordinates,
    coordinate system, name, and address; the host chooses compatible installed
    map apps and encodes native links. Preserve the calling Activity and state,
    never request device location or treat an accepted launch as a completed route.

28. Bluetooth BLE central access is an optional foreground host capability.
    Host-accepted service/operation/scan/value limits authorize access; writes
    require separate acceptance. Only app/session-owned opaque device handles,
    bounded UUID metadata, and hex values cross the boundary. Native adapters
    serialize GATT work and enforce ownership across engines/tasks. Hidden or
    disposed owners release scans, connections, and notifications without
    clearing the mini-program's UI state. Permission-dialog inactivity is not
    backgrounding. No background BLE, Classic Bluetooth, or automatic reconnect.

29. NFC NDEF reading is an optional gesture-gated foreground host capability.
    Accepted record types, duration/count/byte limits and a host provider authorize
    each one-shot read. Only bounded text and inert HTTPS URI records cross the
    boundary. Native tags, UIDs, raw bytes, Intents and platform errors stay native.
    Process-wide ownership isolates engines/tasks; hiding, Activity pauses and
    disposal cancel I/O without clearing UI state. Writes, raw commands, card
    emulation and background tag dispatch are outside this capability.

30. Foreground AI interaction is an optional host-owned semantics boundary.
    Observe only current rendered mini-program UI and owned SDK popup routes;
    never export hidden state, passwords, host UI, raw action JSON or backend
    credentials. Commands require a live session/revision and cannot manufacture
    a native user gesture. Hosts own their authenticated AI server and model;
    no provider client, network service or API key belongs in the SDK/artifact.

31. LaTeX typesetting uses an optional Flutter host renderer. The core SDK and
    pure-Dart authoring package have no KaTeX dependency. A host advertises
    `render.latex` when it installs a renderer. Authors can declare it as
    required in the mini-program manifest.

32. Android and iOS share the Dart runtime, renderer, state, routing, cache,
    validation, and capability contracts. Host providers remain platform-owned.
    `MiniProgramPlatform.current()` may identify the Flutter host for provider
    selection, but platform identity never grants a capability. Hosts must
    still register accepted capabilities through `CapabilityRegistry`.

33. Runtime resource budgets estimate SDK-managed retained bytes. They do not
    represent total process RSS and must not be described as a guarantee that
    larger applications have no device impact. Hosts may use
    `MiniProgramResources` to bound caches, queued work, and opted-in hidden
    page retention.

34. Background work must be generation-safe and owner-scoped. Large JSON
    decoding and data searches may use the bounded worker lane, while web uses
    its main isolate. Stale completions must not replace cleared resources or
    newer UI.

35. Explicitly bounded vertical lists and repeats should use lazy delegates.
    Unbounded nested lists retain their existing non-scrolling behavior. Image
    work must honor foreground lifecycle and host image policy, and any decoded
    image eviction must target only its own Flutter cache entry.

36. Camera capture, QR scanning, and standalone flashlight share an exclusive
    reservation across host widgets in one Dart isolate. Android also enforces
    ownership across engines in the same process. A capability must reserve it before
    native work, release only its own reservation, and discard late results
    after cancellation, hiding, app changes, or disposal. QR scanner torch
    state remains scanner-local and external flashlight state must never be
    adopted or turned off by SDK cleanup.

37. A microphone reservation pauses managed playback before capture. Recording
    completion never automatically resumes a player. Invalidate deferred starts
    and callbacks on surface loss, provider replacement, or disposal. Preserve
    legitimate delegated activity results through transient OS pauses.

39. Foreground realtime channels use only the accepted Publisher API HTTPS origin, converted to WSS with an artifact-relative path. Host policy controls endpoints, send events, frame size, rates, attempts and channel count. WebSocket frames are bounded inert JSON and may update only validated state paths. Lifecycle cleanup closes sockets and invalidates stale generations. This capability is a data transport and does not provide WebRTC media. See docs/realtime.md.

38. Generated Android adapters share the permission queue in
    `MiniProgramNativeSetup.kt`. Use request-specific callback identity and
    release only resources owned by the request. Preserve host policy and
    customized adapters during upgrades. See `docs/native-capability-safety.md`.

## Repository Map

The trees below list maintained source and important generated boundaries. Flutter platform boilerplate (`android/`, `ios/`, `web/`, and similar generated runner files), package build output, and repetitive test fixtures are grouped instead of listing every generated file.

### Root

```text
flutter-mini-program-platform/
|-- AGENTS.md                                  # This architecture and maintenance guide; keep it current
|-- README.md                                  # Public project overview and primary quick commands
|-- LICENSE                                    # Repository license
|-- .gitignore                                 # Ignores Dart/Flutter output, logs, secrets, and local CLI state
|-- .github/
|   `-- workflows/
|       `-- repo-smoke.yml                     # Windows CI: delivery, backend, SDK, and reference-host smoke tests
|-- packages/                                  # Publishable contracts, authoring, runtime, tooling, and editor packages
|-- mini_programs/                             # In-repo example mini-program source projects
|-- hosts/                                     # Reference Flutter host applications
|-- backend/                                   # Reference local delivery and secure API implementations
|-- docs/                                      # Architecture, authoring, embedding, and end-to-end guides
|-- tools/                                     # PowerShell wrappers, validation, synchronization, and release checks
|-- emulator.flutter_emulator.log              # Local ignored emulator log; not project source
`-- firebase-debug.log                         # Local ignored Firebase log; not project source
```

### `packages/mini_program_contracts`

The contracts package defines the stable data crossing package, process, and network boundaries. Add a contract here when both producers and consumers must agree on the same serialized value.

```text
packages/mini_program_contracts/
|-- lib/
|   |-- mini_program_contracts.dart             # Public export barrel; public contracts must be exported here
|   |-- action_names.dart                       # Canonical action type strings shared by UI, SDK, and validators
|   |-- action_payloads.dart                    # Typed action payload models
|   |-- action_payloads.freezed.dart            # Generated immutable-model code; never edit manually
|   |-- action_payloads.g.dart                  # Generated JSON code; never edit manually
|   |-- host_actions.dart                       # Host action request/result wire models
|   |-- host_actions.freezed.dart               # Generated immutable-model code; never edit manually
|   |-- host_actions.g.dart                     # Generated JSON code; never edit manually
|   |-- manifest.dart                           # Mini-program manifest and delivery metadata models
|   |-- manifest.freezed.dart                   # Generated manifest model code; never edit manually
|   |-- manifest.g.dart                         # Generated manifest JSON code; never edit manually
|   |-- sdk_version.dart                        # SDK version/range compatibility models
|   |-- sdk_version.freezed.dart                # Generated version model code; never edit manually
|   |-- sdk_version.g.dart                      # Generated version JSON code; never edit manually
|   |-- capability.dart                         # Host capability names and capability contracts
|   |-- error_codes.dart                        # Stable machine-readable error codes used across layers
|   |-- mini_program_location.dart              # Approximate one-time location enums and JSON-safe result contract
|   |-- mini_program_file.dart                  # File-transfer progress, direction, and status contracts
|   |-- mini_program_camera.dart                # Opaque delegated-camera photo result contract
|   |-- mini_program_flashlight.dart            # JSON-safe flashlight availability and enabled status
|   |-- mini_program_qr.dart                    # Inert, bounded QR scan result metadata
|   |-- mini_program_playback.dart              # Playback kind, status, and bounded session snapshot
|   |-- mini_program_microphone.dart            # Bounded opaque AAC/M4A recording metadata
|   |-- mini_program_share.dart                 # System chooser-opened result contract
|   |-- mini_program_interaction.dart           # Bounded foreground UI snapshots, commands, and acknowledgements
|   |-- feature_flags.dart                      # Feature flag contract and identifiers
|   |-- mini_program_navigation_actions.dart    # Navigation action contracts
|   |-- publisher_backend_contract.dart         # Optional publisher HTTPS API request/response contract
|   `-- screen_format.dart                      # Static screen document format/version contract
|-- test/                                       # Contract serialization, equality, compatibility, and error tests
|-- pubspec.yaml                                # Dart dependencies and package version
|-- CHANGELOG.md                                # Published and pending contract changes
|-- README.md                                   # Package-facing contract documentation
`-- analysis_options.yaml                       # Package analyzer configuration
```

Regenerate Freezed/JSON files from this package directory after changing annotated models:

```powershell
dart run build_runner build --delete-conflicting-outputs
```

### `packages/mini_program_ui`

The UI package is the publisher-facing pure-Dart authoring DSL. It creates deterministic JSON; it does not render Flutter widgets.

```text
packages/mini_program_ui/
|-- lib/
|   |-- mini_program_ui.dart                    # Only supported public import for mini-program authors
|   `-- src/
|       |-- mp.dart                             # Public widget constructors and feature exports
|       |-- core/                               # Feature-independent serializable values and validation primitives
|       |   |-- mp_action.dart                  # Action descriptors, composition and toast
|       |   |-- mp_node.dart                    # Serializable widget-node descriptor
|       |   |-- mp_json.dart                    # Deterministic JSON normalization
|       |   |-- authoring_validation.dart       # Shared strings, keys, paths, and collection validation
|       |   |-- binding_validation.dart         # Full-binding syntax recognition
|       |   `-- value_normalization.dart        # Shared range, duration, enum, and finite-number normalization
|       |-- program/                            # Screen registry, schema, and deterministic build output
|       |   |-- mp_program.dart                 # Program and screen-document assembly
|       |   |-- mp_build_output.dart            # Development screen JSON writer
|       |   `-- mp_schema.dart                  # Authoring schema constants and screen ID validation
|       |-- features/                           # Node/action implementations grouped by behavior
|       |   |-- shared/                         # Presentation-only colors, icons, spacing, and style validation
|       |   |-- layout/                         # Page breakpoints, responsive variants, width constraints, and core layout nodes
|       |   |-- content/                        # Text, display, image nodes, and image models
|       |   |-- collections/                    # List, repeat, grid, and wrap nodes
|       |   |-- controls/                       # Buttons, list tiles, dropdowns, checkbox, and radio nodes
|       |   |-- forms/                          # Inputs, forms, submit nodes, and `MpOption`
|       |   |-- charts/                         # Line-chart authoring
|       |   |-- lifecycle/                      # Initialize, condition, scopes, refresh, and countdown
|       |   |-- display/                        # Lifecycle-owned temporary host-window brightness
|       |   |-- state/                          # Memory-state actions
|       |   |-- math/                           # Restricted math actions
|       |   |-- cache/                          # Host-managed cache actions
|       |   |-- data/                           # Artifact JSON loading and ranked search actions
|       |   |-- location/                       # Host-controlled current-location action
|       |   |-- file/                           # Publisher API upload, download, and cancellation actions
|       |   |-- camera/                         # Delegated system-camera capture and cancellation actions
|       |   |-- microphone/                     # Foreground recording, stop, and cancellation actions
|       |   |-- flashlight/                     # Foreground flashlight control and status actions
|       |   |-- media/                          # Temporary host-media release actions
|       |   |-- qr/                             # Local QR rendering and host-controlled scan actions
|       |   |-- share/                          # Gesture-gated system-share actions
|       |   |-- media_playback/                 # Trusted media sources, headless audio actions, and inline video
|       |   |-- navigation/                     # Navigation and router actions
|       |   |-- backend/                        # Publisher API actions, nodes, and search
|       |   |-- auth/                           # Authentication actions and state builder
|       |   |-- lazy/                           # Lazy section/chunk models and builders
|       |   |-- skeleton/                       # Skeleton models and builders
|       |   |-- theme/                          # Lightweight theme node
|-- test/
|   |-- core/                                   # Dependency boundaries and core behavior
|   |-- program/                                # Program/build-output behavior
|   |-- features/                               # Feature and cross-feature serialization/validation
|   `-- public_api_test.dart                    # Supported barrel compile surface
|-- pubspec.yaml                                # Pure-Dart dependencies and package version
|-- CHANGELOG.md                                # Published and pending authoring API changes
|-- README.md                                   # Package-facing authoring examples
`-- analysis_options.yaml                       # Package analyzer configuration
```

When adding an authoring API, keep `mp.dart` limited to its public signature and delegation. Put implementation and feature-specific validation under the owning feature, reuse `core` only for truly cross-feature rules, emit explicit JSON, and add deterministic serialization tests. Features may depend on core and local public models but must never import the widget library. Do not import Flutter or duplicate runtime behavior here.

### `packages/mini_program_sdk`

The SDK is the Flutter execution boundary. It fetches, validates, caches, binds, renders, and executes static mini-program documents under host policy.

```text
packages/mini_program_sdk/
|-- lib/
|   |-- mini_program_sdk.dart                   # Public SDK export barrel
|   |-- mini_program_host.dart                  # Public MiniProgramHost widget, typedef, imports, and private part registry
|   |-- host_runtime/
|   |   |-- host_state.dart                     # Private State fields plus Flutter lifecycle and build/setState delegates
|   |   |-- loading.dart                        # Generation-safe initial manifest, screen, renderer, cache, and auth loading
|   |   |-- policies.dart                       # Cache, state, device capability, and media-playback policy lookup
|   |   |-- publisher_backend.dart              # Artifact Publisher API connector creation, ownership, and disposal
|   |   |-- cache_lifecycle.dart                # Active app cache close and policy cleanup
|   |   |-- navigation.dart                     # Legacy screen actions, Mp router stack operations, and screen loading
|   |   |-- rendering.dart                      # Future/loading/error UI, SDK scope, keyed screen rendering, and offline notice
|   |   |-- failures.dart                       # Source/load/render exception conversion and SDK error view selection
|   |   `-- models.dart                         # Rendered screen, route result, asset counts, and navigation identity
|   |-- mini_program_page.dart                  # Public page widget for a loaded mini-program
|   |-- mini_program_visibility.dart            # Foreground/hidden lifecycle signal for retained pages
|   |-- interaction/                            # Opt-in host controller, owned semantics, execution origin, and task relay
|   |-- mini_program_launcher.dart              # Launch orchestration from app ID/options to runtime page
|   |-- mini_program_launch_policy.dart         # Host cache-first switch, prefetch limits and launch metrics
|   |-- mini_program_platform.dart              # Shared host-platform identity for provider adapters
|   |-- mini_program_host_providers.dart        # Grouped optional Android/iOS host provider bundle
|   |-- mini_program_launch_options.dart        # Per-launch route/input/options model
|   |-- mini_program_config.dart                # Host-provided SDK dependencies and defaults
|   |-- mini_program_scope.dart                 # Inherited runtime scope for active mini-program services
|   |-- mini_program_runtime.dart               # Runtime assembly and execution services
|   |-- mini_program_controller.dart            # Imperative host/runtime controller
|   |-- mini_program_discovery.dart             # Public availability resolver import boundary and part registry
|   |-- discovery_runtime/
|   |   |-- models.dart                         # Public source/status enums and immutable discovery state
|   |   |-- resolver.dart                       # Public availability resolve operation and orchestration
|   |   |-- cache.dart                          # Remote manifest cache writes/removals and stale-age checks
|   |   |-- offline_fallback.dart               # Retryable failure gating and cached entry-screen availability
|   |   `-- messages.dart                       # Stable bundled/remote unavailable messages
|   |-- mini_program_failure.dart               # Typed SDK loading/runtime failure model
|   |-- manifest_loader.dart                    # Public loader facade, imports, and private delivery part registry
|   |-- delivery_loading/
|   |   |-- cache_first.dart                    # Scoped warm reads and shared transport futures
|   |   |-- pipeline.dart                       # Manifest-to-entry-screen orchestration and public result assembly
|   |   |-- validation.dart                     # SDK range, capability, and feature-flag acceptance order
|   |   |-- publisher_backend.dart              # Optional artifact Publisher API contract loading and app ownership checks
|   |   |-- manifest_cache.dart                 # Fresh manifest loading, persistence, stale fallback, and structured failures
|   |   |-- screen_cache.dart                   # Fresh screen loading, persistence, stale fallback, and structured failures
|   |   |-- stale_cache.dart                    # Retryable source errors and maximum stale-age rules
|   |   `-- models.dart                         # Loaded public results plus private manifest/screen load results
|   |-- host_bridge.dart                        # Boundary for approved host actions/capabilities
|   |-- capability_registry.dart                # Host capability registration and checks
|   |-- feature_flag_evaluator.dart             # Runtime feature flag evaluation
|   |-- image/                                 # Host image policy, bounded downloads, decoding and cache identity. Shared rules live in contracts/lib/mp_image_rules.dart.
|   |-- sdk_context.dart                        # Internal SDK context shared during rendering
|   |-- version_validator.dart                  # Manifest/SDK compatibility checks
|   |-- actions/
|   |   `-- host_action_dispatcher.dart         # Dispatches approved actions to the host bridge
|   |-- auth/
|   |   |-- mini_program_auth.dart              # Public auth import boundary and private part registry
|   |   `-- runtime/
|   |       |-- headers_paths.dart              # Auth clock, authorization header, and backend route configuration
|   |       |-- user.dart                       # Public normalized auth user model
|   |       |-- session.dart                    # Token-bearing session model, parsing, expiry, and redacted bindings
|   |       |-- snapshot.dart                   # Reactive public status and token-free binding projection
|   |       |-- result.dart                     # Public operation result and stable JSON projection
|   |       |-- store.dart                      # Session persistence contract
|   |       |-- memory_store.dart               # App-scoped in-memory session persistence
|   |       |-- secure_store.dart               # Stable-key FlutterSecureStorage session persistence
|   |       `-- controller/
|   |           |-- controller.dart             # Public controller members, factories, owned sessions, and notifications
|   |           |-- restoration.dart            # Cached-session restoration and expired-session routing
|   |           |-- email_auth.dart             # Email validation plus sign-in/sign-up requests
|   |           |-- refresh.dart                # Refresh and local-first sign-out execution
|   |           |-- authorization.dart          # Expiry-aware bearer request authorization
|   |           `-- session_updates.dart        # Backend response persistence, failure mapping, and session clearing
|   |-- observability/
|   |   `-- sdk_logger.dart                     # Provider-neutral structured SDK logging hook
|   |-- location/
|   |   `-- mini_program_location.dart          # Host provider, accepted policy, and structured provider failures
|   |-- file/
|   |   `-- mini_program_file.dart              # Streaming provider, accepted policy, transfer manager, and results
|   |-- camera/
|   |   `-- mini_program_camera.dart            # Delegated photo provider, accepted policy, ownership, and cleanup
|   |-- media/
|   |   `-- mini_program_media.dart             # Opaque ownership registry, bounded previews, and release
|   |-- microphone/
|   |   `-- mini_program_microphone.dart        # Accepted recording policy, provider, ownership, and cleanup
|   |-- flashlight/
|   |   `-- mini_program_flashlight.dart        # Torch provider, accepted policy, app ownership, and cleanup
|   |-- qr/
|   |   `-- mini_program_qr.dart                # QR provider, accepted policy, scan ownership, and result validation
|   |-- share/
|   |   `-- mini_program_share.dart             # Share provider, accepted content policy, and concurrency guard
|   |-- display/
|   |   `-- mini_program_display.dart           # Brightness provider, accepted policy, nesting, and restoration
|   |-- media_playback/
|   |   `-- mini_program_media_playback.dart    # Provider-neutral audio/video sessions, policy, and app lifecycle manager
|   |-- state/
|   |   |-- mp_state.dart                       # Public state/router import boundary and private part registry
|   |   |-- live_state/
|   |   |   |-- policy.dart                     # Host-owned limits, policy provider, and stable quota exception
|   |   |   |-- store.dart                      # MpStore public members, watchers, lifecycle, and mutation entry points
|   |   |   |-- manager.dart                    # MpStateManager public facade over one store
|   |   |   |-- batching.dart                   # Atomic nested batches, rollback, commits, and watcher coalescing
|   |   |   |-- paths.dart                      # Public key validation plus dotted-path read/write/remove helpers
|   |   |   |-- values.dart                     # JSON-safe value normalization and defensive cloning
|   |   |   |-- limits.dart                     # UTF-8 byte, recursive entry, value-size, and depth enforcement
|   |   |   `-- models.dart                     # Private branch metrics and batch checkpoints
|   |   `-- router/
|   |       `-- router.dart                     # MpRuntimeRouter public callback typedefs and forwarding facade
|   |-- cache/
|   |   |-- mini_program_cache_bundle.dart      # Host-selected delivery/runtime cache composition
|   |   |-- manifest_cache.dart                 # Public compatibility barrel for manifest cache APIs
|   |   |-- screen_cache.dart                   # Public compatibility barrel for screen cache APIs
|   |   |-- asset_cache.dart                    # Public compatibility barrel for asset cache APIs
|   |   |-- delivery/
|   |   |   |-- storage_key_codec.dart          # Shared base64url delivery-cache filename encoding
|   |   |   |-- manifest/
|   |   |   |   |-- entry.dart                  # Cached manifest JSON model
|   |   |   |   |-- store.dart                  # Manifest cache contract
|   |   |   |   |-- memory_store.dart           # In-memory manifest cache
|   |   |   |   `-- file_store.dart             # Corruption-tolerant file-backed manifest cache
|   |   |   |-- screen/
|   |   |   |   |-- entry.dart                  # Versioned cached screen JSON model
|   |   |   |   |-- keys.dart                   # Stable app/version/screen cache-key construction
|   |   |   |   |-- store.dart                  # Screen cache contract
|   |   |   |   |-- memory_store.dart           # In-memory screen cache
|   |   |   |   `-- file_store.dart             # Corruption-tolerant file-backed screen cache
|   |   |   `-- asset/
|   |   |       |-- entry.dart                  # Cached asset metadata model
|   |   |       |-- store.dart                  # Asset cache contract
|   |   |       |-- no_op_store.dart            # Disabled/non-persistent asset cache
|   |   |       `-- file_store.dart             # Asset bytes, metadata, extensions, and cleanup
|   |   |-- runtime_cache.dart                  # Public runtime-cache import boundary and private part registry
|   |   |-- runtime/
|   |   |   |-- types.dart                      # Cache clock plus bucket, storage, and priority enums
|   |   |   |-- policy.dart                     # Host policy, allowed buckets, TTLs, limits, and policy provider
|   |   |   |-- usage.dart                      # Host usage models and privacy-filtered mini-program JSON
|   |   |   |-- entries.dart                    # Cache entry and per-app metadata models
|   |   |   |-- store.dart                      # Base and indexed runtime cache store contracts
|   |   |   |-- memory_store.dart               # In-memory indexed store implementation
|   |   |   |-- manager.dart                    # Public overrideable manager methods and service state
|   |   |   |-- operations.dart                 # Reads, writes, removals, clears, TTL clamping, totals, and usage
|   |   |   |-- lifecycle.dart                  # App open/close, expiry, logout, inactive, and global cleanup
|   |   |   |-- enforcement.dart                # Bucket/total quota eviction order and host-pinned protection
|   |   |   |-- tracking.dart                   # Known apps, policy memory, access timestamps, and metadata refresh
|   |   |   |-- app_cache.dart                  # Mini-program-visible app-scoped cache facade and bucket checks
|   |   |   `-- values.dart                     # App/key safety, JSON value normalization, and byte sizing
|   |   |-- runtime_file_cache.dart             # Public compatibility barrel for file runtime persistence
|   |   |-- runtime_shared_preferences_cache.dart # Public compatibility barrel for preferences persistence
|   |   `-- persistence/
|   |       |-- runtime_entry_codec.dart         # Shared immutable schema-v1 runtime entry codec
|   |       |-- storage_key_codec.dart           # Runtime filename/preference-key encoding and prefix validation
|   |       |-- file_runtime_store.dart          # Atomic file-backed indexed runtime store
|   |       `-- preferences_runtime_store.dart   # SharedPreferences/web-compatible indexed runtime store
|   |-- data/
|   |   |-- mini_program_data_resource.dart     # Public data-resource import boundary and private part registry
|   |   `-- runtime/
|   |       |-- constants.dart                  # Public JSON asset byte, depth, member, and path limits
|   |       |-- models.dart                     # Public load result and stable data exception
|   |       |-- manager.dart                    # Public manager operations and owned resource/index state
|   |       |-- loading.dart                    # Cache-first artifact loading, source mapping, persistence, and replacement
|   |       |-- resource_keys.dart              # Versioned cache keys and app/version/resource runtime keys
|   |       |-- resource_state.dart             # Loaded resource model and index invalidation
|   |       |-- resource_validation.dart        # Cache policy, resource ID, safe path, size, depth, and member validation
|   |       `-- search/
|   |           |-- models.dart                 # Private search index, record, and ranked-item models
|   |           |-- indexing.dart               # List/path extraction, field normalization, index building, and eviction
|   |           |-- ranking.dart                # Diacritic normalization and exact/prefix/contains ranking
|   |           `-- execution.dart              # Query validation, stale suppression, sorting, limits, and result projection
|   |-- network/
|   |   |-- mini_program_source.dart            # Abstract static artifact source
|   |   |-- http_mini_program_source.dart       # Public HTTP static-delivery import boundary and part registry
|   |   |-- mini_program_source_exception.dart  # Fetch/source failure taxonomy
|   |   |-- asset_resolver.dart                 # Public offline image-resolution import boundary and part registry
|   |   |-- mini_program_endpoint.dart          # Public endpoint-routing import boundary and part registry
|   |   |-- mini_program_delivery_context.dart  # Delivery metadata available during loading
|   |   |-- published_mini_program_catalog_client.dart # Public catalog client import boundary and part registry
|   |   |-- mini_program_backend_connector.dart # Public Publisher API connector import boundary and part registry
|   |   |-- mini_program_backend_store.dart     # Public reactive store import boundary and part registry
|   |   |-- asset_resolution/
|   |   |   |-- models.dart                     # Public result counters and private mutable statistics
|   |   |   |-- resolver.dart                   # Public resolver constructor and entry/screen operations
|   |   |   |-- traversal.dart                  # Sequential recursive map/list screen rewriting
|   |   |   |-- detection.dart                  # Eligible network-image recognition and extension inference
|   |   |   `-- image_resolution.dart           # Cache reads, HTTP download, persistence, fallback, logging, and rewrite
|   |   |-- published_catalog/
|   |   |   |-- models.dart                     # Public catalog and published mini-program summary models
|   |   |   |-- client.dart                     # Public client construction, delivery context, and list operation
|   |   |   |-- transport.dart                  # Catalog URI, GET, timeout, transport, and HTTP status handling
|   |   |   |-- parsing.dart                    # JSON object, ordered entries, capability normalization, and trace ID
|   |   |   `-- errors.dart                     # Nested backend failure normalization and details
|   |   |-- static_delivery/
|   |   |   |-- http/
|   |   |   |   |-- source.dart                 # Public HTTP source constructor, fields, operations, and disposal
|   |   |   |   |-- paths.dart                  # Canonical artifact URI resolution and manifest query parameters
|   |   |   |   |-- loading.dart                # Candidate iteration plus JSON-object and byte loading
|   |   |   |   |-- transport.dart              # HTTP GET, headers, timeout, status handling, and response bytes
|   |   |   |   |-- loopback.dart               # Localhost/Android-emulator fallback candidates and transport wrapper
|   |   |   |   |-- errors.dart                 # Backend error normalization and structured response details
|   |   |   |   `-- publisher_backend.dart      # Optional artifact-owned Publisher API contract loading/validation
|   |   |   `-- endpoint/
|   |   |       |-- models.dart                 # Public endpoint model and source-factory typedef
|   |   |       |-- routing_source.dart         # Public routing operations, accepted policies, and disposal
|   |   |       |-- source_factory.dart         # Lazy per-app source identity and default HTTP construction
|   |   |       |-- capabilities.dart           # Optional JSON asset and Publisher API contract delegation
|   |   |       |-- policies.dart               # Accepted endpoint policy resolution and missing-app failures
|   |   |       `-- validation.dart             # App ID and endpoint-map normalization
|   |   |-- publisher_api/
|   |   |   |-- connector/
|   |   |   |   |-- policy.dart                 # Host-accepted Publisher API policy and provider
|   |   |   |   |-- headers.dart                # Stable delivery/request header names and precedence
|   |   |   |   |-- models.dart                 # Endpoint, cache policy, request, result, and HTTP client factory
|   |   |   |   |-- interfaces.dart             # Connector and disposable connector contracts
|   |   |   |   |-- disabled.dart               # Stable host-denied connector behavior
|   |   |   |   |-- endpoint_routing.dart       # Public endpoint-routing connector members and lifecycle
|   |   |   |   |-- endpoint_validation.dart    # Backend map, method, relative path, URI, and header normalization
|   |   |   |   |-- request_transport.dart      # Lazy HTTP client, verbs, timeout, and loopback fallback
|   |   |   |   |-- response_decoder.dart       # HTTP/JSON normalization and stable result failures
|   |   |   |   `-- memory_cache.dart           # GET-only TTL cache and authorization partitioning
|   |   |   `-- store/
|   |   |       |-- queries.dart                 # Single/paged query models and request conversion
|   |   |       |-- snapshots.dart               # Single-query immutable reactive snapshot
|   |   |       |-- pagination.dart              # Paged snapshot, append behavior, and nested-path reads
|   |   |       |-- store.dart                   # Public store members, lifecycle, and owned state
|   |   |       |-- execution.dart               # Connector execution, interceptors, and stale-result suppression
|   |   |       |-- in_flight.dart               # Request identity, deduplication, and completion cleanup
|   |   |       `-- binding_data.dart            # Combined single/paged binding projection
|   |   `-- local_backend_defaults.dart         # Local development source defaults
|   |-- rendering/
|   |   |-- mini_program_screen_renderer.dart   # Higher-level renderer facade
|   |   |-- mini_program_backend_binding_resolver.dart # Resolves bindings from backend response snapshots
|   |   |-- mp_screen_renderer.dart             # Core validated JSON-to-Flutter renderer entry
|   |   `-- mp_runtime/
|   |       |-- models.dart                     # Internal parsed runtime node/action models
|   |       |-- bindings.dart                   # Resolves `{{state...}}` and other runtime bindings
|   |       |-- action_dispatcher.dart          # Public runner plus central action routing, logging, and error boundary
|   |       |-- actions/
|   |       |   |-- shared.dart                 # Common action property, authorization, cache, and duration helpers
|   |       |   |-- auth_backend.dart           # Authentication and basic Publisher API execution
|   |       |   |-- backend_search.dart         # Search paging, refresh, clear, and result-state helpers
|   |       |   |-- state.dart                  # State mutations and stable state failure results
|   |       |   |-- math.dart                   # Math execution, normalization, and aggregate helpers
|   |       |   |-- data.dart                   # Artifact JSON resource load and search execution
|   |       |   |-- location.dart               # Accepted one-time location execution and request deduplication
|   |       |   |-- file.dart                   # Streaming upload/download execution, progress, and cancellation
|   |       |   |-- camera.dart                 # Delegated still-photo capture and cancellation
|   |       |   |-- flashlight.dart             # App-owned torch control and status execution
|   |       |   |-- microphone.dart             # Gesture/policy-gated voice recording execution
|   |       |   |-- media.dart                  # Temporary host-media release execution
|   |       |   |-- qr.dart                     # Gesture-gated accepted QR scanning and state projection
|   |       |   |-- share.dart                  # Gesture-gated text, URL, and owned-media sharing
|   |       |   |-- cache.dart                  # App-scoped cache action execution
|   |       |   |-- feedback_forms_lazy.dart    # Form, lazy-load, toast, and dialog execution
|   |       |   |-- composition.dart            # Sequence, conditional, and reusable-action calls
|   |       |   `-- navigation.dart             # Router action execution and failures
|   |       |-- math_engine.dart                # Restricted core-Dart expression tokenizer/parser/evaluator
|   |       |-- validation/
|   |       |   |-- screen_validator.dart       # Public validator facade, limits, root parsing, and dispatch tables
|   |       |   |-- shared.dart                 # Cross-feature template and action parsing helpers
|   |       |   |-- shared/
|   |       |   |   |-- structure.dart          # Object keys, child cardinality, and generic object/list parsing
|   |       |   |   |-- strings.dart            # Stable strings, field names, locales, and dotted data paths
|   |       |   |   |-- numbers.dart            # Integer, number, boolean, and bounded scalar validation
|   |       |   |   |-- presentation.dart       # Spacing, positioning, icons, tones, text choices, and headings
|   |       |   |   |-- theme.dart              # Theme colors, typography, tokens, and theme-specific values
|   |       |   |   |-- media.dart              # Image sources, headers, URLs, base64 data, and preview hosts
|   |       |   |   |-- collections_forms.dart  # Collection direction/limits and selection option parsing
|   |       |   |   |-- state_cache.dart        # State paths, patch overlap, cache keys, buckets, and JSON values
|   |       |   |   `-- failures.dart           # Unsupported type and controlled render failures
|   |       |   |-- nodes/                      # Private node validators grouped by runtime feature
|   |       |   `-- actions/                    # Private action validators grouped by runtime feature
|   |       |-- widgets.dart                    # Screen/root rendering and central node-type dispatch only
|   |       `-- widgets/
|   |           |-- shared.dart                 # Shared node property readers, numeric helpers, and no-op listenable
|   |           |-- theme.dart                  # Theme models, tokens, typography, tones, and button colors
|   |           |-- layout.dart                 # Row/column/container/scroll/stack/flex layout implementations
|   |           |-- collections.dart            # List, repeat, grid, wrap, and repeated-item bindings
|   |           |-- content.dart                # Text, cards, alerts, skeletons, badges, and display content
|   |           |-- media.dart                  # Images, box fit, icon rendering, glyphs, and const icon table
|   |           |-- qr.dart                     # Cross-platform QR encoding, painting, fallback, and semantics
|   |           |-- controls.dart               # Tap/styled/icon buttons, list-tile actions, and action wrappers
|   |           |-- feedback.dart               # SDK-owned toast and dialog views
|   |           |-- charts/
|   |           |   `-- line_chart.dart         # fl_chart-backed single-series line chart rendering
|   |           |-- forms/
|   |           |   |-- models.dart             # Form controller, scope, field registration, and validators
|   |           |   |-- shared.dart             # Shared field frame, decoration, options, and selection marks
|   |           |   |-- state_builder.dart      # State-key-driven subtree rebuilding
|   |           |   |-- form_container.dart     # Form lifecycle and controller identity
|   |           |   |-- text_input.dart         # Controlled form text and text-area fields
|   |           |   |-- backend_search_input.dart # Debounced Publisher API search field
|   |           |   |-- state_search_field.dart # Controlled local-state search field
|   |           |   |-- state_text_field.dart   # Styled single/multiline live-state editor
|   |           |   |-- selection_controls.dart # Dropdown, checkbox, and radio controls
|   |           |   `-- submit.dart             # Form validation and Publisher API submission
|   |           |-- backend/
|   |           |   |-- auth_builder.dart       # Authentication snapshot builder
|   |           |   |-- query_builder.dart      # Single Publisher API query lifecycle
|   |           |   |-- pagination.dart         # Paged Publisher API query lifecycle
|   |           |   `-- helpers.dart            # Query keys, request models, and normalized search data
|   |           |-- lazy/
|   |           |   |-- section.dart            # Lazy action section lifecycle and cache hydration
|   |           |   |-- chunk.dart              # Lazy paged chunk lifecycle and load-more execution
|   |           |   |-- models.dart             # Lazy result models, registries, and once-key storage
|   |           |   `-- helpers.dart            # Runtime keys, cache keys, merge rules, and result parsing
|   |           `-- lifecycle/
|   |               |-- refresh_viewport.dart   # Root pull-to-refresh viewport
|   |               |-- condition_scopes.dart   # Conditional rendering and reusable action scope
|   |               |-- countdown.dart          # Countdown timer, lifecycle suspension, and completion
|   |               |-- initialize.dart         # One-time initialization, retries, and error rendering
|   |               |-- state_scope.dart        # State-prefix disposal ownership
|   |               `-- identity.dart           # Stable lifecycle runtime-key calculation
|   `-- widgets/
|       |-- sdk_loading_view.dart               # Default host loading UI
|       |-- sdk_error_view.dart                 # Default host failure UI
|       |-- sdk_offline_notice.dart             # Temporary stale-content/offline notice overlay
|       `-- sdk_email_auth_sheet.dart           # Reference host-owned email auth UI
|-- test/                                       # Unit/widget tests for loading, rendering, state, cache, source, and actions
|-- pubspec.yaml                                # Flutter dependencies, SDK floor, and package version
|-- CHANGELOG.md                                # Published and pending SDK behavior changes
|-- README.md                                   # Host integration API documentation
`-- analysis_options.yaml                       # Package analyzer configuration
```

`MiniProgramHost` uses one private Dart `part` library rooted at `mini_program_host.dart`. Keep its public constructor and typedef in the root file; host loading, policies, Publisher API ownership, cache lifecycle, navigation, rendering, failures, and internal screen models belong in `host_runtime/`. `State.build` and protected `setState` access stay as thin delegates in `host_state.dart`. Preserve load-generation checks, cache open/close order, host-versus-SDK connector ownership, navigation identity, route-result propagation, stale-content behavior, callback order, and disposal behavior.

`ManifestLoader` uses one private Dart `part` library rooted at `manifest_loader.dart`. Keep the public loader signatures, constructor, result-type APIs, imports, and part registry stable; orchestration, result implementations, manifest acceptance, optional Publisher API contract loading, cache reads/writes, stale fallback, and private load results belong in `delivery_loading/`. Runtime order is compatibility-sensitive: load the manifest, validate SDK/capabilities/feature flags, load the entry screen, then load the optional Publisher API contract. Preserve cache write/remove order, retryable error classification, maximum stale-age checks, warning/error payloads, structured failure details, and the rule that Publisher API connectivity failures do not fail static app loading.

Live state and routing use one private Dart `part` library rooted at `state/mp_state.dart`. Keep `MpStore`, `MpStateManager`, `MiniProgramLiveStatePolicy`, `MiniProgramStateLimitException`, `validateStateKey`, router typedefs, and `MpRuntimeRouter` available through the existing public SDK barrel. State values must remain JSON-safe and defensively cloned; reads inside a batch must observe staged writes; nested batches must commit once or roll back as one unit; related-path watchers must notify once after the outer commit; policy and quota failures must preserve prior state and stable details. Preserve UTF-8 JSON byte accounting, recursive entry/depth rules, secret-like key blocking, dispose behavior, and exact router argument/result/request-ID forwarding.

Runtime cache uses one private Dart `part` library rooted at `cache/runtime_cache.dart`. Keep all public cache enums, models, store interfaces, `MiniProgramCacheManager`, and `MiniProgramAppCache` available through the existing barrel. Public manager operations must remain real class members because hosts may subclass and override lifecycle or cleanup behavior; internal orchestration must call those public methods where the previous implementation did. Preserve namespaced keys, injected-clock TTL behavior, stored-null versus missing semantics, policy memory, metadata timestamps, cleanup order by priority then bucket then access time, and host-pinned protection. Mini-program app caches must never expose session or host-pinned writes, disabled buckets must fail before access, and usage JSON must hide session entries and host-pinned bytes.

Delivery cache APIs keep their historical `manifest_cache.dart`, `screen_cache.dart`, and `asset_cache.dart` import paths as explicit compatibility barrels; models, contracts, memory/no-op stores, and file stores belong under `cache/delivery/`. Runtime persistence keeps the historical file and SharedPreferences import paths as compatibility barrels while implementations and the shared schema-v1 codec live under `cache/persistence/`. Preserve base64url filenames and preference keys, JSON property names and ordering, UTC timestamp encoding, corruption and expiration cleanup, asset extension resolution, atomic runtime file replacement, and the distinct default persistent bucket sets. `MiniProgramCacheBundle.inMemory`, `.fileBacked`, and `.webPersistent` composition is a public behavior boundary.

Publisher API networking uses private Dart `part` libraries rooted at `network/mini_program_backend_connector.dart` and `network/mini_program_backend_store.dart`. Keep every existing connector, policy, request/result, query/snapshot, and store type available through those historical files and the SDK barrel. `EndpointRoutingMiniProgramBackendConnector.call`/`dispose` and all public `MiniProgramBackendStore` operations must remain actual class members. Preserve relative endpoint and traversal rejection, lazy client creation, HTTP method/body behavior, local loopback fallback order, delivery/backend/request header precedence, GET-only TTL caching, authorization-based cache partitioning, response normalization, error codes/messages, and disposal. Reactive store order is compatibility-sensitive: publish loading, apply the optional interceptor, invoke the connector, reject late generation/disposal results, publish the terminal snapshot, then clean matching in-flight identity. Failed refreshes and page loads keep previous data/items; pagination registration, deduplication, binding-map ordering, listener notification timing, `clear()`, and `dispose()` semantics must remain unchanged.

Authentication uses one private Dart `part` library rooted at `auth/mini_program_auth.dart`. Keep all auth models, stores, and `MiniProgramAuthController` available through that historical file and the SDK barrel; controller public operations remain actual class members so host subclasses retain virtual dispatch. Auth tokens may appear only in the token-bearing session/storage model and Publisher API request headers, never in snapshot, result, or binding projections. Preserve the base64url secure-storage key, JSON property ordering, UTC expiry parsing, 30-second default expiry skew, app-ID isolation, notification transitions, expired restore-to-refresh routing, refresh failure cleanup, local-first sign-out, request-header precedence, and calls through public `refresh()` where prior subclass dispatch was possible.

Artifact JSON data uses one private Dart `part` library rooted at `data/mini_program_data_resource.dart`. Keep the four public asset limits, load result, data exception, and `MiniProgramDataResourceManager` available through that historical file and the SDK barrel; `load`, `search`, and `clear` remain actual manager members. Preserve validation order, host-approved data-bucket enforcement, versioned internal cache keys, cache-before-source loading, force-refresh behavior, source-error mapping, UTF-8 JSON size/depth/member limits, cache-write-before-resource replacement, and app/version/resource isolation. Search behavior is compatibility-sensitive: increment generation and yield before short-query/resource checks, suppress only matching app/resource/target requests, build indexes by items path plus ordered fields, keep at most eight insertion-ordered indexes, normalize case/whitespace/diacritics, rank exact then token-prefix then contains, preserve source order for ties, and invalidate resource indexes on replacement or clear.

Static artifact delivery uses private Dart `part` libraries rooted at `network/http_mini_program_source.dart` and `network/mini_program_endpoint.dart`. Keep `ManifestRequestQueryParametersBuilder`, `HttpMiniProgramSource`, `MiniProgramEndpointSourceFactory`, `MiniProgramEndpoint`, and `EndpointRoutingMiniProgramSource` available through those historical files and the SDK barrel. Public load, policy, and disposal operations remain actual class members. Preserve canonical `artifacts/<appId>/...` paths, latest-manifest-only query parameters, request headers and timeouts, transport-only loopback fallback order, attempted-URI details, JSON object validation, backend error normalization, optional Publisher API contract 404 behavior, contract app-ID matching, normalized endpoint identity, one lazy source per app, optional source capabilities, host-accepted policy lookup, injected-client ownership, and source disposal order.

Offline image resolution uses one private Dart `part` library rooted at `network/asset_resolver.dart`. Keep `AssetResolutionResult` and `AssetResolver` available through that historical file and the SDK barrel; `resolveEntryScreenAssets` and `resolveScreenAssets` remain actual class members. Preserve entry-screen cache-policy gating, the shallow top-level clone when disabled, sequential depth-first map/list traversal, eligible `image` plus HTTP(S) plus null/`network` detection, fresh-cache short circuiting, direct `DateTime.now()` age checks, HTTP 200/non-empty-byte requirements, content type and source-extension forwarding, cache-write-before-file rewrite, second cache read after every unsuccessful download, exact warning/error ordering for exceptions, unchanged failed image JSON, and cached/downloaded/failed counters.

Published catalog and list-level availability use private Dart `part` libraries rooted at `network/published_mini_program_catalog_client.dart` and `mini_program_discovery.dart`. Keep all catalog models, `PublishedMiniProgramCatalogClient`, discovery enums/state, and `MiniProgramDiscoveryResolver` available through those historical files and the SDK barrel; `listAvailableMiniPrograms` and `resolve` remain actual class members. Preserve `discovery/mini-programs.json` URI resolution, delivery query ordering, timeout and transport failures, body-over-header trace precedence, ordered entry parsing, capability normalization, nested backend errors/details, and malformed success/error behavior. Discovery order is compatibility-sensitive: read cached manifest, load source manifest, mutate manifest cache only for remote sources, then return live/cached; on failure, offline fallback is remote-only, accepts only backend unreachable/timeout, validates manifest policy/age before reading entry-screen cache, validates screen policy/age inclusively, and otherwise returns the same manifest metadata, details, badges, `canOpen`, and stable bundled/remote messages.

Renderer files use one Dart `part` library rooted at `mp_screen_renderer.dart`. Read the central library and the owning runtime parts before moving symbols or changing private contracts. Keep validation behavior in `mp_runtime/validation/nodes/` or `actions/`; only document parsing, limits, and central dispatch belong in `screen_validator.dart`. Shared scalar and structural validation belongs in the matching file under `mp_runtime/validation/shared/`; preserve validation call order, exact messages, paths, details, defaults, regexes, allowed sets, and normalized map insertion order when moving helpers. Keep action execution in `mp_runtime/actions/`; `action_dispatcher.dart` owns only parsing entry, binding resolution, routing, logging, and common exception mapping. Keep widget behavior in the owning file under `mp_runtime/widgets/`; `widgets.dart` owns only root scrolling, node dispatch, trivial inline wrappers whose ancestry is compatibility-sensitive, and unsupported-node failures. Runtime parts remain private to the renderer library and must not add imports or exports. Preserve private widget class names, state classes, runtime-key formulas, controller/focus lifecycles, callback order, and Flutter ancestry when reorganizing renderer code.

### `packages/mini_program_tooling`

The tooling package is the supported CLI and generator layer. Prefer extending its command groups over adding standalone repository scripts.

```text
packages/mini_program_tooling/
|-- bin/
|   |-- miniprogram.dart                        # Primary user-facing CLI executable
|   |-- create_mini_program.dart                # Compatibility create entry point
|   |-- build_mini_program.dart                 # Compatibility build entry point
|   |-- validate_delivery.dart                  # Compatibility delivery validator entry point
|   |-- inspect_delivery.dart                   # Compatibility delivery inspector entry point
|   |-- publish_mini_program.dart               # Legacy/static publisher entry point
|   `-- init_mini_program_embedding.dart        # Compatibility host embedding entry point
|-- lib/
|   |-- mini_program_tooling.dart                # Public tooling export barrel
|   `-- src/
|       |-- miniprogram_cli.dart                 # Public CLI construction and run compatibility facade
|       |-- mini_program_scaffolder.dart         # Public mini-program scaffold facade and compatibility exports
|       |-- scaffolding/                         # Internal source-project validation and generation libraries
|       |   |-- models.dart                      # Public request/result/error plus normalized internal specification
|       |   |-- validation.dart                  # IDs, capabilities, formats, titles, and descriptions
|       |   |-- paths.dart                       # Repository/standalone target resolution and overwrite checks
|       |   |-- dependencies.dart                # Local package discovery and generated pubspec dependency text
|       |   |-- managed_files.dart               # Stable managed-file assembly, write order, and mock adapter
|       |   |-- coordinator.dart                 # Ordered scaffold validation and generation orchestration
|       |   `-- templates/
|       |       |-- manifest.dart                # Deterministic manifest JSON template
|       |       |-- project_files.dart           # Pubspec, README, and ignore-file templates
|       |       `-- dart_sources.dart            # Program, screen, and build-script templates
|       |-- mini_program_builder.dart            # Public development-build facade and compatibility exports
|       |-- build_pipeline/                      # Internal development-output orchestration libraries
|       |   |-- models.dart                      # Public build request/result/error plus command/manifest values
|       |   |-- specification.dart               # Fully normalized internal build specification
|       |   |-- paths.dart                       # Project, output, screen, asset, and required-file paths
|       |   |-- manifest.dart                    # Manifest identity, format, and schema validation
|       |   |-- commands.dart                    # Mp build-script discovery and invocation construction
|       |   |-- process.dart                     # Injected process execution and stable failure formatting
|       |   |-- screen_validation.dart           # Built entry-screen JSON identity and shape checks
|       |   |-- data_assets.dart                 # Referenced local JSON asset traversal, safety, and limits
|       |   `-- coordinator.dart                 # Ordered validation, execution, and result assembly
|       |-- mini_program_artifacts.dart          # Public portable artifact build/verify facade
|       |-- artifact_pipeline/                   # Internal immutable artifact pipeline libraries
|       |   |-- models.dart                      # Public requests, results, errors, and error codes
|       |   |-- build/
|       |   |   |-- coordinator.dart             # Ordered development-build-to-artifact orchestration
|       |   |   |-- catalog.dart                 # Existing latest lookup and semantic version discovery
|       |   |   `-- checksums.dart               # Sorted SHA-256 record generation
|       |   |-- verify/
|       |   |   |-- coordinator.dart             # App-level latest, catalog, and version verification
|       |   |   |-- version.dart                 # One immutable release structure verification
|       |   |   |-- versions.dart                # Safe semantic version directory discovery
|       |   |   `-- checksums.dart               # Recorded file, byte count, and hash verification
|       |   `-- shared/
|       |       |-- constants.dart               # Artifact layout and local JSON resource limits
|       |       |-- json_io.dart                 # Canonical JSON reads, writes, and atomic replacement
|       |       |-- files.dart                   # Sorted traversal, copying, and directory equality
|       |       |-- paths.dart                   # Portable relative paths and containment checks
|       |       |-- document_validation.dart     # Manifest, screen, version, and Publisher API validation
|       |       |-- data_assets.dart             # Referenced local JSON resource validation
|       |       `-- metrics.dart                 # Internal file-count and byte metrics
|       |-- mini_program_partner_handoff.dart    # Public partner-handoff file facade and compatibility exports
|       |-- partner_handoff/                     # Internal handoff contract and requested-policy libraries
|       |   |-- constants.dart                   # Stable schema versions and document type
|       |   |-- errors.dart                      # Public stable handoff exception
|       |   |-- handoff.dart                     # Public normalized handoff model and JSON projection
|       |   |-- models.dart                      # Public package create request and result
|       |   |-- validation.dart                  # Document fields, identifier, URL, title, and timestamp rules
|       |   |-- files.dart                       # Deterministic JSON file reads, writes, and output paths
|       |   |-- coordinator.dart                 # Package construction and ordered persistence
|       |   `-- requested_policy/
|       |       |-- cache.dart                   # Allowed buckets and cache request normalization
|       |       |-- publisher_api.dart           # Publisher API request contract normalization
|       |       |-- permissions.dart             # Host-reviewable device permission requests
|       |       `-- json_values.dart             # Immutable JSON values and sensitive-key rejection
|       |-- mini_program_embedding_initializer.dart # Public host embedding facade
|       |-- mini_program_host_capability_installer.dart # Public optional host-capability facade
|       |-- host_integration/                    # Internal host setup and native capability libraries
|       |   |-- embedding/
|       |   |   |-- models.dart                  # Embedding request, result, and stable exception
|       |   |   |-- initializer.dart             # Ordered embedding validation and file-write orchestration
|       |   |   |-- pubspec_editor.dart          # Host pubspec metadata and dependency updates
|       |   |   |-- dart_templates.dart          # Generated Dart integration source templates
|       |   |   |-- readme_template.dart         # Generated host integration guide
|       |   |   |-- android_tasks/              # Optional separate Android task planning, editors, and templates
|       |   |   `-- android_integration.dart     # Existing Android network permission planning
|       |   `-- capabilities/
|       |       |-- models.dart                  # Capability request, result, and stable exception
|       |       |-- dispatch.dart                # Thin capability-name routing shared by the public facade
|       |       |-- file_transaction.dart        # Staged writes, atomic promotion, and rollback for one installation
|       |       |-- android/
|       |       |   |-- integration_paths.dart    # Dedicated generated Kotlin tree and ownership guide paths
|       |       |   |-- integration_editor.dart   # Setup/MainActivity write planning
|       |       |   |-- generated_source.dart     # Safe legacy-root source migration planning
|       |       |   |-- native_setup.dart         # Deterministic generated capability registry
|       |       |   |-- main_activity_editor.dart # Single setup call and legacy direct-registration migration
|       |       |   `-- gradle_editor.dart        # Dedicated QR/Media3 Gradle script and legacy migration
|       |       |-- location/
|       |       |   |-- installer.dart           # Android location installation coordinator
|       |       |   |-- source_files.dart        # Kotlin package, ownership, and installed-state checks
|       |       |   |-- source_editors.dart      # Host setup, manifest, and MainActivity patching
|       |       |   |-- dart_provider_template.dart # Host-owned Dart provider template
|       |       |   `-- android_channel_template.dart # Host-owned Kotlin MethodChannel template
|       |       `-- file_transfer/
|       |           |-- installer.dart           # Android file capability installation coordinator
|       |           |-- source_files.dart        # Host-owned provider/channel discovery and guards
|       |           |-- source_editors.dart      # Host setup and MainActivity patching
|       |           |-- dart_provider_template.dart # Dart MethodChannel transfer provider
|       |           `-- android_channel_template.dart # Picker, MediaStore, and streaming Kotlin adapter
|       |       |-- camera/                      # System-camera, Activity Result, and FileProvider installer modules
|       |       |-- microphone/                  # Foreground recorder, private FileProvider, permission, and host wiring installer
|       |       |-- shared_media/                # App-owned native media registry template shared by camera/files
|       |       |-- flashlight/                  # CameraManager, TorchCallback, and permission installer modules
|       |       |-- qr/                          # CameraX, bundled ML Kit, MethodChannel, and host wiring installer
|       |       |-- share/                       # Android chooser, media registry, and host wiring installer
|       |       |-- display_brightness/          # Window brightness MethodChannel and host wiring installer
|       |       `-- media_playback/              # Media3 Dart/Kotlin templates, Gradle/MainActivity editors, ownership checks, and installer
|       |-- mini_program_host_controller.dart    # Public host run/endpoint-import facade
|       |-- host_endpoint/                       # Internal host routing and accepted-policy generation
|       |   |-- models.dart                      # Public run/import requests, results, runner, and exception
|       |   |-- runner.dart                      # Flutter host-run validation and process invocation
|       |   |-- coordinator.dart                 # Ordered endpoint-import reads, merges, and writes
|       |   |-- endpoint_file.dart               # Managed endpoint metadata parsing and Dart generation
|       |   |-- registry_file.dart               # Registry parsing, naming, and Dart generation
|       |   |-- policy_document.dart             # Requested/accepted policy merge and validation
|       |   |-- policy_resolver.dart             # Accepted-policy Dart resolver generation
|       |   |-- json_values.dart                 # Defensive JSON copy, ordering, and numeric helpers
|       |   |-- validation.dart                  # Host project, app ID, and endpoint URI validation
|       |   `-- records.dart                     # Internal endpoint and registry records
|       |-- mini_program_preview_host_initializer.dart # Generates a preview Flutter host
|       |-- mini_program_preview_controller.dart # Coordinates preview build/server/host lifecycle
|       |-- mini_program_preview_server.dart     # Serves local static artifacts with development headers
|       |-- preview_runtime/                     # Internal preview server, generated host, and launch orchestration
|       |   |-- server/                          # Bundle loading, routes, assets, responses, and server lifecycle
|       |   |-- host/                            # Host models, project setup, platform files, and main template
|       |   `-- controller/                      # Watcher, device transport, process cleanup, and coordinator
|       |-- mini_program_path_resolver.dart      # Public workspace/project path-resolution facade
|       |-- path_resolution/                     # Internal normalized workspace and repository discovery
|       |   |-- models.dart                      # Public result/exception plus internal candidate values
|       |   |-- normalization.dart               # Absolute path and working-directory normalization
|       |   |-- manifest_identity.dart           # Safe manifest ID reads for candidate roots
|       |   |-- repo_discovery.dart              # Explicit and upward platform-repository discovery
|       |   |-- mini_program_matching.dart       # Manifest identity matching and repo-managed detection
|       |   `-- resolver.dart                    # Ordered candidate resolution and checked-path diagnostics
|       |-- mini_program_workflow_status.dart    # Public workflow-status facade and backend JSON helper
|       |-- workflow_status/                     # Internal local-first workspace inspection libraries
|       |   |-- models.dart                      # Public request and result models
|       |   |-- dependencies.dart                # Injected state, validator, and backend controller
|       |   |-- coordinator.dart                 # Ordered inspection and stable result-map assembly
|       |   |-- workspace.dart                   # Workspace existence and type detection
|       |   |-- mini_program.dart                # Manifest, source, build, partner, and usage status
|       |   |-- host_app.dart                    # Generated host integration and endpoint status
|       |   |-- metadata.dart                    # JSON, partner, endpoint, and registry readers
|       |   |-- backend_usage.dart               # Best-effort authoring/build source feature detection
|       |   |-- publisher_backend.dart           # Local mock Publisher API starter status
|       |   |-- environment_backend.dart         # Environment/backend discovery and status projection
|       |   |-- validation.dart                  # Delivery validation result integration
|       |   `-- assessment.dart                  # Remote notice, next actions, readiness, and severity
|       |-- miniprogram_doctor.dart              # Public environment/project diagnostics facade
|       |-- doctor/                              # Internal read-only diagnostic checks and orchestration
|       |   |-- models.dart                      # Public check status, check, and result models
|       |   |-- dependencies.dart                # Injected state, path, backend, shell, and working directory
|       |   |-- command_probes.dart              # Flutter command probing and stable first-line details
|       |   |-- workspace_checks.dart            # Environment and artifact-workspace discovery
|       |   |-- repository_checks.dart           # Optional platform-repository resolution diagnostics
|       |   |-- backend_checks.dart              # Artifact-host structure and runtime health checks
|       |   `-- coordinator.dart                 # Stable ordered diagnosis assembly
|       |-- local_cli_state.dart                 # Public local-state facade and compatibility model exports
|       |-- local_state/                         # Internal local CLI persistence libraries
|       |   |-- models.dart                      # Stable state schemas, resolved values, and persistence exception
|       |   |-- paths.dart                       # Local/global filenames, normalized roots, and OS defaults
|       |   |-- json_io.dart                     # Pretty JSON reads/writes with stable failure mapping
|       |   |-- discovery.dart                   # Ordered upward search and optional global fallback
|       |   `-- store.dart                       # Backend, artifact, environment, and workspace persistence
|       |-- delivery_validation.dart             # Delivery validation result models
|       |-- delivery_validator.dart              # Public delivery-validator facade and ordered orchestration
|       |-- delivery_validation/                 # Internal feature-owned delivery validation libraries
|       |   |-- authored_manifests.dart          # Loads repository and standalone authored manifests
|       |   |-- published_manifests.dart         # Validates latest/versioned static artifact manifests
|       |   |-- rollout_rules.dart               # Validates rollout files and published-version references
|       |   |-- capability_policies.dart         # Validates delivery-context capability policies
|       |   |-- secure_api_policies.dart         # Validates secure API endpoint/source policy files
|       |   |-- manifest_validation.dart         # Parses manifests and enforces shared semantics
|       |   |-- json_reader.dart                 # Reads JSON objects with stable file/decode failures
|       |   |-- validation_context.dart          # Carries normalized roots, filters, and ordered findings
|       |   `-- shared_validation.dart           # Semver, endpoint, list, and string helpers
|       |-- delivery_inspector.dart              # Human/JSON inspection of built delivery
|       |-- mini_program_publisher.dart           # Public legacy backend-workspace publishing facade
|       |-- mini_program_static_publisher.dart    # Public static-directory compatibility facade
|       |-- publishing/                           # Internal static and legacy publishing adapters
|       |   |-- shared/
|       |   |   `-- errors.dart                   # Stable publish exception shared by both adapters
|       |   |-- static/
|       |   |   |-- models.dart                   # Public static publish request/result/file records
|       |   |   |-- dependencies.dart             # Injected development builder
|       |   |   |-- cleanup.dart                  # App-scoped clean and output-root containment
|       |   |   |-- files.dart                    # Sorted recursive file records and portable paths
|       |   |   |-- instructions.dart             # Stable static-host publishing instructions
|       |   |   `-- coordinator.dart              # Artifact build, marker writes, and result assembly
|       |   `-- legacy/
|       |       |-- models.dart                   # Public legacy request/result/error models
|       |       |-- dependencies.dart             # Injected builder and delivery validator
|       |       |-- paths.dart                    # Repository/backend/API-root normalization
|       |       |-- validation.dart               # Stable pre/post delivery validation stages
|       |       |-- artifacts.dart                # Completed-build adapter into artifact pipeline
|       |       `-- coordinator.dart              # Ordered legacy workspace publishing orchestration
|       |-- local_backend_initializer.dart        # Public local artifact-host workspace initialization facade
|       |-- local_backend_initialization/         # Internal template-copy and state initialization pipeline
|       |   |-- models.dart                       # Public request/result/error plus internal path values
|       |   |-- dependencies.dart                 # Injected local state store and optional template root
|       |   |-- paths.dart                        # Default/explicit workspace and backend subtree paths
|       |   |-- template_discovery.dart           # Explicit or installed-package template resolution
|       |   |-- template_copy.dart                # Sorted byte-preserving copy and force handling
|       |   |-- state_persistence.dart            # Ordered local/global workspace state writes
|       |   `-- coordinator.dart                  # Template validation, copy, state, and result orchestration
|       |-- local_backend_controller.dart         # Public local artifact-backend lifecycle facade
|       |-- local_backend/                        # Internal local backend process/runtime libraries
|       |   |-- models.dart                       # Public callbacks, results, process model, and exception
|       |   |-- dependencies.dart                 # Injected state, shell, process, health, clock, and ADB hooks
|       |   |-- service_preparation.dart          # Service path checks and package preparation
|       |   |-- launcher.dart                     # Byte-stable Windows/Unix launcher scripts
|       |   |-- process_control.dart              # Process start, liveness, shell, and termination behavior
|       |   |-- health.dart                       # Health probes, startup/shutdown waits, and log tails
|       |   |-- adb_reverse.dart                  # Best-effort Android device discovery and port reversal
|       |   |-- lifecycle.dart                    # Ordered start, status, and stop orchestration
|       |   `-- reset.dart                        # Contained tracked-artifact cleanup and directory pruning
|       |-- publisher_backend_starter.dart        # Public mock Publisher API workspace lifecycle facade
|       |-- publisher_backend_contract_controller.dart # CLI-internal Publisher API contract workflow facade
|       |-- publisher_backend_contract/                # Internal contract file and smoke-check libraries
|       |   |-- models.dart                       # Controller request/result models and injected HTTP factory
|       |   |-- paths.dart                        # Default and explicit normalized contract paths
|       |   |-- files.dart                        # Deterministic contract JSON reads and writes
|       |   |-- operations.dart                   # Ordered init and validate orchestration
|       |   `-- smoke/
|       |       |-- headers.dart                  # Stable runtime metadata and optional bearer headers
|       |       |-- transport.dart                # Relative URI resolution and HTTP method dispatch
|       |       |-- response.dart                 # Status, JSON, timeout, and reachability mapping
|       |       `-- coordinator.dart              # Ordered smoke execution and HTTP client disposal
|       |-- publisher_backend/
|       |   |-- models.dart                       # Public callbacks, requests, results, state, and exception
|       |   |-- dependencies.dart                 # Injected shell, process, health, clock, and delay hooks
|       |   |-- workspace.dart                    # Mock scaffold validation and managed-file writes
|       |   |-- state_store.dart                  # App-local runtime state JSON persistence
|       |   |-- launcher.dart                     # Byte-stable Windows/Unix launcher scripts
|       |   |-- process_control.dart              # PID liveness and termination behavior
|       |   |-- health.dart                       # Health probes, waits, and log-tail reads
|       |   |-- lifecycle.dart                    # Ordered run, status, and stop orchestration
|       |   |-- urls.dart                         # Validated desktop/emulator/USB URL projection
|       |   |-- generated_files.dart              # Shared mock middle-server file assembly
|       |   `-- generated_files/
|       |       `-- mock_templates.dart           # Source templates embedded by generated API workspaces
|       |-- cli/
|       |   |-- command_imports.dart              # Internal domain/API import surface for CLI libraries
|       |   |-- context.dart                      # Injected dependencies, sinks, and working directory
|       |   |-- runtime.dart                      # Root dispatch, aliases, errors, and exit-code mapping
|       |   |-- support.dart                      # Internal command support export surface
|       |   |-- core_commands.dart                # Create/build/validate/preview core commands
|       |   |-- artifact_commands.dart            # `artifact build` and `artifact verify`
|       |   |-- host_partner_commands.dart        # Partner handoff and host endpoint import commands
|       |   |-- workflow_commands.dart            # Higher-level workflow/status commands
|       |   |-- backend_commands.dart             # Local backend compatibility commands
|       |   |-- publisher_backend_commands.dart   # Optional publisher API starter/runtime commands
|       |   |-- publisher_backend_contract_commands.dart # API contract validation commands
|       |   |-- env_commands.dart                 # Environment and doctor commands
|       |   |-- json_output_helpers.dart          # Stable machine-readable CLI output helpers
|       |   |-- result_formatters.dart            # Human CLI formatting
|       |   |-- publisher_backend_output_helpers.dart # API command output formatting
|       |   |-- shared_helpers.dart               # Shared command validation/path helpers
|       |   |-- usage_helpers.dart                # CLI usage/help text
|       |   |-- miniprogram_cli_constants.dart    # Command names/defaults/limits
|       |   `-- private_models.dart               # CLI-internal values not exported as API
|-- templates/
|   `-- backend_workspace/                       # Files copied for generated mock publisher API workspaces
|-- test/                                       # CLI, generator, artifact, policy, host, and backend tests
|-- pubspec.yaml                                # CLI dependencies, executable, and package version
|-- CHANGELOG.md                                # Published and pending tooling changes
|-- README.md                                   # CLI command and workflow documentation
`-- analysis_options.yaml                       # Package analyzer configuration
```

All CLI failures should be actionable and have nonzero exit status. Preserve JSON output compatibility when commands are consumed by VS Code or scripts.

`MiniprogramCli` remains the public construction facade and must preserve its
constructor dependency-injection surface plus `run(List<String>)`. CLI
implementation belongs in normal Dart libraries under `cli/`; do not add Dart
`part` files, import the public tooling barrel, or import the public facade from
those libraries. `CliContext` owns injected domain services, stdout/stderr, and
the working directory. `runtime.dart` alone owns root command dispatch, aliases,
removed-command migration errors, exception mapping, and exit codes. Command
libraries own argument parsing and delegate business behavior to domain
controllers. Usage, human formatting, and JSON projection remain separate
support libraries. Preserve root and group help bytes, command/option aliases,
parser defaults and allowed values, stdout-versus-stderr routing, JSON property
order, exact failure text, exit codes `0`/`1`/`64`, and constructor injection
when extending the CLI.

Delivery validation executes in a stable order: repository roots, authored
manifests, an optional external manifest, published manifests, rollout rules,
capability policies, and secure API policies. Keep
`DeliveryRepositoryValidator` as the public facade, keep internal validators as
normal Dart libraries under `delivery_validation/`, and preserve message order,
codes, paths, severity, and text when extending validation.

Host integration public classes stay in the two `mini_program_*` facade files.
Implementation belongs in normal Dart libraries under `host_integration/` and
must not import the public tooling barrel or either facade. Preserve generated
file bytes, write order, public result ordering, and existing error text when
changing embedding. Capability installers may make a host provider available,
but they must never accept a mini-program permission policy. Generated
capability adapter files are host-owned after creation and must not be
overwritten automatically.

Android native capability installation is order-independent. Location, file,
camera, gallery, microphone, flashlight, QR, and media playback registrations
must go through the shared `capabilities/android/main_activity_editor.dart`;
gallery, QR, and Media3 native
dependencies must go through `capabilities/android/gradle_editor.dart`.
Feature installers own provider/channel templates and feature-specific Dart or
manifest edits, but must commit the complete write plan through
`file_transaction.dart`. Do not append new standalone generated registration
or Gradle blocks. Recognized legacy generated blocks may be migrated, while
malformed managed blocks and unrecognized host-owned files must fail before
any file is changed.

`embed init --android-separate-tasks` is an explicit opt-in. Plain `embed init`
retains standard in-host Flutter route navigation and its existing generated
output. Optional task integration lives under `embedding/android_tasks/`,
uses the same shared Android native setup registry and file transaction as
capability installers, and must preserve capability registrations in either
installation order. It generates five reusable non-exported task Activities,
a navigation delegate, and managed entrypoint blocks in the host's
`lib/main.dart`. Host UI opts in with
`MiniProgramScope(navigationDelegate: openMiniProgramInAndroidTask, ...)`.
The created-once `app_android_task_setup.dart` owns per-engine initialization;
Dart runtime/auth/cache objects are not shared across engines. Scaffold force
refreshes retain an installed task integration and preserve host-owned task
setup, composition, policies, and imported endpoints. Validate conflicts before
any writes. See `docs/android_separate_tasks_setup.md` for supported launch
options, capacity, build-target handling, and integration verification.

`embed init --android-separate-tasks --ai-assistant` is an additional explicit
opt-in. Its planner and Dart AST source editor live under
`embedding/ai_assistant/`; packaged `.template` resources generate provider-neutral
Flutter host code without adding host dependencies. Use the existing file
transaction after all task/assistant validation. Standard and task-only output
remain unchanged. Parse the host's one MaterialApp/router root before composing
its builder; preserve Navigator keys, Router config and existing builder behavior.
Malformed or ambiguous roots and unmanaged file collisions fail before writes.
Preserve the created-once `app_ai_setup.dart`, imported policy/endpoints and custom
per-engine configuration, and retain installed AI integration on force refresh.
The generated runtime supplies one interaction controller per engine. One host
coordinator owns model work; task views are clients. The assistant relay observes
window focus through ActivityAware/ViewTreeObserver instead of modifying custom
host Activity lifecycle methods. It is registered by the optional task channel.
Generated model interfaces and the optional bounded host-server HTTPS adapter
must remain provider-neutral: no model IDs, provider keys or personal fixtures.
HostAiAction registers only explicit visible host taps outside SDK semantics;
duplicate, disabled, hidden, clipped and stale registrations cannot execute.
Only a successful registered native launch authorizes an app/session handoff.
See `docs/host_ai_assistant_setup.md` and run
`tools/test_generated_ai_assistant.py` in an initialized disposable Flutter host
to exercise the emitted source, not just its generator strings.

Host run and endpoint-import public classes stay in
`mini_program_host_controller.dart`. Implementation belongs in normal Dart
libraries under `host_endpoint/` and must not import the public tooling barrel
or controller facade. Preserve generated endpoint, registry, policy JSON, and
policy-resolver bytes; resolver/registry/endpoint write order; managed-file
checks; requested-versus-accepted authority; unknown accepted fields; normal
re-import, `--force`, and `--accept-requested-policy` behavior; and exact public
errors and process arguments.

Portable artifact public classes stay in `mini_program_artifacts.dart`; its
implementation belongs in normal Dart libraries under `artifact_pipeline/`.
Preserve canonical JSON bytes, checksum record ordering, immutable version
conflict behavior, atomic `catalog.json`/`latest.json` updates, staging cleanup,
validation order, error codes/messages/details, and result JSON. Build and
verification internals must not import the public tooling barrel or artifact
facade.

Static and legacy publishing public APIs stay available through
`mini_program_static_publisher.dart` and `mini_program_publisher.dart`.
Implementation belongs in normal Dart libraries under `publishing/` and must
not import the public tooling barrel or either facade. Both adapters delegate
portable bundle creation to `artifact_pipeline/`; do not duplicate artifact
layout, checksums, catalog, or immutable-version behavior in publishing code.
Preserve static app-scoped clean containment, instruction and `.nojekyll`
bytes, recursive file-record ordering and portable paths, publish timestamps,
artifact-error mapping, constructor injection, and result fields. Preserve the
legacy backend API-root requirement, build-before-validation timing, exact
pre/post validation calls and failures, completed-build adaptation, direct JSON
screen counting, result JSON property order, and exact public errors. The
legacy backend-workspace path remains compatibility behavior; new portable
workflows should use `miniprogram artifact build`.

Preview public classes stay in the three `mini_program_preview_*` facade files.
Implementation belongs in normal Dart libraries under `preview_runtime/` and
must not import the public tooling barrel or preview facades. Preserve generated
preview-host bytes, HTTP routes and no-store/CORS headers, status transitions,
watcher debounce/coalescing, Flutter process arguments and cleanup, ADB reverse
behavior, LAN host selection, diagnostic text, and public dependency-injection
signatures when changing preview behavior.

Local CLI state public models and `LocalCliStateStore` stay available through
`local_cli_state.dart`. Persistence implementation belongs in normal Dart
libraries under `local_state/` and must not import the public tooling barrel or
facade. Preserve `.mini_program` filenames, JSON property order and bytes,
artifact replacement and sorting, path normalization, local search-root order,
upward discovery, global fallback precedence, default OS workspace paths, and
exact persistence error text. These files are local operational state and must
never contain publisher secrets or become artifact inputs.

Local artifact-backend public callbacks, result models, exceptions, and
`LocalBackendController` stay available through `local_backend_controller.dart`.
Implementation belongs in normal Dart libraries under `local_backend/` and
must not import the public tooling barrel or controller facade. Preserve path
validation and package preparation order, launcher bytes and process arguments,
health timeouts and messages, state write/clear timing, best-effort ADB reverse
behavior, tracked legacy/canonical artifact reset ordering and containment
checks, injected test hooks, and exact public errors. Local backend process
state and logs remain ignored operational files, not portable artifact
content.

Local artifact-host initialization request/result/error types and
`LocalBackendInitializer` stay available through
`local_backend_initializer.dart`. Implementation belongs in normal Dart
libraries under `local_backend_initialization/` and must not import the public
tooling barrel or initializer facade. Preserve explicit/default workspace path
normalization, explicit-before-installed template discovery, missing-template
errors, recursive non-link traversal, lexical entity order, byte-preserving
copies, exclusion of `.dart_tool`, `build`, `coverage`, `.packages`, and
`pubspec.lock` generated state, unchanged-file skips, immediate non-force
conflict failure, force replacement without reporting overwritten files as
created, copy completion before state persistence, local-before-global state
writes, initialized-time preservation, updated-time refresh, state-path
inclusion, final created-path sorting, exact errors, and constructor dependency
injection. Initialization may scaffold files and state only; starting/stopping
the artifact host remains owned by `LocalBackendController`.

Workflow-status public models, `MiniProgramWorkflowStatusController`, and the
backend JSON helper stay available through `mini_program_workflow_status.dart`.
Implementation belongs in normal Dart libraries under `workflow_status/` and
must not import the public tooling barrel or status facade. Preserve inspection
order, local-before-global discovery, result-map property order, workspace type
detection, build and entry-screen checks, partner/endpoint/registry ordering,
best-effort source scanning, validation mutation timing, redaction of legacy
backend secrets, remote-provider removal messaging, next-action order, severity
rules, and public dependency-injection signatures.

Mini-program scaffold public request, result, error, and coordinator types stay
available through `mini_program_scaffolder.dart`. Implementation belongs in
normal Dart libraries under `scaffolding/` and must not import the public
tooling barrel or scaffolder facade. Preserve validation order and exact error
text, repository and standalone path behavior, capability ordering, local
dependency resolution, managed-file insertion and write order, generated bytes,
force-overwrite behavior, unrelated files, and mock Publisher API append order.
The scaffold and `PublisherBackendStarter` share the normal internal
`publisher_backend/generated_files.dart` library; do not duplicate those
templates or expose that generator from the public barrel.

Mock Publisher API public callbacks, request/result/state models, exception,
and `PublisherBackendStarter` stay available through
`publisher_backend_starter.dart`. Implementation belongs in normal Dart
libraries under `publisher_backend/` and must not import the public tooling
barrel or starter facade. Preserve scaffold validation order and exact errors,
managed-file bytes and created-path ordering, launcher bytes and process
arguments, app-local state JSON property order, injected shell/process/health/
clock/delay behavior, health retry timing, log-tail formatting, stale process
handling, start/status/stop ordering, and URL validation. The mock runtime is a
local development aid; do not merge it with artifact-owned Publisher API
contract workflows or expose production provider configuration through it.

Development-build public request, result, error, process-runner, and
`MiniProgramBuilder` types stay available through `mini_program_builder.dart`.
Implementation belongs in normal Dart libraries under `build_pipeline/` and
must not import the public tooling barrel or builder facade. Preserve project
and manifest validation order, exact errors, repository and standalone paths,
`dart pub get` timing, build-script discovery, process arguments and
environment, failure formatting, entry-screen validation order, JSON data
resource traversal and limits, result-map property order, and `skipPubGet`
behavior. Development output remains `mp/.build`; immutable packaging remains
owned by `artifact_pipeline/`.

Partner-handoff public model, package request/result, exception, and controller
types stay available through `mini_program_partner_handoff.dart`.
Implementation belongs in normal Dart libraries under `partner_handoff/` and
must not import the public tooling barrel or handoff facade. Preserve schema
v1/v2 compatibility, schema-v3 field and JSON property order, legacy
`apiBaseUrl` fallback, artifact URL normalization, constructor and parser
validation order, exact errors, immutable requested-policy values, sensitive
cache-key rejection, deterministic pretty JSON with its trailing newline,
default output naming, and normalized absolute paths. Requested cache,
Publisher API, and device permissions are publisher input only; host import and
accepted-policy generation remain the authority boundary under `host_endpoint/`.

Workspace-path public result/exception types and `MiniProgramPathResolver` stay
available through `mini_program_path_resolver.dart`. Implementation belongs in
normal Dart libraries under `path_resolution/` and must not import the public
tooling barrel or resolver facade. Preserve absolute normalization, explicit
mini-program root precedence, explicit repo candidate precedence, current-root
and `./<id>` fallback order, immediate failure for an invalid explicit
mini-program root, manifest-ID matching, upward repo discovery order,
repo-managed detection, checked-path order/text, and exact public errors.

Doctor public callback/check/result types and `MiniprogramDoctor` stay
available through `miniprogram_doctor.dart`. Implementation belongs in normal
Dart libraries under `doctor/` and must not import the public tooling barrel or
doctor facade. Preserve constructor dependency injection, check order, labels,
statuses, summaries, details, first non-empty command-output line selection,
local-before-global workspace discovery, stale workspace rejection, repo
fallback, backend status mapping, and exact skipped/warning/error behavior.
Doctor diagnostics are read-only and provider-neutral; they must not initialize
workspaces, start services, alter policy, or persist state.

Publisher API contract controller types stay available through the historical
`publisher_backend_contract_controller.dart` library used by the CLI; they are
not exported from the package barrel. Implementation belongs in normal Dart
libraries under `publisher_backend_contract/` and must not import the public
tooling barrel or controller facade. Preserve contract construction before
path writes, normalized default/explicit paths, deterministic two-space JSON
and trailing newline, shared-contract parser validation order and errors,
smoke-case order, one owned HTTP client per smoke run, unconditional disposal,
relative endpoint resolution, HTTP method/body behavior, stable runtime header
names and bearer normalization, per-route timeout, empty-body JSON acceptance,
status-before-JSON failure precedence, route result text/error codes, and
token-free public output. Do not merge these libraries with
`publisher_backend/`, which owns mock Publisher API workspace lifecycle rather
than the artifact contract workflow.

### `packages/mini_program_vscode`

The extension is a thin user interface over CLI capabilities. Business rules belong in tooling so terminal and editor workflows behave the same.

```text
packages/mini_program_vscode/
|-- src/
|   |-- extension.ts                            # Activates extension and registers commands/views
|   |-- cli.ts                                  # CLI discovery and invocation facade
|   |-- diagnostics.ts                          # Maps CLI/project issues to VS Code diagnostics
|   |-- workflowStatus.ts                       # Reads and refreshes CLI workflow status
|   |-- statusTree.ts                           # VS Code tree view provider
|   |-- statusTreeModel.ts                      # Editor-independent status tree model
|   |-- hostIntegration.ts                      # Guided host embedding/import integration
|   |-- guidedWorkflows.ts                      # Multi-step editor workflows
|   |-- commands/
|   |   |-- coreCommands.ts                     # Create/build/validate/preview command handlers
|   |   |-- hostCommands.ts                     # Host integration handlers
|   |   |-- partnerCommands.ts                  # Partner handoff handlers
|   |   |-- localBackendCommands.ts             # Local backend handlers
|   |   |-- publisherBackendContractCommands.ts # Publisher API contract handlers
|   |   |-- environmentCommands.ts              # Doctor/environment handlers
|   |   `-- guidedCommands.ts                   # Guided workflow entry points
|   `-- extensionSupport/
|       |-- index.ts                            # Support-module export barrel
|       |-- workspace.ts                        # Workspace/project path discovery
|       |-- prompts.ts                          # Consistent VS Code user prompts
|       |-- jsonValues.ts                       # Safe parsing of CLI JSON values
|       |-- commandRunner.ts                    # Process execution and output handling
|       `-- cliCapabilities.ts                  # Detects installed CLI command support/version
|-- test/                                       # Node tests for commands, status, diagnostics, and registration
|-- media/                                      # Extension/marketplace icons
|-- package.json                                # Extension manifest, commands, views, scripts, and version
|-- package-lock.json                           # Reproducible npm dependency resolution; update with npm
|-- tsconfig.json                               # TypeScript compiler configuration
|-- .vscodeignore                               # Excludes development-only files from packaged extensions
|-- mini-program-tools-*.vsix                   # Built extension release archives; do not edit as source
|-- README.md                                   # Marketplace/user documentation
|-- CHANGELOG.md                                # Extension release notes
`-- LICENSE                                     # Extension package license copy
```

`out/` and `node_modules/` are generated. Edit `src/`, then compile and test with npm.

All Dart package roots also use the following conventional files where present:

```text
packages/<dart-package>/
|-- pubspec.yaml                                # Published dependency constraints, SDK floor, and version
|-- pubspec.lock                                # Current checked-in local resolution where already tracked
|-- pubspec_overrides.yaml                      # Local cross-package path overrides for repository development
|-- analysis_options.yaml                       # Analyzer/lint configuration
|-- README.md                                   # Public package usage documentation
|-- CHANGELOG.md                                # Release history and pending release notes
|-- LICENSE                                     # Package license copy
`-- .gitignore                                  # Package-specific generated/local exclusions where present
```

Do not add or remove lock/override files mechanically across all packages. Preserve each package's existing repository convention.

### Example Mini-Programs

These projects are executable documentation. Their source is authoritative; generated `mp/.build` output is disposable.

```text
mini_programs/
|-- mp_profile_center/                          # Basic profile/layout/image/navigation example
|-- mp_rewards_center/                          # Backend bindings, auth builder, lazy chunks, and load-more example
|-- food_order/                                 # Food Order mock API, cart, checkout and retry fixture
`-- recharge/                                   # Static recharge/form/action fixture

mini_programs/<project>/
|-- manifest.json                               # App ID, title, version, SDK requirement, and entry screen
|-- pubspec.yaml                                # Authoring dependency, normally `mini_program_ui`
|-- mp/
|   |-- program.dart                            # Program/screen registry used by the build script
|   |-- screens/*.dart                          # Maintained screen definitions using widget constructors
|   `-- .build/                                 # Generated development JSON; ignored and safe to rebuild
|-- tool/build_mp.dart                          # Project build entry that writes deterministic screens
`-- README.md                                   # Example-specific run and behavior notes
```

Do not edit generated JSON to implement a feature. Edit `mp/*.dart`, rebuild, and verify the resulting artifact.

### Reference Hosts

```text
hosts/
|-- mp_only_host/                               # Smallest reference host for pure Mp static screens
|-- super_app_host/                             # Full first-party host: discovery, bridge, auth, cache, offline, secure API
`-- partner_app_host/                           # External partner host with a deliberately narrower capability surface

hosts/mp_only_host/
|-- lib/main.dart                               # Entire minimal host, bundled source, bridge, and launch example
|-- android/app/src/main/kotlin/.../             # Host Activity plus five reusable mini-program Activity/task slots
|-- assets/                                     # Bundled static profile and pure-Dart food interaction fixtures
|-- test/widget_test.dart                       # Default native bridge, catalog layout, and launch failure smoke tests
|-- integration_test/foreground_interaction_test.dart # Embedded/task lifecycle and optional live-model flow
|-- test_driver/integration_test.dart           # Device test driver; run without start-paused for multiple engines
|-- tool/build_ai_food_fixture.dart             # Pure-Dart source for the food fixture; regenerate its assets here
|-- android/, ios/, web/, ...                   # Flutter-generated platform runners and configuration
`-- pubspec.yaml                                # Flutter dependencies and bundled assets

hosts/{super_app_host,partner_app_host}/
|-- lib/app/                                    # Flutter application shell, routes, and host-level UI
|-- lib/bridge/                                 # Host action bridge implementations
|-- lib/capabilities/                           # Capability registrations and policy decisions
|-- lib/mini_programs/                          # Endpoint/registry/loading integration for mini-programs
|-- lib/services/                               # Host-owned services such as auth and secure API adapters
|-- assets/                                     # Bundled artifact snapshots used by reference/offline tests
|-- test/                                       # Host integration and widget tests
|-- android/, ios/, web/, ...                   # Flutter-generated platform runners and configuration
`-- pubspec.yaml                                # Flutter dependencies and bundled assets
```

Bundled host assets are copies, not authoring source. Synchronize maintained examples with `tools/sync_assets.ps1` instead of hand-editing both locations.

The minimal host uses native Android windows directly, without a presentation
mode flag or in-app tab-strip fallback. It has a separate named task affinity
for the host and each of five live mini-program slots. Each slot has a real
Activity component with `singleTask` launch mode; app IDs are assigned from
Android's existing task records, and reopening an app brings that task forward. A full pool reports a
limit without silently disposing another app. Back returns to the host without
finishing the mini-program. Native tasks belong to the host's Activity and
manifest integration; the Dart SDK supplies runtime and lifecycle handling.
Changes to native window integration require release-APK testing as well
as Flutter tests. Verify both native task IDs and visible Recent apps cards on
target OEM ROMs; emulator task dumps alone do not establish phone compatibility.
`tools/inspect_android_windows.ps1` captures a connected device's installed build,
launcher version, task records, affinities, and running activities without
rebuilding or installing.

Actual Vivo S10 Pro / Android 13 / OriginOS 3 testing on 2026-10-18 found that
launcher `com.bbk.launcher2` version `13.5.1.280` filters ordinary apps to one
visible Recent apps card per package/user despite separate live native tasks.
Inspection of its `VivoTaskRules` confirmed explicit WeChat `.AppBrandUI`
exceptions. Separate processes do not bypass this package-based rule. Do not
claim universal separate-card support or rebuild speculatively for this ROM.
See `docs/android_native_windows_compatibility.md` for evidence and integration
limits; other launcher versions require their own verification.

The SDK-provided one-window workspace, running-app strip, and live transfer
between native and in-app presentation are deferred. Preserve their proposed
behavior in `docs/android_in_app_workspace_future.md`; do not present them as
available SDK features or add automatic OEM fallback. Keep existing
`MiniProgramPage`/route APIs and `MiniProgramVisibility` lifecycle support.

All three reference Android hosts use Flutter `3.47.1` (the host package
constraint is `>=3.47.0`), AGP `9.1.0`, Gradle `9.3.1`, Kotlin `2.4.0`, and Java
`17`. Keep their `settings.gradle.kts`, Gradle wrapper, and app compiler
configuration aligned. AGP supplies built-in Kotlin;
do not apply `kotlin-android` to the app module. Configure the JVM target through
`kotlin.compilerOptions`, keep `android.builtInKotlin=true` and
`android.newDsl=false` for Flutter's legacy Android DSL integration, and disable
Kotlin incremental compilation for the Windows C: pub-cache / D: checkout
layout. Repository smoke CI pins the same Flutter version. Preview hosts inherit
their Android toolchain from the installed `flutter create`; embedding and
capability installers preserve the host's toolchain versions. After upgrading an
existing host checkout, run `flutter pub upgrade` so ignored local lockfiles do
not retain an older Android plugin build that is incompatible with the new
cross-drive Kotlin configuration.

Generated host integration normally lives in an application's `lib/mini_program/` directory:

```text
lib/mini_program/
|-- mini_program.dart                           # Generated public barrel; ordinary host UI imports only this
|-- mini_program_host_setup.dart                # Host-owned runtime composition; created once and preserved
|-- mini_program_runtime_setup.dart             # Generated SDK/cache/runtime construction
|-- mini_program_endpoints.dart                 # Endpoint-import generated artifact routes plus accepted policies
|-- mini_program_registry.dart                  # Generated app ID to endpoint registry
|-- mini_program_policies.json                  # Host-owned requested/accepted policy source of truth
|-- mini_program_policy_resolver.dart           # Generated Dart mapping for accepted cache/state/device policy
|-- mini_program_launcher.dart                  # Generated dynamic and registry-based launch helpers
|-- mini_program_android_tasks.dart             # Optional generated task delegate/root widget
|-- app_android_task_setup.dart                 # Optional host-owned secondary-engine composition
|-- app_android_location_provider.dart          # Optional host-owned adapter installed by the location capability command
|-- app_android_file_transfer_provider.dart     # Optional host-owned streaming file adapter
|-- app_android_camera_provider.dart            # Optional host-owned delegated system-camera adapter
|-- app_android_flashlight_provider.dart        # Optional host-owned CameraManager torch adapter
|-- app_android_qr_scanner_provider.dart        # Optional host-owned QR-only CameraX/ML Kit adapter
|-- app_android_display_brightness_provider.dart # Optional host-owned window-brightness adapter
`-- app_host_bridge.dart                        # Host-owned capability implementation; created once and preserved
```

Android capability commands place tooling-owned Kotlin sources under the host
package's `mini_program/generated/<capability>/` directory. Shared native code
lives under `mini_program/generated/shared/`, and
`MiniProgramNativeSetup.kt` owns deterministic registration. `MainActivity.kt`
remains host-owned and contains only one managed
`MiniProgramNativeSetup.register(flutterEngine)` call. Keep custom host-native
files outside `mini_program/generated/`. QR and Media3 dependencies are
generated under `android/app/mini_program/` and applied once by the app Gradle
file. Recognized older root sources and inline dependency blocks migrate in the
same rollback-capable transaction; ambiguous files stop installation.

Android one-time approximate location additionally installs
`MiniProgramLocationChannel.kt` in the generated location directory and adds
only `ACCESS_COARSE_LOCATION`. Run
`miniprogram host capability init location --platform android` once per host.
The installer never edits accepted app policy; provider availability and app
authorization remain separate controls.

Android Publisher API file transfer additionally installs
`MiniProgramFileTransferChannel.kt` in the generated file directory and uses
the system document picker plus scoped `MediaStore.Downloads`. Run
`miniprogram host capability init file --platform android` once per host. The
installer adds no broad storage permission and does not accept file policy for
any app.

Android camera capture installs `MiniProgramCameraChannel.kt`, a private
FileProvider cache path, and a Dart provider, then uses the system camera via
Activity Result. It upgrades a standard `FlutterActivity` host to
`FlutterFragmentActivity`; no CameraX dependency or Flutter camera plugin is
added. Android flashlight installs `MiniProgramFlashlightChannel.kt` and uses
CameraManager/TorchCallback with runtime CAMERA permission. Run the respective
`host capability init camera|flashlight --platform android` command once per
host. Both accepted app policies remain denied until host review.

Android QR scanning installs `MiniProgramQrScannerChannel.kt`, a dedicated
CameraX scanner activity, bundled ML Kit barcode detection configured for QR
only, and a Dart provider. Run
`miniprogram host capability init qr --platform android` once per host. The
scanner owns its torch while open, requires an explicit user gesture, returns
inert data, and never automatically opens URLs. Provider installation does not
accept `permissions.qrScanner` for any mini-program.

Android system sharing installs `MiniProgramShareChannel.kt` and a host-owned
Dart provider. Run `miniprogram host capability init share --platform android`
once per host. It uses Android's chooser, adds no permission or dependency,
revalidates opaque media ownership, grants only temporary URI access to the
selected receiving app, and reports only that the chooser opened. Provider
installation does not accept `permissions.share` for any mini-program.

Android temporary display brightness installs
`MiniProgramDisplayBrightnessChannel.kt` and a host-owned Dart provider. Run
`miniprogram host capability init display-brightness --platform android` once
per host. It modifies only the active activity window, adds no Android
permission or dependency, and restores system-controlled brightness whenever
the owning scope ends or the host leaves the foreground. Installation does not
accept `permissions.displayBrightness` for any mini-program.

Android microphone recording installs a foreground MediaRecorder channel, a
host-owned Dart adapter, RECORD_AUDIO permission, and a private FileProvider
subclass/cache path. Its provider must have a distinct component class so
Android does not confuse its authority with the camera or gallery provider.
Run `miniprogram host capability init microphone --platform android`.
Accepted per-app `permissions.microphone` remains disabled until host review.
Only one recorder captures across task engines; background/hidden transitions
finalize audio and disposal cancels capture. Re-running the audio capability
installer refreshes tooling-managed Media3 to resolve owned audio references
without replacing the host-owned Dart playback adapter. See
`docs/android_microphone_recording.md` for API, limits, and lifecycle details.

`embed init --force` refreshes scaffold-generated files but must preserve
`mini_program_host_setup.dart`, `app_host_bridge.dart`,
`mini_program_policies.json`, and endpoint-import generated output. Read
generator headers before editing generated Dart. Preserve host-owned files and
accepted policy fields when running import/update commands.

### Backend References

```text
backend/
|-- api/
|   |-- manifests/                              # Legacy/reference manifest delivery fixtures
|   |-- screens/                                # Legacy/reference screen delivery fixtures
|   |-- capability-policies/                    # Host capability policy fixtures
|   |-- rollout-rules/                          # Delivery rollout fixtures
|   `-- secure-api-policies/                    # Secure host API policy fixtures
`-- local_backend_service/
    |-- bin/server.dart                         # Starts the local Dart HTTP reference service
    |-- lib/local_backend_service.dart           # Public service export
    |-- lib/src/local_backend_handler.dart       # Request routing and artifact/API response handling
    |-- lib/src/manifest_delivery_selection.dart # Selects manifest versions/rollouts
    |-- lib/src/secure_feedback_handler.dart     # Reference secure feedback endpoint
    |-- lib/src/backend_response_contracts.dart  # Local service response shapes
    |-- lib/src/backend_observability.dart       # Local service logging/metrics hooks
    |-- test/                                   # Handler, selection, contract, and security tests
    `-- pubspec.yaml                            # Standalone Dart service dependencies
```

This backend is a development/reference implementation. Real publisher middle-servers remain independent deployments and must not be coupled into the SDK.

### Documentation

```text
docs/
|-- quickstart_static_miniprogram_to_host.md    # Beginner path from static app source to host loading
|-- mini_program_authoring.md                   # `Mp` nodes/actions, bindings, state, backend, and lazy patterns
|-- embed_existing_flutter_app.md               # Add SDK and generated integration to an existing Flutter host
|-- android_separate_tasks_setup.md             # Optional task CLI setup, wiring, ownership, and verification
|-- android_native_windows_compatibility.md     # Native task behavior, confirmed Vivo card filtering, and diagnostics
|-- android_in_app_workspace_future.md          # Deferred optional one-window workspace and state-handover design
|-- android_microphone_recording.md             # Foreground voice-note setup, accepted policy, ownership, and verification
|-- static_artifact_runtime_api_e2e_guide.md    # Complete static artifact plus optional runtime API flow
|-- middle_server_api_lambda_dynamodb.md        # Concrete provider example, not a platform dependency
`-- publisher_backend_https_api_roadmap.md      # Publisher API contract/runtime guidance and future evolution
```

Update docs when a public command, file layout, policy schema, action, or host setup changes.

### Repository Tools

```text
tools/
|-- create_mini_program.ps1                     # PowerShell wrapper for project creation
|-- build_mini_program.ps1                      # PowerShell wrapper for development builds
|-- init_mini_program_embedding.ps1             # PowerShell wrapper for host integration generation
|-- inspect_delivery.ps1                        # Inspects static delivery output
|-- publish_mini_program.ps1                    # Legacy local/static publishing wrapper
|-- publish_local_backend.ps1                   # Prepares/runs the local reference backend
|-- validate_delivery.ps1                       # Validates manifests/screens/assets and delivery rules
|-- sync_assets.ps1                             # Rebuilds/copies example artifacts into reference hosts
|-- smoke_repo.ps1                              # Repository-level smoke checks
|-- verify_global_cli.ps1                       # Verifies globally activated `miniprogram` behavior
`-- verify_mp_engine_release.ps1                # Cross-package release compatibility checks
```

Use the `miniprogram` CLI for normal user workflows. Use these scripts for repository maintenance, compatibility, and CI-style checks.

## Static Artifact Layout

`miniprogram artifact build` creates a portable storage-neutral tree inside a mini-program project:

```text
artifacts/
`-- <appId>/
    |-- latest.json                             # Active manifest copy, written atomically after a complete build
    |-- catalog.json                            # Available immutable versions and release metadata
    `-- <version>/
        |-- manifest.json                       # Runtime manifest for this exact version
        |-- publisher_backend.json              # Optional validated artifact-owned Publisher API declaration
        |-- release.json                        # Release identity and bundle metadata
        |-- checksums.json                      # Integrity hashes for all immutable release files
        |-- screens/
        |   `-- <screenId>.json                 # Validated static screen documents
        `-- assets/                             # Images/fonts/static files referenced by the screens
```

The host's `artifactBaseUrl` points to the public root that contains the canonical `artifacts/` directory. The SDK appends `artifacts/<appId>/latest.json`. For example, if storage serves the calculator pointer at `https://example.test/artifacts/calculator/latest.json`, use `https://example.test/` as the base.

Rules:

- Never replace `artifacts/<appId>/<publishedVersion>/` after publication.
- Bump `manifest.json` version before building changed content.
- Build the complete version directory and checksums before atomically updating the active `latest.json` manifest.
- Run `miniprogram artifact verify` after copying to local portable output and again in deployment automation when possible.
- `.nojekyll` and storage-specific metadata may exist at the deployment root, but the runtime format stays provider-neutral.

## Runtime System

### Loading and Rendering

1. The host resolves `MiniProgramEndpoint` from the app registry.
2. `HttpMiniProgramSource` fetches `artifacts/<appId>/latest.json`, then the selected screen files and optional versioned Publisher API contract.
3. `ManifestLoader` validates compatibility, loads the optional contract, and uses accepted host policy.
4. On a network failure, valid cached manifest/screens may render while `SdkOfflineNotice` appears temporarily.
5. `MpScreenRenderer` strictly validates each screen document.
6. Bindings are resolved against live state, launch inputs, forms, and approved backend snapshots.
7. Runtime widgets subscribe only to relevant state where possible; avoid replacing the entire screen to update one value.

### Current Widget Catalog

See [the generated API index](docs/api/widgets.json) for the current public widget constructors and builders. Actions such as
`MpState.*`, `MpMath.*`, `MpCache.*`,
`MpLocation.*`, `MpFile.*`, `MpCamera.*`, `MpFlashlight.*`, and
`MpQr.scan`, `MpAudio.*`, and `MpVideo.*` are not widgets and are excluded
from these totals.

Layout and structure:

- `MpPage`: owns a screen's safe area and background without legacy outer padding; it is valid only at the root.
- `MpResponsive`: selects compact, medium, or expanded content from local available width and inherited page breakpoints.
- `MpConstrainedContent`: centers content under a maximum logical width with bounded horizontal padding.
- `MpAppBar`: renders a standalone Material app bar with custom title/leading/action slots, colors, alignment, sizing, spacing, and elevation; mini-programs own its UI.
- `MpColumn`: lays out children vertically in source order.
- `MpRow`: lays out children horizontally in source order.
- `MpSizedBox`: reserves a validated fixed width, height, or both.
- `MpPadding`: adds explicit edge insets around one child.
- `MpAlign`: positions one child using a supported alignment value.
- `MpCenter`: centers one child; it is the concise form of centered alignment.
- `MpSpacer`: consumes remaining flex space inside a bounded row or column.
- `MpExpanded`: makes a child fill its assigned remaining flex space.
- `MpFlexible`: gives a child flexible space with a configurable flex and fit.
- `MpContainer`: applies sizing, padding, color, border, and radius to one child.
- `MpScrollView`: creates a one-child scrolling viewport for general content.
- `MpListView`: renders static children in a vertical or fixed-height horizontal scrolling list.
- `MpSafeArea`: keeps one child clear of host display cutouts and system insets.
- `MpVisibility`: shows or hides one child with optional layout-size and state preservation.
- `MpOpacity`: paints one child with validated alpha without changing its layout.
- `MpAspectRatio`: constrains one child to a stable width-to-height ratio.
- `MpStack`: overlays children in paint order.
- `MpPositioned`: places a child by stack edges; it is meaningful as a direct stack child.
- `MpDivider`: draws a horizontal separator with configurable thickness and color.
- `MpGrid`: lays out static children with fixed columns or bounded adaptive columns derived from minimum item width.
- `MpWrap`: flows children onto additional horizontal or vertical runs when space is exhausted.
- `MpCard`: gives one child the platform's standard framed card treatment.
- `MpSection`: groups a title, optional subtitle/action, and one content child.
- `MpTheme`: applies lightweight mini-program color and typography tokens to a subtree.

Display and visualization:

- `MpText` and `MpHeading` share responsive typography, optional bounded auto-sizing and expansion. See docs/typography.md and SDK widgets/typography.dart.
- `MpRichText` uses the same paragraph layout controls and supports nested spans with a shared count, depth and text budget.
- `MpHeading`: renders hierarchy-aware heading text with supported heading styling.
- `MpImage`: renders a validated image source with optional placeholder and error nodes.
- `MpIcon`: renders a supported named icon with semantic and visual options.
- `MpAvatar`: renders a compact person/entity image or fallback identity presentation.
- `MpAlert`: renders a tone-aware inline status or warning message.
- `MpProgress`: renders bounded linear progress from a required value and maximum.
- `MpEmptyState`: renders a standardized no-data/error-style message with optional action.
- `MpChip`: renders a compact label that may optionally dispatch an action.
- `MpBadge`: renders a small tone-aware status label.
- `MpLineChart`: renders one ordinal numeric series from bound data with points, grid, area, labels, and tooltips.
- `MpVideoView`: renders one policy-controlled inline video surface whose source is an artifact asset or accepted Publisher API route.
- `MpSkeleton.box`: renders a rectangular loading placeholder.
- `MpSkeleton.text`: renders a text-line loading placeholder.
- `MpSkeleton.circle`: renders a circular loading placeholder.
- `MpSkeleton.card`: renders a card-sized loading placeholder.
- `MpSkeleton.list`: renders a repeated list of loading placeholders.

Inputs and controls:

- `MpPrimaryButton`: renders the standard high-emphasis command button.
- `MpSecondaryButton`: renders the standard lower-emphasis command button.
- `MpButton`: renders a fully styled text command button with stable dimensions.
- `MpIconButton`: renders a semantic icon command with explicit size and decoration.
- `MpFloatingActionButton`, `.small`, `.large`, and `.extended`: render standalone Material action buttons; position them with existing stack/positioned nodes.
- `MpBottomNavigationBar`: renders Material 3 section navigation with 2â€“5 items, state-controlled selection, existing actions, selected icons, label behavior, disabled items, and styling.
- `MpTap`: makes an arbitrary child subtree a semantic action target without changing its visual structure.
- `MpListTile`: renders a scan-friendly row with title, subtitle, leading/trailing content, and optional action.
- `MpTextInput`: edits one single-line form/state value.
- `MpSearchInput`: performs debounced Publisher API search and writes bounded result state.
- `MpSearchField`: edits live state and dispatches caller-provided local search actions after debounce or submit.
- `MpStateTextField`: edits bounded single-line or multiline live state with optional actions and explicit presentation colors.
- `MpTextArea`: edits one multiline form/state value.
- `MpDropdown`: selects one value from validated labeled options.
- `MpCheckbox`: edits a boolean form/state value.
- `MpRadioGroup`: selects one value from a visible group of labeled options.
- `MpDateTime.dateField`: selects a Gregorian date using a host Material calendar dialog.
- `MpDateTime.timeField`: selects a clock time using a host Material time dialog.
- `MpDateTime.dateRangeField`: selects an inclusive start/end date range.
- `MpForm`: groups controls under a form identifier for validation and submission.
- `MpFormSubmit`: validates and submits a form through its configured action behavior.

Dynamic data and lifecycle:

- `MpRepeat`: renders a bounded template for each item in a bound list, with optional empty and separator nodes.
- `MpLazy.section`: mounts a section through lifecycle-owned actions with placeholder, retry, error, and optional cache hydration.
- `MpLazy.chunk`: renders bounded paged data with initial load, load-more, cache, empty, error, loading, and end states.
- `MpInitialize`: runs a non-empty action list once per mounted instance before revealing its child, with bounded retries.
- `MpCondition`: reactively chooses true or false child content from a boolean literal or binding.
- `MpTimer.countdown`: owns a deadline-based countdown, writes remaining state, and optionally dispatches completion.
- `MpStateScope`: owns a state prefix and may clear that prefix when its subtree is disposed.
- `MpActionScope`: defines reusable named actions for descendants without duplicating sequences.
- `MpStateBuilder`: rebuilds one child template only for the declared live-state keys.
- `MpAuthBuilder`: selects loading, signed-out, signed-in, or error content from host-owned authentication state.
- `MpBackendBuilder`: loads one Publisher API request and renders its loading, success, empty, or error content.
- `MpPagedBackendBuilder`: renders Publisher API pagination while preserving loaded items during additional-page failures.
- `MpRefreshIndicator`: supplies root-level pull-to-refresh, prevents concurrent refreshes, and preserves existing content on failure.
- `MpDisplay.brightnessScope`: temporarily raises or lowers host-window
  brightness while its child is mounted, under host policy with automatic
  restoration.

Aliases do not add runtime node types:

- `MpForEach`: alias for `MpRepeat`.
- `MpSearch.input`: namespace alias for `MpSearchInput`.

When adding or changing a widget, update this catalog together with the UI
serialization tests, SDK validator, SDK renderer, package documentation, and
the widget count above.

### Actions and State

`MpAction` JSON is dispatched by the SDK, not evaluated as arbitrary Dart or JavaScript. Sequence steps resolve bindings immediately before each step, stop on failure, and may feed later state/cache/history actions.

Important state APIs include:

- `MpState.set`, `setDefault`, `patch`, `copy`, `toggle`, `increment`, and `decrement`.
- Text transforms: `appendText` and `backspace`.
- List transforms: append, prepend, insert, remove-at, and remove-value.
- `MpStateManager.batchUpdates` for synchronous, nested, rollback-capable host/runtime batches.
- `MpStateScope` for lifecycle-owned cleanup under a prefix.
- `MpInitialize` for once-per-mounted-instance initialization and retry.
- `MpCondition` for state-driven branches.
- `MpActionScope` plus `MpAction.call` for reusable local action definitions and in-place updates.
- `MpTimer.countdown` for declarative countdown state.
- `MpLocation.getCurrent` for explicit one-time approximate foreground
  location through an accepted host policy and installed host provider.
- `MpFile.upload`, `MpFile.download`, and `MpFile.cancel` for app-isolated,
  host-accepted Publisher API transfers with bounded progress state.
- `MpCamera.capturePhoto` and `MpCamera.cancel` for delegated system-camera
  capture with opaque media metadata and host-owned temporary-file cleanup.
- `MpImageSource.hostMedia`, `MpFile.upload(mediaRefs: ...)`, and
  `MpMedia.release` for previewing, streaming, and cleaning app-owned
  temporary media without exposing native paths or bytes to state.
- `MpFlashlight.turnOn`, `turnOff`, `toggle`, and `getStatus` for foreground,
  app-owned torch control under separate accepted host policy.
- `MpQr.generate` for bounded cross-platform QR rendering and `MpQr.scan`
  for gesture-gated, host-accepted QR-only scanning with inert results.
- `MpShare.open` for gesture-gated host sharing of bounded text, one HTTPS
  URL, and app-owned opaque media references.
- `MpDisplay.brightnessScope` for lifecycle-owned, host-clamped temporary
  window brightness around QR codes and other inspectable content.
- `MpAudio.play`, `preload`, `pause`, `seek`, `stop`, `setVolume`,
  `setSpeed`, `getStatus`, and `release` for app-scoped headless audio
  playback.
- `MpVideo.play`, `pause`, `seek`, `stop`, `setMuted`, `setVolume`,
  `setSpeed`, `enterFullscreen`, `exitFullscreen`, `getStatus`, and `release`
  for controlling an `MpVideoView`; the node may dispatch `onReady`,
  `onEnded`, and `onError` actions once per lifecycle transition.

Live state is memory-only and centrally limited by host policy. Defaults are 2 MiB total JSON, 1,000 recursive entries, 256 KiB per top-level namespace, and depth 32. Persistent app data belongs in an accepted cache bucket.

### Math

The core-Dart math engine supports bounded expression evaluation, comparison, random values, and aggregates. It intentionally does not execute code, perform symbolic algebra, or parse LaTeX. Expressions and operations have strict size, depth, token, range, finite-number, and result limits.

### Cache

Mini-program-visible cache buckets are `memory`, `data`, `image`, `state`,
`audio`, and `video`. A calculator history, quiz history, preferences, and
resumable UI state normally use `state`. Audio/video buckets are host-owned
temporary media budgets, not general file storage or an offline-download API.

Host backends can use:

- `MiniProgramCacheBundle.inMemory()` for process-lifetime development/default behavior.
- `MiniProgramCacheBundle.fileBacked(...)` for persistent native/mobile storage.
- `MiniProgramCacheBundle.webPersistent()` for browser persistence.

TTL, enabled buckets, and byte limits are enforced consistently by the manager. `MpCache.info` reports only app-scoped accepted limits and usage; it never exposes keys, paths, other apps, global host usage, pinned host entries, or session storage.

### Host-Owned Policy

Partner handoff schema version 3 may request cache for `memory`, `data`,
`image`, `state`, `audio`, or `video`, may request Publisher API access when
the artifact declares it, and may request one-time foreground approximate
location, streaming file transfers, or audio/video playback. Sensitive
bucket/key names such as session, login data, token, password, and secret are
rejected.

`lib/mini_program/mini_program_policies.json` contains:

```json
{
  "schemaVersion": 1,
  "apps": {
    "example": {
      "requested": {
        "source": "example.partner.json",
        "cache": {},
        "publisherApi": {
          "enabled": true,
          "reason": "Load current publisher data.",
          "contract": "publisher_backend.json"
        },
        "permissions": {
          "location": {
            "enabled": true,
            "reason": "Load local content for the device area.",
            "accuracy": "approximate",
            "mode": "whenInUse"
          },
          "files": {
            "enabled": true,
            "reason": "Upload and download account documents.",
            "upload": true,
            "download": true,
            "mimeTypes": ["application/pdf"],
            "destinations": ["downloads", "choose"]
          }
        }
      },
      "accepted": {
        "cache": {},
        "liveState": {},
        "publisherApi": { "enabled": false },
        "permissions": {
          "location": {
            "enabled": false,
            "accuracy": "approximate",
            "mode": "whenInUse"
          },
          "files": {
            "enabled": false,
            "allowUpload": false,
            "allowDownload": false,
            "allowedMimeTypes": ["application/pdf"],
            "allowedDestinations": ["downloads", "choose"],
            "maxFileBytes": null,
            "maxFilesPerUpload": 10,
            "maxConcurrentTransfers": 2,
            "minimumFreeBytes": 268435456
          }
        }
      }
    }
  }
}
```

Import behavior:

- Normal import updates `requested` and preserves the host's `accepted` values.
- `--accept-requested-policy` explicitly copies supported requested cache,
  Publisher API, location, file, camera, flashlight, QR scanner, and share permissions into
  accepted policy without replacing unrelated endpoint files.
- New location, file, camera, flashlight, QR scanner, and share requests default to denied.
  Normal re-import preserves host decisions; `--force` resets them to denied
  and resets live-state limits to safe defaults.
- Runtime resolver generation reads only `accepted` for enforcement.
- Unknown accepted fields should be preserved for forward compatibility.

### Optional Publisher API

Static-only apps need no runtime backend. Apps requiring accounts, synchronized data, payments, notifications, files, or business rules declare one HTTPS middle-server in root `publisher_backend.json` and call relative endpoints through approved `MpBackend.*` actions.

Large file transfers do not pass through the JSON-buffered backend connector.
`MpFile.*` resolves the same accepted relative Publisher API route and safe
headers, then delegates streaming I/O to `MiniProgramFileTransferProvider`.
Providers own native picker/storage integration, enforce limits while
streaming, delete partial downloads, and return only sanitized metadata. The
publisher server remains responsible for file IDs, ACLs, folders, and business
rules.

```text
Mini-program runtime action
  -> SDK validates action and artifact-declared API origin
  -> SDK checks host-accepted Publisher API permission
  -> MiniProgramBackendConnector
  -> publisher HTTPS middle-server
  -> publisher auth/database/payment/external services
  -> normalized response snapshot
  -> bound mini-program UI/state
```

Never add direct database credentials, cloud provider secrets, payment secrets, or unrestricted URLs to contracts, manifests, or screens.

## Main Workflows

Run commands from a mini-program project unless noted otherwise.

### Create and Develop

```powershell
miniprogram create <directory>
cd <directory>
dart pub get
miniprogram build
miniprogram preview
```

`miniprogram build` is fast development output. It writes generated documents under `mp/.build`; it does not create an immutable release.

### Build and Verify a Release

```powershell
miniprogram build
miniprogram validate
miniprogram artifact build
miniprogram artifact verify
```

Copy the resulting canonical `artifacts/` tree to any public static storage. Publishing/upload is intentionally outside the portable artifact command.

### Partner Handoff and Host Import

Use CLI help for the exact current arguments:

```powershell
miniprogram partner --help
miniprogram host endpoint import --help
```

After import, the host developer reviews `requested` versus `accepted` in `mini_program_policies.json`, rebuilds generated policy resolution as directed by the CLI, and tests with the same public/static artifact URL used by the app.

### Package Checks

From each Dart package:

```powershell
dart pub get
dart analyze
dart test
```

For the Flutter SDK and Flutter hosts:

```powershell
flutter pub get
flutter analyze
flutter test
```

For the VS Code extension:

```powershell
npm ci
npm run compile
npm test
```

Run repository checks from the root when changing cross-layer behavior:

```powershell
.\tools\validate_delivery.ps1
.\tools\smoke_repo.ps1
.\tools\verify_mp_engine_release.ps1
```

Consult `package.json` or `pubspec.yaml` when a script name/tool version changes; do not guess around a failing command.

## Changing the Platform Safely

### Add a New `Mp` Action

Most cross-layer actions require this order:

1. Add canonical names, payload contracts, and stable errors in `mini_program_contracts` when shared wire values are needed.
2. Add the pure-Dart helper and authoring validation in `mini_program_ui`.
3. Add strict allowed-property/schema validation in SDK runtime validators.
4. Implement dispatch with atomic state behavior and clear `HostActionResult` data/errors.
5. Add UI serialization tests, SDK validator tests, dispatcher/renderer tests, and sequence/binding tests.
6. Update changelogs and compatible dependency constraints across affected packages.
7. Update tooling templates/scaffolds if generated apps or hosts require the new minimum versions.
8. Test one real mini-program against local path dependencies before publishing.

### Add a New `Mp` Widget

1. Add a pure-Dart node builder under the owning `mini_program_ui/lib/src/features/<feature>/` library and delegate to it from a public constructor in `mp.dart`.
2. Define strict property validation and deterministic JSON tests.
3. Add SDK parsed-model validation.
4. Render it in the narrowest appropriate runtime widget part.
5. Subscribe to only relevant state; do not remount the whole screen for local changes.
6. Test mobile constraints, overflow, disposal, binding changes, and invalid JSON.

### Change Static Delivery

Coordinate contracts, tooling, SDK source/loading, docs, artifact tests, and backward compatibility. Existing published artifacts must continue to load unless a deliberate compatibility boundary and migration are documented.

### Change Host Policy

Test first import, re-import, host-edited accepted values, unknown fields, explicit acceptance, force behavior, generated resolver output, and runtime enforcement. Never let requested policy bypass host acceptance.

## Source Ownership and Generated Files

| Path/content | Owner | Editing rule |
| --- | --- | --- |
| `mini_programs/*/mp/**/*.dart` | Mini-program developer | Edit and rebuild |
| `mini_programs/*/mp/.build/` | Tooling | Generated; do not hand-edit |
| `artifacts/<appId>/<version>/` | Artifact builder | Immutable after publication |
| Mini-program `publisher_backend.json` | Mini-program publisher | Edit at source root; artifact tooling validates and packages it |
| `*.freezed.dart`, `*.g.dart` | build_runner | Regenerate; do not hand-edit |
| `packages/mini_program_vscode/out/` | TypeScript compiler | Generated; edit `src/` |
| Host `mini_program_policies.json` | Host developer | Source of truth for accepted policy |
| Generated host resolver/endpoints | Tooling plus reviewed host config | Regenerate through CLI; read headers |
| Reference host bundled assets | Sync tooling | Copy of mini-program output, not source |
| `.dart_tool/`, `build/`, `.mini_program/` | Dart/Flutter/CLI | Local generated state; never commit as source |
| `emulator*.log`, `firebase-debug.log` | Local tools | Diagnostic output; ignore |

The working tree may contain user changes. Never discard, reset, or overwrite unrelated modifications. Read the diff before editing a file that is already changed.

## Testing Expectations

- Keep narrow changes covered by focused tests near the owning module.
- Expand coverage for cross-package contracts, shared state/cache behavior, host policy, loading, and user-visible workflows.
- Test both valid and malicious/invalid mini-program JSON.
- Test binding values at execution time, not only static literals.
- Test disposal and stale async completion for timers, initialization, loading, and backend work.
- Test persistent and in-memory cache behavior under the same accepted policy.
- For UI smoothness, verify that local state changes rebuild only subscribed subtrees and preserve stable screen identity.
- For Android-facing changes, run host widget/unit tests and an emulator smoke test when the environment permits.
- For static delivery, verify checksums and test the exact served URL, including CORS and path casing.

Gallery authoring lives in `mini_program_ui/lib/src/features/gallery/` and
SDK ownership/policy in `mini_program_sdk/lib/gallery/`. Its action handlers
and validators remain renderer parts. The Android installer and templates
live under `host_integration/capabilities/gallery/`; install with
`miniprogram host capability init gallery --platform android`. Generated
runtime setup must retain gallery provider arguments after `embed init --force`,
including separate-task setup in either installation order. Requested gallery
permissions remain advisory; generated endpoint policy uses accepted values
only. See `docs/android_gallery_photo_picker.md` for limits and lifecycle.

Clipboard, vibration and phone authoring are under `features/system/` and
SDK provider/policy interfaces under `system/mini_program_system.dart`. Native
installers share a transactional planner under `capabilities/system/` while
generating independent providers and channels. `clipboard` has separate accepted
read/write flags; `vibration` and `phone` are independently accepted. No new
Android permissions or Gradle dependencies are needed. See
`docs/android_clipboard_vibration_phone.md` for setup and limits.

Shop-location and directions contracts are in `mini_program_contracts/lib/mini_program_maps.dart`,
authoring is under `features/maps/`, and SDK provider/policy interfaces are under
`maps/mini_program_maps.dart`. Renderer actions and validation remain separate
parts. The shared transactional system installer generates the maps-specific
Dart/Kotlin templates under `capabilities/maps/`; install with
`miniprogram host capability init maps --platform android`. The mini-program
supplies only bounded known coordinates/name/address and an explicit coordinate
system. Host code chooses supported external apps; accepted policy independently
controls pins and directions. No device location permission, arbitrary Intent/URL,
embedded map SDK, or silent coordinate-system conversion is allowed. Preserve the
calling mini-program Activity/state when launching map UI. See
`docs/android_shop_location_directions.md`. Maps require contracts `0.3.17`, UI
`0.2.13`, SDK `0.6.15`, and tooling `0.7.14` or newer compatible versions.

Date/time authoring lives under `mini_program_ui/lib/src/features/date_time/`.
Shared canonical value validation is in `mini_program_contracts/lib/mini_program_date_time.dart`;
SDK node validation and rendering live in the renderer's `nodes/date_time.dart` and
`widgets/forms/date_time.dart` parts. Use existing Flutter Material dialogs without
new plugins or native permissions. State is authoritative; form values update only
after quota-enforced writes. Fields own their exact dialog routes and reject stale
results after backgrounding, disposal, app/store/key/config changes, or external
state edits. Dates/times are civil values with no timezone conversion. See
`docs/date_time_selection_fields.md` for authoring and lifecycle behavior.

Floating action button authoring lives in `features/controls/floating_action_button_nodes.dart`.
The SDK validator and widget are renderer parts named `floating_action_button.dart`.
All four variants share one strict `floatingActionButton` node. Keep action
dispatch gesture-aware, guard duplicate taps while pending, and disable default
Hero tags so several buttons coexist. Extended text must fit bounded narrow
layouts. Do not add page API or native setup for these standalone controls.
See `docs/floating_action_buttons.md`.

App-bar authoring lives in `mini_program_ui/lib/src/features/layout/app_bar_nodes.dart`.
The SDK validator and widget are renderer parts named `app_bar.dart`. `MpAppBar`
replaces the removed `MpTopBar` and old `topBar` JSON completely in UI `0.3.0` /
SDK `0.7.0`; rebuild test artifacts rather than adding compatibility aliases.
The node uses the existing layout and explicit action controls. Keep Material
toolbar sizing bounded, narrow action groups horizontally scrollable, safe-area
ownership outside the toolbar, and automatic host back/drawer controls disabled.
Unstyled toolbar text/icons inherit scoped defaults; explicit child styling and
normal defaults outside the bar remain intact. See `docs/app_bars.md`.

Bottom-navigation authoring and `MpBottomNavigationItem` live in
`features/controls/bottom_navigation_bar_nodes.dart`; SDK validation and rendering
are renderer parts named `bottom_navigation_bar.dart`. Keep selection controlled
by literal indices or safe full bindings, subscribe only to referenced state paths,
and run existing gesture-aware actions without automatic state writes or navigation.
The surrounding layout owns safe areas and content retention. Invalid runtime
selection falls back to index zero without mutating state; disabled and pending
actions ignore taps. See `docs/bottom_navigation_bars.md`.

Drawer/sheet/dialog authoring lives in `features/overlays/overlay_actions.dart`.
`MpDrawer.left/right`, `MpSheet.bottom/top`, and their close actions describe
owned modal routes. `MpDialog.show` handles alerts. Use `MpDialog.custom` for custom content and `MpDialog.close` for explicit dismissal.
SDK action validation and execution are `actions/overlays.dart` renderer parts;
ownership and content rendering are in `widgets/overlays.dart` and
`widgets/overlay_content.dart`. Forward all current trusted scope services and
accepted policies into modal routes, including future additions to
`MiniProgramSdkScope`. Preserve named actions, item/form bindings, and the
underlying mounted screen. Close only the current owned route of the requested
family; cleanup removes exact routes after app/store changes, explicit hiding,
and disposal. Retain pure UI during OS pauses so delegated pickers can finish;
foreground capabilities retain their existing host lifecycle enforcement.
Limit live nesting to eight and validate complete
mixed node/action trees before parsing, including total node and depth budgets.
Keep these as standalone actions without new page/native setup parameters.
See `docs/drawers_sheets_dialogs.md`. Panels require UI `0.3.2`, SDK `0.7.2`,
and contracts `0.3.19` or newer compatible versions.
Separate-task Back must give the keyboard, Flutter panels, and the SDK's inner
screen stack priority before returning to the retained host. Keep generated
Activity and Dart task-root handling in sync with `hosts/mp_only_host`.
Existing generated task hosts need an `embed init` refresh with tooling `0.7.20` or newer and
`--android-separate-tasks --force` for this behavior. Never use an overlay-priority native Back
callback that bypasses Flutter or the IME.

Foreground BLE authoring is in `features/bluetooth/bluetooth_actions.dart`,
shared wire validation is `mini_program_contracts/lib/mini_program_bluetooth.dart`,
and SDK provider/policy/session ownership lives in `bluetooth/mini_program_bluetooth.dart`.
Renderer action parsing/execution remain separate `bluetooth.dart` parts. The
optional Android capability uses the transactional system installer with
templates under `capabilities/bluetooth/`; install with
`miniprogram host capability init bluetooth --platform android`. It adds no
Gradle dependencies. Keep native session ownership process-wide across separate
tasks, use API 33 value-bearing GATT callbacks with legacy fallbacks, bound pending
notification deliveries, and close timed-out GATT connections before reuse.
Requested Bluetooth policy remains advisory; runtime uses accepted policy only.
The initial write limit is 20 bytes without implicit fragmentation; reads and
notifications are bounded at 512 bytes. See `docs/android_bluetooth_ble.md`.

Foreground NDEF authoring is in `features/nfc/nfc_actions.dart`; shared wire
validation is `mini_program_contracts/lib/mini_program_nfc.dart`. SDK accepted
policy/provider/session ownership is in `nfc/mini_program_nfc.dart`; renderer
execution and validation remain `nfc.dart` parts and modal scopes forward NFC
services. The transactional system installer uses `capabilities/nfc/` templates;
install with `miniprogram host capability init nfc --platform android`. Add only
the normal NFC manifest permission and an optional hardware feature. Preserve
host merge declarations and separate-task installation/regeneration. Native
reader-mode work runs off the UI thread, with bounded callbacks/workers and exact
session cleanup. SDK/native watchdogs, byte/type limits and stale-result guards
must remain independent. Reject a complete NDEF message when any record is
unsupported, disallowed or malformed. See `docs/android_nfc_ndef.md`.

Foreground interaction contracts are in `mini_program_contracts/lib/mini_program_interaction.dart`.
SDK controller/surface/semantics/task-channel code lives in `interaction/`;
`interaction/execution.dart` carries AI origin through async actions and debounced
field callbacks without granting native human-gesture authority. Keep snapshots
bounded, use physical root semantics coordinates, and invalidate revisions on
accepted state/backend writes, route changes, and manual input. Owned popup
routes must carry the originating surface boundary. The optional native task
relay is generated from `embedding/android_tasks/interaction_template.dart`;
refresh existing task hosts with `embed init --android-separate-tasks --force`.
Resolve restored task identity from its own package's `miniprogram` data URI
when Android drops launch extras, both for slot reuse and the initial route;
process recreation still starts fresh mini-program memory state.
No AI provider or extra plugin dependency is required. The pure-Dart reference
fixture source is `hosts/mp_only_host/tool/build_ai_food_fixture.dart`;
`integration_test/foreground_interaction_test.dart` validates embedded and real
separate-task flows. `tools/test_foreground_ai.py` is a bounded loopback-only
OpenRouter test harness; keys stay in ignored `.env`, never assets/logs. See
`docs/foreground_ai_interaction.md`.
The reference host also has an explicitly enabled personal phone-test UI in
`hosts/mp_only_host/lib/phone_ai/`. `tools/build_phone_ai_apk.py` reads the local
key, injects it through a temporary Dart-define file, redacts build output, and
builds one ARM64/x64 APK. This optional personal APK deliberately contains its
authorized test key. Ordinary builds omit the phone-test UI/key; SDK packages
and static mini-program artifacts never contain a model client or API key.
The host-owned controls stay above the Navigator and outside observation;
give the Navigator a separate semantic container so modal routes cannot hide
the host controls from accessibility. Progress must not move rendered controls.
Stop on manual input, backgrounding,
stale/uncertain results, and disposal, and never replay an uncertain action.
The personal test runner defaults to `openai/gpt-6-luna` (build-helper `--model`
override); voice is deferred. `phone_ai_progress.dart` detects unchanged views
and navigation cycles independently of transient semantic IDs/revisions.
Keep terminal `done`, `needsInput`, and `blocked` decisions distinct, bound model
and dispatch waits plus total run duration, and treat usage counters as reported
feedback rather than a guaranteed provider billing cap. Stop cancels outstanding
model work; Continue must observe anew and retain history only for the same
goal/session. Configuration sheets wait for actual route removal before a run.
`tool/build_ai_controls_fixture.dart` builds the normal pure-Dart search,
dropdown, checkbox, date-picker and scrolling fixture. Host runner, controls,
and workspace tests cover cancellation, stale replies, current-screen context,
limits, progress, editable goals and stateful real-widget flows.
The optional UI now uses `phone_ai/host_ai_bubble.dart`, a host-owned presentation
helper with no SDK/provider dependency, instead of the fixed test strip. Keep its
Flutter overlay above the Navigator, preserve the child's constraints/identity,
and clamp only the floating controls around safe areas and the keyboard. Hosts
configure branding, size and initial position; docking callbacks may persist a
normalized position. The goal panel retains drafts on minimize/Back, pauses a run
before opening, removes its exact route after owner replacement and waits for
route removal before Start. Foreground loss during dismissal cancels queued Start.
Dragging the bubble must not count as mini-program manual takeover. Stop remains
accessible over owned SDK panels. The helper is reference-host source, not an
SDK/Mp node. `phone_ai/host_ai_coordinator.dart` owns a single runner in the main
host engine; task engines use `HostAiSessionClient` presentation clients only.
The reference-only native `HostAiSessionRelay.kt` routes focused-client controls,
shares bounded status/draft/progress, and tracks foreground Activity handoffs.
`host_ai_catalog.dart` explicitly registers visible host catalog actions outside
the SDK boundary. A successful trusted host launch may authorize the next app
and session; unrelated identity changes still pause work. Internal task focus
handoff is not app backgrounding. No hidden UI is observed during the handoff.
The reference relay stays separate from SDK interaction templates. Optional
`--ai-assistant` generates its own provider-neutral host relay and controls;
neither is a runtime SDK API. Super-app Chat/Wallet actions remain host integrations.
See `docs/host_ai_bubble.md`; voice is deferred.
Paused/input-waiting/error tasks keep a visible Stop control and short status
label. Explicit Stop/Cancel task ends that goal without undoing applied UI work;
keep its editable draft, reject late replies and require a fresh Start. Opening
the panel/manual takeover still pauses for an explicit Continue. Read Start's
text from the controller at tap time rather than a stale builder capture.
Stop uses visible text and its own accessible semantic container/action so
Android modal-route filtering cannot hide it from TalkBack or UI automation.
The reference task toolbar Back uses the SDK's screen/popup Back chain before
exiting; Return to host switches directly. The controls fixture uses a bounded
page with a pinned Back control and a separately scrolling catalog. Keep native
entrypoint navigation tests isolated in `test/native_navigation_test.dart`.

## Release Conventions

- Package changelogs describe the pending release before publishing.
- Bump only affected packages, but update dependent constraints/templates/tests when the new API is required.
- Keep contracts, UI, SDK, and tooling versions mutually compatible.
- Run analysis and full tests for every affected package.
- Run `tools/verify_mp_engine_release.ps1` for a coordinated engine release.
- Publish generated code and package metadata, but not build/cache directories.
- Omit `publish_to` from packages intended for pub.dev; its server rejects any explicit value, including `https://pub.dev`.
- When `PUB_HOSTED_URL` points to a dependency mirror, temporarily set it to `https://pub.dev` for publication and publication dry runs, then restore its previous value in `finally`. Preserve permanent mirror settings and `FLUTTER_STORAGE_BASE_URL`.
- A successful `pub publish --dry-run` validates the package locally; it does not prove acceptance by pub.dev's upload validation.
- Do not publish packages, create commits, or push unless the user explicitly requests it.
- Git line-ending warnings on Windows are informational unless a diff shows unintended whole-file churn.
- Use `git commit -m "message"`; `git commit "message"` treats the text as a pathspec and does not commit.

## Security Checklist

- Treat all remote manifests, screens, bindings, action payloads, and API responses as untrusted.
- Reject unknown properties where the schema is strict.
- Enforce length, count, depth, numeric, expression, state, and cache limits before committing data.
- Keep host secrets and authentication material outside static artifacts and public cache.
- Allow only the validated artifact-declared Publisher API origin after host acceptance.
- Stop action sequences on failure and preserve previous target state when specified by the action contract.
- Return stable machine-readable error codes with developer-friendly messages that do not leak secrets.
- Never expose cache keys, filesystem paths, session buckets, other applications, or global host storage through `MpCache.info`.
- Keep permissions and accepted policy host-controlled.

## External Integration Workspace

`D:\mini-app-store` is commonly used alongside this repository for real mini-programs such as Calculator and Brain Test plus an Android host. It is a separate Git repository and is not platform source.

When testing there:

- Use local path dependencies to this repository while validating unpublished platform changes.
- Rebuild the mini-program, immutable artifact, and host integration after a required-version change.
- Do not copy application-specific behavior into generic SDK APIs unless it benefits multiple mini-program categories.
- Do not commit or push the external repository unless the task explicitly requests it.
- After packages are published, switch consumers back to intentional pub.dev constraints only when requested.

## Runtime stability checks

See [platform stability verification](docs/platform_stability_report.md) for regression suites and measurement limits. Validate manifest identity before policy lookup. Promote only a validated entry and manifest for offline fallback. Invalidate pending auth, navigation and pagination work on ownership changes. Keep shared screen limits in contracts. Run the Food Order mock on loopback only.

## Future Work

Keep this section for unfinished platform work only. Remove items when completed rather than keeping a historical task log.

1. Add real runtime middle-server API examples for profile update, file metadata, notification list and form submit.
2. Add SDK/runtime tests for common middle-server errors: validation failure, `401` session expired, `403` forbidden, `429` rate limit, `500` server error, and `503` retryable outage.
3. Extend mock examples with form submission and `MpLazy.chunk` coverage.
4. Improve static artifact diagnostics for manifest URL, entry screen URL, public base path, path casing, CORS, and common static server mistakes.
5. Expand `MpLazy.chunk` examples for product lists, news feeds, chat history, order history, and search results.
6. Add a provider-neutral static artifact host checklist covering headers, cache control, immutable screen paths, latest manifest path, and local server testing.
7. Add release automation that verifies MVP documentation presents static artifact opening plus optional publisher middle-server APIs without reintroducing provider coupling.
8. Design and implement an optional one-window workspace only when that work is explicitly resumed; requirements are in `docs/android_in_app_workspace_future.md`. Live presentation transfer needs a separate state-handover design.
9. Expand shop-maps physical-device coverage with real Amap/Baidu routing and recheck Google Maps walking mode after manual origin entry with location denied. The observed provider limitation and current validation coverage are in `docs/android_shop_location_directions.md`.

## Agent Start Checklist

At the beginning of a new task:

1. Read this file, the root README, and the README/changelog for every affected package.
2. Run `git status --short` before making assumptions about the working tree.
3. Locate the owning layer: contract, authoring DSL, SDK runtime, tooling, extension, example, host, or backend.
4. Search for existing patterns and tests before creating a new abstraction.
5. Keep edits scoped and preserve user changes.
6. Implement through verification; do not stop after a proposal unless the user requested planning only.
7. Update this guide when architecture, important paths, generated boundaries, commands, or persistent future work changes.

## Android playground

See [Milestone 17](docs/milestone-17.md). hosts/pocket_store is the dedicated Android test app. The public Pages catalog lists programs built by packages/mini_program_tooling/tool/playground.dart. Keep host grants local to StoreSource. The pocket-artifacts branch is release history. Preserve published versions and validate current screens with the host before Pages deployment.

## Widget authoring and source diagnostics

Use [Milestone 16](docs/milestone-16.md) for authoring, migration and [AI guidance](docs/ai/README.md). Regenerate docs/api from packages/mini_program_tooling with dart run tool/api_reference.dart. Keep source analysis in tooling/lib/src/source_analysis.dart and editor transport in vscode/src/sourceTools.ts. Run dart analyze, miniprogram analyze --json and artifact validation separately. Never execute developer build scripts on keystrokes.

## Feature-first mini-programs

See [Milestone 13](docs/milestone-13.md) for cache-first delivery. Both manifest and entryScreen rules must opt in. Keep active releases pinned, revalidate under current host policy, and resolve publisher authority separately. Use dedicated file cache directories per delivery context.

See [Milestone 12](docs/milestone-12.md) for scalable projects, typed application state, lifecycle ownership, generators and diagnostics. Food Order uses mp/app/router.dart and mp/features. Keep authoring pure Dart and compile events to validated actions.

See [Milestone 18](docs/milestone-18.md). Keep optional Pages bundles versioned alongside canonical artifacts. Pocket Store permits only public static UI. Keep speculative fetches bounded and use the SDK validation and cache scope for every screen. Persistent network image caching requires an explicit domain allowlist and host disk cache. Only public, fresh, headerless HTTPS images qualify.

## Runtime compatibility maintenance

Keep runtime identification in packages/mini_program_contracts/lib/runtime_compatibility.dart,
independent of pub versions. Register wire feature floors there. Preserve
schema 1 adaptations and strict validation. Verify changes with the runtime
compatibility tests and the local catalog audit described in
[docs/runtime-compatibility.md](docs/runtime-compatibility.md). Only a host
policy can approve older releases, maintenance and revocations.
