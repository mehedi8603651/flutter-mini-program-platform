import 'dart:convert';
import 'dart:typed_data';

/// Published asset labels. Their order does not imply a runtime preference.
enum MpImageVariant { thumb, small, medium, large, full }

/// Portable constraints for untrusted image documents and resolved bindings.
abstract final class MpImageRules {
  static bool validVariants(Object? variants, Object? preferred, String src) {
    if (variants is! Map ||
        variants.length > MpImageVariant.values.length ||
        preferred is! String ||
        variants[preferred] != src) {
      return false;
    }
    for (final entry in variants.entries) {
      final path = entry.value;
      if (!MpImageVariant.values.any((v) => v.name == entry.key) ||
          path is! String ||
          path.trim() != path ||
          path.contains('{{') ||
          !validAsset(path)) {
        return false;
      }
    }
    return true;
  }

  static const maxInlineBytes = 1024 * 1024;
  static const maxDimension = 10000;
  static const maxRadius = 512;
  static const safeHeaders = {'accept', 'accept-language', 'x-image'};

  static bool validHeaders(Map<Object?, Object?> headers) {
    final seen = <String>{};
    for (final entry in headers.entries) {
      final name = entry.key;
      final value = entry.value;
      if (name is! String ||
          !safeHeaders.contains(name.toLowerCase()) ||
          !seen.add(name.toLowerCase()) ||
          value is! String ||
          value.length > 256 ||
          value.trim().isEmpty ||
          !RegExp(r'^[\x20-\x7e]+$').hasMatch(value) ||
          value.contains('{{')) {
        return false;
      }
    }
    return true;
  }

  static Uri? network(String src, {bool allowLocalPreview = false}) {
    if (src.length > 2048 || RegExp(r'[\s\\\x00-\x1f\x7f]').hasMatch(src)) {
      return null;
    }
    final uri = Uri.tryParse(src);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment ||
        uri.host.contains('%') ||
        uri.host.endsWith('.') ||
        uri.port > 65535 ||
        uri.port < 1) {
      return null;
    }
    final local = const {
      'localhost',
      '127.0.0.1',
      '::1',
      '10.0.2.2',
    }.contains(uri.host);
    if (local) {
      return allowLocalPreview &&
              (uri.scheme == 'http' || uri.scheme == 'https')
          ? uri
          : null;
    }
    return uri.scheme == 'https' ? uri : null;
  }

  static bool validAsset(String path) =>
      path.isNotEmpty &&
      path.length <= 2048 &&
      !RegExp(r'[:\\%?#\x00-\x1f\x7f]').hasMatch(path) &&
      path
          .split('/')
          .every(
            (segment) =>
                segment.isNotEmpty && segment != '.' && segment != '..',
          );

  static String infer(String src) {
    if (src.startsWith('data:')) return 'base64';
    if (src.contains(':') || src.startsWith('//')) return 'network';
    if (RegExp(
      r'^(assets?|images|packages)/|\.(png|jpe?g|gif|webp|bmp|avif)$',
      caseSensitive: false,
    ).hasMatch(src)) {
      return 'asset';
    }
    if (src.length > 2048 ||
        src.startsWith('/9j/') ||
        RegExp(r'^[A-Za-z0-9+/]+={0,2}$').hasMatch(src) &&
            src.length % 4 != 1) {
      return 'base64';
    }
    return 'asset';
  }

  static Uint8List decode(String src) {
    const maxChars = ((maxInlineBytes + 2) ~/ 3) * 4;
    if (src.length > maxChars + 256) {
      throw const FormatException('Inline image too large');
    }
    final payload = src
        .replaceFirst(
          RegExp(r'^data:image/[-+.\w]+;base64,', caseSensitive: false),
          '',
        )
        .replaceAll(RegExp(r'\s+'), '');
    if (payload.isEmpty || payload.length > maxChars || payload.contains('%')) {
      throw const FormatException('Invalid inline image');
    }
    final bytes = base64Decode(
      payload.padRight(((payload.length + 3) ~/ 4) * 4, '='),
    );
    if (bytes.length > maxInlineBytes) {
      throw const FormatException('Inline image too large');
    }
    return bytes;
  }

  static bool validSource(String src, String source) {
    switch (source == 'auto' ? infer(src) : source) {
      case 'network':
        return network(src, allowLocalPreview: true) != null;
      case 'asset':
        return validAsset(src);
      case 'base64':
        try {
          decode(src);
          return true;
        } on FormatException {
          return false;
        }
      case 'hostMedia':
        return src.isNotEmpty && src.length <= 512;
      default:
        return false;
    }
  }
}
