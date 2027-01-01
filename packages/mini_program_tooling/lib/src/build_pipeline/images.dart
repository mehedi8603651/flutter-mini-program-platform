import 'dart:convert';
import 'dart:io';

import 'package:mini_program_contracts/mini_program_contracts.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import 'image_encoder.dart';
import 'models.dart';
import 'paths.dart';

/// Resolve build-only image requests before validating the final wire documents.
Future<Map<String, int>?> buildImages(
  MiniProgramBuildPaths paths,
  Map<String, Map<String, dynamic>> screens,
) async {
  final requests = <Map>[];
  final changed = <String>{};
  void visit(Object? value, String id) {
    if (value is List) {
      for (final item in value) {
        visit(item, id);
      }
    } else if (value is Map) {
      final props = value['props'];
      if (value['type'] == 'image' &&
          props is Map &&
          props.containsKey('resizeAsset')) {
        requests.add(props);
        changed.add(id);
      }
      for (final item in value.values) {
        visit(item, id);
      }
    }
  }

  screens.forEach((id, screen) => visit(screen, id));
  if (requests.isEmpty) return null;
  final config = File(p.join(paths.miniProgramRootPath, 'images.yaml'));
  if (!await config.exists() || await config.length() > 65536) {
    throw const MiniProgramBuildException(
      'MpResponsiveImage.asset requires images.yaml (max 64 KiB) with images.autoResize: true.',
    );
  }
  Object? document;
  try {
    document = loadYaml(await config.readAsString());
  } on YamlException catch (e) {
    throw MiniProgramBuildException('Invalid images.yaml: ${e.message}');
  }
  final options = document is Map ? document['images'] : null;
  if (options is! Map || options['autoResize'] != true) {
    throw const MiniProgramBuildException(
      'Enable images.autoResize in images.yaml or use explicit image variants.',
    );
  }
  final format = options['format'] ?? 'webp';
  final quality = options['quality'] ?? 85;
  final widths =
      options['variants'] ??
      const {
        'thumb': 128,
        'small': 320,
        'medium': 640,
        'large': 1080,
        'full': 1920,
      };
  if (!const {'webp', 'png', 'jpeg'}.contains(format) ||
      quality is! int ||
      quality < 1 ||
      quality > 100 ||
      widths is! Map ||
      widths.isEmpty ||
      options.keys.any(
        (k) =>
            !const {'autoResize', 'format', 'quality', 'variants'}.contains(k),
      ) ||
      widths.entries.any(
        (e) =>
            !MpImageVariant.values.any((v) => v.name == e.key) ||
            e.value is! int ||
            e.value < 1 ||
            e.value > 4096,
      )) {
    throw const MiniProgramBuildException(
      'Invalid images.yaml. Use webp/png/jpeg, quality 1..100 and named variant widths 1..4096.',
    );
  }
  final jobs = <String, Map<String, String>>{};
  for (final props in requests) {
    final original = props['resizeAsset'];
    final preferred = props['preferredVariant'];
    if (original is! String ||
        !MpImageRules.validAsset(original) ||
        original.contains('{{') ||
        original != original.trim() ||
        props['src'] != original ||
        props['source'] != 'asset' ||
        props.containsKey('variants') ||
        !const {
          '.png',
          '.jpg',
          '.jpeg',
          '.webp',
        }.contains(p.posix.extension(original).toLowerCase()) ||
        !widths.containsKey(preferred)) {
      throw MiniProgramBuildException(
        'Invalid image request "$original". Check the source path and preferred variant "$preferred" in images.yaml.',
      );
    }
    final variants = jobs.putIfAbsent(
      original,
      () => {
        for (final name in widths.keys)
          name as String: '${p.posix.withoutExtension(original)}.$name.$format',
      },
    );
    if (!MpImageRules.validVariants(
      variants,
      preferred,
      variants[preferred]!,
    )) {
      throw MiniProgramBuildException(
        'Invalid generated image paths for $original.',
      );
    }
    props
      ..remove('resizeAsset')
      ..['src'] = variants[preferred]
      ..['variants'] = variants;
  }
  final report = await encodeImages(paths.miniProgramRootPath, {
    'jobs': jobs,
    'widths': widths,
    'quality': quality,
    'format': format,
  });
  for (final id in changed) {
    final file = File(p.join(paths.screensDirectoryPath, '$id.json'));
    if (!p.isWithin(paths.screensDirectoryPath, file.path)) {
      throw const MiniProgramBuildException('Invalid image screen path.');
    }
    await file.writeAsString(jsonEncode(screens[id]));
  }
  return report;
}
