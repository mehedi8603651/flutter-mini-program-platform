# Native capability safety and resource coordination

1. Verify Android channel names against generated Dart adapters. Check provider registration against host capabilities without granting permissions.
2. Test competition among camera, QR and flashlight across hosts in one isolate. Reserve the camera before awaiting provider work and release only the current reservation.
3. Check delayed permission, cancellation, disposal and externally lit torch scenarios. Keep delegated Android activities alive through Flutter focus changes. Invalidate hidden sessions and clean late output.
4. Generate Android flashlight code with explicit local ownership, lifecycle and permission checks. Keep QR torch scanner-local and display brightness independent.
5. Test managers, renderer, visibility, tooling and generated Kotlin. Document host migration and device-only verification limits.
