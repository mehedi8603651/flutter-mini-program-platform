import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_program_contracts/mini_program_contracts.dart';
import 'package:mini_program_sdk/mini_program_sdk.dart';

const policy = MiniProgramCompatibilityPolicy(
  maintenance: {'closed'},
  removed: {'gone'},
  approvedFallbacks: {
    'demo': {'1.1.0', '1.2.0', '1.3.0'},
  },
  revoked: {
    'demo': {'1.3.0'},
  },
);

class _Bridge extends Fake implements HostBridge {}

class _Source implements MiniProgramSource, MiniProgramReleaseSource {
  final calls = <String>[];
  bool mismatch = false;
  bool offline = false;
  MiniProgramManifest manifest(String id, String version) =>
      MiniProgramManifest(
        id: id,
        version: version,
        entry: 'home',
        contractVersion: '1.0.0',
        sdkVersionRange: SdkVersionRange(
          value: version == '2.0.0' ? '>=2.5.0 <3.0.0' : '>=2.0.0 <3.0.0',
        ),
        requiredCapabilities: version == '1.2.0' ? ['camera'] : [],
      );
  @override
  Future<MiniProgramManifest> loadManifest(String id) async {
    calls.add(id);
    if (offline) {
      throw const MiniProgramSourceException(
        message: 'network',
        errorCode: MiniProgramErrorCodes.backendTimeout,
      );
    }
    return manifest(id, '2.0.0');
  }

  @override
  Future<List<String>> loadReleaseVersions(String id, String latest) async => [
    '1.1.0',
    '1.3.0',
    '1.2.0',
    '1.4.0',
  ];
  @override
  Future<MiniProgramManifest> loadReleaseManifest(
    String id,
    String version,
  ) async {
    calls.add(version);
    return manifest(mismatch ? 'other' : id, version);
  }

  @override
  Future<Map<String, dynamic>> loadScreen({
    required String miniProgramId,
    required String version,
    required String screenId,
  }) async {
    calls.add('screen:$version');
    return {
      'schemaVersion': 1,
      'screenId': 'home',
      'root': {
        'type': 'text',
        'props': {'text': 'Hello', 'fontSize': 16},
      },
    };
  }
}

void main() {
  late _Source source;
  setUp(() => source = _Source());
  test(
    'a hundred apps share caches while one maintenance and one removed app remain isolated',
    () async {
      final manifests = InMemoryManifestCache();
      final screens = InMemoryScreenCache();
      final states = await Future.wait([
        for (final id in [
          'closed',
          'gone',
          for (var i = 0; i < 98; i++) 'app_$i',
        ])
          const MiniProgramDiscoveryResolver().resolve(
            miniProgramId: id,
            source: source,
            sdkVersion: '2.8.9',
            compatibility: policy,
            capabilityRegistry: CapabilityRegistry([]),
            manifestCache: manifests,
            screenCache: screens,
            sourceKind: MiniProgramDiscoverySourceKind.remote,
          ),
      ]);
      expect(states.where((e) => e.canOpen), hasLength(98));
      expect(source.calls.toSet(), hasLength(98));
      expect(
        states
            .where((e) => e.canOpen)
            .every((e) => e.manifest?.id == e.miniProgramId),
        isTrue,
      );
    },
  );
  test(
    'HTTP release selection requests versioned paths under the active endpoint',
    () async {
      final paths = <String>[];
      final transport = HttpMiniProgramSource(
        apiBaseUri: Uri.parse('https://example.com/site/'),
        client: MockClient((request) async {
          paths.add(request.url.path);
          return http.Response(
            jsonEncode(
              request.url.path.endsWith('catalog.json')
                  ? {
                      'schemaVersion': 1,
                      'appId': 'demo',
                      'latestVersion': '2.0.0',
                      'versions': ['1.1.0', '2.0.0'],
                    }
                  : source.manifest('demo', '1.1.0').toJson(),
            ),
            200,
          );
        }),
      );
      addTearDown(transport.dispose);
      final selected = await const ManifestLoader(compatibility: policy)
          .selectRelease(
            latest: source.manifest('demo', '2.0.0'),
            miniProgramId: 'demo',
            source: transport,
            sdkVersion: MpRuntime.current,
            capabilityRegistry: CapabilityRegistry([]),
            featureFlagEvaluator: const AllowAllFeatureFlagEvaluator(),
            logger: const DebugPrintSdkLogger(),
          );
      expect(selected.version, '1.1.0');
      expect(paths, [
        '/site/artifacts/demo/catalog.json',
        '/site/artifacts/demo/1.1.0/manifest.json',
      ]);
    },
  );
  test('cached revoked releases are denied before entry is read', () async {
    final manifests = InMemoryManifestCache();
    final screens = InMemoryScreenCache();
    await manifests.write(
      CachedManifestEntry(
        miniProgramId: 'demo',
        manifest: source.manifest('demo', '1.3.0'),
        cachedAt: DateTime.now(),
      ),
    );
    source.offline = true;
    await expectLater(
      const ManifestLoader(compatibility: policy).load(
        miniProgramId: 'demo',
        sdkVersion: MpRuntime.current,
        source: source,
        manifestCache: manifests,
        screenCache: screens,
        capabilityRegistry: CapabilityRegistry([]),
        featureFlagEvaluator: const AllowAllFeatureFlagEvaluator(),
        logger: const DebugPrintSdkLogger(),
      ),
      throwsA(
        isA<MiniProgramLoadException>().having(
          (e) => e.failure.errorCode,
          'code',
          'release_revoked',
        ),
      ),
    );
    expect(source.calls, ['demo']);
  });
  testWidgets(
    'network retry restarts only the failed host and renders adapted schema 1',
    (tester) async {
      source.offline = true;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MiniProgramHost(
              miniProgramId: 'demo',
              source: source,
              hostBridge: _Bridge(),
              capabilityRegistry: CapabilityRegistry([]),
              launchPolicy: const MiniProgramLaunchPolicy(
                compatibility: policy,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Connection problem'), findsOneWidget);
      source.offline = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Hello'), findsOneWidget);
      expect(source.calls.where((v) => v == 'demo'), hasLength(2));
    },
  );
  test('older program upper bound does not ask the user to update', () {
    expect(
      MiniProgramAvailability.fromFailure(
        const MiniProgramFailure(
          message: 'unsupported',
          errorCode: MiniProgramErrorCodes.unsupportedSdkVersion,
          details: {
            'hostSdkVersion': '3.0.0',
            'sdkVersionRange': '>=2.0.0 <3.0.0',
          },
        ),
      ),
      MiniProgramAvailability.incompatible,
    );
  });
  Future<LoadedMiniProgram> load(String id) =>
      const ManifestLoader(compatibility: policy).load(
        miniProgramId: id,
        sdkVersion: MpRuntime.current,
        source: source,
        manifestCache: InMemoryManifestCache(),
        screenCache: InMemoryScreenCache(),
        capabilityRegistry: CapabilityRegistry([]),
        featureFlagEvaluator: const AllowAllFeatureFlagEvaluator(),
        logger: const DebugPrintSdkLogger(),
      );
  test(
    'maintenance blocks one app before I/O and approved fallback validates each release',
    () async {
      await expectLater(
        load('closed'),
        throwsA(isA<MiniProgramLoadException>()),
      );
      expect(source.calls, isEmpty);
      expect((await load('demo')).manifest.version, '1.1.0');
      expect(source.calls, ['demo', '1.2.0', '1.1.0', 'screen:1.1.0']);
    },
  );
  test(
    'release identity mismatch stops fallback before screen access',
    () async {
      source.mismatch = true;
      await expectLater(load('demo'), throwsA(isA<MiniProgramLoadException>()));
      expect(source.calls, ['demo', '1.2.0']);
    },
  );
  test(
    'discovery distinguishes host update from removal and maintenance',
    () async {
      for (final id in ['closed', 'gone', 'latest', 'demo']) {
        final state = await const MiniProgramDiscoveryResolver().resolve(
          sdkVersion: MpRuntime.current,
          compatibility: policy,
          miniProgramId: id,
          source: source,
          sourceKind: MiniProgramDiscoverySourceKind.remote,
          manifestCache: InMemoryManifestCache(),
          screenCache: InMemoryScreenCache(),
        );
        expect(
          state.badgeLabel,
          {
            'closed': 'Under maintenance',
            'gone': 'No longer available',
            'latest': 'Update required',
            'demo': 'Live',
          }[id],
        );
        expect(state.canOpen, id == 'demo');
      }
    },
  );
  testWidgets('safe recovery exposes only relevant actions', (tester) async {
    var clicks = 0;
    for (final code in [
      'backend_timeout',
      'unsupported_sdk_version',
      'app_maintenance',
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SdkErrorView(
              failure: MiniProgramFailure(
                errorCode: code,
                message: 'sensitive',
                details: const {
                  'hostSdkVersion': '2.1.0',
                  'sdkVersionRange': '>=2.8.0',
                },
              ),
              onRetry: () => clicks++,
              onUpdate: () => clicks++,
              onClose: () => clicks++,
            ),
          ),
        ),
      );
      expect(find.textContaining('sensitive'), findsNothing);
      await tester.tap(
        find.text(
          code == 'backend_timeout'
              ? 'Retry'
              : code == 'app_maintenance'
              ? 'Back'
              : 'Update app',
        ),
      );
      await tester.pumpAndSettle();
    }
    expect(clicks, 3);
  });
}
