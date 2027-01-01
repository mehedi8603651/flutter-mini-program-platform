import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:mini_program_tooling/src/artifact_pipeline/build/asset_manifest.dart';

void main() {
  test('asset manifest records hashes and responsive variants', () async {
    final root = await Directory.systemTemp.createTemp('asset_manifest_test');
    addTearDown(() => root.delete(recursive: true));
    final assets = Directory('${root.path}/assets')
      ..createSync(recursive: true);
    await File('${assets.path}/hero.thumb.webp').writeAsBytes([1, 2]);
    await File('${assets.path}/hero.full.webp').writeAsBytes([3, 4, 5]);
    await File('${assets.path}/data.json').writeAsString('{}');
    await writeAssetManifest(root.path);
    final json =
        jsonDecode(
              await File('${root.path}/asset-manifest.json').readAsString(),
            )
            as Map<String, dynamic>;
    expect(json['algorithm'], 'sha256');
    expect(json['assets'] as List, hasLength(3));
    expect((json['imageVariants'] as Map)['hero'], {
      'full': 'hero.full.webp',
      'thumb': 'hero.thumb.webp',
    });
    expect(
      (json['assets'] as List).every((entry) => entry['sha256'] is String),
      isTrue,
    );
  });
}
