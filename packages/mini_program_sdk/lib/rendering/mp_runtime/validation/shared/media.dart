part of '../../../mp_screen_renderer.dart';

Map<String, dynamic> _parseImageHeaders(Object? value, {required String path}) {
  if (value is! Map || !MpImageRules.validHeaders(value)) {
    _fail('Invalid or unsafe image headers.', path: path);
  }
  return Map<String, dynamic>.from(value);
}

String? _optionalImageSource(
  Map<String, dynamic> json,
  String key, {
  required String path,
}) {
  if (!json.containsKey(key) || json[key] == null) {
    return null;
  }
  final value = _requiredStableString(json, key, path: path);
  if (!MpScreenValidator._imageSourceNames.contains(value)) {
    _fail(
      'Mp "$key" must be one of: ${MpScreenValidator._imageSourceNames.join(', ')}.',
      path: '$path.$key',
      details: <String, dynamic>{'source': value},
    );
  }
  return value;
}

String? _optionalImageFit(
  Map<String, dynamic> json,
  String key, {
  required String path,
}) {
  if (!json.containsKey(key) || json[key] == null) {
    return null;
  }
  final value = _requiredStableString(json, key, path: path);
  if (!MpScreenValidator._imageFitNames.contains(value)) {
    _fail(
      'Mp "$key" must be one of: ${MpScreenValidator._imageFitNames.join(', ')}.',
      path: '$path.$key',
      details: <String, dynamic>{'fit': value},
    );
  }
  return value;
}

String _requiredImageSrc(Object? value, {required String path}) {
  if (value is! String || value.trim().isEmpty) {
    _fail('Mp image src must be a non-empty string.', path: path);
  }
  return value.trim();
}

void _validateImageUrl(String src, {required String path}) {
  if (MpImageRules.network(src, allowLocalPreview: true) == null) {
    _fail('Invalid image URL.', path: path);
  }
}

void _validateImageSourceSrc(
  String src, {
  required String source,
  required String path,
}) {
  final kind = source == 'auto' ? MpImageRules.infer(src) : source;
  if (kind == 'base64') return _validateBase64Image(src, path: path);
  if (!MpImageRules.validSource(src, kind)) {
    _fail('Invalid image source.', path: path);
  }
}

void _validateHostMediaReference(String value, {required String path}) {
  if (value.length > 512) {
    _fail('Mp hostMedia reference exceeds 512 characters.', path: path);
  }
  if (_MpBindingResolver.containsBinding(value) &&
      !_MpBindingResolver.isSingleBindingExpression(value)) {
    _fail(
      'Mp hostMedia src must be a literal or full binding expression.',
      path: path,
    );
  }
}

void _validateBase64Image(String src, {required String path}) {
  if (!MpImageRules.validSource(src, 'base64')) {
    _fail('Invalid or oversized inline image.', path: path);
  }
}

Map<String, num> _imageSize(Object? raw, String path) {
  if (raw is! Map<String, dynamic> || raw.isEmpty) {
    _fail('Invalid image dimensions.', path: path);
  }
  _validateObjectKeys(raw, const {'width', 'height'}, path: path);
  return {for (final key in raw.keys) key: _imageDimension(raw, key, path)};
}

num _imageDimension(Map<String, dynamic> props, String key, String path) {
  final size = _requiredPositiveNumber(props, key, path: path);
  if (size > MpImageRules.maxDimension) {
    _fail('Image dimension exceeds limit.', path: path);
  }
  return size;
}
