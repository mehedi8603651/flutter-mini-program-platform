part of '../../http_mini_program_source.dart';

typedef ManifestRequestQueryParametersBuilder =
    Map<String, String> Function(String miniProgramId);

/// HTTP-backed source that loads manifests and screen JSON from static
/// artifact paths.
class HttpMiniProgramSource
    implements
        DisposableMiniProgramSource,
        MiniProgramReleaseSource,
        MiniProgramDeliveryScope,
        MiniProgramJsonAssetSource,
        MiniProgramMediaAssetSource,
        MiniProgramPublisherBackendContractSource,
        MiniProgramDeliveryContextProvider {
  @override
  String deliveryScopeFor(String appId) => jsonEncode([
    apiBaseUri.scheme,
    apiBaseUri.host,
    apiBaseUri.port,
    apiBaseUri.path,
    deliveryContext?.toQueryParameters(),
  ]);
  HttpMiniProgramSource({
    required this.apiBaseUri,
    this.manifestRequestQueryParametersBuilder,
    Map<String, String> headers = const {},
    this.requestTimeout = const Duration(seconds: 5),
    this.enableLocalLoopbackFallback = true,
    this.deliveryContext,
    this.maxMetadataBytes = 256 * 1024,
    this.maxScreenBytes = MpScreenLimits.maxPayloadBytes,
    this.maxDataBytes = 2 * 1024 * 1024,
    http.Client? client,
  }) : headers = Map.unmodifiable(headers),
       _client = client ?? http.Client(),
       _ownsClient = client == null;

  factory HttpMiniProgramSource.fromDeliveryContext({
    required Uri apiBaseUri,
    required MiniProgramDeliveryContext deliveryContext,
    Map<String, String> headers = const <String, String>{},
    Duration requestTimeout = const Duration(seconds: 5),
    bool enableLocalLoopbackFallback = true,
    int maxMetadataBytes = 256 * 1024,
    int maxScreenBytes = MpScreenLimits.maxPayloadBytes,
    int maxDataBytes = 2 * 1024 * 1024,
    http.Client? client,
  }) {
    return HttpMiniProgramSource(
      apiBaseUri: apiBaseUri,
      manifestRequestQueryParametersBuilder: (_) =>
          deliveryContext.toQueryParameters(),
      headers: headers,
      requestTimeout: requestTimeout,
      enableLocalLoopbackFallback: enableLocalLoopbackFallback,
      maxMetadataBytes: maxMetadataBytes,
      maxScreenBytes: maxScreenBytes,
      maxDataBytes: maxDataBytes,
      deliveryContext: deliveryContext,
      client: client,
    );
  }

  final int maxMetadataBytes;
  final int maxScreenBytes;
  final int maxDataBytes;
  final _pending = <Completer<void>>{};
  bool _disposed = false;
  // Conditional GETs never mix clients, URIs or release versions.
  final _validators = <Uri, (String, List<int>)>{};
  final _cacheableScreens = <String, String>{};
  void _remember(Uri uri, String? tag, List<int> body) {
    _validators.remove(uri);
    if (_disposed ||
        tag == null ||
        tag.length > 512 ||
        tag.contains('\r') ||
        tag.contains('\n') ||
        body.length > 512 * 1024) {
      return;
    }
    if (_validators.length >= 16) {
      _validators.remove(_validators.keys.first);
    }
    _validators[uri] = (tag, body);
  }

  final Uri apiBaseUri;
  final ManifestRequestQueryParametersBuilder?
  manifestRequestQueryParametersBuilder;
  final Map<String, String> headers;
  final Duration requestTimeout;
  final bool enableLocalLoopbackFallback;
  @override
  final MiniProgramDeliveryContext? deliveryContext;
  final http.Client _client;
  final bool _ownsClient;

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _validators.clear();
    _cacheableScreens.clear();
    for (final request in _pending) {
      if (!request.isCompleted) request.complete();
    }
    if (_ownsClient) {
      _client.close();
    }
  }

  @override
  Future<List<String>> loadReleaseVersions(String appId, String latest) async {
    final json = await _loadJsonObject(
      _resolve('artifacts/$appId/catalog.json'),
      resourceLabel: 'release catalog',
    );
    if (json['appId'] != appId ||
        json['latestVersion'] != latest ||
        json['schemaVersion'] != 1) {
      throw const FormatException('Mismatched release catalog.');
    }
    return MpRuntime.olderVersions(json['versions'], latest);
  }

  @override
  Future<MiniProgramManifest> loadReleaseManifest(
    String appId,
    String version,
  ) async {
    if (!RegExp(
      r'^[0-9]+\.[0-9]+\.[0-9]+(?:\+[a-zA-Z0-9.-]+)?$',
    ).hasMatch(version)) {
      throw const FormatException('Invalid release.');
    }
    final json = await _loadJsonObject(
      _resolve('artifacts/$appId/$version/manifest.json'),
      resourceLabel: 'manifest',
    );
    return MiniProgramManifest.fromJson(json);
  }

  @override
  Future<MiniProgramManifest> loadManifest(String miniProgramId) async {
    final queryParameters = manifestRequestQueryParametersBuilder?.call(
      miniProgramId,
    );
    final manifestJson = await _loadJsonObject(
      _resolve(
        'artifacts/$miniProgramId/latest.json',
        queryParameters: queryParameters,
      ),
      resourceLabel: 'manifest',
      conditional: true,
    );
    final manifest = MiniProgramManifest.fromJson(manifestJson);
    if (manifest.id == miniProgramId) {
      _cacheableScreens.remove(miniProgramId);
      if (manifest.allowsEntryScreenStaleCache) {
        if (_cacheableScreens.length >= 32) {
          _cacheableScreens.remove(_cacheableScreens.keys.first);
        }
        _cacheableScreens[miniProgramId] = manifest.version;
      }
    }
    return manifest;
  }

  @override
  Future<Map<String, dynamic>> loadScreen({
    required String miniProgramId,
    required String version,
    required String screenId,
  }) async {
    return _loadJsonObject(
      _resolve('artifacts/$miniProgramId/$version/screens/$screenId.json'),
      resourceLabel: 'screen',
      conditional: _cacheableScreens[miniProgramId] == version,
    );
  }

  @override
  Future<List<int>> loadJsonAsset({
    required String miniProgramId,
    required String version,
    required String assetPath,
  }) {
    return _loadBytes(
      _resolve('artifacts/$miniProgramId/$version/assets/$assetPath'),
      resourceLabel: 'JSON data asset',
    );
  }

  @override
  MiniProgramResolvedMediaAsset resolveMediaAsset({
    required String miniProgramId,
    required String version,
    required String assetPath,
  }) => MiniProgramResolvedMediaAsset(
    candidateUris: List<Uri>.unmodifiable(
      _candidateUris(
        _resolve('artifacts/$miniProgramId/$version/assets/$assetPath'),
      ),
    ),
    headers: Map<String, String>.unmodifiable(headers),
    timeout: requestTimeout,
  );

  @override
  Future<MiniProgramPublisherBackendContract?> loadPublisherBackendContract({
    required String miniProgramId,
    required String version,
  }) {
    return _loadPublisherBackendContract(
      miniProgramId: miniProgramId,
      version: version,
    );
  }
}
