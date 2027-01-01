import 'dart:io';
import 'dart:async';
import 'package:mini_program_sdk/mini_program_sdk.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_program_sdk/realtime/socket_io.dart' as io;

void main() {
  test(
    'native transport exchanges real frames through a loopback echo server',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      var upgrades = 0;
      server.listen((request) async {
        if (request.uri.path == '/redirect') {
          await request.response.redirect(
            Uri.parse('http://127.0.0.1:${server.port}/echo'),
          );
          return;
        }
        upgrades++;
        final socket = await WebSocketTransformer.upgrade(request);
        socket.listen(socket.add);
      });
      final base = Uri.parse('ws://127.0.0.1:${server.port}/echo');
      await expectLater(
        io.openSocket(base.replace(path: '/redirect')),
        throwsA(anything),
      );
      expect(upgrades, 0);
      final socket = await io.openSocket(base);
      addTearDown(socket.close);
      socket.send('hello');
      expect(
        await socket.messages.first.timeout(const Duration(seconds: 3)),
        'hello',
      );

      // Inject the local transport only in this test. Published URLs stay WSS.
      final state = MpStateManager();
      addTearDown(state.dispose);
      Uri? destination;
      final manager = MiniProgramRealtimeManager(
        state: state,
        appId: 'orders',
        publisherBase: Future.value(Uri.parse('https://api.example.org/v1')),
        policy: MiniProgramRealtimePolicy(
          endpoints: {'/echo'},
          sendEvents: {'order.updated'},
        ),
        dialer: (appId, uri) {
          destination = uri;
          return io.openSocket(base);
        },
      );
      addTearDown(manager.dispose);
      final received = Completer<void>();
      state.watch('latest').addListener(() {
        if (!received.isCompleted) received.complete();
      });
      await manager.run('realtime.connect', {
        'channel': 'orders',
        'endpoint': '/echo',
        'subscriptions': {'order.updated': 'latest'},
      });
      expect(destination.toString(), 'wss://api.example.org/v1/echo');
      await manager.run('realtime.send', {
        'channel': 'orders',
        'event': 'order.updated',
        'data': {'status': 'ready'},
      });
      await received.future.timeout(const Duration(seconds: 3));
      expect(state.get('latest.status'), 'ready');
      await manager.run('realtime.disconnect', {'channel': 'orders'});
    },
  );
}
