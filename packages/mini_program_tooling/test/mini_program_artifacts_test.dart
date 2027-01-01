import 'dart:convert';
import 'dart:io';

import 'package:mini_program_tooling/mini_program_tooling.dart';
import 'package:mini_program_tooling/src/compatibility_audit.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  group('portable mini-program artifacts', () {
    late Directory tempDirectory;
    late String miniProgramRoot;

    setUp(() async {
      tempDirectory = await Directory.systemTemp.createTemp(
        'mini_program_artifacts_',
      );
      miniProgramRoot = p.join(tempDirectory.path, 'calculator');
      await _writeFixture(miniProgramRoot, version: '1.0.0');
    });

    tearDown(() async {
      if (await tempDirectory.exists()) {
        await tempDirectory.delete(recursive: true);
      }
    });

    test(
      'automatic variants reach the manifest and reuse encoded bytes',
      () async {
        final metadata = File(p.join(miniProgramRoot, 'manifest.json'));
        await metadata.writeAsString(
          (await metadata.readAsString()).replaceFirst(
            '>=1.0.0 <2.0.0',
            '>=2.0.0 <3.0.0',
          ),
        );
        final script = File(p.join(miniProgramRoot, 'tool', 'build_mp.dart'));
        await script.writeAsString(
          (await script.readAsString()).replaceFirst(
            "'children': <Object?>[]",
            """'children': [
          {'type':'image','props':{'source':'asset','src':'hero.png','resizeAsset':'hero.png','preferredVariant':'thumb'}}
        ]""",
          ),
        );
        final source = File(p.join(miniProgramRoot, 'assets', 'hero.png'));
        final bytes = base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAADwAAAAeCAYAAABwmH1PAAAATUlEQVR4nOXOQQEAEADAwNlTEsGEFUsLHrsEN85cmxCJkRiJkRiJkRiJkRiJkRiJkRiJkRiJkRiJkRiJkRiJkRiJkRiJkRiJkRh/B167B9gBmr7BLpkAAAAASUVORK5CYII=',
        );
        await source.writeAsBytes(bytes);
        final config = File(p.join(miniProgramRoot, 'images.yaml'));
        Future<MiniProgramArtifactBuildResult> build() =>
            const MiniProgramArtifactBuilder().build(
              MiniProgramArtifactBuildRequest(
                miniProgramRootPath: miniProgramRoot,
                skipPubGet: true,
              ),
            );
        await expectLater(
          build(),
          throwsA(isA<MiniProgramArtifactException>()),
        );
        await config.writeAsString(
          'images: {autoResize: true, format: webp, quality: 83, variants: {thumb: 20, full: 100}}',
        );
        final first = await build();
        final root = first.versionArtifactsPath;
        expect(
          jsonDecode(
            await File(p.join(root, 'manifest.json')).readAsString(),
          )['sdkVersionRange'],
          '>=2.1.0 <3.0.0',
        );
        final props = jsonDecode(
          await File(
            p.join(root, 'screens', 'calculator_home.json'),
          ).readAsString(),
        )['root']['children'][0]['props'];
        expect(props['src'], 'hero.thumb.webp');
        expect(props['variants'], {
          'thumb': 'hero.thumb.webp',
          'full': 'hero.full.webp',
        });
        expect(props.containsKey('resizeAsset'), isFalse);
        final manifest = jsonDecode(
          await File(p.join(root, 'asset-manifest.json')).readAsString(),
        );
        expect(manifest['imageVariants']['hero'], props['variants']);
        expect(
          await File(p.join(root, 'assets', 'hero.png')).exists(),
          isFalse,
        );
        expect(await source.readAsBytes(), bytes);
        final check = await Process.run(
          Platform.environment['MP_PYTHON'] ??
              (Platform.isWindows ? 'python' : 'python3'),
          [
            '-I',
            '-c',
            """
from PIL import Image
for label, size in [('thumb',(20,10)),('full',(60,30))]:
    im = Image.open('hero.' + label + '.webp')
    assert im.size == size and im.getpixel((0,0))[3] == 100
""",
          ],
          workingDirectory: p.join(root, 'assets'),
        );
        expect(check.exitCode, 0, reason: check.stderr.toString());
        final second = await build();
        expect(second.created, isFalse);
        expect(second.buildResult.toJson()['imageReport']['cacheHits'], 1);
      },
      timeout: const Timeout(Duration(minutes: 3)),
      skip: Platform.environment['MP_TEST_IMAGES'] != '1'
          ? 'Requires Python Pillow with WebP'
          : false,
    );

    test('builds and verifies a deterministic canonical bundle', () async {
      final result = await const MiniProgramArtifactBuilder().build(
        MiniProgramArtifactBuildRequest(
          miniProgramRootPath: miniProgramRoot,
          skipPubGet: true,
        ),
      );

      final report = StringBuffer();
      expect(
        await auditRuntime([
          '--runtime',
          '1.1.0',
          '--catalog',
          result.catalogPath,
          '--json',
        ], report),
        0,
      );
      expect(jsonDecode(report.toString())['apps'][0]['status'], 'legacy');
      expect(
        await auditRuntime([
          '--runtime',
          '3.0.0',
          '--catalog',
          result.catalogPath,
        ], StringBuffer()),
        1,
      );
      expect(result.created, isTrue);
      expect(result.latestUpdated, isTrue);
      expect(
        result.versionArtifactsPath,
        p.join(miniProgramRoot, 'artifacts', 'calculator', '1.0.0'),
      );
      expect(
        await File(
          p.join(result.versionArtifactsPath, 'manifest.json'),
        ).exists(),
        isTrue,
      );
      expect(
        await File(
          p.join(
            result.versionArtifactsPath,
            'screens',
            'calculator_home.json',
          ),
        ).exists(),
        isTrue,
      );
      expect(
        await File(
          p.join(result.versionArtifactsPath, 'assets', 'keypad.txt'),
        ).readAsString(),
        'asset-data',
      );
      expect(
        await File(
          p.join(
            result.versionArtifactsPath,
            'assets',
            'data',
            'locations.json',
          ),
        ).exists(),
        isTrue,
      );
      final checksums =
          jsonDecode(
                await File(
                  p.join(result.versionArtifactsPath, 'checksums.json'),
                ).readAsString(),
              )
              as Map<String, dynamic>;
      expect(
        (checksums['files'] as List).whereType<Map>().any(
          (record) => record['path'] == 'assets/data/locations.json',
        ),
        isTrue,
      );

      final latest =
          jsonDecode(await File(result.latestManifestPath).readAsString())
              as Map<String, dynamic>;
      expect(latest['artifactLayoutVersion'], 1);
      expect(latest['version'], '1.0.0');
      expect(
        await Directory(p.join(result.appArtifactsPath, '.staging')).exists(),
        isFalse,
      );

      final verified = await const MiniProgramArtifactVerifier().verify(
        MiniProgramArtifactVerifyRequest(miniProgramRootPath: miniProgramRoot),
      );
      expect(verified.latestVersion, '1.0.0');
      expect(verified.versions, <String>['1.0.0']);
      expect(verified.fileCount, greaterThanOrEqualTo(5));
      expect(verified.totalBytes, greaterThan(0));
    });

    test('identical version rebuild is a no-op', () async {
      final builder = const MiniProgramArtifactBuilder();
      final first = await builder.build(
        MiniProgramArtifactBuildRequest(
          miniProgramRootPath: miniProgramRoot,
          skipPubGet: true,
        ),
      );
      final firstChecksums = await File(
        p.join(first.versionArtifactsPath, 'checksums.json'),
      ).readAsString();

      final second = await builder.build(
        MiniProgramArtifactBuildRequest(
          miniProgramRootPath: miniProgramRoot,
          skipPubGet: true,
        ),
      );

      expect(second.created, isFalse);
      expect(second.latestUpdated, isFalse);
      expect(
        await File(
          p.join(second.versionArtifactsPath, 'checksums.json'),
        ).readAsString(),
        firstChecksums,
      );
    });

    test('identical fixtures produce byte-for-byte bundles', () async {
      final secondRoot = p.join(tempDirectory.path, 'calculator_copy');
      await _writeFixture(secondRoot, version: '1.0.0');

      final first = await const MiniProgramArtifactBuilder().build(
        MiniProgramArtifactBuildRequest(
          miniProgramRootPath: miniProgramRoot,
          skipPubGet: true,
        ),
      );
      final second = await const MiniProgramArtifactBuilder().build(
        MiniProgramArtifactBuildRequest(
          miniProgramRootPath: secondRoot,
          skipPubGet: true,
        ),
      );

      expect(
        await _readBundleBytes(second.versionArtifactsPath),
        await _readBundleBytes(first.versionArtifactsPath),
      );
    });

    test('packages and verifies the Publisher API contract', () async {
      await _writePublisherBackendContract(miniProgramRoot);

      final result = await const MiniProgramArtifactBuilder().build(
        MiniProgramArtifactBuildRequest(
          miniProgramRootPath: miniProgramRoot,
          skipPubGet: true,
        ),
      );

      final release =
          jsonDecode(
                await File(
                  p.join(result.versionArtifactsPath, 'release.json'),
                ).readAsString(),
              )
              as Map<String, dynamic>;
      expect(release['publisherBackend'], 'publisher_backend.json');
      final packagedContract = File(
        p.join(result.versionArtifactsPath, 'publisher_backend.json'),
      );
      expect(await packagedContract.exists(), isTrue);

      final checksums =
          jsonDecode(
                await File(
                  p.join(result.versionArtifactsPath, 'checksums.json'),
                ).readAsString(),
              )
              as Map<String, dynamic>;
      expect(
        (checksums['files'] as List).whereType<Map>().any(
          (record) => record['path'] == 'publisher_backend.json',
        ),
        isTrue,
      );
      await const MiniProgramArtifactVerifier().verify(
        MiniProgramArtifactVerifyRequest(miniProgramRootPath: miniProgramRoot),
      );
    });

    test('rejects a Publisher API contract for another app', () async {
      await _writePublisherBackendContract(
        miniProgramRoot,
        appId: 'another_app',
      );

      await expectLater(
        const MiniProgramArtifactBuilder().build(
          MiniProgramArtifactBuildRequest(
            miniProgramRootPath: miniProgramRoot,
            skipPubGet: true,
          ),
        ),
        throwsA(
          isA<MiniProgramArtifactException>().having(
            (error) => error.code,
            'code',
            MiniProgramArtifactErrorCodes.publisherBackendInvalid,
          ),
        ),
      );
    });

    test('different content under the same version is rejected', () async {
      final builder = const MiniProgramArtifactBuilder();
      await builder.build(
        MiniProgramArtifactBuildRequest(
          miniProgramRootPath: miniProgramRoot,
          skipPubGet: true,
        ),
      );
      await _writeBuildScript(miniProgramRoot, label: 'Changed');

      await expectLater(
        builder.build(
          MiniProgramArtifactBuildRequest(
            miniProgramRootPath: miniProgramRoot,
            skipPubGet: true,
          ),
        ),
        throwsA(
          isA<MiniProgramArtifactException>().having(
            (error) => error.code,
            'code',
            MiniProgramArtifactErrorCodes.versionConflict,
          ),
        ),
      );
    });

    test('new versions are preserved and latest advances', () async {
      final builder = const MiniProgramArtifactBuilder();
      await builder.build(
        MiniProgramArtifactBuildRequest(
          miniProgramRootPath: miniProgramRoot,
          skipPubGet: true,
        ),
      );
      await _setVersion(miniProgramRoot, '1.1.0');
      await _writeBuildScript(miniProgramRoot, label: 'Version 1.1');
      final second = await builder.build(
        MiniProgramArtifactBuildRequest(
          miniProgramRootPath: miniProgramRoot,
          skipPubGet: true,
        ),
      );

      expect(second.latestUpdated, isTrue);
      final verified = await const MiniProgramArtifactVerifier().verify(
        MiniProgramArtifactVerifyRequest(miniProgramRootPath: miniProgramRoot),
      );
      expect(verified.latestVersion, '1.1.0');
      expect(verified.versions, <String>['1.0.0', '1.1.0']);
    });

    test('building an older version does not move latest backward', () async {
      final builder = const MiniProgramArtifactBuilder();
      await _setVersion(miniProgramRoot, '2.0.0');
      await builder.build(
        MiniProgramArtifactBuildRequest(
          miniProgramRootPath: miniProgramRoot,
          skipPubGet: true,
        ),
      );
      await _setVersion(miniProgramRoot, '1.5.0');
      await _writeBuildScript(miniProgramRoot, label: 'Historical');
      final historical = await builder.build(
        MiniProgramArtifactBuildRequest(
          miniProgramRootPath: miniProgramRoot,
          skipPubGet: true,
        ),
      );

      expect(historical.latestUpdated, isFalse);
      final verified = await const MiniProgramArtifactVerifier().verify(
        MiniProgramArtifactVerifyRequest(miniProgramRootPath: miniProgramRoot),
      );
      expect(verified.latestVersion, '2.0.0');
      expect(verified.versions, <String>['1.5.0', '2.0.0']);
    });

    test('verify rejects changed artifact content', () async {
      final result = await const MiniProgramArtifactBuilder().build(
        MiniProgramArtifactBuildRequest(
          miniProgramRootPath: miniProgramRoot,
          skipPubGet: true,
        ),
      );
      await File(
        p.join(result.versionArtifactsPath, 'screens', 'calculator_home.json'),
      ).writeAsString('{}');

      await expectLater(
        const MiniProgramArtifactVerifier().verify(
          MiniProgramArtifactVerifyRequest(
            miniProgramRootPath: miniProgramRoot,
          ),
        ),
        throwsA(
          isA<MiniProgramArtifactException>().having(
            (error) => error.code,
            'code',
            MiniProgramArtifactErrorCodes.checksumMismatch,
          ),
        ),
      );
    });

    test('verify rejects latest pointing to missing content', () async {
      final result = await const MiniProgramArtifactBuilder().build(
        MiniProgramArtifactBuildRequest(
          miniProgramRootPath: miniProgramRoot,
          skipPubGet: true,
        ),
      );
      final latest =
          jsonDecode(await File(result.latestManifestPath).readAsString())
              as Map<String, dynamic>;
      latest['version'] = '9.0.0';
      await File(result.latestManifestPath).writeAsString(jsonEncode(latest));

      await expectLater(
        const MiniProgramArtifactVerifier().verify(
          MiniProgramArtifactVerifyRequest(
            miniProgramRootPath: miniProgramRoot,
          ),
        ),
        throwsA(
          isA<MiniProgramArtifactException>().having(
            (error) => error.code,
            'code',
            MiniProgramArtifactErrorCodes.latestInvalid,
          ),
        ),
      );
    });
  });
}

Future<void> _writeFixture(String root, {required String version}) async {
  await Directory(p.join(root, 'tool')).create(recursive: true);
  await Directory(p.join(root, 'assets')).create(recursive: true);
  await File(p.join(root, 'assets', 'keypad.txt')).writeAsString('asset-data');
  await Directory(p.join(root, 'assets', 'data')).create(recursive: true);
  await File(p.join(root, 'assets', 'data', 'locations.json')).writeAsString(
    jsonEncode(<String, Object?>{
      'locations': <Object?>[
        <String, Object?>{'name': 'Dhaka'},
      ],
    }),
  );
  await File(p.join(root, 'pubspec.yaml')).writeAsString('''
name: calculator_fixture
publish_to: none
version: 0.1.0
environment:
  sdk: ^3.10.0
''');
  await File(p.join(root, 'manifest.json')).writeAsString(
    const JsonEncoder.withIndent('  ').convert(<String, Object?>{
      'id': 'calculator',
      'version': version,
      'entry': 'calculator_home',
      'contractVersion': '1.0.0',
      'sdkVersionRange': '>=1.0.0 <2.0.0',
      'requiredCapabilities': <String>[],
      'screenFormat': 'mp',
      'screenSchemaVersion': 1,
    }),
  );
  await _writeBuildScript(root, label: 'Calculator');
}

Future<Map<String, List<int>>> _readBundleBytes(String root) async {
  final files = await Directory(root)
      .list(recursive: true, followLinks: false)
      .where((entity) => entity is File)
      .cast<File>()
      .toList();
  files.sort((left, right) => left.path.compareTo(right.path));
  return <String, List<int>>{
    for (final file in files)
      p.relative(file.path, from: root).replaceAll('\\', '/'): await file
          .readAsBytes(),
  };
}

Future<void> _setVersion(String root, String version) async {
  final manifestFile = File(p.join(root, 'manifest.json'));
  final manifest =
      jsonDecode(await manifestFile.readAsString()) as Map<String, dynamic>;
  manifest['version'] = version;
  await manifestFile.writeAsString(
    const JsonEncoder.withIndent('  ').convert(manifest),
  );
}

Future<void> _writePublisherBackendContract(
  String root, {
  String appId = 'calculator',
}) {
  return File(p.join(root, 'publisher_backend.json')).writeAsString(
    const JsonEncoder.withIndent('  ').convert(<String, Object?>{
      'schemaVersion': 1,
      'type': 'mini_program_publisher_backend_contract',
      'contractVersion': '1',
      'appId': appId,
      'backendBaseUrl': 'https://publisher.example.com/calculator/',
      'healthEndpoint': 'health',
      'smokeTests': <Object?>[
        <String, Object?>{
          'id': 'health',
          'method': 'GET',
          'endpoint': 'health',
          'expectedStatus': 200,
          'expectJsonObject': true,
        },
      ],
    }),
  );
}

Future<void> _writeBuildScript(String root, {required String label}) async {
  await File(p.join(root, 'tool', 'build_mp.dart')).writeAsString('''
import 'dart:convert';
import 'dart:io';

Future<void> main(List<String> arguments) async {
  final outputIndex = arguments.indexOf('--output');
  final output = outputIndex == -1 ? 'mp/.build' : arguments[outputIndex + 1];
  final screens = Directory('\$output/screens');
  await screens.create(recursive: true);
  await File('\$output/screens/calculator_home.json').writeAsString(
    jsonEncode(<String, Object?>{
      'schemaVersion': 1,
      'screenId': 'calculator_home',
      'root': <String, Object?>{
        'type': 'button',
        'props': <String, Object?>{
          'label': '$label',
          'action': <String, Object?>{
            'type': 'data.loadJsonAsset',
            'props': <String, Object?>{
              'id': 'locations',
              'asset': 'data/locations.json',
              'ttlMs': 2592000000,
              'forceRefresh': false,
            },
          },
        },
        'children': <Object?>[],
      },
    }),
  );
}
''');
}
