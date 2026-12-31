part of '../mp_screen_renderer_test.dart';

void _mpGestureTransformTests() {
  Map<String, dynamic> screen(MpNode root) => _jsonMap(
    MpProgram(
      screens: {'coupon_home': () => root},
    ).buildScreensJson()['coupon_home']!,
  );

  testWidgets(
    'gesture offers long press and a named swipe action without blocking vertical scroll',
    (tester) async {
      final backend = MiniProgramBackendStore();
      final state = MpStateManager();
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _scopedApp(
          backendStore: backend,
          stateManager: state,
          screenJson: screen(
            MpColumn(
              children: [
                MpGesture(
                  onLongPress: MpState.set('held', true),
                  onSwipeLeft: MpState.set('swipe', '{{gesture.direction}}'),
                  swipeLeftLabel: 'Remove dish',
                  child: MpContainer(height: 120, child: MpText('Cart item')),
                ),
                MpSizedBox(height: 1400),
              ],
            ),
          ),
        ),
      );
      final item = find.text('Cart item');
      await tester.longPress(item);
      expect(state.get<bool>('held'), isTrue);

      final itemSemantics = find.semantics.byLabel('Cart item');
      final node = itemSemantics.evaluate().single;
      final actions = node.getSemanticsData().customSemanticsActionIds!;
      final id = actions.single;
      expect(CustomSemanticsAction.getAction(id)?.label, 'Remove dish');
      state.remove('held');
      tester.semantics.longPress(itemSemantics);
      expect(state.get<bool>('held'), isTrue);
      tester.semantics.performAction(
        itemSemantics,
        SemanticsAction.customAction,
        args: id,
      );
      expect(state.get<String>('swipe'), 'left');
      state.remove('swipe');

      final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
      await tester.dragFrom(
        tester.getTopLeft(item) + const Offset(200, 90),
        const Offset(0, -160),
      );
      await tester.pumpAndSettle();
      expect(scroll.position.pixels, greaterThan(0));
      expect(state.get<String>('swipe'), isNull);
      semantics.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
      state.dispose();
      backend.dispose();
    },
  );

  testWidgets(
    'drag previews a transform, cancels cleanly, and dispatches one action per release',
    (tester) async {
      final backend = MiniProgramBackendStore();
      final state = MpStateManager();
      await tester.pumpWidget(
        _scopedApp(
          backendStore: backend,
          stateManager: state,
          screenJson: screen(
            MpGesture(
              onSwipeLeft: MpState.set('swipe', '{{gesture.delta}}'),
              onSwipeRight: MpState.set('right', true),
              onDragEnd: MpState.set('drag', '{{gesture.delta}}'),
              child: MpTransform(
                translateX: '{{gesture.delta}}',
                child: MpContainer(height: 130, child: MpText('Drag tile')),
              ),
            ),
          ),
        ),
      );
      final tile = find.text('Drag tile');
      final origin = tester.getTopLeft(tile);
      final center = tester.getCenter(tile);
      final gesture = await tester.startGesture(center);
      await gesture.moveBy(const Offset(-30, 0));
      await gesture.moveBy(const Offset(-75, 0));
      await tester.pump();
      expect(tester.getTopLeft(tile).dx, lessThan(origin.dx - 60));
      expect(state.get<num>('swipe'), isNull);
      await gesture.cancel();
      await tester.pump();
      expect(tester.getTopLeft(tile), origin);
      expect(state.get<num>('drag'), isNull);

      await tester.dragFrom(center, const Offset(-150, 0));
      await tester.pump();
      expect(state.get<num>('swipe'), lessThan(-64));
      expect(state.get<num>('drag'), isNull);
      expect(tester.getTopLeft(tile), origin);

      await tester.dragFrom(center, const Offset(55, 0));
      await tester.pump();
      expect(state.get<num>('drag'), inInclusiveRange(1, 63));
      expect(state.get<bool>('right'), isNull);
      await tester.dragFrom(center, const Offset(150, 0));
      await tester.pump();
      expect(state.get<bool>('right'), isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
      state.dispose();
      backend.dispose();
    },
  );

  testWidgets(
    'transform updates from state and preserves layout and hit testing',
    (tester) async {
      final backend = MiniProgramBackendStore();
      final state = MpStateManager()..set('x', 0);
      await tester.pumpWidget(
        _scopedApp(
          backendStore: backend,
          stateManager: state,
          screenJson: screen(
            MpContainer(
              height: 160,
              child: MpCenter(
                child: MpTransform(
                  translateX: '{{state.x}}',
                  scale: 1.5,
                  rotationDegrees: 45,
                  child: MpTap(
                    semanticLabel: 'Transformed control',
                    action: MpState.set('tapped', true),
                    child: MpContainer(
                      width: 120,
                      height: 60,
                      child: MpText('Tile'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final body = find.text('Tile');
      final initial = tester.getCenter(body);
      final size = tester.getSize(body);
      state.set('x', 24);
      await tester.pump();
      expect(tester.getCenter(body).dx, closeTo(initial.dx + 24, 0.01));
      expect(tester.getSize(body), size);
      await tester.tap(body);
      expect(state.get<bool>('tapped'), isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
      state.dispose();
      backend.dispose();
    },
  );

  test('validator rejects malformed gesture actions and transforms', () {
    final child = MpText('Child');
    for (final invalid in [
      MpNode('gesture', children: [child]),
      MpNode(
        'gesture',
        props: {'dragAxis': 'vertical', 'onSwipeLeft': MpState.set('x', 1)},
        children: [child],
      ),
      MpNode(
        'gesture',
        props: {
          'onLongPress': {'type': 'unknown'},
        },
        children: [child],
      ),
      MpNode('transform', props: {'scale': 0}, children: [child]),
      MpNode(
        'transform',
        props: {'rotationDegrees': 'turn'},
        children: [child],
      ),
    ]) {
      expect(
        () => const MpScreenValidator().validate(
          screen(invalid),
          expectedScreenId: 'coupon_home',
        ),
        throwsA(isA<MiniProgramRenderException>()),
      );
    }
  });
}
