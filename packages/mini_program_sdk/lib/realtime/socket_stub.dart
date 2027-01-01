import 'socket.dart';

Future<MiniProgramRealtimeSocket> openSocket(Uri uri) =>
    Future.error(UnsupportedError('WebSockets unavailable.'));
