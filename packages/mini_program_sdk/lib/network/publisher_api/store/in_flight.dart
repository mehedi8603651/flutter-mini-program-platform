part of '../../mini_program_backend_store.dart';

extension _MiniProgramBackendInFlight on MiniProgramBackendStore {
  Future<T> _runTracked<T>(
    Map<String, Future<T>> inFlight,
    String requestId,
    Future<T> Function(bool Function() isCurrent) run,
  ) {
    final completer = Completer<T>();
    final future = completer.future;
    final generation = _generation;

    // Loading listeners can synchronously start another request or clear the
    // store, so register ownership before publishing the loading snapshot.
    inFlight[requestId] = future;
    bool isCurrent() =>
        !_disposed &&
        generation == _generation &&
        identical(inFlight[requestId], future);

    completer.complete(
      run(isCurrent).whenComplete(() {
        if (isCurrent()) {
          inFlight.remove(requestId);
        }
      }),
    );
    return future;
  }
}
