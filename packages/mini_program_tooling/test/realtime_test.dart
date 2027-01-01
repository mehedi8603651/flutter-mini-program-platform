import 'dart:convert';
import 'dart:io';

import 'package:mini_program_contracts/mini_program_contracts.dart';
import 'package:mini_program_tooling/src/build_pipeline/models.dart';
import 'package:mini_program_tooling/src/build_pipeline/paths.dart';
import 'package:mini_program_tooling/src/build_pipeline/screen_validation.dart';
import 'package:mini_program_tooling/src/workflow_status/backend_usage.dart';
import 'package:test/test.dart';

void main() {
  test(
    'live screens need an owned HTTPS contract, validated props and a runtime floor',
    () async {
      final root = await Directory.systemTemp.createTemp('mp_realtime_');
      addTearDown(() => root.delete(recursive: true));
      final dir = await Directory(
        '${root.path}/mp/.build/screens',
      ).create(recursive: true);
      final entry = File('${dir.path}/home.json');
      final paths = MiniProgramBuildPaths(
        miniProgramRootPath: root.path,
        manifestPath: '${root.path}/manifest.json',
        pubspecPath: '${root.path}/pubspec.yaml',
        outputDirectoryPath: dir.parent.path,
        screensDirectoryPath: dir.path,
        entryScreenJsonPath: entry.path,
        assetsDirectoryPath: '${root.path}/assets',
      );
      Future<void> screen(String endpoint) async {
        await entry.writeAsString(
          jsonEncode({
            'screenId': 'home',
            'schemaVersion': 2,
            'root': {
              'type': 'button',
              'props': {
                'action': {
                  'type': 'realtime.connect',
                  'props': {'channel': 'live', 'endpoint': endpoint},
                },
              },
            },
          }),
        );
      }

      Future<Map<String, dynamic>> check() async =>
          (await validateMiniProgramBuildScreens(
            paths: paths,
            miniProgramId: 'demo',
            sdkVersionRange: '>=2.0.0 <3.0.0',
            screensDirectoryPath: dir.path,
            entryScreenJsonPath: entry.path,
            entryScreenId: 'home',
            screenSchemaVersion: 2,
          )).$2;
      await screen('/ws');
      final usage = await detectWorkflowBackendUsage(root.path);
      expect(usage['usesRealtime'], isTrue);
      expect(usage['usesPublisherBackend'], isTrue);
      await expectLater(check(), throwsA(isA<MiniProgramBuildException>()));
      for (final app in ['other', 'demo']) {
        await File('${root.path}/publisher_backend.json').writeAsString(
          jsonEncode(
            MiniProgramPublisherBackendContract(
              appId: app,
              backendBaseUri: Uri.parse('https://example.org'),
            ).toJson(),
          ),
        );
        if (app == 'other') {
          await expectLater(check(), throwsA(isA<MiniProgramBuildException>()));
        }
      }
      expect((await check())['sdkVersionRange'], '>=2.2.0 <3.0.0');
      await screen('//elsewhere');
      await expectLater(check(), throwsA(isA<MiniProgramBuildException>()));
    },
  );
}
