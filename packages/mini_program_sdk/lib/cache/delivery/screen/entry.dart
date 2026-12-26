import 'package:flutter/foundation.dart';

import 'keys.dart';

@immutable
class CachedScreenEntry {
  const CachedScreenEntry({
    required this.miniProgramId,
    required this.version,
    required this.screenId,
    required this.screenJson,
    required this.cachedAt,
    this.deliveryScope,
  });

  factory CachedScreenEntry.fromJson(Map<String, dynamic> json) {
    return CachedScreenEntry(
      miniProgramId: json['miniProgramId'] as String,
      version: json['version'] as String,
      screenId: json['screenId'] as String,
      screenJson: Map<String, dynamic>.from(json['screenJson'] as Map),
      deliveryScope: json['deliveryScope'] as String?,
      cachedAt: DateTime.parse(json['cachedAt'] as String),
    );
  }

  final String miniProgramId;
  final String version;
  final String screenId;
  final Map<String, dynamic> screenJson;
  final DateTime cachedAt;
  final String? deliveryScope;

  String get cacheKey => buildScreenCacheKey(
    miniProgramId: miniProgramId,
    version: version,
    screenId: screenId,
  );

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'miniProgramId': miniProgramId,
      'version': version,
      'screenId': screenId,
      'screenJson': screenJson,
      if (deliveryScope != null) 'deliveryScope': deliveryScope,
      'cachedAt': cachedAt.toIso8601String(),
    };
  }
}
