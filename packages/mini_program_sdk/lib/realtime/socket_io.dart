import 'dart:io';

import 'socket.dart';

/// The Dart WebSocket handshake uses HttpClient.openUrl. A redirect must
/// never send the handshake to an origin or route outside the accepted grant.
final class _HandshakeClient implements HttpClient {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    final request = await client.openUrl(method, url);
    request.followRedirects = false;
    return request;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('Unexpected handshake operation.');
}

Future<MiniProgramRealtimeSocket> openSocket(Uri uri) async {
  final client = _HandshakeClient();
  try {
    final pending = WebSocket.connect(
      uri.toString(),
      customClient: client,
      compression: CompressionOptions.compressionOff,
    );
    final socket = await pending.timeout(
      const Duration(seconds: 12),
      onTimeout: () {
        pending.then<void>((lateSocket) {
          lateSocket.close();
        }, onError: (Object _) {});
        throw const SocketException('WebSocket connection timed out.');
      },
    );
    socket.pingInterval = const Duration(seconds: 25);
    return _IoSocket(socket);
  } finally {
    // The upgraded socket is detached from HttpClient.
    client.client.close(force: true);
  }
}

final class _IoSocket implements MiniProgramRealtimeSocket {
  _IoSocket(this.socket);
  final WebSocket socket;
  @override
  Stream<Object?> get messages => socket;
  @override
  void send(String text) {
    if (socket.readyState != WebSocket.open) throw StateError('Socket closed.');
    socket.add(text);
  }

  @override
  Future<void> close() async {
    await socket.close(WebSocketStatus.normalClosure);
  }
}
