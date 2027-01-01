# Runtime compatibility and resilience

1. Define a shared runtime version independent of package and schema versions, feature floors, and narrowly scoped schema 1 adapters. Test semver boundaries and conflicting properties.
2. Resolve explicit feature alternatives before asset generation. Infer requirements across all screens and tighten the artifact range without widening publisher constraints. Test old and new targets.
3. Check host maintenance, revocations, runtime, schema, capabilities and flags across discovery, cached launches and fresh loads. Only consider host-approved older releases. Test failure isolation, mismatched identities, and stale cache.
4. Offer safe default messages and host-owned recovery actions. Test small screens, retry and update handling.
5. Audit local catalogs before rollout. Report per-app outcomes and return a failing exit code for blocked apps. Run package checks and document rollout limits.
