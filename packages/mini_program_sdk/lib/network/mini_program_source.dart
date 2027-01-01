import 'package:mini_program_contracts/mini_program_contracts.dart';

import 'mini_program_delivery_context.dart';

/// Host-provided loading abstraction for manifests and entry screen JSON.
abstract interface class MiniProgramSource {
  Future<MiniProgramManifest> loadManifest(String miniProgramId);

  Future<Map<String, dynamic>> loadScreen({
    required String miniProgramId,
    required String version,
    required String screenId,
  });
}

/// Optional bounded access to immutable releases under the same app endpoint.
abstract interface class MiniProgramReleaseSource {
  Future<List<String>> loadReleaseVersions(String appId, String latest);
  Future<MiniProgramManifest> loadReleaseManifest(String appId, String version);
}

/// Optional source capability for immutable JSON files under artifact assets.
abstract interface class MiniProgramJsonAssetSource {
  Future<List<int>> loadJsonAsset({
    required String miniProgramId,
    required String version,
    required String assetPath,
  });
}

/// Resolved immutable artifact media visible only to a trusted host provider.
class MiniProgramResolvedMediaAsset {
  const MiniProgramResolvedMediaAsset({
    required this.candidateUris,
    this.headers = const <String, String>{},
    this.timeout = const Duration(seconds: 10),
  });

  final List<Uri> candidateUris;
  final Map<String, String> headers;
  final Duration timeout;
}

/// Optional source capability for streamable files under artifact assets.
abstract interface class MiniProgramMediaAssetSource {
  MiniProgramResolvedMediaAsset resolveMediaAsset({
    required String miniProgramId,
    required String version,
    required String assetPath,
  });
}

/// Optional source capability for an artifact-owned Publisher API contract.
abstract interface class MiniProgramPublisherBackendContractSource {
  Future<MiniProgramPublisherBackendContract?> loadPublisherBackendContract({
    required String miniProgramId,
    required String version,
  });
}

/// Optional source capability exposing request metadata for Publisher APIs.
abstract interface class MiniProgramDeliveryContextProvider {
  MiniProgramDeliveryContext? get deliveryContext;
}

/// Optional contract for sources that own disposable resources.
abstract interface class DisposableMiniProgramSource
    implements MiniProgramSource {
  void dispose();
}

/// Stable public namespace for sources sharing a persistent delivery store.
/// Never include authentication headers, credentials or signed query strings.
abstract interface class MiniProgramDeliveryScope {
  String deliveryScopeFor(String appId);
}

String? deliveryScopeOf(MiniProgramSource source, String id) =>
    source is MiniProgramDeliveryScope
    ? (source as MiniProgramDeliveryScope).deliveryScopeFor(id)
    : null;
