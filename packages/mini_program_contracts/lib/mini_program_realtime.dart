import 'dart:convert';

import 'action_names.dart';

/// Shared static action grammar and inert text-frame protocol.
abstract final class MpRealtimeWire {
  static const actions = {
    ActionNames.realtimeConnect: {
      'channel',
      'endpoint',
      'statusState',
      'subscriptions',
    },
    ActionNames.realtimeSubscribe: {
      'channel',
      'event',
      'targetState',
      'maxItems',
    },
    ActionNames.realtimeUnsubscribe: {'channel', 'event'},
    ActionNames.realtimeSend: {'channel', 'event', 'data'},
    ActionNames.realtimeDisconnect: {'channel'},
  };
  static final _name = RegExp(r'^[a-zA-Z][a-zA-Z0-9_.-]{0,63}$');
  static final _route = RegExp(
    r'^/[a-zA-Z0-9_-][a-zA-Z0-9_.-]*(/[a-zA-Z0-9_-][a-zA-Z0-9_.-]*)*$',
  );
  static final _state = RegExp(r'^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)*$');
  static const _private = {
    'authorization',
    'credential',
    'idtoken',
    'password',
    'refreshtoken',
    'secret',
    'token',
    'accesstoken',
    'cookie',
    'setcookie',
    'apikey',
  };
  static bool _sensitive(String key) =>
      _private.contains(key.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), ''));
  static Never _invalid() =>
      throw const FormatException('Invalid realtime action or event.');
  static bool validName(Object? value) =>
      value is String && _name.hasMatch(value);
  static bool validEndpoint(Object? value) =>
      value is String && value.length <= 256 && _route.hasMatch(value);
  static void _target(Object? value) {
    if (value is! String ||
        value.length > 128 ||
        !_state.hasMatch(value) ||
        value.split('.').any(_sensitive)) {
      _invalid();
    }
  }

  /// An artifact never supplies the scheme, host, port, query or headers.
  static void validateBase(Uri base) {
    if (base.scheme != 'https' ||
        base.host.isEmpty ||
        base.userInfo.isNotEmpty ||
        base.hasQuery ||
        base.hasFragment) {
      _invalid();
    }
  }

  static Uri resolve(Uri base, String endpoint) {
    validateBase(base);
    if (!validEndpoint(endpoint)) _invalid();
    return base.replace(
      scheme: 'wss',
      path: base.path.replaceFirst(RegExp(r'/+$'), '') + endpoint,
    );
  }

  static void validate(String type, Map<String, Object?> props) {
    final fields = actions[type];
    if (fields == null ||
        props.keys.any((k) => !fields.contains(k)) ||
        !validName(props['channel'])) {
      _invalid();
    }
    if (fields.contains('event') && !validName(props['event'])) _invalid();
    if (type == ActionNames.realtimeConnect) {
      if (!validEndpoint(props['endpoint'])) _invalid();
      if (props.containsKey('statusState')) _target(props['statusState']);
      if (props.containsKey('subscriptions')) {
        final subscriptions = props['subscriptions'];
        if (subscriptions is! Map || subscriptions.length > 32) _invalid();
        for (final entry in subscriptions.entries) {
          if (!validName(entry.key)) _invalid();
          _target(entry.value);
        }
      }
    }
    if (type == ActionNames.realtimeSubscribe) {
      _target(props['targetState']);
      final limit = props['maxItems'];
      if (props.containsKey('maxItems') &&
          (limit is! int || limit < 1 || limit > 100)) {
        _invalid();
      }
    }
    if (type == ActionNames.realtimeSend) {
      if (props['data'] is! Map) _invalid();
      _checkData(props['data']);
    }
  }

  static void _checkData(Object? data, [int depth = 0]) {
    if (depth > 12) _invalid();
    if (data is Map) {
      for (final entry in data.entries) {
        final key = entry.key;
        if (key is! String || key.trim().isEmpty || _sensitive(key)) _invalid();
        _checkData(entry.value, depth + 1);
      }
    } else if (data is List) {
      for (final value in data) {
        _checkData(value, depth + 1);
      }
    } else if (data != null &&
        data is! String &&
        data is! bool &&
        !(data is num && data.isFinite)) {
      _invalid();
    }
  }

  static ({String event, Object? data}) decode(String frame) {
    final json = jsonDecode(frame);
    if (json is! Map ||
        json.length != 2 ||
        !validName(json['event']) ||
        !json.containsKey('data')) {
      _invalid();
    }
    _checkData(json['data']);
    return (event: json['event'] as String, data: json['data']);
  }
}
