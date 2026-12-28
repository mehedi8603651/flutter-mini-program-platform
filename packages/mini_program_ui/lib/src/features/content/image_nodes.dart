import 'package:mini_program_contracts/mini_program_contracts.dart';

import '../../core/mp_node.dart';
import '../shared/presentation_validation.dart';
import 'image_models.dart';

MpNode buildImageNode({
  required String src,
  MpImageSource source = MpImageSource.auto,
  num? width,
  num? height,
  MpImageFit fit = MpImageFit.cover,
  MpImageSize? medium,
  MpImageSize? expanded,
  double? aspectRatio,
  String? thumbnailSrc,
  MpImageAlignment alignment = MpImageAlignment.center,
  num? borderRadius,
  num opacity = 1,
  MpNode? placeholder,
  MpNode? error,
  String? semanticLabel,
  Map<String, String>? headers,
  bool cache = true,
  String? cacheKey,
  Duration fadeInDuration = const Duration(milliseconds: 200),
  String? alt,
}) {
  final normalizedSrc = requiredWidgetString(src, 'src');

  void check(String value, String name, String kind) {
    if (!value.contains('{{') && !MpImageRules.validSource(value, kind)) {
      throw ArgumentError('Invalid image $name');
    }
  }

  check(normalizedSrc, 'src', source.wireName);
  if (thumbnailSrc != null) {
    if (source == MpImageSource.hostMedia) {
      throw ArgumentError('Host media uses an owned preview.');
    }
    check(
      requiredWidgetString(thumbnailSrc, 'thumbnailSrc'),
      'thumbnailSrc',
      'network',
    );
  }
  if (headers != null &&
      (!MpImageRules.validHeaders(headers) ||
          ![MpImageSource.network, MpImageSource.auto].contains(source))) {
    throw ArgumentError('Unsafe image headers');
  }
  if (borderRadius != null && borderRadius > MpImageRules.maxRadius) {
    throw ArgumentError('Invalid image radius');
  }
  if (aspectRatio != null &&
      (!aspectRatio.isFinite || aspectRatio < 0.01 || aspectRatio > 100)) {
    throw ArgumentError('Invalid aspect ratio');
  }
  final normalizedSemanticLabel = semanticLabel == null
      ? null
      : requiredWidgetString(semanticLabel, 'semanticLabel');
  final normalizedAlt = alt == null ? null : requiredWidgetString(alt, 'alt');

  return MpNode(
    'image',
    props: <String, Object?>{
      'cache': cache,
      'fadeInDurationMs': nonNegativeWidgetNumber(
        fadeInDuration.inMilliseconds,
        'fadeInDuration',
      ),
      'fit': fit.wireName,
      if (alignment != MpImageAlignment.center) 'alignment': alignment.wireName,
      'source': source.wireName,
      'src': normalizedSrc,
      if (cacheKey != null)
        'cacheKey': requiredWidgetString(cacheKey, 'cacheKey'),
      if (error != null) 'error': error,
      if (height != null) 'height': _dimension(height, 'height'),
      if (headers != null && headers.isNotEmpty)
        'headers': Map<String, String>.of(headers),
      if (medium != null) 'medium': _size(medium),
      if (expanded != null) 'expanded': _size(expanded),
      if (aspectRatio != null) 'aspectRatio': aspectRatio,
      if (thumbnailSrc != null) 'thumbnailSrc': thumbnailSrc.trim(),
      if (borderRadius != null)
        'borderRadius': nonNegativeWidgetNumber(borderRadius, 'borderRadius'),
      if (placeholder != null) 'placeholder': placeholder,
      if (normalizedSemanticLabel != null)
        'semanticLabel': normalizedSemanticLabel
      else if (normalizedAlt != null)
        'semanticLabel': normalizedAlt,
      if (normalizedAlt != null) 'alt': normalizedAlt,
      if (width != null) 'width': _dimension(width, 'width'),
      if (opacity != 1) 'opacity': unitIntervalWidgetNumber(opacity, 'opacity'),
    },
  );
}

num _dimension(num value, String name) {
  if (value > MpImageRules.maxDimension) {
    throw ArgumentError('Image size exceeds limit');
  }
  return positiveWidgetNumber(value, name);
}

Map<String, num> _size(MpImageSize size) {
  if (size.width == null && size.height == null) {
    throw ArgumentError('Empty image size');
  }
  return {
    if (size.width != null) 'width': _dimension(size.width!, 'width'),
    if (size.height != null) 'height': _dimension(size.height!, 'height'),
  };
}
