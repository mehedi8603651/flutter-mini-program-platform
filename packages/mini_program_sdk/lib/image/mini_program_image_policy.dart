import 'package:mini_program_contracts/mini_program_contracts.dart';

import 'image_disk_cache.dart';

/// Host-owned upper bounds. Empty domains disable external images.
/// Domain matching is exact, without implicit subdomains or wildcard suffixes.
final class MiniProgramImagePolicy {
  MiniProgramImagePolicy({
    Set<String>? allowedDomains,
    this.maxDownloadBytes = 5 * 1024 * 1024,
    this.maxDecodePixels = 4 * 1024 * 1024,
    this.allowLocalPreview = false,
    this.allowCache = true,
    this.diskCache,
    Set<String> allowedHeaders = MpImageRules.safeHeaders,
  }) : allowedDomains = allowedDomains == null
           ? null
           : Set.unmodifiable(
               allowedDomains.map((e) => e.trim().toLowerCase()),
             ),
       allowedHeaders = Set.unmodifiable(
         allowedHeaders.map((e) => e.toLowerCase()),
       ) {
    RangeError.checkValueInInterval(
      maxDownloadBytes,
      1,
      32 * 1024 * 1024,
      'maxDownloadBytes',
    );
    RangeError.checkValueInInterval(
      maxDecodePixels,
      1,
      16 * 1024 * 1024,
      'maxDecodePixels',
    );
  }

  static final defaults = MiniProgramImagePolicy();
  final Set<String>? allowedDomains;
  final Set<String> allowedHeaders;
  final int maxDownloadBytes;
  final int maxDecodePixels;
  final bool allowLocalPreview;
  final bool allowCache;

  /// Opt in only for public image origins explicitly listed in allowedDomains.
  final MiniProgramImageDiskCache? diskCache;

  bool permits(String src, Map<String, String> headers) {
    final uri = MpImageRules.network(src, allowLocalPreview: allowLocalPreview);
    return uri != null &&
        (allowedDomains?.contains(uri.host) ?? true) &&
        MpImageRules.validHeaders(headers) &&
        headers.keys.every(
          (name) => allowedHeaders.contains(name.toLowerCase()),
        );
  }
}
