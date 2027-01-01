# Realtime mini-program events

Milestone 19 adds optional, foreground WebSocket channels for small JSON events.
This is a data transport for chat messages, order status and live notifications.
It is not a camera, microphone or WebRTC meeting transport.

## Host setup

A host opts in by giving `MiniProgramConfig.realtime` and registering
`CapabilityIds.realtime`. Each app gets an independent policy.

```dart
realtime: MiniProgramRealtimeConfig(
  apps: {
    'orders': MiniProgramRealtimePolicy(
      endpoints: {'/ws/orders'},
      sendEvents: {'order.refresh'},
      maxChannels: 1,
      maxMessageBytes: 32 * 1024,
    ),
  },
),
capabilityRegistry: CapabilityRegistry([
  CapabilityIds.realtime,
]),
```

The mini-program artifact must also contain a matching `publisher_backend.json`
with an HTTPS `backendBaseUrl`. The host accepts that contract through the same
Publisher API policy used by `backend.query`. The artifact supplies only the
relative WebSocket path. The SDK converts the accepted HTTPS origin to WSS and
rejects credentials, query strings, fragments, redirects and absolute paths.

## Authoring

```dart
MpRealtime.connect(
  channel: 'orders',
  endpoint: '/ws/orders',
  statusState: 'live.status',
  subscriptions: {'order.updated': 'live.order'},
)

MpRealtime.subscribe(
  channel: 'orders',
  event: 'order.updated',
  targetState: 'live.history',
  maxItems: 20,
)

MpRealtime.send(
  channel: 'orders',
  event: 'order.refresh',
  data: {'orderId': '{{state.order.id}}'},
)

MpRealtime.disconnect(channel: 'orders')
```

Inbound frames are exactly two JSON fields.

```json
{"event":"order.updated","data":{"status":"ready"}}
```

The event name and data values are bounded. Sensitive-looking keys such as
`token`, `password`, `authorization` and `cookie` are rejected. A subscription
either stores the newest data object or maintains a bounded rolling list.

## Lifecycle and resilience

Connections are foreground-only. Hidden surfaces close the socket and retain
the subscription definitions. Returning to the foreground reconnects with
bounded exponential backoff and jitter. A stale handshake cannot attach to a
replacement channel. The host stops reconnect attempts on disposal, app switch
and sign-out.

Host policy enforces channel count, subscription count, frame size, receive/send
rate and connection-attempt budgets. The SDK never queues outbound events while
the connection is offline. Malformed, oversized, flooded or state-limit events
close the affected channel without exposing raw transport errors to mini-program
state.

WebSocket errors are intentionally generic. Credentials and authorization
headers remain in the trusted host integration and never enter mini-program JSON.

## Browser and mobile

The IO adapter uses Dart's `WebSocket` on Android, iOS, Windows, macOS and Linux.
The browser adapter uses the browser `WebSocket` object. A host can supply a
custom `MiniProgramRealtimeDialer` for a native or test transport, but it must
preserve the accepted WSS destination and ownership rules.

## Scope

This milestone does not implement WebRTC, screen sharing or media signaling.
Those belong to a later optional native capability.
