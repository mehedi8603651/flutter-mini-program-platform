# Milestone 14 runtime performance

Milestone 14 keeps the mini-program runtime responsive as hosts add more
screens, assets and optional capabilities. The performance layer is shared by
Android, iOS and desktop Flutter hosts. It estimates SDK-managed cache bytes,
which is different from the operating system process RSS.

## Resource ownership

`MiniProgramResources` is a host-owned pool. `MiniProgramResources.shared` is
the default pool used by launch policy. A host can provide a smaller pool when
it needs isolation for a test or a separate host instance.

The pool provides the following controls.

- Global and per-mini-program byte budgets for retained decoded and parsed
  values
- LRU eviction with an eviction callback for Flutter image-cache entries
- A bounded task queue with interaction, screen, image, data, prefetch,
  refresh and cleanup priorities
- Per-owner cancellation, idempotent task coalescing and caller timeouts
- Fair selection across active app IDs at the same priority
- Optional retained-page limits and a memory-pressure operation

The pool does not interrupt a running native permission, write or playback
operation. A timeout ends the waiting caller while the underlying operation
keeps its slot until it settles.

```dart
final resources = MiniProgramResources(
  maxBytes: 64 * 1024 * 1024,
  maxAppBytes: 32 * 1024 * 1024,
  maxSuspendedSessions: 2,
  concurrency: 6,
);

MiniProgramHost(
  launchPolicy: MiniProgramLaunchPolicy(resources: resources),
  // other host configuration
);
```

Leaving `maxSuspendedSessions` null preserves retained pages and their local
state. Set it only when the host is ready to recreate hidden pages.

## What is scheduled

Large JSON documents are decoded in a bounded worker lane on native Flutter
targets. Web stays on the main isolate because web isolates have different
lifecycle and deployment constraints. Large data searches use the same lane,
and stale generations cannot replace a resource that the host has cleared.

Network images use the image priority. Hidden mini-program scopes do not start
new image work. Reusable decoded images are accounted for in the resource pool,
and an eviction removes only the matching Flutter image-cache entry.

Screen validation and rendering reuse a validated parsed document only when the
app ID, version, screen ID and structural JSON snapshot all match. A caller
that supplies no resource pool keeps the old direct-renderer behavior.

## Collection rendering

Repeats and lists remain eager when they are unbounded inside a normal column.
When a vertical repeat or list has an explicit height, it uses a lazy scrollable
delegate. Root sliver collections remain lazy. Stable item keys continue to
preserve focused controls during list changes.

## Observability

The pool accepts an optional `onMetric` callback. Metrics are diagnostic only.
They are delivered after a task settles and callback failures are ignored.
Useful events include `task.image`, `task.data`, `task.prefetch`,
`memoryPressure`, parsed-screen hits and parsed-screen misses. Hosts should
record aggregate counts and durations and avoid logging URLs, headers, token
values or mini-program state.

## Validation and profiling

The opt-in fixture at
[`mini_programs/performance_lab`](../mini_programs/performance_lab/README.md)
generates 40 routes with 250 keyed rows per route. It exercises state,
navigation, animation, image policy and bounded repeat rendering. Build it with

```powershell
cd mini_programs/performance_lab
dart pub get --offline
dart run tool/build_mp.dart --output .build
```

The SDK test `test/performance_benchmark.dart` reports a local parsed-screen
median and p95. Those values are regression signals for the current machine,
not device guarantees. Run a physical-device or emulator soak separately when
you need frame-time, battery and process-RSS measurements.

The runtime owns only its managed caches and queued work. It does not pause
arbitrary publisher business tasks or promise that a larger APK has no impact
on every device.
