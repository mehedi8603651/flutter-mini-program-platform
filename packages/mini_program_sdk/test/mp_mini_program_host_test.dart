import 'dart:async';
import 'dart:convert';
import 'package:mini_program_ui/mini_program_ui.dart' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_program_contracts/mini_program_contracts.dart'
    hide MiniProgramCachePolicy;
import 'package:mini_program_contracts/mini_program_contracts.dart'
    as contracts;
import 'package:mini_program_sdk/mini_program_sdk.dart';

void main() {
  testWidgets(
    'requiring realtime needs an app grant as well as host registration',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MiniProgramHost(
            miniProgramId: 'publisher_test',
            source: _LiveSource(enabled: true),
            hostBridge: const _HostBridge(),
            capabilityRegistry: CapabilityRegistry([CapabilityIds.realtime]),
            realtime: MiniProgramRealtimeConfig(
              apps: {
                'other': MiniProgramRealtimePolicy(endpoints: {'/ws'}),
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Join'), findsNothing);
      expect(find.byType(SdkErrorView), findsOneWidget);
    },
  );
  for (final accepted in [false, true]) {
    testWidgets(
      'realtime publisher acceptance $accepted, state bindings, warm launch and lifecycle',
      (tester) async {
        final opened = <Uri>[];
        final sockets = <_LiveSocket>[];
        final runtime = MiniProgramConfig(
          source: _LiveSource(enabled: accepted),
          hostBridge: const _HostBridge(),
          capabilityRegistry: CapabilityRegistry([CapabilityIds.realtime]),
          cacheBundle: MiniProgramCacheBundle.inMemory(),
          realtime: MiniProgramRealtimeConfig(
            apps: {
              'publisher_test': MiniProgramRealtimePolicy(
                endpoints: {'/ws'},
                sendEvents: {'chat'},
              ),
            },
            dialer: (id, uri) async {
              opened.add(uri);
              final socket = _LiveSocket();
              sockets.add(socket);
              return socket;
            },
          ),
        ).createRuntime().copyWith();
        Future<void> show(MiniProgramVisibility visibility) async {
          await tester.pumpWidget(
            MaterialApp(
              home: MiniProgramPage(
                miniProgramId: 'publisher_test',
                runtime: runtime,
                visibility: visibility,
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        await show(MiniProgramVisibility.foreground);
        await tester.tap(find.text('Join'));
        await tester.pumpAndSettle();
        if (!accepted) {
          expect(opened, isEmpty);
          expect(find.text('Status error'), findsOneWidget);
          return;
        }
        expect(opened.single.toString(), 'wss://api.example.org/v1/ws');
        expect(find.text('Status connected'), findsOneWidget);
        sockets.single.events.add('{"event":"chat","data":{"body":"hello"}}');
        await tester.pumpAndSettle();
        expect(find.text('Latest hello'), findsOneWidget);
        await tester.tap(find.text('Reply'));
        await tester.pumpAndSettle();
        expect(find.text('Sent true'), findsOneWidget);
        expect(jsonDecode(sockets.single.sent.single), {
          'event': 'chat',
          'data': {'echo': 'hello'},
        });
        await show(MiniProgramVisibility.hidden);
        expect(sockets.single.closed, isTrue);
        sockets.single.events.add('{"event":"chat","data":{"body":"stale"}}');
        await show(MiniProgramVisibility.foreground);
        expect(sockets.length, 2);
        expect(find.text('Latest hello'), findsOneWidget);
        sockets.last.events.add('{"event":"chat","data":{"body":"resumed"}}');
        await tester.pumpAndSettle();
        expect(find.text('Latest resumed'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        expect(sockets.last.closed, isTrue);
        await show(MiniProgramVisibility.foreground);
        await tester.tap(find.text('Join'));
        await tester.pumpAndSettle();
        expect(opened.length, 3);
        expect(opened.last, opened.first);
      },
    );
  }

  test('untrusted realtime JSON rejects extra keys and dynamic endpoints', () {
    for (final extra in [
      {'headers': {}},
      {'endpoint': '/{{state.path}}'},
      {'endpoint': '//other'},
    ]) {
      expect(
        () => const MpScreenValidator().validate({
          'schemaVersion': 2,
          'screenId': 'live',
          'root': ui.MpButton(
            label: 'Join',
            onPressed: ui.MpAction(
              'realtime.connect',
              props: {'channel': 'room', 'endpoint': '/ws', ...extra},
            ),
          ).toJson(),
        }, expectedScreenId: 'live'),
        throwsA(isA<MiniProgramRenderException>()),
      );
    }
  });

  testWidgets(
    'host pressure only evicts opted-in hidden sessions and reopens',
    (tester) async {
      final events = <MiniProgramLifecycle>[];
      final pool = MiniProgramResources(maxSuspendedSessions: 1);
      final policy = MiniProgramLaunchPolicy(
        resources: pool,
        onLifecycle: events.add,
        trackFrames: true,
      );
      final runtime = MiniProgramRuntime(
        sdkVersion: '1.0.0',
        source: const _MpSource(),
        hostBridge: const _HostBridge(),
        capabilityRegistry: CapabilityRegistry([]),
        cacheBundle: MiniProgramCacheBundle.inMemory(),
      );
      Future<void> show(MiniProgramVisibility visibility) async {
        await tester.pumpWidget(
          MaterialApp(
            home: MiniProgramPage(
              miniProgramId: 'mp_test',
              runtime: runtime,
              launchPolicy: policy,
              visibility: visibility,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show(MiniProgramVisibility.hidden);
      expect(events, isEmpty);
      await show(MiniProgramVisibility.foreground);
      expect(
        events,
        containsAllInOrder([
          MiniProgramLifecycle.created,
          MiniProgramLifecycle.loading,
          MiniProgramLifecycle.active,
        ]),
      );
      tester.binding.handleMemoryPressure();
      await tester.pumpAndSettle();
      expect(find.text('Mp-only host screen'), findsOneWidget);
      await show(MiniProgramVisibility.hidden);
      expect(pool.suspended, 1);
      tester.binding.handleMemoryPressure();
      await tester.pumpAndSettle();
      expect(
        events,
        containsAllInOrder([
          MiniProgramLifecycle.suspended,
          MiniProgramLifecycle.evicted,
          MiniProgramLifecycle.disposed,
        ]),
      );
      expect(find.byType(MiniProgramHost, skipOffstage: false), findsNothing);
      await show(MiniProgramVisibility.foreground);
      expect(find.text('Mp-only host screen'), findsOneWidget);
    },
  );
  testWidgets('LaTeX requires a renderer and passes the styled formula', (
    tester,
  ) async {
    const capabilities = [CapabilityIds.renderLatex];
    final delivered = <(String, bool, Color?)>[];
    Future<void> open({MiniProgramLatexRenderer? renderer}) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MiniProgramHost(
            miniProgramId: 'mp_test',
            sdkVersion: '1.0.0',
            source: const _MpSource(latex: true),
            hostBridge: const _HostBridge(),
            capabilityRegistry: CapabilityRegistry(capabilities),
            latexRenderer: renderer,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await open();
    expect(find.text('Feature unavailable'), findsOneWidget);
    expect(find.textContaining('Missing capabilities:'), findsNothing);
    await open(
      renderer:
          (
            context, {
            required data,
            required display,
            required style,
            required textAlign,
          }) {
            delivered.add((data, display, style.color));
            return Text(data, style: style, textAlign: textAlign);
          },
    );
    expect(
      delivered,
      contains((r'\frac{{x+1}}{2}', true, const Color(0xff155e54))),
    );
    expect(find.text(r'\frac{{x+1}}{2}'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'MiniProgramHost opens static Mp artifacts without runtime middle-server API config',
    (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MiniProgramHost(
            miniProgramId: 'mp_test',
            sdkVersion: '1.0.0',
            source: const _MpSource(),
            hostBridge: const _HostBridge(),
            capabilityRegistry: CapabilityRegistry(const <CapabilityId>[]),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Mp-only host screen'), findsOneWidget);
    },
  );

  testWidgets('MiniProgramPage wraps loaded Mp content in a light scaffold', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MiniProgramRuntimeScope(
          runtime: MiniProgramRuntime(
            sdkVersion: '1.0.0',
            source: const _MpSource(),
            hostBridge: const _HostBridge(),
            capabilityRegistry: CapabilityRegistry(const <CapabilityId>[]),
            cacheBundle: MiniProgramCacheBundle.inMemory(),
          ),
          child: const MiniProgramPage(
            miniProgramId: 'mp_test',
            title: 'Area Search',
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Area Search'), findsOneWidget);
    expect(find.text('Mp-only host screen'), findsOneWidget);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, const Color(0xFFF8FAFC));
  });

  testWidgets('MiniProgramPage can hide host chrome for immersive apps', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MiniProgramRuntimeScope(
          runtime: MiniProgramRuntime(
            sdkVersion: '1.0.0',
            source: const _MpSource(),
            hostBridge: const _HostBridge(),
            capabilityRegistry: CapabilityRegistry(const <CapabilityId>[]),
            cacheBundle: MiniProgramCacheBundle.inMemory(),
          ),
          child: const MiniProgramPage(
            miniProgramId: 'mp_test',
            title: 'Hidden title',
            showAppBar: false,
            backgroundColor: Colors.black,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Hidden title'), findsNothing);
    expect(find.text('Mp-only host screen'), findsOneWidget);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.appBar, isNull);
    expect(scaffold.backgroundColor, Colors.black);
  });

  testWidgets('pending push cannot replace a reloaded home', (tester) async {
    final pending = Completer<void>();
    Future<void> open(_RouterMpSource source) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MiniProgramHost(
            miniProgramId: 'mp_router_test',
            sdkVersion: '1.0.0',
            source: source,
            hostBridge: const _HostBridge(),
            capabilityRegistry: CapabilityRegistry(const <CapabilityId>[]),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await open(_RouterMpSource(detail: pending.future));
    tester.state<ScrollableState>(find.byType(Scrollable)).position.jumpTo(880);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open detail'));
    await tester.pump();
    await open(const _RouterMpSource());
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.text('Product: p1'), findsNothing);
    tester.state<ScrollableState>(find.byType(Scrollable)).position.jumpTo(880);
    await tester.pumpAndSettle();
    expect(find.text('Open detail'), findsOneWidget);
  });

  testWidgets('Mp router returns the result and restores the scroll position', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MiniProgramHost(
          miniProgramId: 'mp_router_test',
          sdkVersion: '1.0.0',
          source: const _RouterMpSource(),
          hostBridge: const _HostBridge(),
          capabilityRegistry: CapabilityRegistry(const <CapabilityId>[]),
        ),
      ),
    );

    await tester.pumpAndSettle();

    ScrollPosition position() =>
        tester.state<ScrollableState>(find.byType(Scrollable)).position;
    position().jumpTo(880);
    await tester.pumpAndSettle();
    final before = position().pixels;
    expect(find.text('Saved: '), findsOneWidget);
    await tester.tap(find.text('Open detail'));
    await tester.pumpAndSettle();

    expect(find.text('Product: p1'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('Saved: true'), findsOneWidget);
    expect(position().pixels, before);

    await tester.tap(find.text('Open detail'));
    await tester.pumpAndSettle();
    expect(find.text('Product: p1'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Product: p1'), findsNothing);
    expect(position().pixels, before);
  });

  testWidgets('router.replace remounts lifecycle nodes on the same screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MiniProgramHost(
          miniProgramId: 'same_screen_replace',
          sdkVersion: '1.0.0',
          source: const _SameScreenReplaceSource(),
          hostBridge: const _HostBridge(),
          capabilityRegistry: CapabilityRegistry(const <CapabilityId>[]),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump();

    expect(find.text('10'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('9'), findsOneWidget);

    await tester.tap(find.text('Next question'));
    await tester.pumpAndSettle();
    await tester.pump();

    expect(find.text('10'), findsOneWidget);
    expect(find.text('9'), findsNothing);
  });

  testWidgets(
    'MiniProgramHost updates cache metadata and clears memory on close',
    (tester) async {
      final cacheManager = MiniProgramCacheManager.inMemory();
      const source = _CachePolicyMpSource();

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MiniProgramHost(
            miniProgramId: 'mp_cache_test',
            sdkVersion: '1.0.0',
            source: source,
            hostBridge: const _HostBridge(),
            capabilityRegistry: CapabilityRegistry(const <CapabilityId>[]),
            cacheManager: cacheManager,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(cacheManager.getMetadata('mp_cache_test'), isNotNull);

      await cacheManager
          .forApp('mp_cache_test')
          .set('runtime_value', true, bucket: MiniProgramCacheBucket.memory);
      expect(
        await cacheManager.has(
          appId: 'mp_cache_test',
          key: 'runtime_value',
          bucket: MiniProgramCacheBucket.memory,
        ),
        isTrue,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      expect(
        await cacheManager.has(
          appId: 'mp_cache_test',
          key: 'runtime_value',
          bucket: MiniProgramCacheBucket.memory,
        ),
        isFalse,
      );
    },
  );

  testWidgets(
    'stale cached content remains visible after offline notice dismisses',
    (tester) async {
      const manifest = MiniProgramManifest(
        id: 'offline_mp',
        version: '1.0.0',
        entry: 'offline_home',
        contractVersion: '1.0.0',
        sdkVersionRange: SdkVersionRange(value: '>=1.0.0 <2.0.0'),
        requiredCapabilities: <CapabilityId>[],
        screenFormat: MiniProgramScreenFormats.mp,
        screenSchemaVersion: 1,
        cachePolicy: contracts.MiniProgramCachePolicy(
          manifest: contracts.MiniProgramCacheRule(
            mode: contracts.MiniProgramCacheMode.staleWhileError,
            maxStaleSeconds: 3600,
          ),
          entryScreen: contracts.MiniProgramCacheRule(
            mode: contracts.MiniProgramCacheMode.staleWhileError,
            maxStaleSeconds: 3600,
          ),
        ),
      );
      const screen = <String, dynamic>{
        'schemaVersion': 1,
        'screenId': 'offline_home',
        'root': <String, dynamic>{
          'type': 'text',
          'props': <String, dynamic>{'data': 'Offline cached content'},
          'children': <Object?>[],
        },
      };
      final manifestCache = InMemoryManifestCache();
      final screenCache = InMemoryScreenCache();
      final cachedAt = DateTime.now();
      await manifestCache.write(
        CachedManifestEntry(
          miniProgramId: manifest.id,
          manifest: manifest,
          cachedAt: cachedAt,
        ),
      );
      await screenCache.write(
        CachedScreenEntry(
          miniProgramId: manifest.id,
          version: manifest.version,
          screenId: manifest.entry,
          screenJson: screen,
          cachedAt: cachedAt,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: MiniProgramHost(
                miniProgramId: manifest.id,
                sdkVersion: '1.0.0',
                source: const _OfflineMpSource(),
                hostBridge: const _HostBridge(),
                capabilityRegistry: CapabilityRegistry(const <CapabilityId>[]),
                manifestCache: manifestCache,
                screenCache: screenCache,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final content = find.text('Offline cached content');
      final notice = find.text(
        'Showing cached content while the backend is unavailable.',
      );
      expect(content, findsOneWidget);
      expect(notice, findsOneWidget);
      expect(tester.getSize(content).width, greaterThan(0));

      await tester.pump(const Duration(seconds: 2));

      expect(notice, findsNothing);
      expect(content, findsOneWidget);
      expect(tester.getSize(content).width, greaterThan(0));
    },
  );

  testWidgets(
    'denied artifact Publisher API contract returns a stable policy error',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MiniProgramHost(
            miniProgramId: 'publisher_test',
            sdkVersion: '1.0.0',
            source: _PublisherApiMpSource(
              baseUri: Uri.parse('http://127.0.0.1:1/api/'),
              enabled: false,
            ),
            hostBridge: const _HostBridge(),
            capabilityRegistry: CapabilityRegistry(const <CapabilityId>[]),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(
        find.text('Runtime API error: publisher_api_disabled'),
        findsOneWidget,
      );
    },
  );
}

class _MpSource implements MiniProgramSource {
  const _MpSource({this.latex = false});

  final bool latex;

  @override
  Future<MiniProgramManifest> loadManifest(String miniProgramId) async {
    return MiniProgramManifest(
      id: 'mp_test',
      version: '1.0.0',
      entry: 'mp_test_home',
      contractVersion: '1.0.0',
      sdkVersionRange: const SdkVersionRange(value: '>=1.0.0 <2.0.0'),
      requiredCapabilities: [if (latex) CapabilityIds.renderLatex],
      screenFormat: MiniProgramScreenFormats.mp,
      screenSchemaVersion: 1,
    );
  }

  @override
  Future<Map<String, dynamic>> loadScreen({
    required String miniProgramId,
    required String version,
    required String screenId,
  }) async {
    if (latex) {
      return {
        'schemaVersion': 1,
        'screenId': 'mp_test_home',
        'root': {
          'type': 'formula',
          'props': {'data': r'\frac{{x+1}}{2}', 'color': '#155E54'},
        },
      };
    }
    return const <String, dynamic>{
      'schemaVersion': 1,
      'screenId': 'mp_test_home',
      'root': <String, dynamic>{
        'type': 'text',
        'props': <String, dynamic>{'data': 'Mp-only host screen'},
        'children': <Object?>[],
      },
    };
  }
}

class _RouterMpSource implements MiniProgramSource {
  const _RouterMpSource({this.detail});
  final Future<void>? detail;

  @override
  Future<MiniProgramManifest> loadManifest(String miniProgramId) async {
    return const MiniProgramManifest(
      id: 'mp_router_test',
      version: '1.0.0',
      entry: 'mp_router_home',
      contractVersion: '1.0.0',
      sdkVersionRange: SdkVersionRange(value: '>=1.0.0 <2.0.0'),
      requiredCapabilities: <CapabilityId>[],
      screenFormat: MiniProgramScreenFormats.mp,
      screenSchemaVersion: 1,
    );
  }

  @override
  Future<Map<String, dynamic>> loadScreen({
    required String miniProgramId,
    required String version,
    required String screenId,
  }) async {
    if (screenId == 'mp_router_detail') {
      if (detail != null) await detail;
      return const <String, dynamic>{
        'schemaVersion': 1,
        'screenId': 'mp_router_detail',
        'root': <String, dynamic>{
          'type': 'column',
          'props': <String, dynamic>{},
          'children': <Object?>[
            <String, dynamic>{
              'type': 'text',
              'props': <String, dynamic>{
                'data': 'Product: {{route.productId}}',
              },
              'children': <Object?>[],
            },
            <String, dynamic>{
              'type': 'primaryButton',
              'props': <String, dynamic>{
                'label': 'Done',
                'action': <String, dynamic>{
                  'type': 'router.pop',
                  'props': <String, dynamic>{
                    'result': <String, dynamic>{'saved': true},
                  },
                },
              },
              'children': <Object?>[],
            },
          ],
        },
      };
    }
    return const <String, dynamic>{
      'schemaVersion': 1,
      'screenId': 'mp_router_home',
      'root': <String, dynamic>{
        'type': 'scrollSections',
        'props': <String, dynamic>{'scrollKey': 'products'},
        'children': <Object?>[
          <String, dynamic>{
            'type': 'sizedBox',
            'props': <String, dynamic>{'height': 880},
          },
          <String, dynamic>{
            'type': 'text',
            'props': <String, dynamic>{'data': 'Saved: {{route.result.saved}}'},
            'children': <Object?>[],
          },
          <String, dynamic>{
            'type': 'primaryButton',
            'props': <String, dynamic>{
              'label': 'Open detail',
              'action': <String, dynamic>{
                'type': 'router.push',
                'props': <String, dynamic>{
                  'screenId': 'mp_router_detail',
                  'params': <String, dynamic>{'productId': 'p1'},
                },
              },
            },
            'children': <Object?>[],
          },
          <String, dynamic>{
            'type': 'sizedBox',
            'props': <String, dynamic>{'height': 900},
          },
        ],
      },
    };
  }
}

class _SameScreenReplaceSource implements MiniProgramSource {
  const _SameScreenReplaceSource();

  @override
  Future<MiniProgramManifest> loadManifest(String miniProgramId) async {
    return const MiniProgramManifest(
      id: 'same_screen_replace',
      version: '1.0.0',
      entry: 'same_home',
      contractVersion: '1.0.0',
      sdkVersionRange: SdkVersionRange(value: '>=1.0.0 <2.0.0'),
      requiredCapabilities: <CapabilityId>[],
      screenFormat: MiniProgramScreenFormats.mp,
      screenSchemaVersion: 1,
    );
  }

  @override
  Future<Map<String, dynamic>> loadScreen({
    required String miniProgramId,
    required String version,
    required String screenId,
  }) async {
    return const <String, dynamic>{
      'schemaVersion': 1,
      'screenId': 'same_home',
      'root': <String, dynamic>{
        'type': 'countdown',
        'props': <String, dynamic>{
          'durationMs': 10000,
          'running': true,
          'remainingState': 'same.remaining',
        },
        'children': <Object?>[
          <String, dynamic>{
            'type': 'column',
            'props': <String, dynamic>{},
            'children': <Object?>[
              <String, dynamic>{
                'type': 'text',
                'props': <String, dynamic>{'data': '{{state.same.remaining}}'},
                'children': <Object?>[],
              },
              <String, dynamic>{
                'type': 'primaryButton',
                'props': <String, dynamic>{
                  'label': 'Next question',
                  'action': <String, dynamic>{
                    'type': 'router.replace',
                    'props': <String, dynamic>{'screenId': 'same_home'},
                  },
                },
                'children': <Object?>[],
              },
            ],
          },
        ],
      },
    };
  }
}

class _CachePolicyMpSource
    implements MiniProgramSource, MiniProgramCachePolicyProvider {
  const _CachePolicyMpSource();

  @override
  MiniProgramCachePolicy cachePolicyFor(String miniProgramId) {
    return const MiniProgramCachePolicy(
      memoryTtl: Duration(minutes: 5),
      clearMemoryOnExit: true,
    );
  }

  @override
  Future<MiniProgramManifest> loadManifest(String miniProgramId) async {
    return const MiniProgramManifest(
      id: 'mp_cache_test',
      version: '1.0.0',
      entry: 'mp_cache_home',
      contractVersion: '1.0.0',
      sdkVersionRange: SdkVersionRange(value: '>=1.0.0 <2.0.0'),
      requiredCapabilities: <CapabilityId>[],
      screenFormat: MiniProgramScreenFormats.mp,
      screenSchemaVersion: 1,
    );
  }

  @override
  Future<Map<String, dynamic>> loadScreen({
    required String miniProgramId,
    required String version,
    required String screenId,
  }) async {
    return const <String, dynamic>{
      'schemaVersion': 1,
      'screenId': 'mp_cache_home',
      'root': <String, dynamic>{
        'type': 'text',
        'props': <String, dynamic>{'data': 'Cache policy host screen'},
        'children': <Object?>[],
      },
    };
  }
}

class _OfflineMpSource implements MiniProgramSource {
  const _OfflineMpSource();

  @override
  Future<MiniProgramManifest> loadManifest(String miniProgramId) {
    throw const MiniProgramSourceException(
      message: 'Backend unavailable.',
      errorCode: MiniProgramErrorCodes.backendUnreachable,
    );
  }

  @override
  Future<Map<String, dynamic>> loadScreen({
    required String miniProgramId,
    required String version,
    required String screenId,
  }) {
    throw const MiniProgramSourceException(
      message: 'Backend unavailable.',
      errorCode: MiniProgramErrorCodes.backendUnreachable,
    );
  }
}

class _PublisherApiMpSource
    implements
        MiniProgramSource,
        MiniProgramPublisherBackendContractSource,
        MiniProgramPublisherApiPolicyProvider,
        MiniProgramDeliveryContextProvider {
  const _PublisherApiMpSource({required this.baseUri, required this.enabled});

  final Uri baseUri;
  final bool enabled;

  @override
  MiniProgramDeliveryContext get deliveryContext =>
      const MiniProgramDeliveryContext(
        hostApp: 'sdk_test_host',
        sdkVersion: '1.0.0',
        hostVersion: '1.0.0',
        capabilities: <CapabilityId>{},
        platform: 'test',
        locale: 'en',
      );

  @override
  MiniProgramPublisherApiPolicy publisherApiPolicyFor(String miniProgramId) {
    return MiniProgramPublisherApiPolicy(enabled: enabled);
  }

  @override
  Future<MiniProgramPublisherBackendContract?> loadPublisherBackendContract({
    required String miniProgramId,
    required String version,
  }) async {
    return MiniProgramPublisherBackendContract(
      appId: miniProgramId,
      backendBaseUri: baseUri,
      permissionReason: 'Load test forecast data.',
      allowLocalHttp: true,
    );
  }

  @override
  Future<MiniProgramManifest> loadManifest(String miniProgramId) async {
    return const MiniProgramManifest(
      id: 'publisher_test',
      version: '1.0.0',
      entry: 'publisher_home',
      contractVersion: '1.0.0',
      sdkVersionRange: SdkVersionRange(value: '>=1.0.0 <2.0.0'),
      requiredCapabilities: <CapabilityId>[],
      screenFormat: MiniProgramScreenFormats.mp,
      screenSchemaVersion: 1,
    );
  }

  @override
  Future<Map<String, dynamic>> loadScreen({
    required String miniProgramId,
    required String version,
    required String screenId,
  }) async {
    return const <String, dynamic>{
      'schemaVersion': 1,
      'screenId': 'publisher_home',
      'root': <String, dynamic>{
        'type': 'backendBuilder',
        'props': <String, dynamic>{
          'requestId': 'forecast',
          'endpoint': 'forecast/current',
          'loading': <String, dynamic>{
            'type': 'text',
            'props': <String, dynamic>{'data': 'Loading forecast'},
            'children': <Object?>[],
          },
          'error': <String, dynamic>{
            'type': 'text',
            'props': <String, dynamic>{
              'data': 'Runtime API error: {{backend.forecast.errorCode}}',
            },
            'children': <Object?>[],
          },
          'child': <String, dynamic>{
            'type': 'text',
            'props': <String, dynamic>{
              'data': '{{backend.forecast.data.title}}',
            },
            'children': <Object?>[],
          },
        },
        'children': <Object?>[],
      },
    };
  }
}

class _HostBridge implements HostBridge {
  const _HostBridge();

  @override
  Future<HostActionResult> callSecureApi(
    CallSecureApiActionPayload payload,
  ) async => HostActionResult.success(actionName: ActionNames.callSecureApi);

  @override
  Future<HostActionResult> openNativeScreen(
    OpenNativeScreenActionPayload payload,
  ) async => HostActionResult.success(actionName: ActionNames.openNativeScreen);

  @override
  Future<HostActionResult> trackEvent(TrackEventActionPayload payload) async =>
      HostActionResult.success(actionName: ActionNames.trackEvent);
}

class _LiveSocket implements MiniProgramRealtimeSocket {
  final events = StreamController<Object?>.broadcast();
  final sent = <String>[];
  bool closed = false;
  @override
  Stream<Object?> get messages => events.stream;
  @override
  void send(String text) => sent.add(text);
  @override
  Future<void> close() async {
    closed = true;
  }
}

class _LiveSource extends _PublisherApiMpSource {
  _LiveSource({required super.enabled})
    : super(baseUri: Uri.parse('https://api.example.org/v1'));
  @override
  Future<MiniProgramManifest> loadManifest(String miniProgramId) async =>
      (await super.loadManifest(miniProgramId)).copyWith(
        sdkVersionRange: const SdkVersionRange(value: '>=2.2.0 <3.0.0'),
        requiredCapabilities: const [CapabilityIds.realtime],
        screenSchemaVersion: 2,
      );
  @override
  Future<Map<String, dynamic>> loadScreen({
    required String miniProgramId,
    required String version,
    required String screenId,
  }) async => {
    'schemaVersion': 2,
    'screenId': screenId,
    'root': ui.MpColumn(
      children: [
        ui.MpButton(
          label: 'Join',
          onPressed: ui.MpRealtime.connect(
            channel: 'room',
            endpoint: '/ws',
            statusState: 'status',
            subscriptions: {'chat': 'latest'},
          ),
        ),
        ui.MpText('Status {{state.status}}'),
        ui.MpText('Latest {{state.latest.body}}'),
        ui.MpText('Sent {{state.sent}}'),
        ui.MpButton(
          label: 'Reply',
          onPressed: ui.MpAction.sequence([
            ui.MpRealtime.send(
              channel: 'room',
              event: 'chat',
              data: {'echo': '{{state.latest.body}}'},
            ),
            ui.MpState.set('sent', true),
          ]),
        ),
      ],
    ).toJson(),
  };
}
