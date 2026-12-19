import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_program_sdk/mini_program_sdk.dart';

void main() {
  group('MiniProgram auth models and store', () {
    test('session JSON/storage round trip redacts binding data', () async {
      final session = _session();
      final decoded = MiniProgramAuthSession.fromJson(session.toJson());
      expect(decoded.miniProgramId, 'coupon');
      expect(decoded.user.uid, 'user-1');
      expect(decoded.idToken, 'id-token');

      final binding = decoded.toBindingData();
      expect(binding.toString(), isNot(contains('id-token')));
      expect(binding.toString(), isNot(contains('refresh-token')));

      final store = InMemoryMiniProgramAuthStore();
      await store.write('coupon', decoded);
      expect((await store.read('coupon'))?.user.email, 'user@example.com');
      await store.delete('coupon');
      expect(await store.read('coupon'), isNull);
    });
  });

  test('disposed controller cannot restore an in-flight session', () async {
    final store = InMemoryMiniProgramAuthStore();
    await store.write('coupon', _session());
    final c = MiniProgramAuthController(store: store, clock: _fixedNow);
    final response = Completer<MiniProgramBackendResult>();
    final sent = Completer<void>();
    final pending = c.refresh(
      miniProgramId: 'coupon',
      connector: _AuthConnector((_) {
        sent.complete();
        return response.future;
      }),
    );
    await sent.future;
    c.dispose();
    response.complete(_authResult(idToken: 'late'));
    expect((await pending).success, isFalse);
    expect((await store.read('coupon'))?.idToken, 'id-token');
    expect(c.session('coupon'), isNull);
  });
  group('MiniProgramAuthController', () {
    for (final fail in [true, false]) {
      test(
        'sign-out supersedes shared pending refresh (failure $fail)',
        () async {
          final store = InMemoryMiniProgramAuthStore();
          await store.write('coupon', _session());
          final controller = MiniProgramAuthController(
            store: store,
            clock: _fixedNow,
          );
          await controller.restore(miniProgramId: 'coupon', connector: null);
          final response = Completer<MiniProgramBackendResult>();
          var requests = 0;
          final connector = _AuthConnector((_) {
            requests++;
            return response.future;
          });
          final first = controller.refresh(
            miniProgramId: 'coupon',
            connector: connector,
          );
          final second = controller.refresh(
            miniProgramId: 'coupon',
            connector: connector,
          );
          await Future<void>.delayed(Duration.zero);
          await controller.signOut(miniProgramId: 'coupon', connector: null);
          response.complete(
            fail
                ? MiniProgramBackendResult.failed(statusCode: 401)
                : _authResult(),
          );
          await Future.wait([first, second]);
          expect(controller.snapshot('coupon').signedOut, isTrue);
          expect(controller.session('coupon'), isNull);
          expect(await store.read('coupon'), isNull);
          expect(requests, 1);
        },
      );
    }

    test(
      'offline, timeout and 503 preserve expired session for retry',
      () async {
        final store = InMemoryMiniProgramAuthStore();
        await store.write('coupon', _session(expiresAtUtc: _fixedNow()));
        final controller = MiniProgramAuthController(
          store: store,
          clock: _fixedNow,
        );
        for (final connector in [
          null,
          _AuthConnector((_) => throw TimeoutException('expired')),
          _AuthConnector(
            (_) => MiniProgramBackendResult.failed(statusCode: 503),
          ),
        ]) {
          final result = await controller.restore(
            miniProgramId: 'coupon',
            connector: connector,
          );
          expect(result.snapshot.status.name, 'temporarilyUnavailable');
          expect(result.toJson()['retryable'], true);
          expect(result.snapshot.authenticated, false);
          expect(await store.read('coupon'), isNotNull);
          final unsigned = await controller.authorizeRequest(
            request: const MiniProgramBackendRequest(
              miniProgramId: 'coupon',
              endpoint: 'profile',
            ),
            connector: connector,
          );
          expect(unsigned.headers['authorization'], isNull);
        }
        final result = await controller.refresh(
          miniProgramId: 'coupon',
          connector: _AuthConnector((_) => _authResult(idToken: 'fresh')),
        );
        expect(result.success, true);
        expect(controller.session('coupon')?.idToken, 'fresh');
      },
    );

    test('new sign-in wins a race against a revoked refresh', () async {
      final store = InMemoryMiniProgramAuthStore();
      await store.write('coupon', _session());
      final controller = MiniProgramAuthController(
        store: store,
        clock: _fixedNow,
      );
      await controller.restore(miniProgramId: 'coupon', connector: null);
      final response = Completer<MiniProgramBackendResult>();
      final pending = controller.refresh(
        miniProgramId: 'coupon',
        connector: _AuthConnector((_) => response.future),
      );
      await Future<void>.delayed(Duration.zero);
      await controller.signInEmail(
        miniProgramId: 'coupon',
        connector: _AuthConnector((_) => _authResult(idToken: 'second')),
        email: 'new@example.com',
        password: 'password',
      );
      response.complete(MiniProgramBackendResult.failed(statusCode: 401));
      expect((await pending).success, isFalse);
      expect(controller.snapshot('coupon').authenticated, isTrue);
      expect(controller.session('coupon')?.idToken, 'second');
      expect((await store.read('coupon'))?.idToken, 'second');
    });

    test('logout waits for a started storage write and deletes it', () async {
      final store = _DelayedStore();
      final controller = MiniProgramAuthController(
        store: store,
        clock: _fixedNow,
      );
      final pending = controller.signInEmail(
        miniProgramId: 'coupon',
        connector: _AuthConnector((_) => _authResult()),
        email: 'new@example.com',
        password: 'password',
      );
      await store.started.future;
      final logout = controller.signOut(
        miniProgramId: 'coupon',
        connector: null,
      );
      expect(controller.snapshot('coupon').signedOut, isTrue);
      store.release.complete();
      expect((await pending).success, isFalse);
      await logout;
      expect(controller.snapshot('coupon').signedOut, isTrue);
      expect(controller.session('coupon'), isNull);
      expect(await store.read('coupon'), isNull);
    });

    test('sign-in success stores a session', () async {
      final store = InMemoryMiniProgramAuthStore();
      final controller = MiniProgramAuthController(
        store: store,
        clock: _fixedNow,
      );
      final connector = _AuthConnector((request) {
        expect(request.endpoint, 'auth/email/sign-in');
        expect(request.body['email'], 'user@example.com');
        expect(request.body['password'], 'secret123');
        return _authResult();
      });

      final result = await controller.signInEmail(
        miniProgramId: 'coupon',
        connector: connector,
        email: ' user@example.com ',
        password: 'secret123',
      );

      expect(result.success, isTrue);
      expect(controller.snapshot('coupon').authenticated, isTrue);
      expect((await store.read('coupon'))?.idToken, 'id-token');
      expect(result.toJson().toString(), isNot(contains('id-token')));
    });

    test('sign-up success stores a session', () async {
      final controller = MiniProgramAuthController(
        store: InMemoryMiniProgramAuthStore(),
        clock: _fixedNow,
      );
      final connector = _AuthConnector((request) {
        expect(request.endpoint, 'auth/email/sign-up');
        return _authResult();
      });

      final result = await controller.signUpEmail(
        miniProgramId: 'coupon',
        connector: connector,
        email: 'user@example.com',
        password: 'secret123',
      );

      expect(result.success, isTrue);
      expect(controller.session('coupon')?.refreshToken, 'refresh-token');
    });

    test('invalid auth response does not write storage', () async {
      final store = InMemoryMiniProgramAuthStore();
      final controller = MiniProgramAuthController(
        store: store,
        clock: _fixedNow,
      );
      final connector = _AuthConnector(
        (_) => MiniProgramBackendResult.success(
          endpoint: 'auth/email/sign-in',
          method: 'POST',
          data: const <String, dynamic>{'authenticated': true},
        ),
      );

      final result = await controller.signInEmail(
        miniProgramId: 'coupon',
        connector: connector,
        email: 'user@example.com',
        password: 'secret123',
      );

      expect(result.success, isFalse);
      expect(result.errorCode, 'invalid_auth_response');
      expect(await store.read('coupon'), isNull);
    });

    test('restore loads cached session', () async {
      final store = InMemoryMiniProgramAuthStore();
      await store.write('coupon', _session());
      final controller = MiniProgramAuthController(
        store: store,
        clock: _fixedNow,
      );

      final result = await controller.restore(
        miniProgramId: 'coupon',
        connector: null,
      );

      expect(result.success, isTrue);
      expect(controller.snapshot('coupon').authenticated, isTrue);
      expect(controller.session('coupon')?.idToken, 'id-token');
    });

    test('expired restore refreshes session', () async {
      final store = InMemoryMiniProgramAuthStore();
      await store.write(
        'coupon',
        _session(
          expiresAtUtc: _fixedNow().subtract(const Duration(minutes: 1)),
        ),
      );
      final controller = MiniProgramAuthController(
        store: store,
        clock: _fixedNow,
      );
      final connector = _AuthConnector((request) {
        expect(request.endpoint, 'auth/refresh');
        expect(request.body['refreshToken'], 'refresh-token');
        return _authResult(idToken: 'new-id-token');
      });

      final result = await controller.restore(
        miniProgramId: 'coupon',
        connector: connector,
      );

      expect(result.success, isTrue);
      expect((await store.read('coupon'))?.idToken, 'new-id-token');
    });

    test('failed refresh clears expired cache', () async {
      final store = InMemoryMiniProgramAuthStore();
      await store.write(
        'coupon',
        _session(
          expiresAtUtc: _fixedNow().subtract(const Duration(minutes: 1)),
        ),
      );
      final controller = MiniProgramAuthController(
        store: store,
        clock: _fixedNow,
      );
      final connector = _AuthConnector(
        (_) => MiniProgramBackendResult.failed(
          statusCode: 401,
          message: 'refresh failed',
          errorCode: 'auth_refresh_failed',
        ),
      );

      final result = await controller.restore(
        miniProgramId: 'coupon',
        connector: connector,
      );

      expect(result.success, isFalse);
      expect(await store.read('coupon'), isNull);
      expect(controller.snapshot('coupon').hasError, isTrue);
    });

    test('sign-out clears cache even when backend fails', () async {
      final store = InMemoryMiniProgramAuthStore();
      await store.write('coupon', _session());
      final controller = MiniProgramAuthController(
        store: store,
        clock: _fixedNow,
      );
      await controller.restore(miniProgramId: 'coupon', connector: null);
      final connector = _AuthConnector(
        (_) => MiniProgramBackendResult.failed(statusCode: 500),
      );

      final result = await controller.signOut(
        miniProgramId: 'coupon',
        connector: connector,
      );

      expect(result.success, isTrue);
      expect(await store.read('coupon'), isNull);
      expect(controller.snapshot('coupon').signedOut, isTrue);
    });

    test('authorizes backend requests only when a session exists', () async {
      final controller = MiniProgramAuthController(
        store: InMemoryMiniProgramAuthStore(),
        clock: _fixedNow,
      );
      final request = const MiniProgramBackendRequest(
        miniProgramId: 'coupon',
        endpoint: 'profile',
      );

      final unsigned = await controller.authorizeRequest(
        request: request,
        connector: null,
      );
      expect(unsigned.headers['authorization'], isNull);

      await controller.signInEmail(
        miniProgramId: 'coupon',
        connector: _AuthConnector((_) => _authResult()),
        email: 'user@example.com',
        password: 'secret123',
      );
      final signed = await controller.authorizeRequest(
        request: request,
        connector: null,
      );
      expect(signed.headers['authorization'], 'Bearer id-token');
    });
  });

  group('MiniProgram email auth sheet', () {
    testWidgets('validates input and stores successful session', (
      tester,
    ) async {
      final controller = MiniProgramAuthController(
        store: InMemoryMiniProgramAuthStore(),
        clock: _fixedNow,
      );
      final connector = _AuthConnector((request) {
        expect(request.endpoint, 'auth/email/sign-in');
        return _authResult();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return FilledButton(
                onPressed: () {
                  showMiniProgramEmailAuthSheet(
                    context: context,
                    controller: controller,
                    connector: connector,
                    miniProgramId: 'coupon',
                  );
                },
                child: const Text('Open auth'),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Open auth'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Show password'), findsOneWidget);
      var passwordField = tester.widget<EditableText>(
        find.byType(EditableText).at(1),
      );
      expect(passwordField.obscureText, isTrue);
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      passwordField = tester.widget<EditableText>(
        find.byType(EditableText).at(1),
      );
      expect(passwordField.obscureText, isFalse);
      expect(find.byTooltip('Hide password'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('Email is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'user@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();

      expect(controller.snapshot('coupon').authenticated, isTrue);
      expect(controller.session('coupon')?.idToken, 'id-token');
    });

    testWidgets('remains scrollable above a compact keyboard viewport', (
      tester,
    ) async {
      final controller = MiniProgramAuthController(
        store: InMemoryMiniProgramAuthStore(),
        clock: _fixedNow,
      );
      await tester.binding.setSurfaceSize(const Size(320, 480));
      tester.view.viewInsets = const FakeViewPadding(bottom: 240);
      addTearDown(() async {
        tester.view.resetViewInsets();
        await tester.binding.setSurfaceSize(null);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => FilledButton(
              onPressed: () => showMiniProgramEmailAuthSheet(
                context: context,
                controller: controller,
                connector: _AuthConnector((_) => _authResult()),
                miniProgramId: 'coupon',
              ),
              child: const Text('Open auth'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open auth'));
      await tester.pumpAndSettle();

      expect(find.byType(SingleChildScrollView), findsWidgets);
      await tester.ensureVisible(find.byType(TextFormField).at(1));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });
}

DateTime _fixedNow() => DateTime.utc(2026, 5, 25, 12);

MiniProgramAuthSession _session({DateTime? expiresAtUtc}) {
  return MiniProgramAuthSession(
    miniProgramId: 'coupon',
    user: const MiniProgramAuthUser(uid: 'user-1', email: 'user@example.com'),
    idToken: 'id-token',
    refreshToken: 'refresh-token',
    expiresAtUtc: expiresAtUtc ?? _fixedNow().add(const Duration(hours: 1)),
  );
}

MiniProgramBackendResult _authResult({String idToken = 'id-token'}) {
  return MiniProgramBackendResult.success(
    endpoint: 'auth/email/sign-in',
    method: 'POST',
    statusCode: 200,
    data: <String, dynamic>{
      'authenticated': true,
      'user': <String, dynamic>{'uid': 'user-1', 'email': 'user@example.com'},
      'idToken': idToken,
      'refreshToken': 'refresh-token',
      'expiresIn': 3600,
    },
  );
}

class _AuthConnector implements MiniProgramBackendConnector {
  const _AuthConnector(this.handler);

  final FutureOr<MiniProgramBackendResult> Function(
    MiniProgramBackendRequest request,
  )
  handler;

  @override
  Future<MiniProgramBackendResult> call(
    MiniProgramBackendRequest request,
  ) async {
    return handler(request);
  }
}

class _DelayedStore extends InMemoryMiniProgramAuthStore {
  final started = Completer<void>();
  final release = Completer<void>();

  @override
  Future<void> write(
    String miniProgramId,
    MiniProgramAuthSession session,
  ) async {
    started.complete();
    await release.future;
    await super.write(miniProgramId, session);
  }
}
