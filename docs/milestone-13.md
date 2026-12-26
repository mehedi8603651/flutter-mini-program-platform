# Milestone 13 — Instant launch and cache-first delivery

The default loading view shows a centered progress indicator. Its title and message remain accessible through semantics. A host can supply MiniProgramHost.loadingBuilder. During route loading the current page stays mounted with a thin progress indicator.

## Enable warm launch

The Food Order example and new public CLI templates opt in. Set **both** public delivery rules in the source manifest and publish a new immutable version with compatible SDK and contracts packages.

```json
{
  "cachePolicy": {
    "manifest": {"mode": "cacheFirst", "maxStaleSeconds": 3600},
    "entryScreen": {"mode": "cacheFirst", "maxStaleSeconds": 3600}
  }
}
```

The default rule for existing manifests remains staleWhileError. It permits bounded fallback after a retryable transport error. noCache disables reuse for that payload. The secure API starter retains noCache. Choose noCache for sensitive entry points and releases requiring a fresh authority check on every launch.

Use one runtime and one cache bundle per delivery context. For restart persistence use MiniProgramCacheBundle.fileBacked(rootDirectory: appCacheDirectory) with an app-private, dedicated directory. In-memory bundles reset on process exit. Provide a separate bundle per tenant or header-dependent content variant. Static HTTP delivery scopes include the public endpoint and delivery context. Custom sources can implement MiniProgramDeliveryScope to identify their own public namespace. Never put a credential in that identifier.

### Host settings

Pass launchPolicy to MiniProgramLaunchOptions, MiniProgramPage or MiniProgramHost. The host can opt out of optimistic rendering and prefetch by setting cacheFirst to false. The conventional network-first fallback rules still apply.

```dart
const policy = MiniProgramLaunchPolicy(
  priorityRoutes: ['cart', 'search'],
  prefetchLimit: 3,
  prefetchConcurrency: 2,
);
const options = MiniProgramLaunchOptions(launchPolicy: policy);
```

The SDK schedules static screen JSON after the first frame. It picks explicit route names first, then the active branch, branch roots and other eligible pages. It skips the entry, guarded routes and child routes. Set either limit to zero to disable this work. Limits are clamped to 12 screens and 3 workers. Hiding, disposing or replacing the host stops queue consumption. Already dispatched shared transport requests can finish. Prefetch never executes screen actions.

## Launch and updates

1. Check identity, delivery scope, age, SDK range, capabilities, feature flags, screen schema and content. Misses use the normal validated loader.
2. Initialize the renderer once per instance. Open the app cache and enforce live-state limits. Public routed entries without a restoration policy can paint during auth restoration. Protected navigation waits for restoration. Legacy screens and restoration flows wait at startup.
3. On a warm launch, resolve Publisher API authority separately from the UI. Only the source may supply the contract. Calls wait for the connector. Synchronous transfer resolution is unavailable until ready. The host still decides acceptance.
4. After a warm frame, refresh the release in the background. A cache hit alone does not trigger an offline notice. Active navigation, form data and state remain pinned to the opened version. The next launch uses a successfully validated update. A failed update cannot promote an incomplete release.
5. Use the cached static document for eligible route hits and refresh it for a future visit. Concurrent transport reads share work by source and resource. Each host still applies its own policy.

HTTP sources support conditional GET for manifests and cacheable screens when a server supplies ETags. The source retains at most 16 exact-URI response bodies up to 512 KiB each in memory. A 304 requires the matching body. Unsupported servers return ordinary 200 responses. Dynamic publisher responses, credentials and live state are outside the delivery cache.

Memory defaults are 32 manifests and 64 screens with least-recently-used eviction. File stores use the same hot tier, with separate default disk budgets of 4 MiB and 32 MiB. Flushed files are renamed into place before oldest-write eviction. Writes are serialized per directory in the isolate. A cache write failure leaves usable network content available. Only the manifest marks the selected release. Evicted or corrupted data can require a network reload.

## Measuring behavior

Attach MiniProgramLaunchPolicy.onMetric to receive an event name and elapsed Duration. launchHit, launchMiss, firstFrame, refreshed, offline and refreshFailure use time since launch. routeHit, routeMiss, prefetched and prefetchFailure use operation time. firstFrame measures a Flutter frame callback, not the time to receive business data or an Android hardware benchmark.

The SDK tests simulate blocked network calls, publisher lookup, concurrent launches, route prefetch, updates, rejected capabilities, out-of-window cache entries, disk quotas and conditional HTTP. Run flutter test --no-pub from packages/mini_program_sdk.
