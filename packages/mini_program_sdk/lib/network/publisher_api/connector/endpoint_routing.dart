part of '../../mini_program_backend_connector.dart';

class EndpointRoutingMiniProgramBackendConnector
    implements
        DisposableMiniProgramBackendConnector,
        MiniProgramBackendTransferResolver {
  EndpointRoutingMiniProgramBackendConnector({
    required Map<String, MiniProgramBackendEndpoint> backends,
    required MiniProgramDeliveryContext deliveryContext,
    MiniProgramBackendHttpClientFactory? clientFactory,
    this.maxCacheEntries = 64,
    this.maxCacheBytes = 4 * 1024 * 1024,
  }) : _backends = Map.unmodifiable(_normalizeBackends(backends)),
       _deliveryContext = deliveryContext,
       _clientFactory = clientFactory ?? http.Client.new;

  final Map<String, MiniProgramBackendEndpoint> _backends;
  final MiniProgramDeliveryContext _deliveryContext;
  final MiniProgramBackendHttpClientFactory _clientFactory;
  final Map<String, _CachedBackendResult> _cache =
      <String, _CachedBackendResult>{};

  final int maxCacheEntries;
  final int maxCacheBytes;
  final _epochs = <String, int>{};

  /// Drop cached responses and fence off outstanding requests for this app.
  void invalidateCache(String miniProgramId) {
    final id = miniProgramId.trim();
    if (!_backends.containsKey(id)) return;
    _epochs[id] = (_epochs[id] ?? 0) + 1;
    _cache.removeWhere((_, entry) => entry.appId == id);
  }

  http.Client? _client;
  bool _disposed = false;

  @override
  MiniProgramResolvedBackendTransfer resolveTransfer(
    MiniProgramBackendRequest request,
  ) {
    if (_disposed) {
      throw const MiniProgramBackendTransferResolutionException(
        errorCode: 'publisher_backend_disposed',
        message: 'Mini-program backend connector has been disposed.',
      );
    }
    final appId = request.miniProgramId.trim();
    final backend = _backends[appId];
    if (backend == null) {
      throw MiniProgramBackendTransferResolutionException(
        errorCode: 'publisher_backend_not_configured',
        message: 'No Publisher API is configured for mini-program "$appId".',
      );
    }
    final method = _normalizeMethod(request.method);
    final endpoint = _normalizeRelativeEndpoint(request.endpoint);
    if (endpoint == null) {
      throw const MiniProgramBackendTransferResolutionException(
        errorCode: 'invalid_backend_endpoint',
        message:
            'File transfer endpoint must be a relative Publisher API path.',
      );
    }
    final uri = _resolve(backend.baseUri, endpoint);
    final safeHeaders = _normalizeRequestHeaders(request.headers);
    return MiniProgramResolvedBackendTransfer(
      candidateUris: List<Uri>.unmodifiable(_candidateUris(uri, backend)),
      method: method,
      headers: Map<String, String>.unmodifiable(
        _requestHeaders(appId, backend, safeHeaders),
      ),
      timeout: backend.requestTimeout,
    );
  }

  @override
  Future<MiniProgramBackendResult> call(
    MiniProgramBackendRequest request,
  ) async {
    if (_disposed) {
      return MiniProgramBackendResult.failed(
        requestId: request.requestId,
        endpoint: request.endpoint,
        method: request.method,
        message: 'Mini-program backend connector has been disposed.',
        errorCode: 'publisher_backend_disposed',
      );
    }

    final appId = request.miniProgramId.trim();
    final backend = _backends[appId];
    if (backend == null) {
      return MiniProgramBackendResult.failed(
        requestId: request.requestId,
        endpoint: request.endpoint,
        method: request.method,
        message: 'No Publisher API is configured for mini-program "$appId".',
        errorCode: 'publisher_backend_not_configured',
      );
    }

    final method = _normalizeMethod(request.method);
    final normalizedEndpoint = _normalizeRelativeEndpoint(request.endpoint);
    if (normalizedEndpoint == null) {
      return MiniProgramBackendResult.failed(
        requestId: request.requestId,
        endpoint: request.endpoint,
        method: method,
        message:
            'Mini-program backend endpoint must be a relative path, for example "home/bootstrap".',
        errorCode: 'invalid_backend_endpoint',
      );
    }

    final uri = _resolve(backend.baseUri, normalizedEndpoint);
    final safeHeaders = _normalizeRequestHeaders(request.headers);
    final cacheKey = _cacheKey(
      appId: appId,
      method: method,
      uri: uri,
      headers: safeHeaders,
    );
    final cacheable =
        method == 'GET' &&
        request.cachePolicy.isEnabled &&
        maxCacheEntries > 0 &&
        maxCacheBytes > 0;
    final epoch = _epochs[appId];
    if (cacheable) {
      _cache.removeWhere((_, entry) => entry.isExpired);
      final cached = _cache.remove(cacheKey);
      if (cached != null && !request.forceRefresh) {
        _cache[cacheKey] = cached;
        return cached.result.copyWith(fromCache: true);
      }
    }

    late final http.Response response;
    try {
      response = await _loadResponse(
        backend: backend,
        uri: uri,
        method: method,
        body: request.body,
        headers: _requestHeaders(appId, backend, safeHeaders),
      );
    } on TimeoutException {
      return MiniProgramBackendResult.failed(
        requestId: request.requestId,
        endpoint: normalizedEndpoint,
        method: method,
        message: 'Timed out while calling the mini-program Publisher API.',
        errorCode: 'publisher_backend_timeout',
        data: <String, dynamic>{
          'requestTimeoutMs': backend.requestTimeout.inMilliseconds,
        },
      );
    } catch (error) {
      return MiniProgramBackendResult.failed(
        requestId: request.requestId,
        endpoint: normalizedEndpoint,
        method: method,
        message: 'Failed to reach the mini-program Publisher API.',
        errorCode: 'publisher_backend_unreachable',
        data: <String, dynamic>{'transportError': error.toString()},
      );
    }

    final result = _toResult(
      request: request,
      endpoint: normalizedEndpoint,
      method: method,
      response: response,
    );

    if (cacheable &&
        result.isSuccess &&
        !_disposed &&
        epoch == _epochs[appId]) {
      _remember(
        appId,
        cacheKey,
        result,
        response.bodyBytes.length,
        request.cachePolicy.ttl!,
      );
    }

    return result;
  }

  @override
  void dispose() {
    _disposed = true;
    _cache.clear();
    _client?.close();
    _client = null;
  }
}
