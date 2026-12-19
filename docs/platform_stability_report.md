# Platform stability verification

This report covers local changes following the [7 December audit](platform_audit.md). All figures are from the development checkout. No production service or store was used.

## Behavior changes

| Audit | Implementation | Evidence to rerun |
|---|---|---|
| 1, 5 | Each app serializes auth storage work. A concurrent refresh shares one operation. Sign-out invalidates outstanding work. Temporary outages preserve the credentials for retry. | SDK `mini_program_auth_test.dart` |
| 2 | The latest navigation wins. Reload and back invalidate earlier pending responses. | SDK `mp_mini_program_host_test.dart` |
| 3, 6 | Discovery does not overwrite the offline pointer. Verify identity before host policy lookup. Validate the entry before promotion. Eligible network failures can read the last complete pair within both expiry windows. | SDK `manifest_loader_cache_test.dart`, `manifest_loading_identity_test.dart`, discovery tests |
| 4, 7 | Runtime-local lazy registrations, state reset tracking and single-pass string substitution. | SDK widget runtime identity and renderer tests |
| 8 | Shared pure-Dart screen budgets cover nested templates, payload bytes, node count, direct children and depth. Full semantic validation remains in the SDK. | UI build output, static publisher, SDK overlay and compatibility tests |
| 9 | Local service and generated backend serve versioned assets and the optional Publisher API contract. | Backend handler tests |
| 10 | Clean static publishing builds and verifies a temporary output before replacing the selected app. Concurrent publishers targeting that output receive an error. | Tooling static publisher tests |
| 11 | Copy maps along changed paths and reuse unchanged branch metrics. Rollback includes nested clear operations. | SDK state tests and benchmark |
| 12 | Page state is committed together, stale results and repeated cursors are rejected. Direct vertical repeat, grid and lazy chunk sections support off-screen deferral. | SDK renderer tests |
| 13 | Streamed JSON reads stop at byte limits. GET cache is limited by entry count and response/key bytes, with least-recently-used eviction and per-app invalidation. | HTTP source and Publisher API connector tests |
| 14, 15 | Architecture tests check registration and ownership. Version and capability metadata are verified against package and CLI output. CI includes additional package suites. | Architecture tests, CLI parity, CLI metadata and Windows workflow |
| 16 | [Food Order](../mini_programs/food_order/README.md) uses a local single-shopper mock. The mock simulates a 503 after an order is committed. A retry of that draft returns the existing receipt. | Mock HTTP tests, SDK Food Order test and Maestro flow |

## State benchmark

Windows debug Flutter test, same process configuration per run, 10 warmups. Each batch changes only quantity and total. Data stays in separate branches. Figures are elapsed milliseconds for the whole loop. Timings are illustrative, affected by concurrent work and JIT warmup.

| Unrelated characters | Updates | Before | After (busy) | After (idle) |
|---:|---:|---:|---:|---:|
| 0 | 100 | 8.3 | 24.0 | 11.6 |
| 0 | 1,000 | 60.9 | 200.7 | 69.7 |
| 510,000 | 100 | 468.5 | 14.1 | 4.0 |
| 510,000 | 1,000 | 6,387.8 | 79.3 | 30.3 |
| 1,020,000 | 100 | 1,290.4 | 4.6 | 2.5 |
| 1,020,000 | 1,000 | 13,483.2 | 80.9 | 21.0 |

The loaded cases exceeded the 5× target. The empty case remained slightly slower with the emulator and other suites stopped. At 1,000 updates it took 8.8 ms more across the whole run. The empty case runs first and includes more JIT work. These single runs cannot isolate the cause. Run `flutter test --no-pub -r expanded test/state_batch_benchmark.dart` from the SDK package. Android frame timings require a separate profile measurement.

## Verification scope

Local suites passed in separate runs.

| Suite | Passing tests |
|---|---:|
| SDK | 682 |
| Contracts | 99 |
| UI | 144 |
| Tooling | 335 |
| Local backend | 32 |
| Food Order mock | 3 |
| MP-only host | 68 |
| Partner host | 13 |
| Super host | 14 |
| VS Code extension | 37 |

After the full tooling run, clean publishing gained a same-version content check. All 10 affected publishing tests passed again. One scaffold integration test invokes pub get and took 37 seconds. Its individual timeout now matches the two-minute CI allowance. The standalone preview script was also started successfully.

Analysis passed in the nine Dart and Flutter projects. Delivery validation returned zero errors and seven warnings. Formatting passed for 97 changed Dart files. The Windows CI workflow itself has not run remotely.

The SDK exercised a 500-row repeat followed by a grid at the screen root and in a bounded page scroll view. Both cases defer distant rows and reach the last grid item. Arbitrarily nested columns inside unbounded scroll containers still use eager layout. Small grids of up to 24 children retain wrap layout.

The Android debug preview ran on the Flutter_API_36_Tablet emulator at its existing 1080 × 2280 override. All 48 Maestro commands passed in one run. The mock recorded POST /orders returning 503, then 200 with one order throughout. The test force-stopped and reopened the host both with an active cart and after checkout. See the [run instructions](../mini_programs/food_order/README.md) for the standalone preview and reverse mappings. The 320 × 568 layout with 150% text was tested separately in Flutter.

This Android run used the development preview build. Subsequent SDK fixes were checked by Flutter tests. Physical phone behavior, real loss of connectivity, Android profile frame times and peak process memory remain unverified. For a device comparison use the same phone, build mode, dataset and scroll sequence on the baseline and updated checkout. Record frame percentiles and peak process memory across repeated runs.

## Release considerations

- Consumers switching exhaustively over auth status must handle `temporarilyUnavailable`. A retryable snapshot does not authorize requests with expired credentials.
- Static JSON limits apply to received bytes, including whitespace. GET cache accounting measures serialized bytes. Dart heap usage can be higher. Media remains on its own playback and file-transfer paths.
- A killed static publisher may leave `.publish.lock` behind. Check that the output has no running publisher before removing a stale lock. Inspect any retained backup after a filesystem failure.
- The repo’s sample delivery directory and authored demos have different IDs. Five unpublished authored versions and two policies without matching authored sources were reported before the work. Keep these warnings visible. No upload is required for local verification.
