# Native capability safety

Camera capture, QR scanning and standalone flashlight are separate declarative
capabilities. On Android they can still share the camera hardware. The SDK now
uses a host-scoped `MiniProgramNativeCapabilityCoordinator` to reserve that
resource before calling a provider. A second mini-program receives a stable
busy error and its native provider is not called. A reservation remains held
until the provider completes after a failed native cancellation, so a late
camera activity cannot race a new request.

The coordinator is created per `MiniProgramHost` and passed to camera, QR and
flashlight managers. It is not a global permission grant. A provider must still
enforce its own platform policy. QR scanner torch is scanner-local and does not
claim the standalone flashlight resource.

Managers check app ownership, request identity, disposed state and late
completion. Camera and QR releases invalidate late results even when a native
cancel cannot complete. Flashlight reads the current torch status before claiming
it. If it was already on before the mini-program request, the SDK rejects the
request and never turns it off during cleanup. A provider release only runs for
an SDK-owned torch.

The Android flashlight template now keeps a native ownership flag separate from
the observed CameraManager state. Permission callbacks check that the pending
request still exists, is active and has not been cancelled. Activity/engine
cleanup only turns off a torch enabled by this channel. The Camera permission is
still required by Android for torch control. Display brightness uses the window
attribute only and never opens camera or torch APIs.

Host lifecycle policy cancels camera, QR and flashlight when a mini-program
loses the foreground. An Android permission dialog or delegated camera activity
may briefly make Flutter inactive. The provider must preserve its pending native
request until the callback returns, while the SDK invalidates it when the
mini-program actually hides, changes, or disposes.

### Host checklist

1. Create the generated provider with `miniprogram host capability init`.
2. Register only accepted capability IDs and per-app policies.
3. Do not add Camera permission for brightness.
4. Do not enable standalone flashlight when only QR scanning is intended.
5. Keep QR `allowTorch` separate from `flashlight.control`.
6. Re-run generated native capability tests after tooling updates.
7. Test permission denial, an external torch, camera/QR contention, app switch,
   background cleanup and late callbacks on physical Android devices.

A host should never show raw native paths, camera IDs, permission stack traces or
provider exception messages to mini-program state.
