part of '../mp_screen_renderer_test.dart';

void _mpScrollMotionTests() {
  Map<String, dynamic> screen(MpNode root) => _jsonMap(
    MpProgram(
      screens: {'coupon_home': () => root},
    ).buildScreensJson()['coupon_home']!,
  );

  for (final inPage in [false, true]) {
    testWidgets(
      'large repeat and grid build visible rows only (page: $inPage)',
      (tester) async {
        final backend = MiniProgramBackendStore();
        final state = MpStateManager()
          ..set('rows', List.generate(500, (i) => i));
        final content = Mp.column(
          children: [
            Mp.text('Menu'),
            Mp.repeat(
              source: '{{state.rows}}',
              itemKeyPath: 'value',
              limit: 500,
              itemTemplate: Mp.container(
                height: 56,
                child: Mp.text('Row {{item.value}}'),
              ),
            ),
            Mp.grid(
              columns: 2,
              children: List.generate(
                100,
                (i) => Mp.container(height: 56, child: Mp.text('Card $i')),
              ),
            ),
          ],
        );
        await tester.pumpWidget(
          _scopedApp(
            backendStore: backend,
            stateManager: state,
            screenJson: screen(
              inPage
                  ? Mp.page(child: Mp.scrollView(child: content, paddingAll: 8))
                  : content,
            ),
          ),
        );
        expect(find.text('Row 0'), findsOneWidget);
        expect(find.text('Row 450'), findsNothing);
        expect(find.text('Card 99'), findsNothing);
        expect(find.byType(Scrollable), findsOneWidget);
        final position = tester
            .state<ScrollableState>(find.byType(Scrollable))
            .position;
        for (var i = 0; i < 3; i++) {
          position.jumpTo(position.maxScrollExtent);
          await tester.pumpAndSettle();
        }
        expect(find.text('Card 99'), findsOneWidget);
        state.set('rows', <int>[]);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        state.dispose();
        backend.dispose();
      },
    );
  }

  testWidgets(
    'one viewport pins the header and builds list and grid on demand',
    (tester) async {
      final backend = MiniProgramBackendStore();
      final state = MpStateManager()
        ..set('rows', List.generate(200, (i) => {'id': i, 'title': 'Dish $i'}));
      await tester.pumpWidget(
        _scopedApp(
          backendStore: backend,
          stateManager: state,
          screenJson: screen(
            Mp.scrollSections(
              scrollKey: 'menu',
              sections: [
                Mp.container(height: 180, child: Mp.text('Banner')),
                Mp.container(height: 48, child: Mp.text('Categories')),
                Mp.pinnedHeader(
                  child: Mp.container(
                    height: 48,
                    backgroundColor: '#FFFFFF',
                    child: Mp.text('Pinned categories'),
                  ),
                ),
                Mp.sliverList(
                  source: '{{state.rows}}',
                  itemKeyPath: 'id',
                  limit: 200,
                  itemTemplate: Mp.container(
                    height: 56,
                    child: Mp.text('{{item.title}}'),
                  ),
                ),
                Mp.sliverGrid(
                  source: '{{state.rows}}',
                  itemKeyPath: 'id',
                  itemExtent: 76,
                  itemTemplate: Mp.text('Grid {{item.id}}'),
                ),
              ],
            ),
          ),
        ),
      );
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
      final start = tester.getTopLeft(find.text('Pinned categories')).dy;
      expect(find.text('Dish 0'), findsOneWidget);
      expect(find.text('Dish 199'), findsNothing);
      expect(find.text('Grid 0'), findsNothing);

      scroll.position.jumpTo(11000);
      await tester.pumpAndSettle();
      final header = tester.getTopLeft(find.text('Pinned categories')).dy;
      expect(header, lessThan(start));
      expect(
        header,
        closeTo(tester.getTopLeft(find.byType(CustomScrollView)).dy, 1),
      );
      expect(find.text('Dish 199'), findsOneWidget);
      expect(find.text('Grid 0'), findsOneWidget);
      expect(find.text('Grid 99'), findsNothing);
      expect(
        tester
            .widget<CustomScrollView>(find.byType(CustomScrollView))
            .semanticChildCount,
        300,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      state.dispose();
      backend.dispose();
    },
  );

  testWidgets('a lazy row keeps the focused editor when its stable key moves', (
    tester,
  ) async {
    final backend = MiniProgramBackendStore();
    final rows = [
      {'id': 'alpha', 'name': 'Alpha'},
      {'id': 'beta', 'name': 'Beta'},
    ];
    final state = MpStateManager()..set('rows', rows);
    await tester.pumpWidget(
      _scopedApp(
        backendStore: backend,
        stateManager: state,
        screenJson: screen(
          Mp.scrollSections(
            scrollKey: 'rows',
            sections: [
              Mp.sliverList(
                source: '{{state.rows}}',
                itemKeyPath: 'id',
                itemTemplate: Mp.column(
                  children: [
                    Mp.text('{{item.name}}'),
                    Mp.stateTextField(stateKey: 'draft'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final editable = find.byType(EditableText);
    await tester.tap(editable.first);
    final focus = tester.widget<EditableText>(editable.first).focusNode;
    expect(focus.hasFocus, isTrue);
    state.set('rows', rows.reversed.toList());
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(editable.last).focusNode, same(focus));
    expect(focus.hasFocus, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    state.dispose();
    backend.dispose();
  });

  testWidgets('fade and size animate with state and snap with reduced motion', (
    tester,
  ) async {
    final backend = MiniProgramBackendStore();
    final state = MpStateManager()
      ..set('opacity', 1)
      ..set('show', true);
    final semantics = tester.ensureSemantics();
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(
      _scopedApp(
        backendStore: backend,
        stateManager: state,
        screenJson: screen(
          Mp.column(
            children: [
              Mp.animatedOpacity(
                opacity: '{{state.opacity}}',
                child: Mp.button(
                  label: 'Fade control',
                  action: Mp.state.set('clicked', true),
                ),
              ),
              Mp.animatedSize(
                child: Mp.condition(
                  condition: '{{state.show}}',
                  whenTrue: Mp.container(
                    height: 120,
                    child: Mp.text('Expandable content'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final opacity = find.byType(Opacity);
    final size = find.byType(AnimatedSize);
    final control = find.text('Fade control');
    state.batchUpdates(() {
      state.set('opacity', 0);
      state.set('show', false);
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.widget<Opacity>(opacity).opacity, closeTo(0.5, 0.05));
    expect(tester.getSize(size).height, closeTo(60, 5));
    expect(find.semantics.byLabel('Fade control'), findsNothing);
    await tester.tap(control, warnIfMissed: false);
    expect(state.get('clicked'), isNull);
    await tester.pumpAndSettle();

    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await tester.pump();
    state.batchUpdates(() {
      state.set('opacity', 1);
      state.set('show', true);
    });
    await tester.pump();
    expect(tester.widget<Opacity>(opacity).opacity, 1);
    expect(size, findsNothing);
    expect(tester.getSize(find.text('Expandable content')).height, 120);
    expect(find.semantics.byLabel('Fade control'), findsOne);
    semantics.dispose();
    await tester.pumpWidget(const SizedBox.shrink());
    state.dispose();
    backend.dispose();
  });

  test(
    'validator rejects misplaced sections and invalid motion properties',
    () {
      for (final badNode in [
        Mp.pinnedHeader(child: Mp.text('Misplaced')),
        Mp.scrollSections(
          scrollKey: 'menu',
          sections: [
            Mp.column(
              children: [
                Mp.sliverList(
                  source: '{{state.rows}}',
                  itemTemplate: Mp.text('Misplaced'),
                ),
              ],
            ),
          ],
        ),
        Mp.scrollSections(
          scrollKey: 'menu',
          sections: [
            MpNode(
              'sliverGrid',
              props: {
                'source': '{{state.rows}}',
                'itemExtent': 0,
                'itemTemplate': Mp.text('Invalid grid'),
              },
            ),
          ],
        ),
        MpNode(
          'animatedOpacity',
          props: {'opacity': 1.5},
          children: [Mp.text('Invalid opacity')],
        ),
        MpNode(
          'animatedSize',
          props: {'durationMs': -1},
          children: [Mp.text('Invalid duration')],
        ),
      ]) {
        expect(
          () => const MpScreenValidator().validate(
            screen(badNode),
            expectedScreenId: 'coupon_home',
          ),
          throwsA(isA<MiniProgramRenderException>()),
        );
      }
    },
  );
}
