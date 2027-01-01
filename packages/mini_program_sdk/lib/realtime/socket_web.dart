import 'dart:async';
import 'dart:js_interop';

import 'socket.dart';

@JS('WebSocket')
extension type _BrowserSocket._(JSObject _) implements JSObject {
  external _BrowserSocket(String url);
  external set onopen(JSFunction? callback);
  external set onmessage(JSFunction? callback);
  external set onerror(JSFunction? callback);
  external set onclose(JSFunction? callback);
  external int get readyState;
  external int get bufferedAmount;
  external void send(String text);
  external void close();
}

extension type _Message(JSObject _) implements JSObject {
  external JSAny? get data;
}

Future<MiniProgramRealtimeSocket> openSocket(Uri uri) async {
  final bridge = _WebSocket(_BrowserSocket(uri.toString()));
  try {
    await bridge.ready.future.timeout(const Duration(seconds: 12));
    return bridge;
  } catch (_) {
    await bridge.close();
    rethrow;
  }
}

final class _WebSocket implements MiniProgramRealtimeSocket {
  _WebSocket(this.socket) {
    socket.onopen = (() {
      if (!ready.isCompleted) ready.complete();
    }).toJS;
    socket.onmessage = ((_Message message) {
      final data = message.data;
      if (!events.isClosed) {
        events.add(data.isA<JSString>() ? (data as JSString).toDart : null);
      }
    }).toJS;
    socket.onerror = socket.onclose = (() {
      if (!ready.isCompleted) {
        ready.completeError(StateError('WebSocket unavailable.'));
      }
      if (!events.isClosed) unawaited(events.close());
    }).toJS;
  }

  final _BrowserSocket socket;
  final ready = Completer<void>();
  final events = StreamController<Object?>();
  @override
  Stream<Object?> get messages => events.stream;
  @override
  void send(String text) {
    if (socket.readyState != 1 || socket.bufferedAmount > 262144) {
      throw StateError('Socket unavailable.');
    }
    socket.send(text);
  }

  @override
  Future<void> close() async {
    socket.onopen = socket.onmessage = socket.onerror = socket.onclose = null;
    if (!events.isClosed) unawaited(events.close());
    socket.close();
  }
}
