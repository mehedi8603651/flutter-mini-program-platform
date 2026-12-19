import 'dart:convert';
import 'dart:io';

import 'package:mini_program_tooling/mini_program_tooling.dart';
import 'package:mini_program_tooling/src/artifact_pipeline/shared/document_validation.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  test(
    'artifact verification accepts exactly 500 children and rejects 501',
    () {
      void verify(int count) => validateArtifactScreen(
        {
          'schemaVersion': 1,
          'screenId': 'home',
          'root': {
            'type': 'column',
            'children': List.filled(count, {
              'type': 'text',
              'props': {'data': 'x'},
            }),
          },
        },
        expectedScreenId: 'home',
        expectedSchemaVersion: 1,
        path: 'home.json',
      );
      verify(500);
      expect(
        () => verify(501),
        throwsA(
          isA<MiniProgramArtifactException>().having(
            (e) => e.message,
            'diagnostic',
            allOf(
              contains('home'),
              contains(r'$.root.children'),
              contains('501'),
              contains('500'),
            ),
          ),
        ),
      );
    },
  );

  group('MiniProgramStaticPublisher', () {
    late Directory tempDir;
    late Directory miniProgramRoot;
    late String screensDirectoryPath;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp(
        'mini_program_tooling_static_publish_',
      );
      await Directory(
        p.join(tempDir.path, 'mini_programs'),
      ).create(recursive: true);
      miniProgramRoot = Directory(p.join(tempDir.path, 'coupon_center'));
      await Directory(
        p.join(miniProgramRoot.path, 'assets'),
      ).create(recursive: true);
      await Directory(
        p.join(miniProgramRoot.path, 'mp', '.build', 'screens'),
      ).create(recursive: true);
      screensDirectoryPath = p.join(
        miniProgramRoot.path,
        'mp',
        '.build',
        'screens',
      );

      await File(p.join(miniProgramRoot.path, 'manifest.json')).writeAsString(
        '''
{
  "id": "coupon_center",
  "version": "1.2.3",
  "entry": "coupon_center_home",
  "contractVersion": "1.0.0",
  "sdkVersionRange": ">=1.0.0 <2.0.0",
  "requiredCapabilities": ["analytics"]
}
''',
      );
      await File(
        p.join(screensDirectoryPath, 'coupon_center_home.json'),
      ).writeAsString('''
{"schemaVersion":1,"screenId":"coupon_center_home","root":{"type":"text","props":{"data":"Coupon Center"},"children":[]}}
''');
      await File(
        p.join(miniProgramRoot.path, 'assets', 'icon.png'),
      ).writeAsBytes(<int>[0, 1, 2, 3]);
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('writes public static delivery layout', () async {
      final outputPath = p.join(tempDir.path, 'public_mini_program');
      final publisher = MiniProgramStaticPublisher(
        builder: _FakeMiniProgramBuilder(
          MiniProgramBuildResult(
            repoRootPath: tempDir.path,
            miniProgramId: 'coupon_center',
            miniProgramRootPath: miniProgramRoot.path,
            cliSource: 'fake',
            invocation: const <String>['dart', 'fake'],
            outputDirectoryPath: p.join(miniProgramRoot.path, 'mp', '.build'),
            screensDirectoryPath: screensDirectoryPath,
            entryScreenJsonPath: p.join(
              screensDirectoryPath,
              'coupon_center_home.json',
            ),
            pubGetRan: false,
          ),
        ),
      );

      final result = await publisher.publish(
        MiniProgramStaticPublishRequest(
          repoRootPath: tempDir.path,
          miniProgramRootPath: miniProgramRoot.path,
          miniProgramId: 'coupon_center',
          outputPath: outputPath,
        ),
      );

      expect(result.outputPath, outputPath);
      expect(result.miniProgramId, 'coupon_center');
      expect(result.version, '1.2.3');
      expect(
        File(
          p.join(outputPath, 'artifacts', 'coupon_center', 'latest.json'),
        ).existsSync(),
        isTrue,
      );
      expect(
        File(
          p.join(
            outputPath,
            'artifacts',
            'coupon_center',
            '1.2.3',
            'manifest.json',
          ),
        ).existsSync(),
        isTrue,
      );
      expect(
        File(
          p.join(
            outputPath,
            'artifacts',
            'coupon_center',
            '1.2.3',
            'screens',
            'coupon_center_home.json',
          ),
        ).existsSync(),
        isTrue,
      );
      expect(
        File(
          p.join(
            outputPath,
            'artifacts',
            'coupon_center',
            '1.2.3',
            'assets',
            'icon.png',
          ),
        ).existsSync(),
        isTrue,
      );

      final catalog =
          jsonDecode(
                await File(
                  p.join(
                    outputPath,
                    'artifacts',
                    'coupon_center',
                    'catalog.json',
                  ),
                ).readAsString(),
              )
              as Map<String, dynamic>;
      expect(catalog['artifactLayoutVersion'], 1);
      expect(catalog['latestVersion'], '1.2.3');
      expect(
        await File(
          p.join(outputPath, 'PUBLISH_INSTRUCTIONS.md'),
        ).readAsString(),
        contains('portable artifact bundle'),
      );
      expect(await File(p.join(outputPath, '.nojekyll')).exists(), isTrue);
    });

    test('publishes Mp build output with engine-neutral layout', () async {
      final scaffold = await const MiniProgramScaffolder().scaffold(
        MiniProgramScaffoldRequest(
          repoRootPath: tempDir.path,
          miniProgramId: 'mp_coupon_center',
        ),
      );
      final outputPath = p.join(tempDir.path, 'mp_public_mini_program');

      final result = await const MiniProgramStaticPublisher().publish(
        MiniProgramStaticPublishRequest(
          repoRootPath: tempDir.path,
          miniProgramRootPath: scaffold.miniProgramRootPath,
          miniProgramId: 'mp_coupon_center',
          outputPath: outputPath,
          clean: true,
        ),
      );

      expect(result.buildResult.screenFormat, 'mp');
      expect(result.buildResult.screenSchemaVersion, 1);
      expect(result.buildResult.screensDirectoryPath, contains('mp\\.build'));
      expect(result.screensDirectoryPath, isNot(contains('mp\\.build')));
      expect(
        File(
          p.join(
            outputPath,
            'artifacts',
            'mp_coupon_center',
            '1.0.0',
            'screens',
            'mp_coupon_center_home.json',
          ),
        ).existsSync(),
        isTrue,
      );

      final release =
          jsonDecode(await File(result.metadataReleasePath).readAsString())
              as Map<String, dynamic>;
      final catalog =
          jsonDecode(await File(result.metadataCatalogPath).readAsString())
              as Map<String, dynamic>;
      expect(release['artifactLayoutVersion'], 1);
      expect(release['screensPath'], 'screens/');
      expect(catalog['artifactLayoutVersion'], 1);
      expect(catalog['latestVersion'], '1.0.0');
    }, timeout: const Timeout(Duration(minutes: 2)));

    test(
      'failed clean preserves latest and version when secondary screen exceeds limit',
      () async {
        final outputPath = p.join(tempDir.path, 'public_mini_program');
        await Directory(
          p.join(outputPath, 'artifacts', 'old_app'),
        ).create(recursive: true);
        await File(
          p.join(outputPath, 'artifacts', 'old_app', 'old.json'),
        ).writeAsString('{}');
        await File(p.join(outputPath, 'README.md')).writeAsString('keep me');

        final publisher = MiniProgramStaticPublisher(
          builder: _FakeMiniProgramBuilder(
            MiniProgramBuildResult(
              repoRootPath: tempDir.path,
              miniProgramId: 'coupon_center',
              miniProgramRootPath: miniProgramRoot.path,
              cliSource: 'fake',
              invocation: const <String>['dart', 'fake'],
              outputDirectoryPath: p.join(miniProgramRoot.path, 'mp', '.build'),
              screensDirectoryPath: screensDirectoryPath,
              entryScreenJsonPath: p.join(
                screensDirectoryPath,
                'coupon_center_home.json',
              ),
              pubGetRan: false,
            ),
          ),
        );

        final app = p.join(outputPath, 'artifacts', 'coupon_center');
        await Directory(p.join(app, '1.0.0')).create(recursive: true);
        for (final name in ['latest.json', '1.0.0/manifest.json']) {
          await File(p.join(app, name)).writeAsString('old');
        }
        await File(p.join(screensDirectoryPath, 'extra.json')).writeAsString(
          jsonEncode({
            'schemaVersion': 1,
            'screenId': 'extra',
            'root': {
              'type': 'column',
              'children': List.filled(501, {'type': 'text'}),
            },
          }),
        );
        await expectLater(
          publisher.publish(
            MiniProgramStaticPublishRequest(
              repoRootPath: tempDir.path,
              miniProgramRootPath: miniProgramRoot.path,
              miniProgramId: 'coupon_center',
              outputPath: outputPath,
              clean: true,
            ),
          ),
          throwsA(
            predicate(
              (e) =>
                  e.toString().contains('extra') &&
                  e.toString().contains('501') &&
                  e.toString().contains('500'),
            ),
          ),
        );
        for (final name in ['latest.json', '1.0.0/manifest.json']) {
          expect(await File(p.join(app, name)).readAsString(), 'old');
        }
        expect(
          await File(
            p.join(outputPath, 'artifacts', 'old_app', 'old.json'),
          ).readAsString(),
          '{}',
        );
      },
    );
    test('clean is app-scoped and preserves unrelated artifacts', () async {
      final outputPath = p.join(tempDir.path, 'public_mini_program');
      await Directory(
        p.join(outputPath, 'artifacts', 'old_app'),
      ).create(recursive: true);
      await File(
        p.join(outputPath, 'artifacts', 'old_app', 'old.json'),
      ).writeAsString('{}');
      await File(p.join(outputPath, 'README.md')).writeAsString('keep me');

      final publisher = MiniProgramStaticPublisher(
        builder: _FakeMiniProgramBuilder(
          MiniProgramBuildResult(
            repoRootPath: tempDir.path,
            miniProgramId: 'coupon_center',
            miniProgramRootPath: miniProgramRoot.path,
            cliSource: 'fake',
            invocation: const <String>['dart', 'fake'],
            outputDirectoryPath: p.join(miniProgramRoot.path, 'mp', '.build'),
            screensDirectoryPath: screensDirectoryPath,
            entryScreenJsonPath: p.join(
              screensDirectoryPath,
              'coupon_center_home.json',
            ),
            pubGetRan: false,
          ),
        ),
      );

      final result = await publisher.publish(
        MiniProgramStaticPublishRequest(
          repoRootPath: tempDir.path,
          miniProgramRootPath: miniProgramRoot.path,
          miniProgramId: 'coupon_center',
          outputPath: outputPath,
          clean: true,
        ),
      );

      expect(result.cleaned, isTrue);
      final source = File(
        p.join(screensDirectoryPath, 'coupon_center_home.json'),
      );
      await source.writeAsString(
        (await source.readAsString()).replaceFirst('Coupon Center', 'Changed'),
      );
      await expectLater(
        publisher.publish(
          MiniProgramStaticPublishRequest(
            repoRootPath: tempDir.path,
            miniProgramRootPath: miniProgramRoot.path,
            miniProgramId: 'coupon_center',
            outputPath: outputPath,
            clean: true,
          ),
        ),
        throwsA(isA<MiniProgramPublishException>()),
      );
      expect(
        await File(
          p.join(
            outputPath,
            'artifacts',
            'coupon_center',
            '1.2.3',
            'screens',
            'coupon_center_home.json',
          ),
        ).readAsString(),
        contains('Coupon Center'),
      );
      expect(
        await File(
          p.join(outputPath, 'artifacts', 'old_app', 'old.json'),
        ).exists(),
        isTrue,
      );
      expect(
        await File(p.join(outputPath, 'README.md')).readAsString(),
        'keep me',
      );
      expect(
        await File(
          p.join(
            outputPath,
            'artifacts',
            'coupon_center',
            '1.2.3',
            'screens',
            'coupon_center_home.json',
          ),
        ).exists(),
        isTrue,
      );
    });
  });
}

class _FakeMiniProgramBuilder extends MiniProgramBuilder {
  const _FakeMiniProgramBuilder(this.result);

  final MiniProgramBuildResult result;

  @override
  Future<MiniProgramBuildResult> build(MiniProgramBuildRequest request) async {
    return result;
  }
}
