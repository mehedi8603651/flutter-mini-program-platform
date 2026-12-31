import 'dart:async';
import 'package:mini_program_contracts/mini_program_contracts.dart' as wire;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_program_contracts/mini_program_contracts.dart';
import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:mini_program_sdk/mini_program_sdk.dart';

class _Bridge implements HostBridge {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth extends MiniProgramAuthController {
  _Auth() : super(store: InMemoryMiniProgramAuthStore());
  bool authenticated = false;
  void signIn() {
    authenticated = true;
    notifyListeners();
  }

  @override
  MiniProgramAuthSnapshot snapshot(String miniProgramId) =>
      MiniProgramAuthSnapshot(
        status: authenticated
            ? MiniProgramAuthStatus.signedIn
            : MiniProgramAuthStatus.signedOut,
      );
}

class _Source implements MiniProgramSource {
  final screens = MpProgram(
    initialRoute: '/home',
    shell: const MpShellRoute(
      branches: [
        MpBranch(name: 'home', initialRoute: '/home'),
        MpBranch(name: 'orders', initialRoute: '/orders'),
      ],
    ),
    routes: [
      MpRoute(
        name: 'home',
        branch: 'home',
        path: '/home',
        screen: () => MpColumn(
          children: [
            MpText('Home {{route.branchIndex}} / {{route.result.saved}}'),
            MpText('Entered {{state.entered}}'),
            MpText('Branch {{state.branch.home.filter}}'),
            MpButton(
              label: 'Details',
              onPressed: MpRouter.pushNamed(
                'detail',
                pathParameters: {'id': 12},
              ),
            ),
            MpButton(
              label: 'Checkout',
              onPressed: MpRouter.pushNamed('checkout'),
            ),
            MpButton(label: 'Edit', onPressed: MpRouter.pushNamed('edit')),
            MpButton(label: 'Browse', onPressed: MpRouter.goBranch('orders')),
          ],
        ),
        onEnter: MpState.set('entered', true),
      ),
      MpRoute(
        name: 'orders',
        branch: 'orders',
        path: '/orders',
        restorable: true,
        screen: () => MpColumn(
          children: [
            MpText('Orders {{route.branchIndex}}'),
            MpButton(label: 'Home tab', onPressed: MpRouter.goBranch('home')),
          ],
        ),
      ),
      MpRoute(
        name: 'detail',
        path: '/item/:id',
        restorable: true,
        parameters: const {
          'id': MpRouteParam.integer(required: true, safe: true),
        },
        results: const {'saved': MpRouteParam.boolean()},
        transition: const MpRouteTransition.slideLeft(),
        screen: () => MpColumn(
          children: [
            MpText('Item {{route.path.id}}, count={{state.local.qty}}'),
            MpButton(
              label: 'Change',
              onPressed: MpAction.sequence([
                MpState.set('local.qty', 2),
                MpNamespace.branch(
                  'home',
                ).field<String>('filter', initialValue: '').set('active'),
              ]),
            ),
            MpButton(label: 'Reselect', onPressed: MpRouter.goBranch('home')),
            MpButton(
              label: 'Again',
              onPressed: MpRouter.pushNamed(
                'detail',
                pathParameters: {'id': 13},
              ),
            ),
            MpButton(label: 'Browse', onPressed: MpRouter.goBranch('orders')),
            MpButton(
              label: 'Done',
              onPressed: MpRouter.pop(result: {'saved': true}),
            ),
          ],
        ),
      ),
      MpRoute(
        name: 'edit',
        path: '/edit',
        onExit: const MpExitGuard.confirmIf(
          condition: '{{state.local.dirty}}',
          title: 'Exit?',
          message: 'Discard edits?',
        ),
        screen: () => MpColumn(
          children: [
            MpButton(
              label: 'Dirty',
              onPressed: MpState.set('local.dirty', true),
            ),
            MpButton(label: 'Close', onPressed: MpRouter.pop()),
          ],
        ),
      ),
      MpRoute(
        name: 'checkout',
        path: '/checkout',
        guard: const MpRouteGuard.authenticated(
          redirect: '/login',
          resumeAfterLogin: true,
        ),
        screen: () => MpText('Protected'),
      ),
      MpRoute(name: 'login', path: '/login', screen: () => MpText('Sign in')),
    ],
  ).buildScreensJson();

  @override
  Future<MiniProgramManifest> loadManifest(String id) async =>
      MiniProgramManifest(
        id: id,
        version: '2.0.0',
        entry: 'home',
        contractVersion: '1.0.0',
        sdkVersionRange: const SdkVersionRange(value: '>=2.0.0 <3.0.0'),
        screenSchemaVersion: 2,
        requiredCapabilities: const [],
      );
  @override
  Future<Map<String, dynamic>> loadScreen({
    required String miniProgramId,
    required String version,
    required String screenId,
  }) async => screens[screenId]!;
}

Future<void> _open(
  WidgetTester tester, {
  MiniProgramRoutingPolicy? routing,
  _Auth? auth,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MiniProgramHost(
        miniProgramId: 'test_routes',
        sdkVersion: '2.0.0',
        source: _Source(),
        hostBridge: _Bridge(),
        authController: auth,
        capabilityRegistry: CapabilityRegistry(const []),
        routing: routing,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

class _PrefetchSource extends _Source {
  final requests = <String>[];
  final gate = Completer<void>();
  bool pause = false;
  @override
  Future<MiniProgramManifest> loadManifest(String id) async {
    const rule = wire.MiniProgramCacheRule(
      mode: wire.MiniProgramCacheMode.cacheFirst,
    );
    return (await super.loadManifest(id)).copyWith(
      cachePolicy: const wire.MiniProgramCachePolicy(
        manifest: rule,
        entryScreen: rule,
      ),
    );
  }

  @override
  Future<Map<String, dynamic>> loadScreen({
    required String miniProgramId,
    required String version,
    required String screenId,
  }) async {
    requests.add(screenId);
    if (pause && screenId == 'orders') {
      await gate.future;
    }
    return screens[screenId]!;
  }
}

void main() {
  testWidgets(
    'immutable paging advances the prefetch window without refetching',
    (tester) async {
      final source = _PrefetchSource();
      await tester.pumpWidget(
        MaterialApp(
          home: MiniProgramHost(
            miniProgramId: 'test_routes',
            sdkVersion: '2.0.0',
            source: source,
            hostBridge: _Bridge(),
            capabilityRegistry: CapabilityRegistry([]),
            launchPolicy: const MiniProgramLaunchPolicy(
              prefetchLimit: 1,
              immutableScreens: true,
              prefetchOnNavigation: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(source.requests, ['home', 'orders']);
      await _tap(tester, 'Browse');
      expect(source.requests, ['home', 'orders', 'detail']);
    },
  );
  testWidgets(
    'prefetch obeys host limits and warm navigation does not wait for refresh',
    (tester) async {
      final source = _PrefetchSource();
      final metrics = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: MiniProgramHost(
            miniProgramId: 'test_routes',
            sdkVersion: '2.0.0',
            source: source,
            hostBridge: _Bridge(),
            capabilityRegistry: CapabilityRegistry([]),
            launchPolicy: MiniProgramLaunchPolicy(
              priorityRoutes: ['checkout', 'orders'],
              prefetchLimit: 1,
              onMetric: (name, elapsed) => metrics.add(name),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(source.requests, ['home', 'orders']);
      source.pause = true;
      await _tap(tester, 'Browse');
      expect(find.text('Orders 1'), findsOneWidget);
      expect(
        metrics,
        containsAll([
          'launchMiss',
          'firstFrame',
          'prefetched',
          'routeHit',
          'routeReady',
          'routeFrame',
        ]),
      );
      source.gate.complete();
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'named navigation, route state, branch history and stale result clearing',
    (tester) async {
      await _open(tester);
      expect(find.text('Entered true'), findsOneWidget);
      await _tap(tester, 'Details');
      await _tap(tester, 'Change');
      await _tap(tester, 'Again');
      expect(find.text('Item 13, count='), findsOneWidget);
      await _back(tester);
      expect(find.text('Item 12, count=2'), findsOneWidget);
      await _tap(tester, 'Browse');
      expect(find.text('Orders 1'), findsOneWidget);
      await _tap(tester, 'Home tab');
      expect(find.text('Item 12, count=2'), findsOneWidget);
      await _tap(tester, 'Done');
      expect(find.text('Home 0 / true'), findsOneWidget);
      expect(find.text('Branch active'), findsOneWidget);
      await _tap(tester, 'Details');
      await _back(tester);
      expect(find.text('Home 0 / '), findsOneWidget);
      await _back(tester);
      expect(find.text('Orders 1'), findsOneWidget);
    },
  );
  testWidgets('returning to branch root releases its namespace', (
    tester,
  ) async {
    await _open(tester);
    await _tap(tester, 'Details');
    await _tap(tester, 'Change');
    await _tap(tester, 'Reselect');
    expect(find.text('Branch '), findsOneWidget);
  });
  testWidgets('guard redirects to login and authenticated resume replaces it', (
    tester,
  ) async {
    final auth = _Auth();
    addTearDown(auth.dispose);
    await _open(tester, auth: auth);
    await _tap(tester, 'Checkout');
    expect(find.text('Sign in'), findsOneWidget);
    auth.signIn();
    await tester.pumpAndSettle();
    expect(find.text('Protected'), findsOneWidget);
    await _back(tester);
    expect(find.text('Home 0 / '), findsOneWidget);
  });
  testWidgets('exit confirmation handles Android Back and router pop', (
    tester,
  ) async {
    await _open(tester);
    await _tap(tester, 'Edit');
    await _tap(tester, 'Dirty');
    await _back(tester);
    await _tap(tester, 'Cancel');
    await _tap(tester, 'Close');
    await _tap(tester, 'Discard');
    expect(find.text('Home 0 / '), findsOneWidget);
  });
  testWidgets('host opt-in location restoration and request approval', (
    tester,
  ) async {
    final requests = ValueNotifier<String?>(null);
    addTearDown(requests.dispose);
    final saved = <String, String?>{};
    final routing = MiniProgramRoutingPolicy(
      allowLocation: (_, location) => location != '/orders',
      initialLocation: '/item/42',
      locationRequests: requests,
      restorableRoutes: const {
        'detail': {'id'},
      },
      saveLocation: (key, value) => saved[key] = value,
    );
    await _open(tester, routing: routing);
    expect(find.text('Item 42, count='), findsOneWidget);
    expect(saved.values.single, '/item/42');
    requests.value = '/orders';
    await tester.pumpAndSettle();
    expect(find.text('Item 42, count='), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await _open(
      tester,
      routing: MiniProgramRoutingPolicy(
        allowLocation: (_, _) => true,
        readLocation: (key) => saved[key],
        restorableRoutes: const {
          'detail': {'id'},
        },
      ),
    );
    expect(find.text('Item 42, count='), findsOneWidget);
  });
}
