import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:mini_program_contracts/mini_program_contracts.dart';

import '../state/mp_state.dart';
import 'policy.dart';
import 'socket.dart';
import 'socket_stub.dart'
    if (dart.library.io) 'socket_io.dart'
    if (dart.library.js_interop) 'socket_web.dart'
    as platform;

export 'policy.dart';
export 'socket.dart';

final class MiniProgramRealtimeException implements Exception {
  const MiniProgramRealtimeException(this.code);
  final String code;
}

const _denied = MiniProgramRealtimeException(
  MiniProgramErrorCodes.realtimeNotAccepted,
);
const _unavailable = MiniProgramRealtimeException(
  MiniProgramErrorCodes.realtimeUnavailable,
);
const _inactive = MiniProgramRealtimeException(
  MiniProgramErrorCodes.realtimeNotConnected,
);
const _expired = MiniProgramRealtimeException(
  MiniProgramErrorCodes.realtimeCancelled,
);
const _limit = MiniProgramRealtimeException(
  MiniProgramErrorCodes.realtimeLimitExceeded,
);
const _invalid = MiniProgramRealtimeException(
  MiniProgramErrorCodes.realtimeInvalidEvent,
);

/// One instance per host generation. No connection, timer or pending message
/// is shared between mini-programs, even if their channel names are identical.
final class MiniProgramRealtimeManager {
  MiniProgramRealtimeManager({
    required this.appId,
    required this.state,
    required this.publisherBase,
    required this.policy,
    this.dialer,
  });

  final String appId;
  final MpStateManager state;
  final Future<Uri?> publisherBase;
  final MiniProgramRealtimePolicy policy;
  final MiniProgramRealtimeDialer? dialer;
  final _channels = <String, _Channel>{};
  // Disconnecting or renaming a channel must not reset the host's budgets.
  final _attempts = _RateWindow(const Duration(minutes: 1));
  final _inbound = _RateWindow();
  final _outbound = _RateWindow();
  bool _foreground = true;
  bool _disposed = false;

  Future<void> run(String type, Map<String, Object?> props) async {
    if (_disposed || !_foreground) throw _expired;
    try {
      MpRealtimeWire.validate(type, props);
    } on FormatException {
      throw _invalid;
    }
    final name = props['channel'] as String;
    final channel = _channels[name];
    if (type == ActionNames.realtimeConnect) {
      final path = props['endpoint'] as String;
      if (!policy.endpoints.contains(path)) throw _denied;
      if (channel != null) {
        throw const MiniProgramRealtimeException(
          MiniProgramErrorCodes.realtimeChannelBusy,
        );
      }
      if (_channels.length >= policy.maxChannels) throw _limit;
      final subscriptions = props['subscriptions'] as Map? ?? const {};
      if (subscriptions.length > policy.maxSubscriptions) throw _limit;
      final entry = _Channel(name, path, props['statusState'] as String?);
      for (final binding in subscriptions.entries) {
        entry.bindings[binding.key as String] = (
          key: binding.value as String,
          limit: null,
        );
      }
      _channels[name] = entry;
      return _open(entry);
    }
    if (type == ActionNames.realtimeDisconnect) {
      if (channel != null) _end(channel, 'disconnected');
      return;
    }
    if (channel == null) throw _inactive;
    final event = props['event'] as String;
    switch (type) {
      case ActionNames.realtimeSubscribe:
        if (!channel.bindings.containsKey(event) &&
            channel.bindings.length >= policy.maxSubscriptions) {
          throw _limit;
        }
        channel.bindings[event] = (
          key: props['targetState'] as String,
          limit: props['maxItems'] as int?,
        );
      case ActionNames.realtimeUnsubscribe:
        channel.bindings.remove(event);
      case ActionNames.realtimeSend:
        if (!policy.sendEvents.contains(event)) throw _denied;
        final socket = channel.socket;
        if (socket == null) throw _inactive;
        final text = jsonEncode({'event': event, 'data': props['data']});
        if (!_fits(text) || !_outbound.take(policy.maxEventsPerSecond)) {
          throw _limit;
        }
        try {
          socket.send(text);
        } on Object {
          _lost(channel, channel.generation);
          throw _unavailable;
        }
    }
  }

  bool _fits(String frame) =>
      frame.length <= policy.maxMessageBytes &&
      utf8.encode(frame).length <= policy.maxMessageBytes;
  bool _current(_Channel c, int generation) =>
      !_disposed &&
      _foreground &&
      identical(_channels[c.name], c) &&
      generation == c.generation;

  Future<void> _open(_Channel c) async {
    final generation = ++c.generation;
    try {
      _status(c, c.retries == 0 ? 'connecting' : 'reconnecting');
      final base = await publisherBase.timeout(const Duration(seconds: 15));
      if (!_current(c, generation)) throw _expired;
      if (base == null) throw _denied;
      final Uri uri;
      try {
        uri = MpRealtimeWire.resolve(base, c.path);
      } on FormatException {
        throw _denied;
      }
      if (!_attempts.take(policy.maxAttemptsPerMinute)) throw _limit;
      final pending = dialer?.call(appId, uri) ?? platform.openSocket(uri);
      final socket = await pending.timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          unawaited(pending.then<void>(_close, onError: (Object _) {}));
          throw _unavailable;
        },
      );
      if (!_current(c, generation)) {
        unawaited(_close(socket));
        throw _expired;
      }
      c.socket = socket;
      c.connected = Stopwatch()..start();
      c.listener = socket.messages.listen(
        (frame) => _receive(c, generation, frame),
        onDone: () => _lost(c, generation),
        onError: (Object _) => _lost(c, generation),
        cancelOnError: true,
      );
      _status(c, 'connected');
    } on Object catch (error) {
      if (!_current(c, generation)) throw _expired;
      if (identical(error, _denied) ||
          identical(error, _limit) ||
          error is MiniProgramStateLimitException) {
        _end(c, 'error');
        rethrow;
      }
      _lost(c, generation);
      throw _unavailable;
    }
  }

  void _receive(_Channel c, int generation, Object? raw) {
    if (!_current(c, generation)) return;
    try {
      if (raw is! String ||
          !_fits(raw) ||
          !_inbound.take(policy.maxEventsPerSecond)) {
        throw _limit;
      }
      final frame = MpRealtimeWire.decode(raw);
      final binding = c.bindings[frame.event];
      if (binding == null) return;
      final limit = binding.limit;
      if (limit == null) {
        state.set(binding.key, frame.data);
      } else {
        final previous = state.get<Object?>(binding.key);
        final items = previous is List ? previous : const [];
        state.set(binding.key, [
          ...items.skip(max(0, items.length - limit + 1)),
          frame.data,
        ]);
      }
    } on Object {
      // Invalid, oversized or over-quota data cannot start a reconnect loop.
      _end(c, 'error');
    }
  }

  void _lost(_Channel c, int generation) {
    if (!_current(c, generation)) return;
    if ((c.connected?.elapsed.inSeconds ?? 0) >= 30) c.retries = 0;
    _detach(c);
    if (c.retries >= policy.maxRetries) {
      _end(c, 'error');
      return;
    }
    final delay = Duration(
      milliseconds: min(30000, 1000 * (1 << c.retries)) + Random().nextInt(250),
    );
    c.retries++;
    final expected = c.generation;
    c.timer = Timer(delay, () {
      if (_current(c, expected)) _restart(c);
    });
    _notify(c, 'reconnecting');
  }

  void _restart(_Channel c) {
    unawaited(
      _open(c).catchError((Object _) {
        // _open has already scheduled recovery or removed the channel.
      }),
    );
  }

  void _status(_Channel c, String value) {
    final key = c.statusKey;
    if (key != null) state.set(key, value);
  }

  void _notify(_Channel c, String value) {
    try {
      _status(c, value);
    } on Object {
      if (identical(_channels[c.name], c)) {
        _channels.remove(c.name);
        _detach(c);
      }
    }
  }

  void _detach(_Channel c) {
    c.generation++;
    c.timer?.cancel();
    c.timer = null;
    c.connected = null;
    final listener = c.listener;
    c.listener = null;
    final socket = c.socket;
    c.socket = null;
    if (listener != null) unawaited(_cancel(listener));
    if (socket != null) unawaited(_close(socket));
  }

  void _end(_Channel c, String status) {
    if (!identical(_channels[c.name], c)) return;
    _channels.remove(c.name);
    _detach(c);
    _notify(c, status);
  }

  /// Suspend immediately, retaining only the channel configuration and bindings.
  void setForeground(bool value) {
    if (_disposed || _foreground == value) return;
    _foreground = value;
    for (final c in _channels.values.toList()) {
      if (value) {
        c.retries = 0;
        _restart(c);
      } else {
        _detach(c);
        _notify(c, 'suspended');
      }
    }
  }

  void disconnectAll() {
    for (final c in _channels.values.toList()) {
      _end(c, 'disconnected');
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final c in _channels.values) {
      _detach(c);
    }
    _channels.clear();
  }
}

Future<void> _close(MiniProgramRealtimeSocket socket) async {
  try {
    await socket.close().timeout(const Duration(seconds: 2));
  } on Object {
    /* Already detached. */
  }
}

Future<void> _cancel(StreamSubscription<Object?> subscription) async {
  try {
    await subscription.cancel().timeout(const Duration(seconds: 2));
  } on Object {
    /* Already detached. */
  }
}

final class _Channel {
  _Channel(this.name, this.path, this.statusKey);
  final String name;
  final String path;
  final String? statusKey;
  final bindings = <String, ({String key, int? limit})>{};
  int generation = 0;
  int retries = 0;
  Timer? timer;
  Stopwatch? connected;
  MiniProgramRealtimeSocket? socket;
  StreamSubscription<Object?>? listener;
}

final class _RateWindow {
  _RateWindow([this.period = const Duration(seconds: 1)]);
  final Duration period;
  final clock = Stopwatch()..start();
  int count = 0;
  bool take(int limit) {
    if (clock.elapsed >= period) {
      clock.reset();
      count = 0;
    }
    return ++count <= limit;
  }
}
