/// Transport boundary for trusted host adapters. A socket belongs to one
/// channel generation. Only JSON text is accepted by the manager.
abstract interface class MiniProgramRealtimeSocket {
  Stream<Object?> get messages;
  void send(String text);
  Future<void> close();
}

/// Called on each attempt with the approved WSS destination. Custom adapters
/// must preserve the destination, reject redirects and keep credentials private.
typedef MiniProgramRealtimeDialer =
    Future<MiniProgramRealtimeSocket> Function(String appId, Uri uri);
