part of '../../mini_program_endpoint.dart';

/// Routes manifest and screen requests to per-app delivery endpoints.
class EndpointRoutingMiniProgramSource
    implements
        DisposableMiniProgramSource,
        MiniProgramReleaseSource,
        MiniProgramCachePolicyProvider,
        MiniProgramDeliveryScope,
        MiniProgramLiveStatePolicyProvider,
        MiniProgramPublisherApiPolicyProvider,
        MiniProgramLocationPolicyProvider,
        MiniProgramFilePolicyProvider,
        MiniProgramDisplayBrightnessPolicyProvider,
        MiniProgramCameraPolicyProvider,
        MiniProgramGalleryPolicyProvider,
        MiniProgramMicrophonePolicyProvider,
        MiniProgramFlashlightPolicyProvider,
        MiniProgramQrPolicyProvider,
        MiniProgramClipboardPolicyProvider,
        MiniProgramVibrationPolicyProvider,
        MiniProgramPhonePolicyProvider,
        MiniProgramMapsPolicyProvider,
        MiniProgramBluetoothPolicyProvider,
        MiniProgramNfcPolicyProvider,
        MiniProgramSharePolicyProvider,
        MiniProgramMediaPlaybackPolicyProvider,
        MiniProgramDeliveryContextProvider,
        MiniProgramPublisherBackendContractSource,
        MiniProgramJsonAssetSource,
        MiniProgramMediaAssetSource {
  @override
  String deliveryScopeFor(String appId) {
    final delegate = _sourceFor(appId);
    return deliveryScopeOf(delegate, appId) ??
        _endpointFor(
          appId,
        ).apiBaseUri.replace(query: '', fragment: '', userInfo: '').toString();
  }

  EndpointRoutingMiniProgramSource({
    required Map<String, MiniProgramEndpoint> endpoints,
    required MiniProgramDeliveryContext deliveryContext,
    MiniProgramEndpointSourceFactory? sourceFactory,
  }) : _endpoints = Map.unmodifiable(_normalizeEndpoints(endpoints)),
       _deliveryContext = deliveryContext,
       _sourceFactory = sourceFactory ?? _defaultSourceFactory {
    if (_endpoints.isEmpty) {
      throw ArgumentError.value(
        endpoints,
        'endpoints',
        'At least one mini-program endpoint must be configured.',
      );
    }
  }

  final Map<String, MiniProgramEndpoint> _endpoints;
  final MiniProgramDeliveryContext _deliveryContext;
  final MiniProgramEndpointSourceFactory _sourceFactory;
  final Map<String, MiniProgramSource> _sources = <String, MiniProgramSource>{};

  @override
  MiniProgramDeliveryContext get deliveryContext => _deliveryContext;

  @override
  Future<List<String>> loadReleaseVersions(String appId, String latest) async {
    final delegate = _sourceFor(appId);
    if (delegate is! MiniProgramReleaseSource) return const [];
    return (delegate as MiniProgramReleaseSource).loadReleaseVersions(
      appId,
      latest,
    );
  }

  @override
  Future<MiniProgramManifest> loadReleaseManifest(
    String appId,
    String version,
  ) => (_sourceFor(appId) as MiniProgramReleaseSource).loadReleaseManifest(
    appId,
    version,
  );

  @override
  Future<MiniProgramManifest> loadManifest(String miniProgramId) {
    return _sourceFor(miniProgramId).loadManifest(miniProgramId);
  }

  @override
  Future<Map<String, dynamic>> loadScreen({
    required String miniProgramId,
    required String version,
    required String screenId,
  }) {
    return _sourceFor(miniProgramId).loadScreen(
      miniProgramId: miniProgramId,
      version: version,
      screenId: screenId,
    );
  }

  @override
  Future<List<int>> loadJsonAsset({
    required String miniProgramId,
    required String version,
    required String assetPath,
  }) {
    return _loadRoutedJsonAsset(
      miniProgramId: miniProgramId,
      version: version,
      assetPath: assetPath,
    );
  }

  @override
  MiniProgramResolvedMediaAsset resolveMediaAsset({
    required String miniProgramId,
    required String version,
    required String assetPath,
  }) {
    final source = _sourceFor(miniProgramId);
    if (source is! MiniProgramMediaAssetSource) {
      throw MiniProgramSourceException(
        message: 'The configured source cannot stream artifact media.',
        errorCode: MiniProgramErrorCodes.mediaInvalidSource,
        details: <String, dynamic>{'miniProgramId': miniProgramId},
      );
    }
    return (source as MiniProgramMediaAssetSource).resolveMediaAsset(
      miniProgramId: miniProgramId,
      version: version,
      assetPath: assetPath,
    );
  }

  @override
  Future<MiniProgramPublisherBackendContract?> loadPublisherBackendContract({
    required String miniProgramId,
    required String version,
  }) {
    return _loadRoutedPublisherBackendContract(
      miniProgramId: miniProgramId,
      version: version,
    );
  }

  @override
  void dispose() {
    for (final source in _sources.values) {
      if (source is DisposableMiniProgramSource) {
        source.dispose();
      }
    }
    _sources.clear();
  }

  @override
  MiniProgramCachePolicy cachePolicyFor(String miniProgramId) {
    return _endpointFor(miniProgramId).cachePolicy;
  }

  @override
  MiniProgramLiveStatePolicy liveStatePolicyFor(String miniProgramId) {
    return _endpointFor(miniProgramId).liveStatePolicy;
  }

  @override
  MiniProgramPublisherApiPolicy publisherApiPolicyFor(String miniProgramId) {
    return _endpointFor(miniProgramId).publisherApiPolicy;
  }

  @override
  MiniProgramLocationPolicy locationPolicyFor(String miniProgramId) {
    return _endpointFor(miniProgramId).locationPolicy;
  }

  @override
  MiniProgramFilePolicy filePolicyFor(String miniProgramId) {
    return _endpointFor(miniProgramId).filePolicy;
  }

  @override
  MiniProgramDisplayBrightnessPolicy displayBrightnessPolicyFor(
    String miniProgramId,
  ) {
    return _endpointFor(miniProgramId).displayBrightnessPolicy;
  }

  @override
  MiniProgramCameraPolicy cameraPolicyFor(String miniProgramId) {
    return _endpointFor(miniProgramId).cameraPolicy;
  }

  @override
  MiniProgramGalleryPolicy galleryPolicyFor(String miniProgramId) {
    return _endpointFor(miniProgramId).galleryPolicy;
  }

  @override
  MiniProgramMicrophonePolicy microphonePolicyFor(String miniProgramId) {
    return _endpointFor(miniProgramId).microphonePolicy;
  }

  @override
  MiniProgramFlashlightPolicy flashlightPolicyFor(String miniProgramId) {
    return _endpointFor(miniProgramId).flashlightPolicy;
  }

  @override
  MiniProgramQrPolicy qrPolicyFor(String miniProgramId) {
    return _endpointFor(miniProgramId).qrPolicy;
  }

  @override
  MiniProgramClipboardPolicy clipboardPolicyFor(String miniProgramId) =>
      _endpointFor(miniProgramId).clipboardPolicy;

  @override
  MiniProgramVibrationPolicy vibrationPolicyFor(String miniProgramId) =>
      _endpointFor(miniProgramId).vibrationPolicy;

  @override
  MiniProgramPhonePolicy phonePolicyFor(String miniProgramId) =>
      _endpointFor(miniProgramId).phonePolicy;

  @override
  MiniProgramBluetoothPolicy bluetoothPolicyFor(String miniProgramId) =>
      _endpointFor(miniProgramId).bluetoothPolicy;

  @override
  MiniProgramNfcPolicy nfcPolicyFor(String miniProgramId) =>
      _endpointFor(miniProgramId).nfcPolicy;

  @override
  MiniProgramMapsPolicy mapsPolicyFor(String miniProgramId) =>
      _endpointFor(miniProgramId).mapsPolicy;

  @override
  MiniProgramSharePolicy sharePolicyFor(String miniProgramId) {
    return _endpointFor(miniProgramId).sharePolicy;
  }

  @override
  MiniProgramMediaPlaybackPolicy mediaPlaybackPolicyFor(String miniProgramId) {
    return _endpointFor(miniProgramId).mediaPlaybackPolicy;
  }
}
