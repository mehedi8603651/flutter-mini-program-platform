part of '../mp_screen_renderer_test.dart';

void _mpDesignSystemTests() {
  testWidgets('design metrics inherit through nested theme scopes', (
    tester,
  ) async {
    final backend = MiniProgramBackendStore();
    final screen = _jsonMap(
      MpProgram(
        screens: {
          'coupon_home': () => MpNode(
            'theme',
            props: {
              'colors': {'primary': '#193D8C'},
              'spacing': {'controlHorizontal': 24},
              'radii': {'control': 21},
            },
            children: [
              MpNode(
                'theme',
                props: {
                  'spacing': {'controlVertical': 14},
                },
                children: [
                  Mp.primaryButton(
                    label: 'Themed button',
                    action: Mp.state.set('tap', true),
                  ),
                ],
              ),
            ],
          ),
        },
      ).buildScreensJson()['coupon_home']!,
    );
    await tester.pumpWidget(
      _scopedApp(backendStore: backend, screenJson: screen),
    );

    final face = tester.widget<DecoratedBox>(
      find.ancestor(
        of: find.text('Themed button'),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).color ==
                  const Color(0xFF193D8C),
        ),
      ),
    );
    expect(
      (face.decoration as BoxDecoration).borderRadius,
      BorderRadius.circular(21),
    );
    expect(
      (face.child as Padding).padding,
      const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    backend.dispose();
  });

  testWidgets(
    'decoration resolves theme colors and keeps shadows outside clipping',
    (tester) async {
      final backend = MiniProgramBackendStore();
      final screen = _jsonMap(
        MpProgram(
          screens: {
            'coupon_home': () => Mp.theme(
              colors: {'heroInk': '#193D8C', 'heroLight': '#61D6C3'},
              child: Mp.container(
                borderRadius: 22,
                gradient: const MpLinearGradient(
                  colors: ['heroInk', 'heroLight'],
                  direction: MpGradientDirection.horizontal,
                ),
                shadows: const [MpBoxShadow(blurRadius: 12, offsetY: 5)],
                clip: true,
                child: Mp.text('Gradient surface'),
              ),
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );
      await tester.pumpWidget(
        _scopedApp(backendStore: backend, screenJson: screen),
      );
      final face = tester.widget<DecoratedBox>(
        find.ancestor(
          of: find.text('Gradient surface'),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is DecoratedBox &&
                widget.decoration is BoxDecoration &&
                (widget.decoration as BoxDecoration).gradient != null,
          ),
        ),
      );
      final decoration = face.decoration as BoxDecoration;
      expect((decoration.gradient as LinearGradient).colors, [
        const Color(0xFF193D8C),
        const Color(0xFF61D6C3),
      ]);
      expect(decoration.boxShadow!.single.blurRadius, 12);
      expect(decoration.boxShadow!.single.offset, const Offset(0, 5));
      expect((face.child as ClipRRect).borderRadius, BorderRadius.circular(22));
      await tester.pumpWidget(const SizedBox.shrink());
      backend.dispose();
    },
  );

  testWidgets('tabs select and buttons enable from the same state binding', (
    tester,
  ) async {
    final backend = MiniProgramBackendStore();
    final state = MpStateManager()
      ..set('tab', 0)
      ..set('ready', false);
    final screen = _jsonMap(
      MpProgram(
        screens: {
          'coupon_home': () => Mp.theme(
            colors: {'navigationIndicator': '#B9F2DF'},
            child: Mp.column(
              children: [
                Mp.tabBar(
                  selectedIndex: '{{state.tab}}',
                  items: [
                    MpTabItem(
                      label: 'Overview',
                      action: Mp.state.set('tab', 0),
                    ),
                    MpTabItem(
                      label: 'Settings',
                      action: Mp.state.patch({'tab': 1, 'ready': true}),
                    ),
                    MpTabItem(
                      label: 'Unavailable',
                      enabled: false,
                      action: Mp.state.set('tab', 2),
                    ),
                  ],
                ),
                Mp.button(
                  label: 'Save changes',
                  enabled: '{{state.ready}}',
                  action: Mp.state.set('saved', true),
                ),
              ],
            ),
          ),
        },
      ).buildScreensJson()['coupon_home']!,
    );
    await tester.pumpWidget(
      _scopedApp(
        backendStore: backend,
        stateManager: state,
        screenJson: screen,
      ),
    );

    await tester.tap(find.text('Save changes'));
    await tester.tap(find.text('Unavailable'));
    await tester.pumpAndSettle();
    expect(state.get<bool>('saved'), isNull);
    expect(state.get<int>('tab'), 0);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(state.get<int>('tab'), 1);
    final selected = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Settings'),
    );
    expect(
      selected.style!.backgroundColor!.resolve({}),
      const Color(0xFFB9F2DF),
    );
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(state.get<bool>('saved'), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    backend.dispose();
    state.dispose();
  });
}
