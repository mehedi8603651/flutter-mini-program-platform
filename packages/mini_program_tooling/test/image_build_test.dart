import 'dart:convert';
import 'dart:io';

import 'package:mini_program_tooling/src/build_pipeline/images.dart';
import 'package:mini_program_tooling/src/build_pipeline/models.dart';
import 'package:mini_program_tooling/src/build_pipeline/paths.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late MiniProgramBuildPaths paths;
  late File config;
  late Directory root;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('mp_images_');
    addTearDown(() => root.delete(recursive: true));
    paths = createMiniProgramBuildPaths(
      miniProgramRootPath: root.path,
      outputDirectoryPath: p.join(root.path, 'mp', '.build'),
      entryScreenId: 'home',
    );
    await Directory(paths.screensDirectoryPath).create(recursive: true);
    await Directory(paths.assetsDirectoryPath).create();
    config = File(p.join(root.path, 'images.yaml'));
  });

  Future<Map<String, int>?> build([String file = 'hero.png']) =>
      buildImages(paths, {
        'home': {
          'root': {
            'type': 'image',
            'props': <String, dynamic>{
              'source': 'asset',
              'src': file,
              'resizeAsset': file,
              'preferredVariant': 'thumb',
            },
          },
        },
      });

  test(
    'disabled or invalid options and unsafe requests fail before encoding',
    () async {
      await config.writeAsString('images: {autoResize: false}');
      await expectLater(build(), throwsA(isA<MiniProgramBuildException>()));
      for (final option in [
        'quality: 0',
        'variants: {thumb: 4097}',
        'variants: {x: 300}',
        'variants: {full: 500}',
        'format: gif',
      ]) {
        await config.writeAsString('images: {autoResize: true, $option}');
        await expectLater(build(), throwsA(isA<MiniProgramBuildException>()));
      }
      await config.writeAsString('images: {autoResize: true}');
      for (final path in [
        '../outside.png',
        'file:///a.jpg',
        'a%2Fb.webp',
        '{{state.file}}.png',
      ]) {
        await expectLater(
          build(path),
          throwsA(isA<MiniProgramBuildException>()),
        );
      }
      expect(
        await buildImages(paths, {
          'home': {'type': 'text'},
        }),
        isNull,
      );
    },
  );

  test(
    'cache keys include settings, corrupt cache regenerates and collisions fail',
    () async {
      final source = File(p.join(paths.assetsDirectoryPath, 'hero.png'));
      await source.writeAsBytes(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/p9sAAAAASUVORK5CYII=',
        ),
      );
      await config.writeAsString(
        'images: {autoResize: true, format: png, variants: {thumb: 20}}',
      );
      expect((await build())!['cacheHits'], 0);
      expect((await build())!['cacheHits'], 1);
      final cache = Directory(p.join(root.path, '.dart_tool', 'mp_images'));
      final entry = await cache
          .list(recursive: true)
          .firstWhere((e) => p.basename(e.path) == 'thumb');
      await File(entry.path).writeAsString('corrupt');
      expect((await build())!['cacheHits'], 0);
      await config.writeAsString(
        'images: {autoResize: true, variants: {thumb: 12}}',
      );
      expect((await build())!['cacheHits'], 0);
      final collision = File(
        p.join(paths.assetsDirectoryPath, 'hero.thumb.webp'),
      );
      await collision.writeAsString('keep');
      await expectLater(
        build(),
        throwsA(predicate((e) => e.toString().contains('collision'))),
      );
      expect(await collision.readAsString(), 'keep');
      await collision.delete();
      await source.writeAsString('malformed');
      await expectLater(build(), throwsA(isA<MiniProgramBuildException>()));
    },
    skip: Platform.environment['MP_TEST_IMAGES'] != '1'
        ? 'Requires Pillow'
        : false,
  );
}
