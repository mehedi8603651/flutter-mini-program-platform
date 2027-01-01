import 'dart:async';
import 'dart:io' show HttpDate, HttpException;
import 'dart:typed_data' show BytesBuilder;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:mini_program_contracts/mini_program_contracts.dart';

import 'mini_program_image_policy.dart';
import '../performance/resources.dart';

// Persist only explicitly fresh, public, unvarying responses.
DateTime? _expiry(Map<String, String> headers, DateTime started) {
  if (headers.containsKey('set-cookie') || headers.containsKey('vary')) {
    return null;
  }
  final control = headers['cache-control']?.toLowerCase() ?? '';
  final matches = RegExp(
    r'(?:^|,)\s*max-age\s*=\s*(\d+)\s*(?=,|$)',
  ).allMatches(control);
  if (matches.length != 1 ||
      RegExp(r'private|no-store|no-cache').hasMatch(control)) {
    return null;
  }
  final age = int.tryParse(headers['age'] ?? '0');
  final max = int.tryParse(matches.single[1]!);
  if (age == null || age < 0 || max == null || age >= max) return null;
  var elapsed = age;
  final date = headers['date'];
  if (date != null) {
    try {
      elapsed = math.max(
        age,
        started.difference(HttpDate.parse(date)).inSeconds,
      );
    } on HttpException {
      return null;
    } on FormatException {
      return null;
    }
  }
  if (elapsed >= max) return null;
  return started.add(Duration(seconds: (max - elapsed).clamp(0, 604800)));
}

/// Never follow a redirect outside the host's approved origin. All failures
/// returned to the widget are inert and contain no URL, headers or body.
Future<({Uint8List bytes, bool reusable})> downloadImage(
  String src,
  Map<String, String> headers,
  MiniProgramImagePolicy policy, {
  (String, String?)? owner,
  String? cacheKey,
  http.Client Function()? createClient,
  http.Client? client,
  Duration? timeout = const Duration(seconds: 15),
}) async {
  if (!policy.permits(src, headers)) {
    throw const FormatException('Image denied');
  }
  final uri = Uri.parse(src);
  final disk = policy.diskCache;
  final id =
      disk != null &&
          owner != null &&
          owner.$1.isNotEmpty &&
          (owner.$2?.isNotEmpty ?? false) &&
          policy.allowCache &&
          policy.allowedDomains != null &&
          headers.isEmpty &&
          uri.scheme == 'https' &&
          !uri.hasQuery &&
          !uri.hasFragment &&
          uri.userInfo.isEmpty
      ? disk.key(owner, src, cacheKey)
      : null;
  final generation = disk?.generation;
  if (id != null) {
    final hit = await disk!.read(id, policy.maxDownloadBytes);
    if (hit != null) return (bytes: hit, reusable: true);
  }
  final started = DateTime.now();
  final requestClient = client ?? createClient?.call() ?? http.Client();
  Future<({Uint8List bytes, bool reusable})> read() async {
    final request = http.Request('GET', Uri.parse(src))
      ..followRedirects = false;
    request.headers.addAll(headers);
    final response = await requestClient.send(request);
    final limit = policy.maxDownloadBytes;
    final mime = response.headers['content-type']
        ?.split(';')
        .first
        .trim()
        .toLowerCase();
    if (response.statusCode != 200 ||
        (response.contentLength ?? 0) > limit ||
        (mime != null &&
            !mime.startsWith('image/') &&
            mime != 'application/octet-stream')) {
      await response.stream.listen(null, onError: (Object _) {}).cancel();
      throw const FormatException();
    }
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in response.stream) {
      if (bytes.length + chunk.length > limit) throw const FormatException();
      bytes.add(chunk);
    }
    if (bytes.isEmpty) throw const FormatException();
    final directives = response.headers['cache-control']?.toLowerCase() ?? '';
    final data = bytes.takeBytes();
    final expiry = id == null ? null : _expiry(response.headers, started);
    if (id != null &&
        expiry != null &&
        (timeout == null || DateTime.now().difference(started) < timeout)) {
      await disk!.write(id, data, expiry, generation!);
    }
    return (
      bytes: data,
      reusable: !RegExp(
        r'no-store|no-cache|private|max-age\s*=\s*0',
      ).hasMatch(directives),
    );
  }

  try {
    final result = timeout == null
        ? await read()
        : await read().timeout(timeout);
    return result;
  } catch (_) {
    throw const FormatException('Image download failed');
  } finally {
    if (client == null) requestClient.close();
  }
}

/// Use the intrinsic ratio, cap output even for unbounded parents and never
/// upscale the source. A cover crop needs both displayed axes filled.
ui.TargetImageSize imageTarget(
  int w,
  int h,
  int? width,
  int? height,
  BoxFit fit,
  int budget,
) {
  if (w < 1 || h < 1 || w > 32768 || h > 32768 || w * h > 64000000) {
    throw const FormatException('Image dimensions rejected');
  }
  final x = width == null ? null : width / w;
  final y = height == null ? null : height / h;
  final scale = x == null || y == null
      ? x ?? y ?? 1.0
      : switch (fit) {
          BoxFit.fitWidth => x,
          BoxFit.fitHeight => y,
          BoxFit.none => 1.0,
          BoxFit.contain || BoxFit.scaleDown => math.min(x, y),
          _ => math.max(x, y),
        };
  final ratio = math.min(1.0, math.min(scale, math.sqrt(budget / (w * h))));
  final tw = (w * ratio).floor().clamp(1, budget);
  final th = (h * ratio).floor().clamp(1, budget ~/ tw);
  return ui.TargetImageSize(width: tw, height: th);
}

/// Flutter's bounded memory cache keys include the full request and policy.
/// Temporary media always stays outside the shared image cache.
final class MpBoundedImage extends ImageProvider<MpBoundedImage> {
  MpBoundedImage({
    required this.source,
    required this.src,
    required this.policy,
    required this.owner,
    required this.fit,
    required this.width,
    required this.height,
    required this.cache,
    this.cacheKey,
    this.headers = const {},
    this.bytes,
    this.bundle,
    this.scale = 1,
    this.resources,
    this.workOwner,
  });
  final String source, src;
  final MiniProgramImagePolicy policy;
  final (String, String?) owner;
  final BoxFit fit;
  final int? width, height;
  final bool cache;
  final String? cacheKey;
  final Map<String, String> headers;
  final Uint8List? bytes;
  final AssetBundle? bundle;
  final double scale;

  /// Optional host-owned resource accounting and scheduling.
  final MiniProgramResources? resources;
  final Object? workOwner;

  bool get reusable => cache && policy.allowCache && bytes == null;
  Record get _identity => (
    source,
    src,
    owner,
    policy,
    fit,
    width,
    height,
    cache,
    cacheKey,
    bytes,
    bundle,
    scale,
  );
  @override
  bool operator ==(Object other) =>
      other is MpBoundedImage &&
      other._identity == _identity &&
      mapEquals(other.headers, headers);
  @override
  int get hashCode => _identity.hashCode;

  @override
  Future<MpBoundedImage> obtainKey(ImageConfiguration configuration) {
    if (source != 'asset') return SynchronousFuture(this);
    return AssetImage(src, bundle: bundle)
        .obtainKey(configuration)
        .then(
          (asset) => MpBoundedImage(
            source: source,
            src: asset.name,
            policy: policy,
            owner: owner,
            fit: fit,
            width: width,
            height: height,
            cache: cache,
            cacheKey: cacheKey,
            bundle: asset.bundle,
            scale: asset.scale,
            resources: resources,
            workOwner: workOwner,
          ),
        );
  }

  @override
  void resolveStreamForKey(
    ImageConfiguration configuration,
    ImageStream stream,
    MpBoundedImage key,
    ImageErrorListener handleError,
  ) {
    if (reusable) {
      super.resolveStreamForKey(configuration, stream, key, handleError);
      return;
    }
    if (stream.completer == null) {
      stream.setCompleter(
        loadImage(key, PaintingBinding.instance.instantiateImageCodecWithSize),
      );
    }
  }

  @override
  ImageStreamCompleter loadImage(
    MpBoundedImage key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(
    codec: key._load(decode),
    scale: key.scale,
  );

  Future<({Uint8List bytes, bool reusable})> _loadNetworkWithResources(
    MiniProgramResources pool,
    String src,
    Map<String, String> headers,
    MiniProgramImagePolicy policy,
  ) {
    http.Client? requestClient;
    return pool
        .schedule(
          owner.$1,
          () => downloadImage(
            src,
            headers,
            policy,
            owner: reusable ? owner : null,
            cacheKey: cacheKey,
            client: requestClient = http.Client(),
            timeout: null,
          ),
          priority: MiniProgramPriority.image,
          owner: workOwner,
          key: reusable ? _identity : null,
          timeout: const Duration(seconds: 20),
          onCancel: () => requestClient?.close(),
        )
        .whenComplete(() => requestClient?.close());
  }

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    try {
      final Uint8List data;
      switch (source) {
        case 'network':
          final pool = resources;
          final result = pool == null
              ? await downloadImage(
                  src,
                  headers,
                  policy,
                  owner: reusable ? owner : null,
                  cacheKey: cacheKey,
                )
              : await _loadNetworkWithResources(pool, src, headers, policy);
          if (reusable && !result.reusable) {
            PaintingBinding.instance.imageCache.evict(this);
          }
          data = result.bytes;
        case 'asset':
          if (!MpImageRules.validAsset(src)) throw const FormatException();
          final asset = await bundle!.load(src);
          data = asset.buffer.asUint8List(
            asset.offsetInBytes,
            asset.lengthInBytes,
          );
        case 'base64':
          data = MpImageRules.decode(src);
        case 'hostMedia':
          data = bytes!;
        default:
          throw const FormatException();
      }
      late final ui.Codec codec;
      try {
        codec = await decode(
          await ui.ImmutableBuffer.fromUint8List(data),
          getTargetSize: (w, h) =>
              imageTarget(w, h, width, height, fit, policy.maxDecodePixels),
        );
      } catch (_) {
        final disk = policy.diskCache;
        if (reusable &&
            source == 'network' &&
            headers.isEmpty &&
            disk != null) {
          await disk.remove(disk.key(owner, src, cacheKey));
        }
        rethrow;
      }
      if (reusable && resources != null) {
        final estimatedPixels = (width ?? 256) * (height ?? 256);
        final bytes = (estimatedPixels * 4).clamp(
          1,
          policy.maxDecodePixels * 4,
        );
        resources!.retain(
          owner.$1,
          _identity,
          const Object(),
          bytes,
          onEvict: () => PaintingBinding.instance.imageCache.evict(
            this,
            includeLive: false,
          ),
        );
      }
      return codec;
    } catch (_) {
      if (reusable) {
        scheduleMicrotask(
          () => PaintingBinding.instance.imageCache.evict(this),
        );
      }
      throw const FormatException('Image unavailable');
    }
  }
}
