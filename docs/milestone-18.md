# Milestone 18 — Instant launch and offline reuse

1. Reproduce the slow path with the published catalog and add regression checks for policy, navigation and offline reads.
2. Opt immutable demo versions into the existing host-scoped, versioned file caches. Keep strict validation, in-flight sharing, bounded parsed document reuse and foreground cancellation. Measure route commits and frames separately from cache lookup.
3. Serve small public programs in a bounded single response and prefetch eligible screens. Keep large programs selective. Include the small product illustrations in the cached documents.
4. Verify SDK and host tests, immutable artifact rebuild, split release signatures, live Pages delivery and physical Android navigation. Publish the verified test APKs.

## Behavior

Pocket Store 0.2.0 opts into immutable screens. Both manifest and entry must permit cacheFirst. All four demos allow seven days from a successful fetch. Reopening tries the disk cache under the catalog version, then refreshes in the background. A different catalog version requires a new download. Offline access depends on successful population, freshness and eviction. Pull to refresh updates the catalog. Developer reload bypasses warm reads but retryable errors may still use the SDK stale fallback.

The Pages builder creates optional bundles of at most ten screens and 512 KiB. Pocket Store speculates on one unseen recent or featured bundle, reuses its future when selected and cancels unused work when hidden. Canonical delivery remains available. The SDK validates each screen before use. Only public static demos belong in this host. No Publisher API contract is accepted.

Product PNGs are inline in the Market documents. This trades some duplicate bytes for atomic offline availability without a second image database. Existing remote programs still obey host image policy. Hosts can opt into a persistent HTTP image cache with MiniProgramImagePolicy(allowedDomains: {'images.example'}, diskCache: bundle.imageCache) using a file-backed MiniProgramCacheBundle. Share the policy across launches. Only allow public image origins. The disk cache only reuses headerless HTTPS requests without queries, credentials or fragments, scoped by app, version, URL and optional cache key. It requires a positive server max-age, accounts for Age and Date, caps freshness at seven days and skips private, no-store, no-cache, Vary and Set-Cookie responses. Decoded Flutter images retain their own memory lifetime.

The default disk limits are 128 files and 32 MiB. Use one cache instance per private directory. Call clear() to remove encoded files and invalidate pending writes. File corruption falls back to a fresh download. Web and memory-only bundles do not enable disk persistence.

The SDK warms eligible routes after the first frame, skipping guarded and child routes. For larger registries Pocket Store requests two at a time and advances in registry order on forward navigation. Hosts opt in with smallProgramScreenLimit, immutableScreens and prefetchOnNavigation. Zero prefetchLimit disables speculation.

## Verification

Run the playground builder with an output directory, then run flutter test --dart-define=STORE_ROOT=<absolute-output-directory> under hosts/pocket_store. For device measurements enable Developer mode and use the speed icon. launchHit and routeHit measure lookup only. firstFrame, routeFrame and backFrame measure through the Flutter post-frame callback. They exclude display scanout and may exclude async image decoding. Counts and last samples are per session. Frame build and raster samples are not an FPS guarantee.
