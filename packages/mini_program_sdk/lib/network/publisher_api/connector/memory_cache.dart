part of '../../mini_program_backend_connector.dart';

extension _EndpointRoutingMemoryCache
    on EndpointRoutingMiniProgramBackendConnector {
  void _remember(
    String appId,
    String key,
    MiniProgramBackendResult result,
    int bytes,
    Duration ttl,
  ) {
    final size = bytes + utf8.encode(key).length;
    _cache.remove(key);
    if (size > maxCacheBytes) return;
    var total = _cache.values.fold<int>(size, (sum, entry) => sum + entry.size);
    while (_cache.length >= maxCacheEntries || total > maxCacheBytes) {
      total -= _cache.remove(_cache.keys.first)!.size;
    }
    _cache[key] = _CachedBackendResult(
      appId: appId,
      size: size,
      result: result,
      expiresAt: DateTime.now().add(ttl),
    );
  }

  String _cacheKey({
    required String appId,
    required String method,
    required Uri uri,
    required Map<String, String> headers,
  }) {
    String? authHeader;
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == 'authorization') {
        authHeader = entry.value;
        break;
      }
    }
    return '$appId::$method::${uri.toString()}::auth=${authHeader ?? ''}';
  }
}

extension on MiniProgramBackendResult {
  MiniProgramBackendResult copyWith({bool? fromCache}) {
    return MiniProgramBackendResult(
      status: status,
      requestId: requestId,
      endpoint: endpoint,
      method: method,
      statusCode: statusCode,
      message: message,
      errorCode: errorCode,
      data: data,
      fromCache: fromCache ?? this.fromCache,
    );
  }
}

class _CachedBackendResult {
  final int size;
  final String appId;
  const _CachedBackendResult({
    required this.appId,
    required this.size,
    required this.result,
    required this.expiresAt,
  });

  final MiniProgramBackendResult result;
  final DateTime expiresAt;

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}
