# Native capability safety

A publisher declares capabilities. The host accepts policy per mini-program and
supplies providers. A resource reservation never grants permission. No native
capability is installed or accepted just because another one uses the same
hardware.

## Resource ownership

| Resource | Ownership and lifecycle |
| --- | --- |
| Camera, QR scanner and standalone flashlight | One exclusive reservation across host widgets in the same Dart isolate. The generated Android channels also coordinate across Flutter engines in the same process. Each reservation belongs to a specific operation, even when two hosts open the same app ID. |
| QR scanner torch | Local to the active scanner. CameraX releases only use cases bound by the scanner. |
| External flashlight | The SDK checks torch status before enabling it. Cleanup targets a torch enabled by the channel. Display brightness only changes the host window. |
| Microphone and playback | Recording first pauses managed playback and invalidates deferred autoplay. Playback stays paused after recording ends. The user or mini-program must start it again. Generated Android Media3 players also check the recording state. |
| Location, sharing and file transfer | Results and progress must still belong to the originating host generation, mounted surface and state store. Cancelled transfers cannot report late success. |
| Bluetooth and NFC | Releasing a surface stops foreground access. BLE permission dialogs preserve pending work. NFC retains its stricter Activity pause cancellation. |

The SDK defaults to `MiniProgramNativeCapabilityCoordinator.shared`. A custom
manager using an isolated coordinator coordinates only with peers given that
instance. For custom native bridges, enforce cross-engine exclusivity in the
platform adapter. The SDK cannot control other processes or third-party players.

## Lifecycle and recovery

- Transient Flutter inactivity can be a permission dialog. A real background
  transition pauses playback, stops recording, and releases foreground hardware.
- A delegated system camera, scanner, chooser or picker can temporarily cover
  the host. Hiding the mini-program surface, replacing the app, or disposing the
  host invalidates the operation. A late camera result is discarded and its
  temporary media released. An external camera app can remain visible after
  cancellation.
- Android serializes permission requests on the main thread. A request has its
  own callback identity and a 60-second deadline including time in the queue.
  The queue accepts at most 16 waiting jobs. An expired request cannot authorize
  a replacement. Picker results also have request-specific IDs.
- SDK limits include five minutes for photo capture, 30 seconds for sharing,
  60 seconds for player preparation and three seconds for pausing players
  before recording. Camera, scanner, recording and transfer cancellation use
  a two-second native wait. Timeouts limit SDK waiting. Providers still own
  cancellation and disposal of the underlying OS work.

## Updating an Android host

Update the SDK and tooling together. In an embedded host, rerun the command
for each **already installed** capability that applies. For example, a host
using both camera and QR can run the following from the host root.

```sh
miniprogram host capability init camera --platform android --project-root .
miniprogram host capability init qr --platform android --project-root .
```

The affected Android integrations are `camera`, `qr`, `flashlight`, `location`,
`bluetooth`, `microphone`, `file`, `audio` and `video`. Rebuild the host after
regeneration. No artifact schema change is required.

The installer refreshes recognized generated files. For older unmarked
channels it compares the previous generated body, excluding the Kotlin package
line. Review any customized channels against freshly generated ones. Keep the
shared setup and adapters in the same Kotlin package. Custom Android providers
that delegate camera or QR to another Activity should implement
`MiniProgramDelegatedActivity` and cancel by request ID. Preserve the host's
existing policy and never expose paths, camera IDs or raw platform errors.

## Device verification

1. Open two hosts, including two instances of the same mini-program. Hold the
   camera or a scan in one and request the other capability in the second.
   Verify a busy result, then retry after release.
2. Turn on the torch from Android first. Confirm mini-program cleanup leaves
   it on. Repeat with a mini-program-owned torch and background the host.
3. Request two different permissions. Deny one, switch surfaces, then finish
   the dialog. Verify the new surface receives no old result.
4. Cancel a camera, scanner or document picker and immediately reopen it.
   Verify a late result cannot satisfy the new request.
5. Play audio or video, start recording from another host and return from
   background. Confirm playback requires an explicit restart. Repeat with
   permission denial and with a player still preparing.
