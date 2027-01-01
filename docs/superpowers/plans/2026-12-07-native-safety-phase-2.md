# Native Capability Safety Phase 2

**Goal** Keep native work exclusive where hardware is shared, and prevent stale callbacks from mutating a replacement session.

1. Reproduce delayed torch, camera disposal, autoplay and cancelled transfer failures in SDK tests.
2. Use shared identity-bound camera and recording reservations, bounded cancellation, and lifecycle invalidation in the SDK. Pause playback for recording. Require explicit playback restart.
3. Guard location, sharing and file callbacks against host changes. Preserve delegated camera and QR activities through OS pauses while releasing hidden surfaces.
4. Serialize Android permissions, isolate activity result IDs, and detach only scanner-owned CameraX use cases. Regenerate checked-in Android hosts from tooling.
5. Run SDK and installer tests, analyze affected packages, compile Android adapters where available, and document migration and device checks.
