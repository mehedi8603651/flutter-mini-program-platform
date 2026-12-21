import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_program_contracts/mini_program_contracts.dart'
    hide MiniProgramCachePolicy;
import 'package:mini_program_sdk/mini_program_sdk.dart';

import '../../../mini_programs/food_order/mp/program.dart';
import '../../../mini_programs/food_order/tool/mock_api.dart';

class _Bridge implements HostBridge {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Connector implements MiniProgramBackendConnector {
  final shop = FoodShop(true);
  @override
  Future<MiniProgramBackendResult> call(
    MiniProgramBackendRequest request,
  ) async {
    try {
      return MiniProgramBackendResult.success(
        data: shop.handle(
          request.method,
          Uri.parse('/${request.endpoint}'),
          request.body,
        ),
      );
    } on int catch (status) {
      return MiniProgramBackendResult.failed(
        message: 'Demo error',
        statusCode: status,
      );
    }
  }
}

void main() {
  testWidgets(
    'Food Order renders on a narrow screen with larger text and retries the same draft',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final connector = _Connector();
      final store = MiniProgramBackendStore();
      final state = MpStateManager();
      final screens = miniProgram.buildScreensJson();
      const manifest = MiniProgramManifest(
        id: 'food_order',
        version: '1.0.0',
        entry: 'food_order_home',
        contractVersion: '1.0.0',
        sdkVersionRange: SdkVersionRange(value: '>=1.0.0 <2.0.0'),
        requiredCapabilities: [],
        screenFormat: MiniProgramScreenFormats.mp,
        screenSchemaVersion: 1,
      );
      Future<void> open(String screen, [Json params = const {}]) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: MediaQuery(
                data: const MediaQueryData(
                  size: Size(320, 568),
                  textScaler: TextScaler.linear(1.5),
                ),
                child: MiniProgramSdkScope(
                  key: ValueKey(screen),
                  miniProgramId: manifest.id,
                  hostBridge: _Bridge(),
                  capabilityRegistry: CapabilityRegistry(const []),
                  backendConnector: connector,
                  backendStore: store,
                  stateManager: state,
                  cachePolicy: const MiniProgramCachePolicy(),
                  cacheManager: MiniProgramCacheManager.inMemory(),
                  routeParams: params,
                  featureFlagEvaluator: const AllowAllFeatureFlagEvaluator(),
                  logger: const DebugPrintSdkLogger(),
                  openMiniProgramScreen: (_, _) async =>
                      throw StateError('unexpected push'),
                  resetMiniProgramStack: (_, _) async =>
                      throw StateError('unexpected reset'),
                  replaceMiniProgramScreen: (_, _) async =>
                      throw StateError('unexpected replace'),
                  popMiniProgramScreen: (_, _) async =>
                      throw StateError('unexpected pop'),
                  popToMiniProgramRoot: (_, _) async =>
                      throw StateError('unexpected pop'),
                  popToMiniProgramScreen: (_, _) async =>
                      throw StateError('unexpected pop'),
                  child: Builder(
                    builder: (context) => const MpScreenRenderer().render(
                      MiniProgramRenderRequest(
                        context: context,
                        manifest: manifest,
                        screenId: screen,
                        screenJson: jsonDecode(jsonEncode(screens[screen])),
                        logger: const DebugPrintSdkLogger(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      Future<void> tap(String text) async {
        final target = find.text(text);
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await open('food_order_home');
      expect(find.text('Chicken biryani'), findsOneWidget);
      await tap('Load more');
      expect(find.text('Mango lassi'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'tea');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.text('Milk tea'), findsOneWidget);
      await open('drinks');
      expect(find.text('Mango lassi'), findsOneWidget);
      await open('details', <String, dynamic>{
        'path': <String, dynamic>{'id': menu['biryani']!['id']},
      });
      await tap('Add to cart');
      expect(find.text('Cart (1)'), findsOneWidget);
      await open('food_order_cart');
      await tap('+');
      expect(find.text('Total ৳520.00'), findsOneWidget);
      await tap('−');
      await open('checkout');
      expect(find.text('Total ৳260.00'), findsOneWidget);
      await open('receipt', <String, dynamic>{
        'extra': <String, dynamic>{'draftId': connector.shop.draft},
      });
      await tap('Retry');
      expect(find.text('Order #1'), findsOneWidget);
      await open('status');
      expect(find.text('Confirmed'), findsOneWidget);
      await open('food_order_home');
      expect(find.text('Cart (0)'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      store.dispose();
      state.dispose();
    },
  );
}
