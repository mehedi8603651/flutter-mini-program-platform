import 'package:mini_program_contracts/mini_program_contracts.dart';

import '../../core/mp_action.dart';

/// Foreground JSON events on a host-approved Publisher API WebSocket.
abstract final class MpRealtime {
  /// Open a named channel. Initial event-to-state bindings are installed
  /// before the first frame, including after a reconnect.
  static MpAction connect({
    required String channel,
    required String endpoint,
    String? statusState,
    Map<String, String> subscriptions = const {},
  }) => _action(ActionNames.realtimeConnect, {
    'channel': channel,
    'endpoint': endpoint,
    if (statusState != null) 'statusState': statusState,
    if (subscriptions.isNotEmpty) 'subscriptions': subscriptions,
  });

  /// Replace [targetState] on each matching event. With [maxItems], append
  /// to a rolling list instead. Each channel has one binding per event.
  static MpAction subscribe({
    required String channel,
    required String event,
    required String targetState,
    int? maxItems,
  }) => _action(ActionNames.realtimeSubscribe, {
    'channel': channel,
    'event': event,
    'targetState': targetState,
    if (maxItems != null) 'maxItems': maxItems,
  });

  /// Remove the local event binding. Existing state is retained.
  static MpAction unsubscribe({
    required String channel,
    required String event,
  }) => _action(ActionNames.realtimeUnsubscribe, {
    'channel': channel,
    'event': event,
  });

  /// Send a JSON object. Bindings in [data] are resolved when dispatched.
  static MpAction send({
    required String channel,
    required String event,
    required Map<String, Object?> data,
  }) => _action(ActionNames.realtimeSend, {
    'channel': channel,
    'event': event,
    'data': data,
  });

  /// Close a channel and discard its bindings and pending retries.
  static MpAction disconnect({required String channel}) =>
      _action(ActionNames.realtimeDisconnect, {'channel': channel});

  static MpAction _action(String type, Map<String, Object?> props) {
    try {
      MpRealtimeWire.validate(type, props);
    } on FormatException {
      throw ArgumentError('Invalid realtime parameters for $type.');
    }
    return MpAction(type, props: props);
  }
}
