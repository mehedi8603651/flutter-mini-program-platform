# Milestone 19 implementation plan

**Goal** Deliver foreground, bidirectional JSON events between a mini-program and its accepted Publisher API.

**Architecture** The authoring package emits five actions. The shared contract validates their wire format. A per-host Dart manager owns channels, subscriptions and retry timers. WSS adapters use the Dart SDK on IO and browser targets. WebRTC is a separate milestone.

1. Test the authoring contract and runtime floor. Reject absolute endpoints, invalid names, unsafe state targets, unknown keys and invalid event frames.
2. Add the host opt-in, accepted origin resolution, exact path and send-event grants. Cover cold and warm launches.
3. Implement bounded delivery, latest-value and rolling-list state binding, cleanup and backoff. Exercise stale handshakes, hidden surfaces, cancellation, malformed events, rate limits and connection limits.
4. Connect the action parser, dispatcher, overlays and CLI workflow diagnostics. Exercise real loopback sockets and a mini-program rendered through the SDK.
5. Run package tests and analyzers, verify browser compilation, and document the protocol and host setup.
