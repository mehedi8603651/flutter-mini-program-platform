import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mini_program_sdk/mini_program_sdk.dart';

class _Socket implements MiniProgramRealtimeSocket {
  final stream = StreamController<Object?>.broadcast(sync: true);
  final sent = <String>[];
  bool closed = false;
  @override
  Stream<Object?> get messages => stream.stream;
  @override
  void send(String text) => sent.add(text);
  @override
  Future<void> close() async {
    closed = true;
  }

  void emit(Object? data) =>
      stream.add(jsonEncode({'event': 'post', 'data': data}));
}

void main() {
  const connect = {
    'channel': 'room',
    'endpoint': '/ws',
    'statusState': 'status',
    'subscriptions': {'post': 'latest'},
  };
  const send = {
    'channel': 'room',
    'event': 'post',
    'data': {'text': 'hi'},
  };
  late MpStateManager state;
  late List<_Socket> sockets;
  late MiniProgramRealtimeManager manager;
  late MiniProgramRealtimePolicy policy;
  late MiniProgramRealtimeDialer dial;
  Uri? origin;
  MiniProgramRealtimeManager create() => MiniProgramRealtimeManager(
    appId: 'demo',
    state: state,
    publisherBase: Future.value(origin),
    policy: policy,
    dialer: (id, uri) => dial(id, uri),
  );
  setUp(() {
    state = MpStateManager();
    origin = Uri.parse('https://example.org/v1');
    sockets = [];
    policy = MiniProgramRealtimePolicy(
      endpoints: {'/ws'},
      sendEvents: {'post'},
      maxChannels: 1,
      maxEventsPerSecond: 5,
    );
    dial = (id, uri) async {
      if (id != 'demo' || uri.toString() != 'wss://example.org/v1/ws') {
        throw StateError('Unexpected route');
      }
      final socket = _Socket();
      sockets.add(socket);
      return socket;
    };
    manager = create();
  });
  tearDown(() {
    manager.dispose();
    state.dispose();
  });
  test(
    'local bindings, bounded history, outbound envelope and unsubscribe',
    () async {
      await manager.run('realtime.connect', connect);
      final ws = sockets.single;
      ws.emit(1);
      expect(state.get('latest'), 1);
      await manager.run('realtime.subscribe', {
        'channel': 'room',
        'event': 'post',
        'targetState': 'items',
        'maxItems': 2,
      });
      for (final n in [1, 2, 3]) {
        ws.emit(n);
      }
      expect(state.get('items'), [2, 3]);
      await manager.run('realtime.unsubscribe', {
        'channel': 'room',
        'event': 'post',
      });
      ws.emit(4);
      expect(state.get('items'), [2, 3]);
      await manager.run('realtime.send', send);
      expect(jsonDecode(ws.sent.single), {
        'event': 'post',
        'data': {'text': 'hi'},
      });
      await manager.run('realtime.disconnect', {'channel': 'room'});
      expect(ws.closed, isTrue);
      expect(state.get('status'), 'disconnected');
    },
  );
  test(
    'requires approved path, accepted origin, send grant and free slot',
    () async {
      await expectLater(
        manager.run('realtime.connect', {...connect, 'endpoint': '/other'}),
        throwsA(isA<MiniProgramRealtimeException>()),
      );
      expect(sockets, isEmpty);
      await manager.run('realtime.connect', connect);
      await expectLater(
        manager.run('realtime.connect', {...connect, 'channel': 'other'}),
        throwsA(isA<MiniProgramRealtimeException>()),
      );
      await expectLater(
        manager.run('realtime.send', {...send, 'event': 'admin'}),
        throwsA(isA<MiniProgramRealtimeException>()),
      );
      expect(sockets.single.sent, isEmpty);
      manager.dispose();
      origin = null;
      manager = create();
      await expectLater(
        manager.run('realtime.connect', connect),
        throwsA(isA<MiniProgramRealtimeException>()),
      );
      expect(sockets.length, 1);
    },
  );
  test(
    'malformed, binary, sensitive and oversized events fail closed',
    () async {
      for (final frame in <Object>[
        '{',
        [1],
        '{"event":"post","data":{"token":"x"}}',
        'x' * 65537,
      ]) {
        await manager.run('realtime.connect', connect);
        final ws = sockets.last;
        ws.stream.add(frame);
        expect(ws.closed, isTrue);
        expect(state.contains('latest'), isFalse);
        expect(state.get('status'), 'error');
      }
    },
  );
  test(
    'reopening a channel cannot bypass the host connection attempt budget',
    () async {
      manager.dispose();
      policy = MiniProgramRealtimePolicy(
        endpoints: {'/ws'},
        maxAttemptsPerMinute: 1,
      );
      manager = create();
      await manager.run('realtime.connect', connect);
      await manager.run('realtime.disconnect', {'channel': 'room'});
      await expectLater(
        manager.run('realtime.connect', connect),
        throwsA(isA<MiniProgramRealtimeException>()),
      );
      expect(sockets.length, 1);
      expect(state.get('status'), 'error');
    },
  );

  test(
    'state quota rejection ends only the stream and preserves existing data',
    () async {
      manager.dispose();
      state.dispose();
      state = MpStateManager(
        policy: const MiniProgramLiveStatePolicy(maxValueBytes: 64),
      );
      state.set('latest', 'previous');
      manager = create();
      await manager.run('realtime.connect', connect);
      sockets.single.emit('x' * 100);
      expect(state.get('latest'), 'previous');
      expect(state.get('status'), 'error');
      expect(sockets.single.closed, isTrue);
    },
  );

  testWidgets('failed attempts stop at the configured retry limit', (
    tester,
  ) async {
    manager.dispose();
    policy = MiniProgramRealtimePolicy(endpoints: {'/ws'}, maxRetries: 1);
    var attempts = 0;
    dial = (id, uri) async {
      attempts++;
      throw StateError('private transport detail');
    };
    manager = create();
    await expectLater(
      manager.run('realtime.connect', connect),
      throwsA(isA<MiniProgramRealtimeException>()),
    );
    expect(state.get('status'), 'reconnecting');
    await tester.pump(const Duration(seconds: 3));
    expect(state.get('status'), 'error');
    await tester.pump(const Duration(minutes: 1));
    expect(attempts, 2);
  });

  test('flood stops inbound updates and rejects excessive sends', () async {
    await manager.run('realtime.connect', connect);
    for (var i = 0; i < 5; i++) {
      await manager.run('realtime.send', send);
    }
    await expectLater(
      manager.run('realtime.send', send),
      throwsA(isA<MiniProgramRealtimeException>()),
    );
    final ws = sockets.single;
    for (var i = 1; i <= 6; i++) {
      ws.emit(i);
    }
    expect(state.get('latest'), 5);
    expect(ws.closed, isTrue);
  });
  testWidgets(
    'reconnect keeps subscriptions, rejects sends while offline, cancels retry on hide',
    (tester) async {
      manager.dispose();
      manager = create();
      await manager.run('realtime.connect', connect);
      await sockets.first.stream.close();
      expect(state.get('status'), 'reconnecting');
      await expectLater(
        manager.run('realtime.send', send),
        throwsA(isA<MiniProgramRealtimeException>()),
      );
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(sockets.length, 2);
      sockets.last.emit('new');
      expect(state.get('latest'), 'new');
      expect(sockets.last.sent, isEmpty);
      await sockets.last.stream.close();
      manager.setForeground(false);
      await tester.pump(const Duration(minutes: 1));
      expect(sockets.length, 2);
      manager.setForeground(true);
      await tester.pump();
      expect(sockets.length, 3);
      sockets.last.emit('back');
      expect(state.get('latest'), 'back');
      manager.dispose();
    },
  );
  test(
    'stale handshake cannot replace the next channel with the same name',
    () async {
      final first = Completer<MiniProgramRealtimeSocket>();
      final dialed = Completer<void>();
      final original = dial;
      dial = (_, url) {
        dialed.complete();
        return first.future;
      };
      final pending = manager.run('realtime.connect', connect);
      await dialed.future;
      await manager.run('realtime.disconnect', {'channel': 'room'});
      dial = original;
      await manager.run('realtime.connect', connect);
      final expired = _Socket();
      first.complete(expired);
      await expectLater(pending, throwsA(isA<MiniProgramRealtimeException>()));
      expect(expired.closed, isTrue);
      sockets.single.emit(42);
      expect(state.get('latest'), 42);
      manager.dispose();
      sockets.single.emit(100);
      expect(state.get('latest'), 42);
    },
  );
}
