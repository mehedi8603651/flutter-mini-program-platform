import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mini_program_contracts/mini_program_contracts.dart';
import 'package:mini_program_sdk/mini_program_sdk.dart';

void main() {
  test('noCache disables conditional reuse of both response bodies', () async {
    final json = jsonDecode(_manifestJson) as Map<String, dynamic>;
    json['cachePolicy'] = {'manifest': 'noCache', 'entryScreen': 'noCache'};
    final source = HttpMiniProgramSource(
      apiBaseUri: Uri.parse('https://static.example/'),
      client: MockClient((request) async {
        expect(request.headers['If-None-Match'], isNull);
        return http.Response(
          request.url.path.endsWith('latest.json')
              ? jsonEncode(json)
              : _screenJson,
          200,
          headers: {'etag': '"tag"'},
        );
      }),
    );
    for (var i = 0; i < 2; i++) {
      await source.loadManifest('profile_center');
      await source.loadScreen(
        miniProgramId: 'profile_center',
        version: '1.0.0',
        screenId: 'home',
      );
    }
  });

  test(
    'conditional delivery reuses exact manifest and screen bodies on 304',
    () async {
      final seen = <Uri>{};
      final source = HttpMiniProgramSource(
        apiBaseUri: Uri.parse('https://static.example/'),
        client: MockClient((request) async {
          if (!seen.add(request.url)) {
            expect(request.headers['If-None-Match'], '"v1"');
            return http.Response('', 304);
          }
          expect(request.headers['If-None-Match'], isNull);
          return http.Response(
            request.url.path.endsWith('latest.json')
                ? _manifestJson
                : _screenJson,
            200,
            headers: {'etag': '"v1"'},
          );
        }),
      );
      for (var i = 0; i < 2; i++) {
        expect((await source.loadManifest('profile_center')).version, '1.0.0');
        expect(
          await source.loadScreen(
            miniProgramId: 'profile_center',
            version: '1.0.0',
            screenId: 'profile_center_home',
          ),
          jsonDecode(_screenJson),
        );
      }
      expect(seen, hasLength(2));
    },
  );

  test('stops chunked downloads at the resource limit', () async {
    final client = _OversizeClient();
    final source = HttpMiniProgramSource(
      apiBaseUri: Uri.parse('https://static.example/'),
      client: client,
    );
    await expectLater(
      source.loadScreen(
        miniProgramId: 'test',
        version: '1.0.0',
        screenId: 'home',
      ),
      throwsA(
        isA<MiniProgramSourceException>().having(
          (e) => e.errorCode,
          'code',
          'delivery_payload_too_large',
        ),
      ),
    );
    expect(client.chunks, 2);
    expect(client.cancelled, isTrue);
  });

  group('HttpMiniProgramSource', () {
    test(
      'builds manifest query parameters from MiniProgramDeliveryContext',
      () async {
        final client = MockClient((request) async {
          expect(request.url.path, '/api/artifacts/profile_center/latest.json');
          expect(request.url.queryParameters['hostApp'], 'embedded_app');
          expect(request.url.queryParameters['sdkVersion'], '1.0.0');
          expect(request.url.queryParameters['hostVersion'], '2.4.0');
          expect(request.url.queryParameters['platform'], 'android');
          expect(request.url.queryParameters['locale'], 'en-US');
          expect(request.url.queryParameters['tenantId'], 'campus-demo');
          expect(request.url.queryParameters['pinnedVersion'], '1.1.0');
          expect(
            request.url.queryParameters['capabilities'],
            'analytics,native_navigation',
          );
          return http.Response(_manifestJson, 200);
        });

        final source = HttpMiniProgramSource.fromDeliveryContext(
          apiBaseUri: Uri.parse('http://localhost:8080/api'),
          deliveryContext: const MiniProgramDeliveryContext(
            hostApp: 'embedded_app',
            sdkVersion: '1.0.0',
            hostVersion: '2.4.0',
            capabilities: <CapabilityId>{
              CapabilityIds.nativeNavigation,
              CapabilityIds.analytics,
            },
            platform: 'android',
            locale: 'en-US',
            tenantId: 'campus-demo',
            pinnedVersion: '1.1.0',
          ),
          client: client,
        );

        final manifest = await source.loadManifest('profile_center');

        expect(manifest.id, 'profile_center');
      },
    );

    test('loads the latest manifest from the backend endpoint', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/api/artifacts/profile_center/latest.json');
        expect(request.url.queryParameters['hostApp'], 'super_app_host');
        expect(request.url.queryParameters['sdkVersion'], '1.0.0');
        expect(
          request.url.queryParameters['capabilities'],
          'analytics,native_navigation',
        );
        return http.Response(_manifestJson, 200);
      });

      final source = HttpMiniProgramSource(
        apiBaseUri: Uri.parse('http://localhost:8080/api'),
        manifestRequestQueryParametersBuilder: (_) => <String, String>{
          'hostApp': 'super_app_host',
          'sdkVersion': '1.0.0',
          'capabilities': 'analytics,native_navigation',
        },
        client: client,
      );

      final manifest = await source.loadManifest('profile_center');

      expect(manifest.id, 'profile_center');
      expect(manifest.version, '1.0.0');
    });

    test('loads a versioned screen from the backend endpoint', () async {
      final client = MockClient((request) async {
        expect(
          request.url.toString(),
          'http://localhost:8080/api/artifacts/profile_center/1.0.0/screens/profile_center_home.json',
        );
        return http.Response(_screenJson, 200);
      });

      final source = HttpMiniProgramSource(
        apiBaseUri: Uri.parse('http://localhost:8080/api/'),
        client: client,
      );

      final screenJson = await source.loadScreen(
        miniProgramId: 'profile_center',
        version: '1.0.0',
        screenId: 'profile_center_home',
      );

      expect(screenJson['type'], 'scaffold');
    });

    test('loads versioned artifact-local JSON asset bytes', () async {
      final source = HttpMiniProgramSource(
        apiBaseUri: Uri.parse('https://cdn.example.com/store/'),
        client: MockClient((request) async {
          expect(
            request.url.toString(),
            'https://cdn.example.com/store/artifacts/weather/1.2.0/assets/data/locations.json',
          );
          return http.Response.bytes(<int>[91, 93], 200);
        }),
      );

      final bytes = await source.loadJsonAsset(
        miniProgramId: 'weather',
        version: '1.2.0',
        assetPath: 'data/locations.json',
      );

      expect(bytes, <int>[91, 93]);
    });

    test('loads a versioned artifact-owned Publisher API contract', () async {
      final source = HttpMiniProgramSource.fromDeliveryContext(
        apiBaseUri: Uri.parse('https://cdn.example.com/store/'),
        deliveryContext: _deliveryContext,
        client: MockClient((request) async {
          expect(
            request.url.toString(),
            'https://cdn.example.com/store/artifacts/weather/1.2.0/publisher_backend.json',
          );
          return http.Response(
            jsonEncode(<String, Object?>{
              'schemaVersion': 1,
              'type': 'mini_program_publisher_backend_contract',
              'contractVersion': '1',
              'appId': 'weather',
              'backendBaseUrl': 'https://api.publisher.example/weather/',
              'permissionReason': 'Load current forecasts.',
              'healthEndpoint': 'health',
              'smokeTests': <Object?>[
                <String, Object?>{
                  'id': 'health',
                  'endpoint': 'health',
                  'expectedStatus': 200,
                  'expectJsonObject': true,
                },
              ],
            }),
            200,
          );
        }),
      );

      final contract = await source.loadPublisherBackendContract(
        miniProgramId: 'weather',
        version: '1.2.0',
      );

      expect(contract?.appId, 'weather');
      expect(contract?.permissionReason, 'Load current forecasts.');
      expect(source.deliveryContext, same(_deliveryContext));
    });

    test(
      'treats a missing Publisher API contract as an optional resource',
      () async {
        final source = HttpMiniProgramSource(
          apiBaseUri: Uri.parse('https://cdn.example.com/store/'),
          client: MockClient(
            (request) async => http.Response('Not found', 404),
          ),
        );

        final contract = await source.loadPublisherBackendContract(
          miniProgramId: 'calculator',
          version: '1.0.0',
        );

        expect(contract, isNull);
      },
    );

    test('does not send artifact credential headers', () async {
      final requestedHeaders = <String?>[];
      final source = HttpMiniProgramSource(
        apiBaseUri: Uri.parse('https://cdn.example.com/artifacts/'),
        headers: const <String, String>{'x-host-channel': 'stable'},
        client: MockClient((request) async {
          requestedHeaders.add(
            request.headers['x-mini-program-'
                'access-key'],
          );
          expect(request.headers['x-host-channel'], 'stable');
          if (request.url.path.endsWith('/latest.json')) {
            return http.Response(_manifestJson, 200);
          }
          return http.Response(_screenJson, 200);
        }),
      );

      await source.loadManifest('profile_center');
      await source.loadScreen(
        miniProgramId: 'profile_center',
        version: '1.0.0',
        screenId: 'profile_center_home',
      );

      expect(requestedHeaders, <String?>[null, null]);
    });

    test(
      'throws a structured source exception when the backend rejects delivery',
      () {
        final source = HttpMiniProgramSource(
          apiBaseUri: Uri.parse('http://localhost:8080/api/'),
          client: MockClient(
            (request) async => http.Response(
              '{"responseType":"manifest_delivery_error","statusCode":412,"errorCode":"missing_capabilities","message":"Host app is missing required capabilities.","traceId":"lb_trace_001","error":{"code":"missing_capabilities","message":"Host app is missing required capabilities.","details":{"matchedRuleId":"partner-default","decisionReason":"matched_disabled_rule"}}}',
              412,
              headers: <String, String>{
                'x-backend-trace-id': 'lb_trace_001',
                'x-mini-program-selection-mode': 'matched_rule',
                'x-mini-program-decision-reason': 'matched_disabled_rule',
              },
            ),
          ),
        );

        expect(
          () => source.loadManifest('missing_program'),
          throwsA(
            isA<MiniProgramSourceException>()
                .having(
                  (error) => error.errorCode,
                  'errorCode',
                  'missing_capabilities',
                )
                .having((error) => error.statusCode, 'statusCode', 412)
                .having(
                  (error) => error.message,
                  'message',
                  'Host app is missing required capabilities.',
                )
                .having(
                  (error) => error.details['traceId'],
                  'details.traceId',
                  'lb_trace_001',
                )
                .having(
                  (error) => error.details['responseType'],
                  'details.responseType',
                  'manifest_delivery_error',
                )
                .having(
                  (error) => error.details['matchedRuleId'],
                  'details.matchedRuleId',
                  'partner-default',
                )
                .having(
                  (error) => error.details['decisionReason'],
                  'details.decisionReason',
                  'matched_disabled_rule',
                ),
          ),
        );
      },
    );

    test('wraps transport failures as backend_unreachable', () {
      final source = HttpMiniProgramSource(
        apiBaseUri: Uri.parse('http://localhost:8080/api/'),
        client: MockClient((request) async {
          throw http.ClientException('Connection refused', request.url);
        }),
      );

      expect(
        () => source.loadManifest('profile_center'),
        throwsA(
          isA<MiniProgramSourceException>()
              .having(
                (error) => error.errorCode,
                'errorCode',
                'backend_unreachable',
              )
              .having(
                (error) => error.message,
                'message',
                'Failed to reach the mini-program backend while loading manifest.',
              ),
        ),
      );
    });

    test(
      'falls back from 10.0.2.2 to 127.0.0.1 on transport failure',
      () async {
        final requestedHosts = <String>[];
        final source = HttpMiniProgramSource(
          apiBaseUri: Uri.parse('http://10.0.2.2:8080/api/'),
          client: MockClient((request) async {
            requestedHosts.add(request.url.host);
            if (request.url.host == '10.0.2.2') {
              throw http.ClientException('Network is unreachable', request.url);
            }
            return http.Response(_manifestJson, 200);
          }),
        );

        final manifest = await source.loadManifest('profile_center');

        expect(manifest.id, 'profile_center');
        expect(requestedHosts, <String>['10.0.2.2', '127.0.0.1']);
      },
    );

    test(
      'does not fall back to another host after an HTTP backend response',
      () async {
        final requestedHosts = <String>[];
        final source = HttpMiniProgramSource(
          apiBaseUri: Uri.parse('http://10.0.2.2:8080/api/'),
          client: MockClient((request) async {
            requestedHosts.add(request.url.host);
            return http.Response('Not found', 404);
          }),
        );

        await expectLater(
          () => source.loadManifest('missing_program'),
          throwsA(isA<MiniProgramSourceException>()),
        );
        expect(requestedHosts, <String>['10.0.2.2']);
      },
    );

    test('times out manifest requests and surfaces backend_unreachable', () {
      final source = HttpMiniProgramSource(
        apiBaseUri: Uri.parse('http://localhost:8080/api/'),
        requestTimeout: const Duration(milliseconds: 10),
        client: MockClient((request) async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          return http.Response(_manifestJson, 200);
        }),
      );

      expect(
        () => source.loadManifest('profile_center'),
        throwsA(
          isA<MiniProgramSourceException>()
              .having(
                (error) => error.errorCode,
                'errorCode',
                MiniProgramErrorCodes.backendUnreachable,
              )
              .having(
                (error) => error.message,
                'message',
                'Timed out while loading manifest from the mini-program backend.',
              )
              .having(
                (error) => error.details['requestTimeoutMs'],
                'details.requestTimeoutMs',
                10,
              ),
        ),
      );
    });

    test('falls back to a generic message for non-JSON backend errors', () {
      final source = HttpMiniProgramSource(
        apiBaseUri: Uri.parse('http://localhost:8080/api/'),
        client: MockClient((request) async => http.Response('Not found', 404)),
      );

      expect(
        () => source.loadManifest('missing_program'),
        throwsA(
          isA<MiniProgramSourceException>().having(
            (error) => error.message,
            'message',
            contains('HTTP 404'),
          ),
        ),
      );
    });

    test(
      'throws a FormatException when the backend returns non-object JSON',
      () {
        final source = HttpMiniProgramSource(
          apiBaseUri: Uri.parse('http://localhost:8080/api/'),
          client: MockClient((request) async => http.Response('[]', 200)),
        );

        expect(
          () => source.loadScreen(
            miniProgramId: 'profile_center',
            version: '1.0.0',
            screenId: 'profile_center_home',
          ),
          throwsA(isA<FormatException>()),
        );
      },
    );
  });
}

const MiniProgramDeliveryContext _deliveryContext = MiniProgramDeliveryContext(
  hostApp: 'test_host',
  sdkVersion: '0.5.12',
  hostVersion: '1.0.0',
  capabilities: <CapabilityId>{},
  platform: 'test',
  locale: 'en',
);

const String _manifestJson = '''
{
  "id": "profile_center",
  "version": "1.0.0",
  "entry": "profile_center_home",
  "contractVersion": "1.0.0",
  "sdkVersionRange": ">=1.0.0 <2.0.0",
  "requiredCapabilities": ["analytics", "native_navigation"],
  "fallback": {
    "strategy": "errorView",
    "message": "Profile Center is temporarily unavailable in this host app."
  }
}
''';

const String _screenJson = '''
{
  "type": "scaffold",
  "body": {
    "type": "safeArea",
    "child": {
      "type": "text",
      "data": "Profile Center"
    }
  }
}
''';

class _OversizeClient extends http.BaseClient {
  int chunks = 0;
  bool cancelled = false;
  Stream<List<int>> body() async* {
    try {
      final bytes = List.filled(600 * 1024, 32);
      for (var i = 0; i < 5; i++) {
        chunks++;
        yield bytes;
      }
    } finally {
      cancelled = true;
    }
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async =>
      http.StreamedResponse(body(), 200);
}
