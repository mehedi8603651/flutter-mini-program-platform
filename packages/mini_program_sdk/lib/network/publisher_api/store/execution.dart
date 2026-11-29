part of '../../mini_program_backend_store.dart';

extension _MiniProgramBackendExecution on MiniProgramBackendStore {
  Future<MiniProgramBackendSnapshot> _runQuery({
    required MiniProgramBackendConnector? connector,
    required String miniProgramId,
    required MiniProgramBackendQuery query,
    required String requestId,
    required bool Function() isCurrent,
    MiniProgramBackendRequestInterceptor? requestInterceptor,
  }) async {
    final previous = _snapshots[requestId];
    _snapshots[requestId] = MiniProgramBackendSnapshot.loading(
      requestId: requestId,
      endpoint: query.endpoint,
      method: query.method,
      previous: previous,
    );
    _notifyIfActive();

    final MiniProgramBackendResult result;
    if (connector == null) {
      result = MiniProgramBackendResult.failed(
        requestId: requestId,
        endpoint: query.endpoint,
        method: query.method,
        message:
            'Publisher API is not configured for mini-program "$miniProgramId".',
        errorCode: 'publisher_backend_not_configured',
      );
    } else {
      var request = query.toRequest(miniProgramId: miniProgramId);
      if (requestInterceptor != null) {
        request = await requestInterceptor(request);
      }
      result = await connector.call(request);
    }
    if (!isCurrent()) {
      return snapshot(requestId);
    }
    final next = MiniProgramBackendSnapshot.fromResult(
      result,
      requestId: requestId,
      previous: previous,
    );
    _snapshots[requestId] = next;
    _notifyIfActive();
    return next;
  }

  Future<MiniProgramPagedBackendSnapshot> _runPagedQuery({
    required MiniProgramBackendConnector? connector,
    required String miniProgramId,
    required MiniProgramPagedBackendQuery query,
    required String requestId,
    required bool Function() isCurrent,
    required bool append,
    required Object? cursor,
    MiniProgramBackendRequestInterceptor? requestInterceptor,
  }) async {
    final previous = _pagedSnapshots[requestId];
    _pagedSnapshots[requestId] = MiniProgramPagedBackendSnapshot.loading(
      requestId: requestId,
      endpoint: query.endpoint,
      previous: append ? previous : null,
      loadingMore: append,
    );
    _notifyIfActive();

    final MiniProgramBackendResult result;
    if (connector == null) {
      result = MiniProgramBackendResult.failed(
        requestId: requestId,
        endpoint: query.endpoint,
        method: 'GET',
        message:
            'Publisher API is not configured for mini-program "$miniProgramId".',
        errorCode: 'publisher_backend_not_configured',
      );
    } else {
      var request = query.toRequest(
        miniProgramId: miniProgramId,
        cursor: cursor,
      );
      if (requestInterceptor != null) {
        request = await requestInterceptor(request);
      }
      result = await connector.call(request);
    }
    if (!isCurrent()) {
      return pagedSnapshot(requestId);
    }
    final snapshot = MiniProgramPagedBackendSnapshot.fromResult(
      result,
      requestId: requestId,
      query: query,
      append: append,
      previous: previous,
    );
    _pagedSnapshots[requestId] = snapshot;
    _notifyIfActive();
    return snapshot;
  }
}
