import 'package:flutter/foundation.dart';
import 'package:mini_program_contracts/mini_program_contracts.dart';

@immutable
class CachedManifestEntry {
  const CachedManifestEntry({
    required this.miniProgramId,
    required this.manifest,
    required this.cachedAt,
    this.deliveryScope,
  });

  factory CachedManifestEntry.fromJson(Map<String, dynamic> json) {
    return CachedManifestEntry(
      miniProgramId: json['miniProgramId'] as String,
      manifest: MiniProgramManifest.fromJson(
        Map<String, dynamic>.from(json['manifest'] as Map),
      ),
      deliveryScope: json['deliveryScope'] as String?,
      cachedAt: DateTime.parse(json['cachedAt'] as String),
    );
  }

  final String miniProgramId;
  final MiniProgramManifest manifest;
  final DateTime cachedAt;
  final String? deliveryScope;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'miniProgramId': miniProgramId,
      'manifest': manifest.toJson(),
      if (deliveryScope != null) 'deliveryScope': deliveryScope,
      'cachedAt': cachedAt.toIso8601String(),
    };
  }
}
