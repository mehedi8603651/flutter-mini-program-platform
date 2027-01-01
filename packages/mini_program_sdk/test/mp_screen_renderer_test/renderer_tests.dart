part of '../mp_screen_renderer_test.dart';

void _mpScreenRendererTests() {
  group('MpScreenRenderer', () {
    testWidgets('page owns full-bleed layout and appBar stays responsive', (
      tester,
    ) async {
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpPage(
              backgroundColor: '#FF000000',
              child: MpAppBar(
                leading: MpIcon('arrowBack', semanticLabel: 'Back'),
                title: MpText(
                  'A deliberately long editor title',
                  maxLines: 1,
                  overflow: MpTextOverflow.ellipsis,
                ),
                actions: <MpNode>[
                  MpButton(
                    label: 'SAVE',
                    onPressed: MpAction.toast(message: 'Saved'),
                    height: 44,
                  ),
                ],
                backgroundColor: '#FF303030',
              ),
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );
      await tester.binding.setSurfaceSize(const Size(280, 480));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => const MpScreenRenderer().render(
              MiniProgramRenderRequest(
                context: context,
                manifest: _mpManifest,
                screenId: 'coupon_home',
                screenJson: screenJson,
                logger: DebugPrintSdkLogger(),
              ),
            ),
          ),
        ),
      );

      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is SingleChildScrollView &&
              widget.scrollDirection == Axis.vertical,
        ),
        findsNothing,
      );
      expect(find.text('SAVE'), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(tester.getTopLeft(find.byType(ColoredBox).last).dx, 0);
    });

    testWidgets('responsive uses page breakpoints and variant fallbacks', (
      tester,
    ) async {
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpPage(
              safeArea: false,
              breakpoints: const MpResponsiveBreakpoints(
                mediumMinWidth: 500,
                expandedMinWidth: 800,
              ),
              child: MpResponsive(
                compact: MpText('Compact layout'),
                expanded: MpText('Expanded layout'),
              ),
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.binding.setSurfaceSize(const Size(400, 600));
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => const MpScreenRenderer().render(
              MiniProgramRenderRequest(
                context: context,
                manifest: _mpManifest,
                screenId: 'coupon_home',
                screenJson: screenJson,
                logger: DebugPrintSdkLogger(),
              ),
            ),
          ),
        ),
      );
      expect(find.text('Compact layout'), findsOneWidget);

      await tester.binding.setSurfaceSize(const Size(650, 600));
      await tester.pump();
      expect(find.text('Compact layout'), findsOneWidget);
      expect(find.text('Expanded layout'), findsNothing);

      await tester.binding.setSurfaceSize(const Size(900, 600));
      await tester.pump();
      expect(find.text('Expanded layout'), findsOneWidget);
      expect(find.text('Compact layout'), findsNothing);
    });

    testWidgets('constrained content and adaptive grid follow local width', (
      tester,
    ) async {
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpPage(
              safeArea: false,
              child: MpConstrainedContent(
                maxWidth: 800,
                paddingHorizontal: 16,
                child: MpGrid(
                  minItemWidth: 180,
                  maxColumns: 4,
                  spacing: 8,
                  children: <MpNode>[
                    MpText('Tile A'),
                    MpText('Tile B'),
                    MpText('Tile C'),
                    MpText('Tile D'),
                  ],
                ),
              ),
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(500, 600));
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => const MpScreenRenderer().render(
              MiniProgramRenderRequest(
                context: context,
                manifest: _mpManifest,
                screenId: 'coupon_home',
                screenJson: screenJson,
                logger: DebugPrintSdkLogger(),
              ),
            ),
          ),
        ),
      );

      expect(
        tester.getTopLeft(find.text('Tile A')).dy,
        tester.getTopLeft(find.text('Tile B')).dy,
      );
      expect(
        tester.getTopLeft(find.text('Tile C')).dy,
        greaterThan(tester.getTopLeft(find.text('Tile A')).dy),
      );

      await tester.binding.setSurfaceSize(const Size(900, 600));
      await tester.pump();
      expect(
        tester
            .getSize(
              find.byWidgetPredicate(
                (widget) =>
                    widget is ConstrainedBox &&
                    widget.constraints.maxWidth == 800,
              ),
            )
            .width,
        800,
      );
      expect(
        tester.getTopLeft(find.text('Tile A')).dy,
        tester.getTopLeft(find.text('Tile D')).dy,
      );
    });

    testWidgets('renders basic Mp nodes with Flutter widgets', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return const MpScreenRenderer().render(
                MiniProgramRenderRequest(
                  context: context,
                  manifest: _mpManifest,
                  screenId: 'coupon_home',
                  screenJson: _fullBasicScreen,
                  logger: DebugPrintSdkLogger(),
                ),
              );
            },
          ),
        ),
      );

      expect(find.text('Publisher account'), findsOneWidget);
      expect(find.text('Sign in to continue'), findsOneWidget);
      expect(find.text('Inside card'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      await _finishImageRequests(tester);
    });

    testWidgets('renders generic activity icons', (tester) async {
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpRow(
              children: <MpNode>[
                for (final name in <String>[
                  'brain',
                  'trophy',
                  'timer',
                  'close',
                  'refresh',
                  'bolt',
                  'add',
                  'delete',
                  'edit',
                  'note',
                ])
                  MpIcon(name, semanticLabel: '$name icon'),
              ],
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => const MpScreenRenderer().render(
              MiniProgramRenderRequest(
                context: context,
                manifest: _mpManifest,
                screenId: 'coupon_home',
                screenJson: screenJson,
                logger: DebugPrintSdkLogger(),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(Icon), findsNWidgets(10));
    });

    testWidgets('state bindings update only consumers in their own scope', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final first = MpStateManager()
        ..set('count', 1)
        ..set('items', [
          {'name': 'Alpha'},
        ]);
      final second = MpStateManager()
        ..set('count', 90)
        ..set('items', [
          {'name': 'Other'},
        ]);
      final screen = _jsonMap(
        MpProgram(
          screens: {
            'coupon_home': () => MpColumn(
              children: [
                MpText('Count {{state.count}}'),
                MpText('Item {{state.items[0].name}}'),
              ],
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );
      await tester.pumpWidget(
        Column(
          children: [
            for (final state in [first, second])
              Expanded(
                child: _scopedApp(
                  backendStore: backendStore,
                  stateManager: state,
                  screenJson: screen,
                ),
              ),
          ],
        ),
      );
      final unaffected = tester.widget<Text>(find.text('Item Alpha'));
      first.set('count', 2);
      await tester.pump();
      expect(find.text('Count 2'), findsOneWidget);
      expect(find.text('Count 90'), findsOneWidget);
      expect(tester.widget<Text>(find.text('Item Alpha')), same(unaffected));

      first.set('items', [
        {'name': 'Beta'},
      ]);
      await tester.pump();
      expect(find.text('Item Beta'), findsOneWidget);
      expect(find.text('Item Other'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      first.dispose();
      second.dispose();
      backendStore.dispose();
    });

    testWidgets('a focused repeated row follows its item through reorder', (
      tester,
    ) async {
      const a = {'id': 'a', 'name': 'Row A'};
      const b = {'id': 'b', 'name': 'Row B'};
      final state = MpStateManager()..set('rows', [a, b]);
      final backendStore = MiniProgramBackendStore();
      final screen = _jsonMap(
        MpProgram(
          screens: {
            'coupon_home': () => MpRepeat(
              source: '{{state.rows}}',
              itemKeyPath: 'id',
              itemTemplate: MpColumn(
                children: [
                  MpText('{{item.name}}'),
                  MpStateTextField(stateKey: 'draft', label: 'Notes'),
                ],
              ),
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );
      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: state,
          screenJson: screen,
        ),
      );
      await tester.pump();
      FocusNode focusAt(int index) => tester
          .widget<EditableText>(find.byType(EditableText).at(index))
          .focusNode;
      final aFocus = focusAt(0)..requestFocus();
      await tester.pump();
      expect(aFocus.hasFocus, isTrue);

      state.set('rows', [b, a]);
      await tester.pump();
      expect(
        tester.getTopLeft(find.text('Row B')).dy,
        lessThan(tester.getTopLeft(find.text('Row A')).dy),
      );
      expect(focusAt(1), same(aFocus));
      expect(aFocus.hasFocus, isTrue);
      expect(focusAt(0).hasFocus, isFalse);

      await tester.pumpWidget(const SizedBox.shrink());
      state.dispose();
      backendStore.dispose();
    });

    testWidgets('condition reacts to bound state without stateBuilder', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final state = MpStateManager()..set('screen.ready', false);
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpCondition(
              condition: '{{state.screen.ready}}',
              whenTrue: MpText('Ready content'),
              whenFalse: MpText('Waiting content'),
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: state,
          screenJson: screenJson,
        ),
      );
      expect(find.text('Waiting content'), findsOneWidget);
      expect(find.text('Ready content'), findsNothing);

      state.set('screen.ready', true);
      await tester.pump();
      expect(find.text('Ready content'), findsOneWidget);
      expect(find.text('Waiting content'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      state.dispose();
      backendStore.dispose();
    });

    testWidgets('ifElse resolves bindings at its sequence step', (
      tester,
    ) async {
      final state = MpStateManager()..set('flow.allowed', false);
      final branchAction = MpAction.ifElse(
        condition: '{{state.flow.allowed}}',
        thenAction: MpState.set('flow.status', 'accepted'),
        elseAction: MpState.set('flow.status', 'rejected'),
      );
      final action = MpAction.sequence(<MpAction>[
        MpState.set('flow.allowed', true),
        branchAction,
      ]);

      final result = await _runMpAction(
        tester,
        _jsonMap(action.toJson()),
        stateManager: state,
      );

      expect(result, isA<HostActionResult>());
      expect((result! as HostActionResult).isSuccess, isTrue);
      expect(state.get<String>('flow.status'), 'accepted');

      state.set('flow.allowed', false);
      final elseResult = await _runMpAction(
        tester,
        _jsonMap(branchAction.toJson()),
        stateManager: state,
      );
      expect((elseResult! as HostActionResult).isSuccess, isTrue);
      expect(state.get<String>('flow.status'), 'rejected');
      state.dispose();
    });

    testWidgets('ifElse fails clearly for a non-boolean bound value', (
      tester,
    ) async {
      final state = MpStateManager()..set('flow.allowed', 'yes');
      final result = await _runMpAction(
        tester,
        _jsonMap(
          MpAction.ifElse(
            condition: '{{state.flow.allowed}}',
            thenAction: MpState.set('flow.status', 'accepted'),
            elseAction: MpState.set('flow.status', 'rejected'),
          ).toJson(),
        ),
        stateManager: state,
      );

      expect(result, isA<HostActionResult>());
      final failure = result! as HostActionResult;
      expect(failure.isSuccess, isFalse);
      expect(failure.errorCode, MiniProgramErrorCodes.conditionInvalidValue);
      expect(state.contains('flow.status'), isFalse);
      state.dispose();
    });

    testWidgets('scoped action calls reuse definitions and resolve each step', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final state = MpStateManager()..set('flow.count', 0);
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpActionScope(
              actions: <String, MpAction>{
                'incrementCount': MpAction.sequence(<MpAction>[
                  MpState.increment('flow.count'),
                  MpState.set('flow.snapshot', '{{state.flow.count}}'),
                ]),
              },
              child: MpStateBuilder(
                keys: const <String>['flow.count'],
                child: MpColumn(
                  children: <MpNode>[
                    MpText('Count {{state.flow.count}}'),
                    MpButton(
                      label: 'Increment',
                      onPressed: MpAction.call('incrementCount'),
                    ),
                  ],
                ),
              ),
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: state,
          screenJson: screenJson,
        ),
      );
      await tester.tap(find.text('Increment'));
      await tester.pump();

      expect(find.text('Count 1'), findsOneWidget);
      expect(state.get<num>('flow.snapshot'), 1);
      state.dispose();
      backendStore.dispose();
    });

    testWidgets('recursive scoped calls fail with a stable initialize error', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final state = MpStateManager();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpActionScope(
              actions: <String, MpAction>{
                'recursiveCall': MpAction.call('recursiveCall'),
              },
              child: MpInitialize(
                actions: <MpAction>[MpAction.call('recursiveCall')],
                errorState: 'screen.error',
                error: MpText('Action failed'),
                child: MpText('Ready'),
              ),
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: state,
          screenJson: screenJson,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Action failed'), findsOneWidget);
      expect(
        state.get<Map<String, dynamic>>('screen.error')?['code'],
        MiniProgramErrorCodes.actionCallLimitExceeded,
      );
      state.dispose();
      backendStore.dispose();
    });

    testWidgets('missing scoped calls fail with a stable initialize error', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final state = MpStateManager();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpActionScope(
              actions: <String, MpAction>{
                'availableAction': MpState.set('screen.ready', true),
              },
              child: MpInitialize(
                actions: <MpAction>[MpAction.call('missingAction')],
                errorState: 'screen.error',
                error: MpText('Action failed'),
                child: MpText('Ready'),
              ),
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: state,
          screenJson: screenJson,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        state.get<Map<String, dynamic>>('screen.error')?['code'],
        MiniProgramErrorCodes.actionNotFound,
      );
      state.dispose();
      backendStore.dispose();
    });

    testWidgets('countdown writes seconds and completes exactly once', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final state = MpStateManager();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpStateBuilder(
              keys: const <String>['timer.remaining'],
              child: MpTimer.countdown(
                duration: const Duration(seconds: 2),
                remainingState: 'timer.remaining',
                onComplete: MpState.increment('timer.completions'),
                child: MpText('Remaining: {{state.timer.remaining}}'),
              ),
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: state,
          screenJson: screenJson,
        ),
      );
      await tester.pump();
      expect(find.text('Remaining: 2'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Remaining: 1'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text('Remaining: 0'), findsOneWidget);
      expect(state.get<num>('timer.completions'), 1);

      await tester.pump(const Duration(seconds: 3));
      expect(state.get<num>('timer.completions'), 1);

      await tester.pumpWidget(const SizedBox.shrink());
      state.dispose();
      backendStore.dispose();
    });

    testWidgets('countdown pauses, restarts by token, and cancels on dispose', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final state = MpStateManager()
        ..set('timer.running', true)
        ..set('timer.restart_id', 1);
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpTimer.countdown(
              duration: const Duration(seconds: 2),
              running: '{{state.timer.running}}',
              restartToken: '{{state.timer.restart_id}}',
              remainingState: 'timer.remaining',
              onComplete: MpState.increment('timer.completions'),
              child: MpText('Remaining: {{state.timer.remaining}}'),
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: state,
          screenJson: screenJson,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(state.get<int>('timer.remaining'), 1);

      state.set('timer.running', false);
      await tester.pump(const Duration(seconds: 3));
      expect(state.contains('timer.completions'), isFalse);

      state.set('timer.restart_id', 2);
      await tester.pump();
      expect(state.get<int>('timer.remaining'), 2);
      state.set('timer.running', true);
      await tester.pump(const Duration(milliseconds: 1500));
      expect(state.contains('timer.completions'), isFalse);

      state.set('timer.restart_id', 3);
      await tester.pump();
      expect(state.get<int>('timer.remaining'), 2);
      await tester.pump(const Duration(seconds: 1));
      expect(state.contains('timer.completions'), isFalse);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
      expect(state.contains('timer.completions'), isFalse);
      state.dispose();
      backendStore.dispose();
    });

    testWidgets('renders lightweight text styles and UTF-8 text safely', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      const bangla = 'বাংলা লেখা এখানে';
      const arabic = 'مرحبا';
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpColumn(
              children: <MpNode>[
                MpText(
                  'Styled body',
                  fontSize: 18,
                  color: '#112233',
                  weight: MpFontWeight.semibold,
                  align: MpTextAlign.center,
                  maxLines: 2,
                  overflow: MpTextOverflow.ellipsis,
                  softWrap: false,
                  lineHeight: 1.4,
                  textDirection: MpTextDirection.ltr,
                  locale: 'en-US',
                  variant: 'body_large',
                ),
                MpHeading(
                  'Styled heading',
                  level: 3,
                  color: '#FF111827',
                  align: MpTextAlign.right,
                  overflow: MpTextOverflow.fade,
                  textDirection: MpTextDirection.rtl,
                ),
                MpText(bangla, locale: 'bn'),
                MpText(arabic, textDirection: MpTextDirection.auto),
                MpText('Plain auto', textDirection: MpTextDirection.auto),
              ],
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(backendStore: backendStore, screenJson: screenJson),
      );

      final styledBody = tester.widget<Text>(find.text('Styled body'));
      expect(styledBody.maxLines, 2);
      expect(styledBody.overflow, TextOverflow.ellipsis);
      expect(styledBody.softWrap, isFalse);
      expect(styledBody.textAlign, TextAlign.center);
      expect(styledBody.textDirection, TextDirection.ltr);
      expect(styledBody.locale, const Locale('en', 'US'));
      expect(styledBody.style?.fontSize, 18);
      expect(styledBody.style?.height, 1.4);
      expect(styledBody.style?.fontWeight, FontWeight.w600);
      expect(styledBody.style?.color, const Color(0xFF112233));

      final styledHeading = tester.widget<Text>(find.text('Styled heading'));
      expect(styledHeading.textAlign, TextAlign.right);
      expect(styledHeading.textDirection, TextDirection.rtl);
      expect(styledHeading.overflow, TextOverflow.fade);
      expect(styledHeading.style?.fontSize, 20);
      expect(styledHeading.style?.fontWeight, FontWeight.w700);
      expect(styledHeading.style?.color, const Color(0xFF111827));

      final banglaText = tester.widget<Text>(find.text(bangla));
      expect(banglaText.locale, const Locale('bn'));
      expect(banglaText.textDirection, TextDirection.ltr);

      final arabicText = tester.widget<Text>(find.text(arabic));
      expect(arabicText.textDirection, TextDirection.rtl);

      final plainAutoText = tester.widget<Text>(find.text('Plain auto'));
      expect(plainAutoText.textDirection, TextDirection.ltr);

      backendStore.dispose();
    });

    testWidgets('renders lightweight theme typography variants', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpColumn(
              children: <MpNode>[
                MpTheme(
                  colors: const <String, String>{'text': '#123456'},
                  typography: const <String, Map<String, Object?>>{
                    'title': <String, Object?>{
                      'size': 21,
                      'weight': 'bold',
                      'lineHeight': 1.2,
                      'color': 'text',
                    },
                    'ghost': <String, Object?>{
                      'size': 13,
                      'color': 'missingColor',
                    },
                  },
                  child: MpColumn(
                    children: <MpNode>[
                      MpText('Theme title', variant: 'title'),
                      MpText(
                        'Direct wins',
                        variant: 'title',
                        fontSize: 30,
                        color: '#FF0000',
                        weight: MpFontWeight.medium,
                        lineHeight: 1.7,
                      ),
                      MpText('Missing variant', variant: 'missing'),
                      MpText('Missing token', variant: 'ghost'),
                    ],
                  ),
                ),
                MpText('Outside title', variant: 'title'),
              ],
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(backendStore: backendStore, screenJson: screenJson),
      );

      final themedTitle = tester.widget<Text>(find.text('Theme title'));
      expect(themedTitle.style?.fontSize, 21);
      expect(themedTitle.style?.fontWeight, FontWeight.w700);
      expect(themedTitle.style?.height, 1.2);
      expect(themedTitle.style?.color, const Color(0xFF123456));

      final directWins = tester.widget<Text>(find.text('Direct wins'));
      expect(directWins.style?.fontSize, 30);
      expect(directWins.style?.fontWeight, FontWeight.w500);
      expect(directWins.style?.height, 1.7);
      expect(directWins.style?.color, const Color(0xFFFF0000));

      final missingVariant = tester.widget<Text>(find.text('Missing variant'));
      expect(missingVariant.style?.fontSize, 15);
      expect(missingVariant.style?.color, const Color(0xFF263238));

      final missingToken = tester.widget<Text>(find.text('Missing token'));
      expect(missingToken.style?.fontSize, 13);
      expect(missingToken.style?.color, const Color(0xFF263238));

      final outsideTitle = tester.widget<Text>(find.text('Outside title'));
      expect(outsideTitle.style?.fontSize, 15);
      expect(outsideTitle.style?.color, const Color(0xFF263238));

      backendStore.dispose();
    });

    testWidgets('merges nested lightweight themes', (tester) async {
      final backendStore = MiniProgramBackendStore();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpTheme(
              colors: const <String, String>{'text': '#111111'},
              typography: const <String, Map<String, Object?>>{
                'title': <String, Object?>{
                  'size': 20,
                  'weight': 'bold',
                  'color': 'text',
                },
              },
              child: MpColumn(
                children: <MpNode>[
                  MpText('Parent title', variant: 'title'),
                  MpTheme(
                    colors: const <String, String>{'text': '#222222'},
                    typography: const <String, Map<String, Object?>>{
                      'title': <String, Object?>{
                        'size': 25,
                        'weight': 'medium',
                        'color': 'text',
                      },
                    },
                    child: MpText('Nested title', variant: 'title'),
                  ),
                ],
              ),
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(backendStore: backendStore, screenJson: screenJson),
      );

      final parentTitle = tester.widget<Text>(find.text('Parent title'));
      expect(parentTitle.style?.fontSize, 20);
      expect(parentTitle.style?.fontWeight, FontWeight.w700);
      expect(parentTitle.style?.color, const Color(0xFF111111));

      final nestedTitle = tester.widget<Text>(find.text('Nested title'));
      expect(nestedTitle.style?.fontSize, 25);
      expect(nestedTitle.style?.fontWeight, FontWeight.w500);
      expect(nestedTitle.style?.color, const Color(0xFF222222));

      backendStore.dispose();
    });

    testWidgets(
      'responsive image uses page widths, ratio and a separate thumbnail',
      (tester) async {
        final store = MiniProgramBackendStore();
        addTearDown(store.dispose);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final screen = _screenWith((json) {
          json['root'] = MpAlign(
            child: MpImage(
              src: 'https://cdn.example.org/photo',
              thumbnailSrc: 'https://cdn.example.org/small',
              headers: {'x-image': 'card'},
              width: 100,
              medium: const MpImageSize(width: 200),
              expanded: const MpImageSize(width: 300),
              aspectRatio: 2,
              cache: false,
              alignment: MpImageAlignment.topRight,
            ),
          ).toJson();
        });
        for (final pair in [(500.0, 100.0), (700.0, 200.0), (1000.0, 300.0)]) {
          await tester.binding.setSurfaceSize(Size(pair.$1, 600));
          await tester.pumpWidget(
            _scopedApp(backendStore: store, screenJson: screen),
          );
          await tester.pump();
          final images = find.byType(Image);
          expect(tester.getSize(images.first), Size(pair.$2, pair.$2 / 2));
          expect(
            tester.widget<Image>(images.first).alignment,
            Alignment.topRight,
          );
          final providers = tester
              .widgetList<Image>(images)
              .map((e) => e.image as MpBoundedImage)
              .toList();
          expect(providers.first.reusable, isFalse);
          expect(providers.last.src, 'https://cdn.example.org/small');
          expect(providers.last.headers, isEmpty);
        }
        await _finishImageRequests(tester);
      },
    );
    testWidgets(
      'host policy denies resolved image URLs before network access',
      (tester) async {
        final store = MiniProgramBackendStore();
        addTearDown(store.dispose);
        final screen = _screenWith((json) {
          json['root'] = MpImage(
            src: 'https://blocked.example.org/{{state.id}}',
            error: MpText('Blocked'),
          ).toJson();
        });
        await tester.pumpWidget(
          _scopedApp(
            backendStore: store,
            screenJson: screen,
            imagePolicy: MiniProgramImagePolicy(
              allowedDomains: {'cdn.example.org'},
            ),
          ),
        );
        expect(find.text('Blocked'), findsOneWidget);
        expect(find.byType(Image), findsNothing);
      },
    );
    testWidgets(
      'responsive image uses only the selected artifact within host policy',
      (tester) async {
        final store = MiniProgramBackendStore();
        addTearDown(store.dispose);
        final screen = _screenWith((json) {
          json['root'] = MpResponsiveImage(
            variants: const {
              MpImageVariant.full: 'hero.full.png',
              MpImageVariant.thumb: 'hero.thumb.png',
            },
            preferred: MpImageVariant.thumb,
            error: MpText('Denied'),
          ).toJson();
        });
        for (final domain in ['blocked.example', 'assets.example']) {
          await tester.pumpWidget(
            _scopedApp(
              backendStore: store,
              screenJson: screen,
              miniProgramVersion: '1.0.0',
              mediaAssetSource: const _TestMediaAssetSource(),
              imagePolicy: MiniProgramImagePolicy(allowedDomains: {domain}),
            ),
          );
          if (domain == 'blocked.example') {
            expect(find.text('Denied'), findsOneWidget);
            expect(find.byType(Image), findsNothing);
          } else {
            final provider =
                tester.widget<Image>(find.byType(Image)).image
                    as MpBoundedImage;
            expect(provider.src, 'https://assets.example/hero.thumb.png');
            await _finishImageRequests(tester);
          }
        }
      },
    );

    test('untrusted image fields are validated independently of authoring', () {
      for (final props in [
        for (final extra in <Map<String, dynamic>>[
          {'preferredVariant': 'full'},
          {
            'variants': {'thumb': 'a.png', 'full': '../bad.png'},
          },
          {
            'variants': {'thumb': 'a.png', 'unknown': 'b.png'},
          },
          {'variants': null},
          {'src': 'other.png'},
          {'source': 'auto'},
        ])
          {
            'source': 'asset',
            'src': 'a.png',
            'variants': {'thumb': 'a.png'},
            'preferredVariant': 'thumb',
            ...extra,
          },
        {'src': 'http://127.fake.org/photo'},
        {
          'headers': {'Authorization': 'x'},
        },
        {'thumbnailSrc': 'file:///test'},
        {'aspectRatio': 0},
        {
          'medium': {'width': -1},
        },
        {
          'expanded': {'unknown': 3},
        },
        {'width': 10001},
      ]) {
        final screen = _screenWith((json) {
          json['root'] = {
            'type': 'image',
            'props': {'src': 'https://cdn.example.org/photo', ...props},
          };
        });
        expect(
          () => const MpScreenValidator().validate(
            screen,
            expectedScreenId: 'coupon_home',
          ),
          throwsA(isA<MiniProgramRenderException>()),
        );
      }
    });
    testWidgets('renders async image sources and placeholders', (tester) async {
      final backendStore = MiniProgramBackendStore();
      const base64Image =
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/p9sAAAAASUVORK5CYII=';
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpColumn(
              children: <MpNode>[
                MpImage(
                  src: 'https://example.com/a.png',
                  headers: const <String, String>{'x-image': 'product'},
                  semanticLabel: 'Network image',
                  width: 120,
                  height: 80,
                  fit: MpImageFit.fitHeight,
                  placeholder: MpText('Loading network image'),
                ),
                MpImage(
                  src: 'assets/logo.png',
                  fit: MpImageFit.contain,
                  semanticLabel: 'Asset image',
                ),
                MpImage(
                  src: base64Image,
                  fit: MpImageFit.none,
                  semanticLabel: 'Base64 image',
                ),
              ],
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(backendStore: backendStore, screenJson: screenJson),
      );

      expect(find.text('Loading network image'), findsOneWidget);

      final images = tester.widgetList<Image>(find.byType(Image)).toList();
      final network = images.firstWhere(
        (image) => (image.image as MpBoundedImage).source == 'network',
      );
      final networkProvider = network.image as MpBoundedImage;
      expect(networkProvider.src, 'https://example.com/a.png');
      expect(networkProvider.headers, <String, String>{'x-image': 'product'});
      expect(network.fit, BoxFit.fitHeight);
      expect(network.semanticLabel, 'Network image');

      final asset = images.firstWhere(
        (image) => (image.image as MpBoundedImage).source == 'asset',
      );
      final assetProvider = asset.image as MpBoundedImage;
      expect(assetProvider.src, 'assets/logo.png');
      expect(asset.fit, BoxFit.contain);
      expect(asset.semanticLabel, 'Asset image');

      final memory = images.firstWhere(
        (image) => (image.image as MpBoundedImage).source == 'base64',
      );
      expect(memory.fit, BoxFit.none);
      expect(memory.semanticLabel, 'Base64 image');
      await _finishImageRequests(tester);

      backendStore.dispose();
    });

    testWidgets('renders async image error fallbacks in priority order', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpColumn(
              children: <MpNode>[
                MpImage(
                  src: 'assets/missing-error.png',
                  source: MpImageSource.asset,
                  error: MpText('Image failed'),
                ),
                MpImage(
                  src: 'assets/missing-semantic.png',
                  source: MpImageSource.asset,
                  semanticLabel: 'Semantic fallback',
                ),
                MpImage(
                  src: 'assets/missing-alt.png',
                  source: MpImageSource.asset,
                  alt: 'Legacy alt fallback',
                ),
                MpImage(
                  src: 'assets/missing-default.png',
                  source: MpImageSource.asset,
                ),
              ],
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(backendStore: backendStore, screenJson: screenJson),
      );
      await tester.pumpAndSettle();

      expect(find.text('Image failed'), findsOneWidget);
      expect(find.text('Semantic fallback'), findsOneWidget);
      expect(find.text('Legacy alt fallback'), findsOneWidget);
      expect(find.text('Image unavailable'), findsOneWidget);

      backendStore.dispose();
    });

    testWidgets('renders app-owned host media without exposing native paths', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final state = MpStateManager()..set('photo.ref', 'camera-media-1');
      final provider = _TestMediaProvider();
      final mediaManager = MiniProgramMediaManager(provider)
        ..register(miniProgramId: 'coupon', mediaRef: 'camera-media-1');
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpImage(
              src: '{{state.photo.ref}}',
              source: MpImageSource.hostMedia,
              width: 120,
              height: 80,
              alt: 'Captured photo',
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: state,
          mediaManager: mediaManager,
          screenJson: screenJson,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Image), findsOneWidget);
      expect(find.text('Image unavailable'), findsNothing);
      expect(provider.previewCalls, 1);
      await mediaManager.dispose();
      backendStore.dispose();
      state.dispose();
    });

    testWidgets('renders theme-aware skeleton components', (tester) async {
      final backendStore = MiniProgramBackendStore();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpColumn(
              children: <MpNode>[
                MpTheme(
                  colors: const <String, String>{
                    'placeholder': '#222222',
                    'skeleton': '#111111',
                  },
                  child: MpColumn(
                    children: <MpNode>[
                      MpSkeleton.box(
                        width: 24,
                        height: 24,
                        colorToken: 'placeholder',
                      ),
                      MpSkeleton.box(
                        width: 26,
                        height: 26,
                        colorToken: 'missingToken',
                      ),
                      MpSkeleton.text(width: 120),
                      MpSkeleton.circle(size: 32),
                      MpSkeleton.card(width: 160),
                      MpSkeleton.list(count: 2, width: 140, spacing: 3),
                      MpImage(
                        src: 'https://example.com/a.png',
                        placeholder: MpSkeleton.box(
                          width: 30,
                          height: 30,
                          colorToken: 'placeholder',
                        ),
                      ),
                    ],
                  ),
                ),
                MpSkeleton.box(width: 28, height: 28),
              ],
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(backendStore: backendStore, screenJson: screenJson),
      );

      final decorations = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .map((box) => box.decoration)
          .whereType<BoxDecoration>()
          .toList();
      expect(
        decorations.where(
          (decoration) => decoration.color == const Color(0xFF222222),
        ),
        hasLength(greaterThanOrEqualTo(2)),
      );
      expect(
        decorations.any(
          (decoration) => decoration.color == const Color(0xFF111111),
        ),
        isTrue,
      );
      expect(
        decorations.any(
          (decoration) => decoration.color == const Color(0xFFE5E7EB),
        ),
        isTrue,
      );
      expect(
        decorations.any(
          (decoration) =>
              decoration.shape == BoxShape.circle &&
              decoration.color == const Color(0xFF111111),
        ),
        isTrue,
      );
      expect(tester.widgetList<ListView>(find.byType(ListView)), isEmpty);
      expect(
        tester
            .widgetList<Column>(find.byType(Column))
            .any(
              (column) =>
                  column.children.length == 3 &&
                  column.children.whereType<SizedBox>().any(
                    (box) => box.height == 3,
                  ),
            ),
        isTrue,
      );

      await _finishImageRequests(tester);
      backendStore.dispose();
    });

    testWidgets('renders theme-aware component polish', (tester) async {
      final backendStore = MiniProgramBackendStore();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpTheme(
              colors: const <String, String>{
                'primary': '#880000',
                'primaryHover': '#990000',
                'primaryPressed': '#660000',
                'onPrimary': '#FFFFFF',
                'surface': '#FAFAFA',
                'surfaceMuted': '#F5EEEE',
                'border': '#008800',
                'text': '#101010',
                'textMuted': '#606060',
                'icon': '#303030',
                'info': '#000088',
                'infoBg': '#EEEEFF',
                'infoBorder': '#CCCCFF',
                'success': '#008800',
                'successBg': '#EEFFEE',
                'successBorder': '#CCFFCC',
                'warning': '#884400',
                'warningBg': '#FFF4DD',
                'warningBorder': '#FFD699',
              },
              typography: const <String, Map<String, Object?>>{
                'button': <String, Object?>{
                  'size': 16,
                  'weight': 'bold',
                  'lineHeight': 1.1,
                },
                'listTileTitle': <String, Object?>{
                  'size': 18,
                  'weight': 'bold',
                },
                'listTileSubtitle': <String, Object?>{
                  'size': 12,
                  'color': 'textMuted',
                },
                'chip': <String, Object?>{'size': 14, 'weight': 'medium'},
                'badge': <String, Object?>{'size': 11, 'weight': 'regular'},
                'alertTitle': <String, Object?>{'size': 15, 'weight': 'bold'},
                'alertMessage': <String, Object?>{
                  'size': 12,
                  'lineHeight': 1.4,
                },
              },
              child: MpColumn(
                children: <MpNode>[
                  MpCard(child: MpText('Themed card body')),
                  MpPrimaryButton(
                    label: 'Primary themed',
                    onPressed: MpState.set('theme.primary', true),
                  ),
                  MpSecondaryButton(
                    label: 'Secondary themed',
                    onPressed: MpState.set('theme.secondary', true),
                  ),
                  MpListTile(
                    title: 'Themed tile',
                    subtitle: 'Tile subtitle',
                    leadingIcon: 'person',
                    badge: 'Tile badge',
                    action: MpState.set('theme.tile', true),
                  ),
                  MpChip(
                    label: 'Chip themed',
                    tone: 'success',
                    leadingIcon: 'star',
                  ),
                  MpBadge(label: 'Badge themed', tone: 'warning'),
                  MpAlert(
                    title: 'Alert themed',
                    message: 'Alert message',
                    tone: 'info',
                  ),
                  MpDivider(),
                  MpIcon('settings', semanticLabel: 'Theme icon'),
                ],
              ),
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(backendStore: backendStore, screenJson: screenJson),
      );

      final primaryButton = tester.widget<Text>(find.text('Primary themed'));
      expect(primaryButton.style?.color, const Color(0xFFFFFFFF));
      expect(primaryButton.style?.fontSize, 16);
      expect(primaryButton.style?.fontWeight, FontWeight.w700);
      expect(primaryButton.style?.height, 1.1);

      final secondaryButton = tester.widget<Text>(
        find.text('Secondary themed'),
      );
      expect(secondaryButton.style?.color, const Color(0xFF880000));
      expect(secondaryButton.style?.fontSize, 16);

      final tileTitle = tester.widget<Text>(find.text('Themed tile'));
      expect(tileTitle.style?.color, const Color(0xFF101010));
      expect(tileTitle.style?.fontSize, 18);
      expect(tileTitle.style?.fontWeight, FontWeight.w700);

      final tileSubtitle = tester.widget<Text>(find.text('Tile subtitle'));
      expect(tileSubtitle.style?.color, const Color(0xFF606060));
      expect(tileSubtitle.style?.fontSize, 12);

      final tileBadge = tester.widget<Text>(find.text('Tile badge'));
      expect(tileBadge.style?.color, const Color(0xFF000088));
      expect(tileBadge.style?.fontSize, 11);

      final chip = tester.widget<Text>(find.text('Chip themed'));
      expect(chip.style?.color, const Color(0xFF008800));
      expect(chip.style?.fontSize, 14);
      expect(chip.style?.fontWeight, FontWeight.w500);

      final badge = tester.widget<Text>(find.text('Badge themed'));
      expect(badge.style?.color, const Color(0xFF884400));
      expect(badge.style?.fontSize, 11);
      expect(badge.style?.fontWeight, FontWeight.w400);

      final alertTitle = tester.widget<Text>(find.text('Alert themed'));
      expect(alertTitle.style?.color, const Color(0xFF000088));
      expect(alertTitle.style?.fontSize, 15);

      final alertMessage = tester.widget<Text>(find.text('Alert message'));
      expect(alertMessage.style?.color, const Color(0xFF000088));
      expect(alertMessage.style?.fontSize, 12);
      expect(alertMessage.style?.height, 1.4);

      final themedDecorations = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .map((widget) => widget.decoration)
          .whereType<BoxDecoration>();
      expect(
        themedDecorations.any(
          (decoration) => decoration.color == const Color(0xFFFAFAFA),
        ),
        isTrue,
      );
      expect(
        themedDecorations.any(
          (decoration) =>
              decoration.color == const Color(0xFFEEEEFF) &&
              decoration.border is Border &&
              (decoration.border! as Border).top.color ==
                  const Color(0xFFCCCCFF),
        ),
        isTrue,
      );

      final icons = tester.widgetList<Icon>(find.byType(Icon));
      expect(
        icons.any((icon) => icon.color == const Color(0xFF303030)),
        isTrue,
      );

      backendStore.dispose();
    });

    testWidgets('renders core design widgets and dispatches row actions', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpColumn(
              children: <MpNode>[
                MpStateBuilder(
                  keys: const <String>['selected.profile', 'filter.featured'],
                  child: MpText(
                    'Profile: {{state.selected.profile}} '
                    'Featured: {{state.filter.featured}}',
                  ),
                ),
                MpPadding(all: 12, child: MpText('Padded')),
                MpContainer(
                  paddingAll: 8,
                  backgroundColor: '#FFFFFFFF',
                  borderColor: '#E5E7EB',
                  borderWidth: 1,
                  borderRadius: 8,
                  child: MpText('Box'),
                ),
                MpScrollView(
                  paddingVertical: 4,
                  child: MpColumn(
                    children: <MpNode>[
                      MpText('Scrollable item'),
                      MpText('Scrollable item 2'),
                    ],
                  ),
                ),
                MpDivider(thickness: 2, spacing: 10),
                MpIcon('settings', semanticLabel: 'Settings'),
                MpListTile(
                  title: 'Profile',
                  subtitle: 'Manage account',
                  leadingIcon: 'person',
                  badge: 'New',
                  action: MpState.set('selected.profile', true),
                ),
                MpChip(
                  label: 'Featured',
                  tone: 'success',
                  leadingIcon: 'star',
                  action: MpState.set('filter.featured', true),
                ),
                MpBadge(label: 'Beta', tone: 'warning'),
              ],
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: stateManager,
          screenJson: screenJson,
        ),
      );

      expect(find.text('Padded'), findsOneWidget);
      expect(find.text('Box'), findsOneWidget);
      expect(find.text('Scrollable item'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('Manage account'), findsOneWidget);
      expect(find.text('Featured'), findsOneWidget);
      expect(find.text('Beta'), findsOneWidget);
      expect(find.byType(Icon), findsWidgets);
      expect(find.byType(SingleChildScrollView), findsAtLeastNWidgets(1));
      expect(
        find.byWidgetPredicate(
          (widget) => widget is SizedBox && widget.height == 2,
        ),
        findsWidgets,
      );

      await tester.tap(find.text('Profile'));
      await tester.pump();
      expect(find.text('Profile: true Featured: '), findsOneWidget);

      await tester.tap(find.text('Featured'));
      await tester.pump();
      expect(find.text('Profile: true Featured: true'), findsOneWidget);

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets('does not clamp unbounded scrollView content height', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpScrollView(
              child: MpColumn(
                children: <MpNode>[
                  MpSizedBox(height: 500),
                  MpText('Below old clamp'),
                ],
              ),
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(backendStore: backendStore, screenJson: screenJson),
      );

      expect(find.text('Below old clamp'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is ConstrainedBox && widget.constraints.maxHeight == 420,
        ),
        findsNothing,
      );

      backendStore.dispose();
    });

    testWidgets('renders future display and layout widgets with actions', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpColumn(
              children: <MpNode>[
                MpStateBuilder(
                  keys: const <String>['empty.retry', 'section.more'],
                  child: MpText(
                    'Retry: {{state.empty.retry}} '
                    'More: {{state.section.more}}',
                  ),
                ),
                MpAlert(
                  title: 'Network notice',
                  message: 'Some data may be delayed',
                  tone: 'warning',
                ),
                MpRow(
                  children: <MpNode>[
                    MpAvatar(initials: 'MH', semanticLabel: 'Mehedi'),
                    MpAvatar(icon: 'person', semanticLabel: 'Profile'),
                  ],
                ),
                MpGrid(
                  columns: 2,
                  spacing: 8,
                  children: <MpNode>[
                    MpContainer(paddingAll: 8, child: MpText('Tile one')),
                    MpContainer(paddingAll: 8, child: MpText('Tile two')),
                  ],
                ),
                MpWrap(
                  children: <MpNode>[
                    MpChip(label: 'Alpha'),
                    MpBadge(label: 'Ready'),
                  ],
                ),
                MpProgress(
                  value: 3,
                  max: 6,
                  label: 'Setup progress',
                  tone: 'success',
                ),
                MpEmptyState(
                  title: 'Nothing here',
                  message: 'Try refreshing this view',
                  icon: 'search',
                  actionLabel: 'Retry empty',
                  action: MpState.set('empty.retry', true),
                ),
                MpSection(
                  title: 'Latest',
                  subtitle: 'Fresh picks',
                  actionLabel: 'Open all',
                  action: MpState.set('section.more', true),
                  child: MpText('Section body'),
                ),
              ],
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: stateManager,
          screenJson: screenJson,
        ),
      );

      expect(find.text('Network notice'), findsOneWidget);
      expect(find.text('Some data may be delayed'), findsOneWidget);
      expect(find.text('MH'), findsOneWidget);
      expect(find.text('Tile one'), findsOneWidget);
      expect(find.text('Tile two'), findsOneWidget);
      expect(find.text('Alpha'), findsOneWidget);
      expect(find.text('Ready'), findsOneWidget);
      expect(find.text('Setup progress'), findsOneWidget);
      expect(find.text('Nothing here'), findsOneWidget);
      expect(find.text('Section body'), findsOneWidget);
      expect(find.byType(Wrap), findsAtLeastNWidgets(2));
      expect(find.byType(FractionallySizedBox), findsWidgets);

      await tester.ensureVisible(find.text('Retry empty'));
      await tester.tap(find.text('Retry empty'));
      await tester.pump();
      expect(find.text('Retry: true More: '), findsOneWidget);

      await tester.ensureVisible(find.text('Open all'));
      await tester.tap(find.text('Open all'));
      await tester.pump();
      expect(find.text('Retry: true More: true'), findsOneWidget);

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets('renders safe layout primitives without nested scrolling', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpColumn(
              children: <MpNode>[
                MpAlign(alignment: 'bottomRight', child: MpText('Aligned')),
                MpCenter(child: MpText('Centered')),
                MpRow(
                  children: <MpNode>[
                    MpText('Left'),
                    MpSpacer(flex: 2),
                    MpText('Right'),
                  ],
                ),
                MpContainer(
                  height: 80,
                  child: MpColumn(
                    children: <MpNode>[
                      MpText('Top'),
                      MpSpacer(),
                      MpText('Bottom'),
                    ],
                  ),
                ),
                MpListView(
                  spacing: 5,
                  paddingVertical: 3,
                  children: <MpNode>[MpText('List one'), MpText('List two')],
                ),
                MpSafeArea(
                  left: false,
                  bottom: false,
                  child: MpText('Safe child'),
                ),
              ],
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(backendStore: backendStore, screenJson: screenJson),
      );

      expect(find.text('Aligned'), findsOneWidget);
      expect(find.text('Centered'), findsOneWidget);
      expect(find.text('Left'), findsOneWidget);
      expect(find.text('Right'), findsOneWidget);
      expect(find.text('Top'), findsOneWidget);
      expect(find.text('Bottom'), findsOneWidget);
      expect(find.text('List one'), findsOneWidget);
      expect(find.text('List two'), findsOneWidget);
      expect(find.text('Safe child'), findsOneWidget);
      expect(find.byType(Center), findsWidgets);
      expect(find.byType(Spacer), findsNWidgets(2));
      expect(find.byType(SafeArea), findsAtLeastNWidgets(2));

      final listView = tester.widget<ListView>(find.byType(ListView).last);
      expect(listView.shrinkWrap, isTrue);
      expect(listView.primary, isFalse);
      expect(listView.physics, isA<NeverScrollableScrollPhysics>());

      backendStore.dispose();
    });

    testWidgets('renders visual layout primitives with stack positioning', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpColumn(
              children: <MpNode>[
                MpVisibility(
                  visible: false,
                  maintainSize: true,
                  child: MpText('Hidden kept'),
                ),
                MpOpacity(
                  opacity: 0,
                  alwaysIncludeSemantics: true,
                  child: MpText('Invisible paint'),
                ),
                MpAspectRatio(aspectRatio: 2, child: MpText('Ratio child')),
                MpContainer(
                  height: 120,
                  child: MpStack(
                    alignment: 'bottomRight',
                    clip: false,
                    children: <MpNode>[
                      MpText('Base layer'),
                      MpPositioned(
                        top: 8,
                        right: 8,
                        child: MpBadge(label: 'New'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(backendStore: backendStore, screenJson: screenJson),
      );

      expect(find.text('Invisible paint'), findsOneWidget);
      expect(find.text('Ratio child'), findsOneWidget);
      expect(find.text('Base layer'), findsOneWidget);
      expect(find.text('New'), findsOneWidget);

      final visibility = tester
          .widgetList<Visibility>(find.byType(Visibility))
          .singleWhere((widget) => widget.maintainSize);
      expect(visibility.visible, isFalse);
      expect(visibility.maintainState, isTrue);
      expect(visibility.maintainAnimation, isTrue);

      final opacity = tester
          .widgetList<Opacity>(find.byType(Opacity))
          .singleWhere(
            (widget) => widget.opacity == 0 && widget.alwaysIncludeSemantics,
          );
      expect(opacity.alwaysIncludeSemantics, isTrue);

      final ratio = tester
          .widgetList<AspectRatio>(find.byType(AspectRatio))
          .singleWhere((widget) => widget.aspectRatio == 2);
      expect(ratio.aspectRatio, 2);

      final stack = tester
          .widgetList<Stack>(find.byType(Stack))
          .singleWhere((widget) => widget.clipBehavior == Clip.none);
      expect(stack.alignment, Alignment.bottomRight);

      final positioned = tester
          .widgetList<Positioned>(find.byType(Positioned))
          .singleWhere((widget) => widget.top == 8 && widget.right == 8);
      expect(positioned.child, isNotNull);

      backendStore.dispose();
    });

    testWidgets('renders positioned outside stack as normal child fallback', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () =>
                MpPositioned(top: 8, child: MpText('Outside fallback')),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(backendStore: backendStore, screenJson: screenJson),
      );

      expect(find.text('Outside fallback'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Positioned && widget.top == 8,
        ),
        findsNothing,
      );

      backendStore.dispose();
    });

    testWidgets(
      'renders nested positioned inside stack as normal child fallback',
      (tester) async {
        final backendStore = MiniProgramBackendStore();
        final screenJson = _jsonMap(
          MpProgram(
            screens: <String, MpScreenBuilder>{
              'coupon_home': () => MpStack(
                children: <MpNode>[
                  MpContainer(
                    child: MpPositioned(
                      top: 8,
                      child: MpText('Nested fallback'),
                    ),
                  ),
                ],
              ),
            },
          ).buildScreensJson()['coupon_home']!,
        );

        await tester.pumpWidget(
          _scopedApp(backendStore: backendStore, screenJson: screenJson),
        );

        expect(find.text('Nested fallback'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (widget) => widget is Positioned && widget.top == 8,
          ),
          findsNothing,
        );

        backendStore.dispose();
      },
    );

    testWidgets('renders flex sizing primitives in bounded row and column', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpColumn(
              children: <MpNode>[
                MpRow(
                  children: <MpNode>[
                    MpExpanded(flex: 2, child: MpText('Row expanded')),
                    MpFlexible(
                      flex: 3,
                      fit: 'tight',
                      child: MpText('Row flexible'),
                    ),
                  ],
                ),
                MpContainer(
                  height: 200,
                  child: MpColumn(
                    children: <MpNode>[
                      MpExpanded(flex: 4, child: MpText('Column expanded')),
                      MpFlexible(child: MpText('Column flexible')),
                    ],
                  ),
                ),
              ],
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(backendStore: backendStore, screenJson: screenJson),
      );

      expect(find.text('Row expanded'), findsOneWidget);
      expect(find.text('Row flexible'), findsOneWidget);
      expect(find.text('Column expanded'), findsOneWidget);
      expect(find.text('Column flexible'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Expanded && widget.flex == 2,
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Flexible && widget.flex == 3,
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Expanded && widget.flex == 4,
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Flexible &&
              widget.fit == FlexFit.loose &&
              widget.flex == 1,
        ),
        findsAtLeastNWidgets(1),
      );

      backendStore.dispose();
    });

    testWidgets('renders unbounded column flex nodes as safe fallback', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpScrollView(
              child: MpColumn(
                children: <MpNode>[
                  MpExpanded(flex: 5, child: MpText('Unbounded expanded')),
                  MpFlexible(
                    flex: 6,
                    fit: 'tight',
                    child: MpText('Unbounded flexible'),
                  ),
                ],
              ),
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(backendStore: backendStore, screenJson: screenJson),
      );

      expect(find.text('Unbounded expanded'), findsOneWidget);
      expect(find.text('Unbounded flexible'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Expanded && widget.flex == 5,
        ),
        findsNothing,
      );
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Flexible && widget.flex == 6,
        ),
        findsNothing,
      );

      backendStore.dispose();
    });

    testWidgets('renders standalone and nested flex nodes as normal fallback', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpColumn(
              children: <MpNode>[
                MpExpanded(flex: 7, child: MpText('Standalone expanded')),
                MpRow(
                  children: <MpNode>[
                    MpContainer(
                      child: MpFlexible(
                        flex: 8,
                        fit: 'tight',
                        child: MpText('Nested flexible'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(backendStore: backendStore, screenJson: screenJson),
      );

      expect(find.text('Standalone expanded'), findsOneWidget);
      expect(find.text('Nested flexible'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Expanded && widget.flex == 7,
        ),
        findsNothing,
      );
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Flexible && widget.flex == 8,
        ),
        findsNothing,
      );

      backendStore.dispose();
    });

    testWidgets('renders standalone spacer as safe zero-size fallback', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpSpacer(flex: 3),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(backendStore: backendStore, screenJson: screenJson),
      );

      expect(find.byType(Spacer), findsNothing);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is SizedBox && widget.width == 0 && widget.height == 0,
        ),
        findsWidgets,
      );

      backendStore.dispose();
    });

    testWidgets('auth button opens the SDK email auth sheet without tokens', (
      tester,
    ) async {
      final controller = MiniProgramAuthController(
        store: InMemoryMiniProgramAuthStore(),
        clock: () => DateTime.utc(2026, 6, 3, 12),
      );
      final connector = _AuthConnector();
      final backendStore = MiniProgramBackendStore();

      await tester.pumpWidget(
        MaterialApp(
          home: MiniProgramSdkScope(
            miniProgramId: 'coupon',
            hostBridge: _NoopHostBridge(),
            capabilityRegistry: CapabilityRegistry(const <CapabilityId>[
              CapabilityIds.auth,
            ]),
            backendConnector: connector,
            authController: controller,
            cacheManager: MiniProgramCacheManager.inMemory(),
            cachePolicy: const MiniProgramCachePolicy(),
            backendStore: backendStore,
            featureFlagEvaluator: const AllowAllFeatureFlagEvaluator(),
            logger: const DebugPrintSdkLogger(),
            openMiniProgramScreen: (_, _) async => _ok('openMiniProgramScreen'),
            resetMiniProgramStack: (_, _) async => _ok('resetMiniProgramStack'),
            replaceMiniProgramScreen: (_, _) async =>
                _ok('replaceMiniProgramScreen'),
            popMiniProgramScreen: (_, _) async => _ok('popMiniProgramScreen'),
            popToMiniProgramRoot: (_, _) async => _ok('popToMiniProgramRoot'),
            popToMiniProgramScreen: (_, _) async =>
                _ok('popToMiniProgramScreen'),
            child: Builder(
              builder: (context) {
                return const MpScreenRenderer().render(
                  MiniProgramRenderRequest(
                    context: context,
                    manifest: _mpManifest,
                    screenId: 'coupon_home',
                    screenJson: _uiGeneratedScreenConst,
                    logger: DebugPrintSdkLogger(),
                  ),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.textContaining('id-token'), findsNothing);
      expect(find.textContaining('refresh-token'), findsNothing);

      backendStore.dispose();
    });

    testWidgets('authBuilder renders auth state and sign-out action', (
      tester,
    ) async {
      final store = InMemoryMiniProgramAuthStore();
      await store.write('coupon', _session());
      final controller = MiniProgramAuthController(
        store: store,
        clock: _fixedNow,
      );
      await controller.restore(miniProgramId: 'coupon', connector: null);

      final backendStore = MiniProgramBackendStore();
      final cacheManager = MiniProgramCacheManager.inMemory();
      await cacheManager.set(
        appId: 'coupon',
        key: 'login_state',
        value: true,
        bucket: MiniProgramCacheBucket.session,
      );
      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          authController: controller,
          backendConnector: _AuthConnector(),
          cacheManager: cacheManager,
          screenJson: _authBuilderScreen,
        ),
      );
      await tester.pump();

      expect(find.text('Signed in as user@example.com'), findsOneWidget);
      expect(find.textContaining('id-token'), findsNothing);

      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();

      expect(controller.snapshot('coupon').signedOut, isTrue);
      expect(find.text('Signed out'), findsOneWidget);
      expect(
        await cacheManager.has(
          appId: 'coupon',
          key: 'login_state',
          bucket: MiniProgramCacheBucket.session,
        ),
        isFalse,
      );

      backendStore.dispose();
    });

    testWidgets('backendBuilder queries data with auth bearer bindings', (
      tester,
    ) async {
      final authStore = InMemoryMiniProgramAuthStore();
      await authStore.write('coupon', _session());
      final controller = MiniProgramAuthController(
        store: authStore,
        clock: _fixedNow,
      );
      await controller.restore(miniProgramId: 'coupon', connector: null);
      final connector = _RecordingBackendConnector(
        responses: <MiniProgramBackendResult>[
          MiniProgramBackendResult.success(
            endpoint: 'home/bootstrap',
            method: 'GET',
            data: const <String, dynamic>{'title': 'Backend title'},
          ),
        ],
      );
      final backendStore = MiniProgramBackendStore();

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          authController: controller,
          backendConnector: connector,
          screenJson: _backendBuilderScreen,
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('Backend title'), findsOneWidget);
      expect(connector.calls.single.endpoint, 'home/bootstrap');
      expect(
        connector.calls.single.headers['authorization'],
        'Bearer id-token',
      );

      backendStore.dispose();
    });

    testWidgets(
      'backend.call uses optional runtime middle-server API and fails predictably without it',
      (tester) async {
        final connector = _RecordingBackendConnector(
          responses: <MiniProgramBackendResult>[
            _runtimeApiSuccess(
              requestId: 'runtime_call',
              endpoint: '/products',
              data: const <String, dynamic>{'title': 'Runtime product'},
            ),
          ],
        );

        final success =
            await _runMpAction(
                  tester,
                  _jsonAction(
                    MpBackend.call(
                      requestId: 'runtime_call',
                      endpoint: '/products',
                    ),
                  ),
                  backendConnector: connector,
                )
                as MiniProgramBackendResult;

        expect(success.isSuccess, isTrue);
        expect(success.data['title'], 'Runtime product');
        expect(success.data['traceId'], 'trace_runtime_success');
        expect(connector.calls.single.endpoint, '/products');

        final failure =
            await _runMpAction(
                  tester,
                  _jsonAction(
                    MpBackend.call(
                      requestId: 'runtime_call',
                      endpoint: '/products',
                    ),
                  ),
                )
                as MiniProgramBackendResult;

        expect(failure.isFailure, isTrue);
        expect(failure.errorCode, 'publisher_backend_not_configured');
        expect(
          failure.message,
          'Publisher API is not configured for mini-program "coupon".',
        );
      },
    );

    testWidgets(
      'backend.query writes runtime API snapshots and no-API failure snapshots',
      (tester) async {
        final connector = _RecordingBackendConnector(
          responses: <MiniProgramBackendResult>[
            _runtimeApiSuccess(
              requestId: 'products_query',
              endpoint: '/products',
              data: const <String, dynamic>{'title': 'Runtime products'},
            ),
          ],
        );
        final backendStore = MiniProgramBackendStore();

        final success =
            await _runMpAction(
                  tester,
                  _jsonAction(
                    MpBackend.query(
                      requestId: 'products_query',
                      endpoint: '/products',
                    ),
                  ),
                  backendConnector: connector,
                  backendStore: backendStore,
                )
                as Map<String, dynamic>;

        expect(success['status'], 'success');
        expect(success['data'], containsPair('title', 'Runtime products'));
        expect(
          success['data'],
          containsPair('traceId', 'trace_runtime_success'),
        );
        expect(backendStore.snapshot('products_query').isSuccess, isTrue);
        expect(connector.calls.single.endpoint, '/products');
        backendStore.dispose();

        final missingBackendStore = MiniProgramBackendStore();
        final failure =
            await _runMpAction(
                  tester,
                  _jsonAction(
                    MpBackend.query(
                      requestId: 'products_query',
                      endpoint: '/products',
                    ),
                  ),
                  backendStore: missingBackendStore,
                )
                as Map<String, dynamic>;

        expect(failure['status'], 'failed');
        expect(failure['errorCode'], 'publisher_backend_not_configured');
        expect(
          failure['message'],
          'Publisher API is not configured for mini-program "coupon".',
        );
        expect(
          missingBackendStore.snapshot('products_query').isFailure,
          isTrue,
        );
        missingBackendStore.dispose();
      },
    );

    testWidgets('backendBuilder renders no-API failure state gracefully', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpBackendBuilder(
              requestId: 'home',
              endpoint: 'home/bootstrap',
              loading: MpText('Loading runtime API'),
              error: MpText('Runtime API error: {{backend.home.message}}'),
              child: MpText('{{backend.home.data.title}}'),
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(backendStore: backendStore, screenJson: screenJson),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Runtime API error: Publisher API is not configured for mini-program "coupon".',
        ),
        findsOneWidget,
      );
      backendStore.dispose();
    });

    testWidgets('pagedBackendBuilder appends items through load more', (
      tester,
    ) async {
      final connector = _RecordingBackendConnector(
        responses: <MiniProgramBackendResult>[
          MiniProgramBackendResult.success(
            endpoint: 'coupons/page?limit=1',
            method: 'GET',
            data: const <String, dynamic>{
              'items': [
                <String, dynamic>{'title': 'Coupon 1'},
              ],
              'nextCursor': 'coupon-1',
              'hasMore': true,
            },
          ),
          MiniProgramBackendResult.success(
            endpoint: 'coupons/page?limit=1&cursor=coupon-1',
            method: 'GET',
            data: const <String, dynamic>{
              'items': [
                <String, dynamic>{'title': 'Coupon 2'},
              ],
              'hasMore': false,
            },
          ),
        ],
      );
      final backendStore = MiniProgramBackendStore();

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          backendConnector: connector,
          screenJson: _pagedBuilderScreen,
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('Coupon 1'), findsOneWidget);
      expect(find.text('Load more'), findsOneWidget);

      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();

      expect(find.text('Coupon 1'), findsOneWidget);
      expect(find.text('Coupon 2'), findsOneWidget);
      expect(find.text('No more coupons'), findsOneWidget);
      expect(connector.calls, hasLength(2));
      expect(
        connector.calls.last.endpoint,
        'coupons/page?limit=1&cursor=coupon-1',
      );

      backendStore.dispose();
    });

    testWidgets('a paged refresh keeps focus on the same keyed item', (
      tester,
    ) async {
      const a = {'id': 'a', 'label': 'Row Alpha'};
      const b = {'id': 'b', 'label': 'Row Beta'};
      final refreshed = Completer<MiniProgramBackendResult>();
      final connector = _FutureBackendConnector(
        responses: [
          MiniProgramBackendResult.success(
            data: {
              'items': [a, b],
            },
          ),
          refreshed.future,
        ],
      );
      final backendStore = MiniProgramBackendStore();
      final state = MpStateManager();
      final screen = _jsonMap(
        MpProgram(
          screens: {
            'coupon_home': () => MpPagedBackendBuilder(
              requestId: 'paged',
              endpoint: 'items',
              itemKeyPath: 'id',
              loading: MpText('Refreshing rows'),
              itemTemplate: MpColumn(
                children: [
                  MpText('{{item.label}}'),
                  MpStateTextField(stateKey: 'draft', label: 'Notes'),
                ],
              ),
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );
      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          backendConnector: connector,
          stateManager: state,
          screenJson: screen,
        ),
      );
      await tester.pumpAndSettle();
      FocusNode focusAt(int index) => tester
          .widget<EditableText>(find.byType(EditableText).at(index))
          .focusNode;
      final focus = focusAt(0)..requestFocus();
      await tester.pump();

      final request = backendStore.runPagedQuery(
        connector: connector,
        miniProgramId: 'coupon',
        query: const MiniProgramPagedBackendQuery(
          requestId: 'paged',
          endpoint: 'items',
          forceRefresh: true,
        ),
      );
      await tester.pump();
      expect(find.text('Refreshing rows'), findsOneWidget);
      expect(focusAt(0), same(focus));
      expect(focus.hasFocus, isTrue);

      refreshed.complete(
        MiniProgramBackendResult.success(
          data: {
            'items': [b, a],
          },
        ),
      );
      await request;
      await tester.pump();
      expect(find.text('Refreshing rows'), findsNothing);
      expect(focusAt(1), same(focus));
      expect(focus.hasFocus, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      state.dispose();
      backendStore.dispose();
    });

    testWidgets('pagedBackendBuilder keeps items on load-more failure', (
      tester,
    ) async {
      final secondPage = Completer<MiniProgramBackendResult>();
      final connector = _FutureBackendConnector(
        responses: <FutureOr<MiniProgramBackendResult>>[
          MiniProgramBackendResult.success(
            endpoint: 'coupons/page?limit=1',
            method: 'GET',
            data: const <String, dynamic>{
              'items': [
                <String, dynamic>{'title': 'Coupon 1'},
              ],
              'nextCursor': 'coupon-1',
              'hasMore': true,
            },
          ),
          secondPage.future,
        ],
      );
      final backendStore = MiniProgramBackendStore();

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          backendConnector: connector,
          screenJson: _pagedBuilderScreen,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Load more'));
      await tester.pump();

      expect(find.text('Coupon 1'), findsOneWidget);
      expect(find.text('Loading more coupons'), findsOneWidget);

      secondPage.complete(
        MiniProgramBackendResult.failed(
          endpoint: 'coupons/page?limit=1&cursor=coupon-1',
          method: 'GET',
          message: 'Load failed',
          errorCode: 'load_failed',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Coupon 1'), findsOneWidget);
      expect(find.text('Load failed'), findsOneWidget);

      backendStore.dispose();
    });

    testWidgets('navigation actions call existing mini-program handlers', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      String? openedScreenId;

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          screenJson: _navigationScreen,
          openMiniProgramScreen: (payload, _) async {
            openedScreenId = payload.screenId;
            return _ok(ActionNames.openMiniProgramScreen);
          },
        ),
      );

      await tester.tap(find.text('Open details'));
      await tester.pump();

      expect(openedScreenId, 'coupon_details');

      backendStore.dispose();
    });

    testWidgets('stateBuilder rebuilds from state actions and sequence', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpColumn(
              children: <MpNode>[
                MpStateBuilder(
                  keys: const <String>['count'],
                  child: MpText('Count: {{state.count}}'),
                ),
                MpPrimaryButton(
                  label: 'Add one',
                  onPressed: MpState.increment('count'),
                ),
                MpSecondaryButton(
                  label: 'Set two',
                  onPressed: MpAction.sequence(<MpAction>[
                    MpState.set('count', 1),
                    MpState.increment('count'),
                  ]),
                ),
              ],
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: stateManager,
          screenJson: screenJson,
        ),
      );

      expect(find.text('Count: '), findsOneWidget);

      await tester.tap(find.text('Add one'));
      await tester.pump();

      expect(find.text('Count: 1'), findsOneWidget);

      stateManager.set('unrelated', 99);
      await tester.pump();

      expect(find.text('Count: 1'), findsOneWidget);

      await tester.tap(find.text('Set two'));
      await tester.pump();

      expect(find.text('Count: 2'), findsOneWidget);

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets('state text and list actions transform bound values safely', (
      tester,
    ) async {
      final state = MpStateManager();

      await _runMpAction(
        tester,
        _jsonAction(MpState.appendText('editor.value', 'A')),
        stateManager: state,
      );
      await _runMpAction(
        tester,
        _jsonAction(MpState.appendText('editor.value', '🙂')),
        stateManager: state,
      );
      await _runMpAction(
        tester,
        _jsonAction(MpState.backspace('editor.value')),
        stateManager: state,
      );
      expect(state.get<String>('editor.value'), 'A');

      for (final value in <int>[1, 2, 3]) {
        await _runMpAction(
          tester,
          _jsonAction(MpState.listAppend('items', value, maxItems: 2)),
          stateManager: state,
        );
      }
      expect(state.get<List<Object?>>('items'), <Object?>[2, 3]);

      await _runMpAction(
        tester,
        _jsonAction(MpState.listPrepend('items', 1, maxItems: 3)),
        stateManager: state,
      );
      await _runMpAction(
        tester,
        _jsonAction(MpState.listInsert('items', 1, <String, Object?>{'id': 7})),
        stateManager: state,
      );
      await _runMpAction(
        tester,
        _jsonAction(
          MpState.listRemoveValue('items', <String, Object?>{'id': 7}),
        ),
        stateManager: state,
      );
      await _runMpAction(
        tester,
        _jsonAction(MpState.listRemoveAt('items', 2)),
        stateManager: state,
      );
      expect(state.get<List<Object?>>('items'), <Object?>[1, 2]);

      state.set('items', 'wrong type');
      final failure =
          await _runMpAction(
                tester,
                _jsonAction(MpState.listAppend('items', 4)),
                stateManager: state,
              )
              as HostActionResult;
      expect(failure.errorCode, MiniProgramErrorCodes.stateInvalidValue);
      expect(state.get<String>('items'), 'wrong type');

      state.dispose();
    });

    testWidgets('state defaults numeric mutations copy and toggle are safe', (
      tester,
    ) async {
      final state = MpStateManager()..set('cart.step', 3);

      final firstDefault =
          await _runMpAction(
                tester,
                _jsonAction(MpState.setDefault('cart.quantity', 2)),
                stateManager: state,
              )
              as HostActionResult;
      final secondDefault =
          await _runMpAction(
                tester,
                _jsonAction(MpState.setDefault('cart.quantity', 50)),
                stateManager: state,
              )
              as HostActionResult;
      expect(firstDefault.data['changed'], isTrue);
      expect(secondDefault.data['changed'], isFalse);
      expect(state.get<num>('cart.quantity'), 2);

      final increment =
          await _runMpAction(
                tester,
                _jsonAction(
                  MpState.increment(
                    'cart.quantity',
                    by: '{{state.cart.step}}',
                    max: 4,
                  ),
                ),
                stateManager: state,
              )
              as HostActionResult;
      expect(increment.data['previousValue'], 2);
      expect(increment.data['value'], 4);
      expect(increment.data['clamped'], isTrue);
      expect(state.get<num>('cart.quantity'), 4);

      await _runMpAction(
        tester,
        _jsonAction(MpState.decrement('cart.quantity', by: 10, min: 0)),
        stateManager: state,
      );
      expect(state.get<num>('cart.quantity'), 0);

      await _runMpAction(
        tester,
        _jsonAction(MpState.increment('new.counter', by: 2, defaultValue: 5)),
        stateManager: state,
      );
      expect(state.get<num>('new.counter'), 7);

      state.set('source.value', <String, Object?>{
        'items': <Object?>[1, 2],
      });
      await _runMpAction(
        tester,
        _jsonAction(MpState.copy(from: 'source.value', to: 'target.value')),
        stateManager: state,
      );
      state.set('source.value', <String, Object?>{
        'items': <Object?>[9],
      });
      expect(state.get<Map<String, dynamic>>('target.value'), {
        'items': <Object?>[1, 2],
      });

      state.set('source.number', 12.5);
      await _runMpAction(
        tester,
        _jsonAction(
          MpState.copy(
            from: 'source.number',
            to: 'target.text',
            convertTo: 'text',
          ),
        ),
        stateManager: state,
      );
      expect(state.get<String>('target.text'), '12.5');

      state.set('source.text', '42');
      await _runMpAction(
        tester,
        _jsonAction(
          MpState.copy(
            from: 'source.text',
            to: 'target.number',
            convertTo: 'number',
          ),
        ),
        stateManager: state,
      );
      expect(state.get<num>('target.number'), 42);

      state.set('target.preserved', 8);
      state.set('source.invalid', 'not-a-number');
      final copyFailure =
          await _runMpAction(
                tester,
                _jsonAction(
                  MpState.copy(
                    from: 'source.invalid',
                    to: 'target.preserved',
                    convertTo: 'number',
                  ),
                ),
                stateManager: state,
              )
              as HostActionResult;
      expect(copyFailure.errorCode, MiniProgramErrorCodes.stateInvalidValue);
      expect(state.get<num>('target.preserved'), 8);

      await _runMpAction(
        tester,
        _jsonAction(MpState.toggle('settings.enabled')),
        stateManager: state,
      );
      expect(state.get<bool>('settings.enabled'), isTrue);
      await _runMpAction(
        tester,
        _jsonAction(MpState.toggle('settings.enabled')),
        stateManager: state,
      );
      expect(state.get<bool>('settings.enabled'), isFalse);

      state.set('settings.invalid', 'yes');
      final toggleFailure =
          await _runMpAction(
                tester,
                _jsonAction(MpState.toggle('settings.invalid')),
                stateManager: state,
              )
              as HostActionResult;
      expect(toggleFailure.errorCode, MiniProgramErrorCodes.stateInvalidValue);
      expect(state.get<String>('settings.invalid'), 'yes');

      state.dispose();
    });

    testWidgets('state.patch applies bindings atomically and reports changes', (
      tester,
    ) async {
      final state = MpStateManager()
        ..set('source.total', 120)
        ..set('checkout.error', 'stale');

      final result =
          await _runMpAction(
                tester,
                _jsonAction(
                  MpState.patch(
                    const <String, Object?>{
                      'checkout.total': '{{state.source.total}}',
                      'checkout.ready': true,
                    },
                    remove: const <String>['checkout.error'],
                  ),
                ),
                stateManager: state,
              )
              as HostActionResult;

      expect(result.isSuccess, isTrue);
      expect(result.data['changedKeys'], <String>[
        'checkout.ready',
        'checkout.total',
      ]);
      expect(result.data['removedKeys'], <String>['checkout.error']);
      expect(state.get<num>('checkout.total'), 120);
      expect(state.get<bool>('checkout.ready'), isTrue);
      expect(state.contains('checkout.error'), isFalse);
      state.dispose();
    });

    testWidgets('state quota failures return a stable code and roll back', (
      tester,
    ) async {
      final state = MpStateManager(
        policy: const MiniProgramLiveStatePolicy(
          maxBytes: 100,
          maxEntries: 20,
          maxValueBytes: 5,
          maxDepth: 10,
        ),
      )..set('value', 'ok');

      final result =
          await _runMpAction(
                tester,
                _jsonAction(MpState.set('value', 'too-long')),
                stateManager: state,
              )
              as HostActionResult;

      expect(result.errorCode, MiniProgramErrorCodes.stateLimitExceeded);
      expect(result.data['metric'], 'maxValueBytes');
      expect(state.get<String>('value'), 'ok');
      state.dispose();
    });

    testWidgets('initialize runs once per mount and clears stale errors', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final state = MpStateManager()..set('screen.error', 'stale');
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpInitialize(
              actions: <MpAction>[MpState.increment('screen.count')],
              statusState: 'screen.status',
              errorState: 'screen.error',
              loading: MpText('Initializing'),
              error: MpText('Initialization error'),
              child: MpText('Ready {{state.screen.count}}'),
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: state,
          screenJson: screenJson,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ready 1'), findsOneWidget);
      expect(state.get<String>('screen.status'), 'success');
      expect(state.contains('screen.error'), isFalse);

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: state,
          screenJson: screenJson,
        ),
      );
      await tester.pumpAndSettle();
      expect(state.get<num>('screen.count'), 1);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: state,
          screenJson: screenJson,
        ),
      );
      await tester.pumpAndSettle();
      expect(state.get<num>('screen.count'), 2);

      state.dispose();
      backendStore.dispose();
    });

    testWidgets('initialize writes structured failure after retries', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final state = MpStateManager()..set('screen.count', 'invalid');
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpInitialize(
              actions: <MpAction>[MpState.increment('screen.count')],
              statusState: 'screen.status',
              errorState: 'screen.error',
              retry: 1,
              retryDelay: Duration.zero,
              error: MpText('Initialization error'),
              child: MpText('Ready'),
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: state,
          screenJson: screenJson,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Initialization error'), findsOneWidget);
      expect(state.get<String>('screen.status'), 'error');
      expect(state.get<Map<String, dynamic>>('screen.error'), <String, dynamic>{
        'action': 'state.increment',
        'code': MiniProgramErrorCodes.stateInvalidValue,
        'message': 'Mp state.increment requires finite numeric values.',
      });
      state.dispose();
      backendStore.dispose();
    });

    testWidgets('stateScope removes its owned prefix on disposal', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final state = MpStateManager();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () =>
                MpStateScope(prefix: 'checkout', child: MpText('Checkout')),
          },
        ).buildScreensJson()['coupon_home']!,
      );
      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: state,
          screenJson: screenJson,
        ),
      );
      state.set('checkout.total', 50);
      state.set('global.keep', true);

      await tester.pumpWidget(const SizedBox.shrink());

      expect(state.contains('checkout'), isFalse);
      expect(state.get<bool>('global.keep'), isTrue);
      state.dispose();
      backendStore.dispose();
    });

    testWidgets('cache.info writes only app-visible policy and usage', (
      tester,
    ) async {
      final cacheManager = MiniProgramCacheManager.inMemory();
      const policy = MiniProgramCachePolicy(
        maxBytes: 100,
        maxStateBytes: 40,
        stateInactiveTtl: Duration(days: 7),
        allowedMiniProgramCacheBuckets: <MiniProgramCacheBucket>{
          MiniProgramCacheBucket.state,
        },
      );
      await cacheManager.set(
        appId: 'coupon',
        key: 'history',
        value: 1,
        bucket: MiniProgramCacheBucket.state,
        sizeBytes: 8,
        policy: policy,
      );
      await cacheManager.set(
        appId: 'coupon',
        key: 'session',
        value: 'private',
        bucket: MiniProgramCacheBucket.session,
        sizeBytes: 12,
        policy: policy,
      );
      final state = MpStateManager();

      final result =
          await _runMpAction(
                tester,
                _jsonAction(MpCache.info(targetState: 'cache.info')),
                cacheManager: cacheManager,
                cachePolicy: policy,
                stateManager: state,
              )
              as HostActionResult;
      final info = state.get<Map<String, dynamic>>('cache.info')!;
      expect(result.data, info);
      expect(info['usedBytes'], 8);
      expect(info['entryCount'], 1);
      final buckets = info['buckets']! as Map<String, dynamic>;
      expect(buckets, isNot(contains('session')));
      expect(
        (buckets['state'] as Map<String, dynamic>)['ttlMs'],
        const Duration(days: 7).inMilliseconds,
      );
      expect((buckets['data'] as Map<String, dynamic>)['enabled'], isFalse);
      state.dispose();
    });

    testWidgets(
      'location action writes accepted result and clears stale errors',
      (tester) async {
        final state = MpStateManager()
          ..set('location.error', <String, dynamic>{'code': 'stale'});
        final capturedAt = DateTime.utc(2026, 7, 15, 12);
        final result =
            await _runMpAction(
                  tester,
                  _jsonAction(
                    MpLocation.getCurrent(
                      timeout: const Duration(seconds: 10),
                      targetState: 'location.current',
                      statusState: 'location.status',
                      errorState: 'location.error',
                      requestId: 'current-location',
                    ),
                  ),
                  stateManager: state,
                  locationPolicy: const MiniProgramLocationPolicy(
                    enabled: true,
                  ),
                  locationProvider: _ResultLocationProvider(
                    MiniProgramLocationResult(
                      latitude: 23.8103,
                      longitude: 90.4125,
                      accuracyMeters: 900,
                      capturedAtUtc: capturedAt,
                    ),
                  ),
                )
                as HostActionResult;

        expect(result.isSuccess, isTrue);
        expect(result.requestId, 'current-location');
        expect(result.data['latitude'], 23.8103);
        expect(state.get<String>('location.status'), 'success');
        expect(state.contains('location.error'), isFalse);
        expect(
          state.get<Map<String, dynamic>>('location.current'),
          containsPair('source', 'device'),
        );
        state.dispose();
      },
    );

    testWidgets(
      'location action enforces policy and preserves the previous target',
      (tester) async {
        final state = MpStateManager()
          ..set('location.current', <String, dynamic>{'latitude': 1});
        final action = _jsonAction(
          MpLocation.getCurrent(
            timeout: const Duration(seconds: 10),
            targetState: 'location.current',
            statusState: 'location.status',
            errorState: 'location.error',
            requestId: 'denied-location',
          ),
        );

        final denied =
            await _runMpAction(tester, action, stateManager: state)
                as HostActionResult;
        expect(denied.errorCode, MiniProgramErrorCodes.locationNotAccepted);
        expect(state.get<String>('location.status'), 'error');
        expect(
          state.get<Map<String, dynamic>>('location.current'),
          <String, dynamic>{'latitude': 1},
        );

        final unavailable =
            await _runMpAction(
                  tester,
                  action,
                  stateManager: state,
                  locationPolicy: const MiniProgramLocationPolicy(
                    enabled: true,
                  ),
                )
                as HostActionResult;
        expect(
          unavailable.errorCode,
          MiniProgramErrorCodes.locationUnavailable,
        );
        expect(
          state.get<Map<String, dynamic>>('location.current'),
          <String, dynamic>{'latitude': 1},
        );
        state.dispose();
      },
    );

    testWidgets('location action propagates stable provider failures', (
      tester,
    ) async {
      for (final code in <String>[
        MiniProgramErrorCodes.locationPermissionDenied,
        MiniProgramErrorCodes.locationPermissionDeniedPermanently,
        MiniProgramErrorCodes.locationServiceDisabled,
        MiniProgramErrorCodes.locationTimeout,
        MiniProgramErrorCodes.locationRequestInProgress,
      ]) {
        final state = MpStateManager();
        final result =
            await _runMpAction(
                  tester,
                  _jsonAction(
                    MpLocation.getCurrent(
                      timeout: const Duration(seconds: 10),
                      targetState: 'location.current',
                      statusState: 'location.status',
                      errorState: 'location.error',
                      requestId: 'location-$code',
                    ),
                  ),
                  stateManager: state,
                  locationPolicy: const MiniProgramLocationPolicy(
                    enabled: true,
                  ),
                  locationProvider: _FailingLocationProvider(
                    MiniProgramLocationException(
                      errorCode: code,
                      message: 'Provider failure: $code',
                    ),
                  ),
                )
                as HostActionResult;
        expect(result.errorCode, code);
        expect(
          state.get<Map<String, dynamic>>('location.error'),
          containsPair('code', code),
        );
        state.dispose();
      }
    });

    testWidgets('location action rejects invalid provider results', (
      tester,
    ) async {
      final state = MpStateManager();
      final result =
          await _runMpAction(
                tester,
                _jsonAction(
                  MpLocation.getCurrent(
                    timeout: const Duration(seconds: 10),
                    targetState: 'location.current',
                    errorState: 'location.error',
                  ),
                ),
                stateManager: state,
                locationPolicy: const MiniProgramLocationPolicy(enabled: true),
                locationProvider: _ResultLocationProvider(
                  MiniProgramLocationResult(
                    latitude: 100,
                    longitude: 90,
                    accuracyMeters: 10,
                    capturedAtUtc: DateTime.utc(2026),
                  ),
                ),
              )
              as HostActionResult;

      expect(result.errorCode, MiniProgramErrorCodes.locationInvalidResult);
      expect(state.contains('location.current'), isFalse);
      state.dispose();
    });

    testWidgets('camera action enforces policy and writes opaque metadata', (
      tester,
    ) async {
      final state = MpStateManager()
        ..set('camera.photo', <String, dynamic>{'old': true});
      final action = _jsonAction(
        MpCamera.capturePhoto(
          maxWidth: 1920,
          maxHeight: 1080,
          targetState: 'camera.photo',
          statusState: 'camera.status',
          errorState: 'camera.error',
          requestId: 'photo-one',
        ),
      );
      final denied =
          await _runMpAction(tester, action, stateManager: state)
              as HostActionResult;
      expect(denied.errorCode, MiniProgramErrorCodes.cameraNotAccepted);
      expect(state.get<Map<String, dynamic>>('camera.photo'), <String, dynamic>{
        'old': true,
      });

      final provider = _ResultCameraProvider();
      final manager = MiniProgramCameraManager(provider);
      final success =
          await _runMpAction(
                tester,
                action,
                stateManager: state,
                cameraManager: manager,
                cameraPolicy: const MiniProgramCameraPolicy(
                  enabled: true,
                  allowPhotoCapture: true,
                ),
              )
              as HostActionResult;
      expect(success.isSuccess, isTrue);
      expect(success.requestId, 'photo-one');
      final photo = state.get<Map<String, dynamic>>('camera.photo')!;
      expect(photo['mediaRef'], 'camera-media-1');
      expect(photo, isNot(contains('path')));
      expect(photo, isNot(contains('uri')));
      expect(state.get<String>('camera.status'), 'success');
      await manager.dispose();
      state.dispose();
    });

    testWidgets('flashlight actions enforce policy and update status', (
      tester,
    ) async {
      final state = MpStateManager();
      final denied =
          await _runMpAction(
                tester,
                _jsonAction(MpFlashlight.turnOn(targetState: 'torch.value')),
                stateManager: state,
              )
              as HostActionResult;
      expect(denied.errorCode, MiniProgramErrorCodes.flashlightNotAccepted);

      final provider = _ResultFlashlightProvider();
      final manager = MiniProgramFlashlightManager(provider);
      final success =
          await _runMpAction(
                tester,
                _jsonAction(
                  MpFlashlight.turnOn(
                    targetState: 'torch.value',
                    statusState: 'torch.status',
                  ),
                ),
                stateManager: state,
                flashlightManager: manager,
                flashlightPolicy: const MiniProgramFlashlightPolicy(
                  enabled: true,
                ),
              )
              as HostActionResult;
      expect(success.isSuccess, isTrue);
      expect(state.get<Map<String, dynamic>>('torch.value'), <String, dynamic>{
        'available': true,
        'enabled': true,
      });
      await manager.releaseFor('coupon');
      expect(provider.enabled, isFalse);
      await manager.dispose();
      state.dispose();
    });

    testWidgets(
      'file upload streams through the host provider and writes metadata only',
      (tester) async {
        final state = MpStateManager()
          ..set('files.error', <String, dynamic>{'code': 'stale'});
        final connector = _TestFileBackendConnector();
        final provider = _TestFileTransferProvider();
        final manager = MiniProgramFileTransferManager(provider);
        final mediaProvider = _TestMediaProvider();
        final mediaManager = MiniProgramMediaManager(mediaProvider)
          ..register(miniProgramId: 'coupon', mediaRef: 'camera-media-1');
        final result =
            await _runMpAction(
                  tester,
                  _jsonAction(
                    MpFile.upload(
                      endpoint: 'files/upload',
                      mimeTypes: const <String>['application/pdf'],
                      multiple: true,
                      mediaRefs: const <String>['camera-media-1'],
                      metadata: const <String, Object?>{'folderId': 'inbox'},
                      progressState: 'files.progress',
                      targetState: 'files.result',
                      statusState: 'files.status',
                      errorState: 'files.error',
                      requestId: 'upload-one',
                    ),
                  ),
                  stateManager: state,
                  backendConnector: connector,
                  fileTransferManager: manager,
                  mediaManager: mediaManager,
                  filePolicy: const MiniProgramFilePolicy(
                    enabled: true,
                    allowUpload: true,
                    allowedMimeTypes: <String>{'application/pdf'},
                    maxFileBytes: 15,
                    maxFilesPerUpload: 2,
                  ),
                )
                as HostActionResult;

        expect(result.isSuccess, isTrue);
        expect(result.requestId, 'upload-one');
        expect(result.data['data'], containsPair('fileId', 'remote-1'));
        expect(state.get<String>('files.status'), 'success');
        expect(state.contains('files.error'), isFalse);
        expect(
          state.get<Map<String, dynamic>>('files.progress'),
          containsPair('status', 'completed'),
        );
        expect(
          state.get<Map<String, dynamic>>('files.result'),
          isNot(contains('path')),
        );
        expect(provider.uploadRequest?.metadata, <String, dynamic>{
          'folderId': 'inbox',
        });
        expect(provider.uploadRequest?.multiple, isTrue);
        expect(provider.uploadRequest?.mediaRefs, <String>['camera-media-1']);
        expect(provider.uploadRequest?.maxFiles, 2);
        expect(provider.uploadRequest?.maxFileBytes, 15);
        expect(connector.resolvedRequest?.endpoint, 'files/upload');
        await manager.dispose();
        await mediaManager.dispose();
        state.dispose();
      },
    );

    testWidgets('media release clears an app-owned temporary reference', (
      tester,
    ) async {
      final state = MpStateManager();
      final provider = _TestMediaProvider();
      final manager = MiniProgramMediaManager(provider)
        ..register(miniProgramId: 'coupon', mediaRef: 'camera-media-1');
      final result =
          await _runMpAction(
                tester,
                _jsonAction(
                  MpMedia.release(
                    mediaRef: 'camera-media-1',
                    targetState: 'media.release',
                    statusState: 'media.status',
                    errorState: 'media.error',
                  ),
                ),
                stateManager: state,
                mediaManager: manager,
              )
              as HostActionResult;

      expect(result.isSuccess, isTrue);
      expect(state.get<String>('media.status'), 'success');
      expect(
        state.get<Map<String, dynamic>>('media.release'),
        containsPair('released', true),
      );
      expect(provider.released, <String>['coupon:camera-media-1']);
      await manager.dispose();
      state.dispose();
    });

    testWidgets(
      'file download enforces host policy and preserves previous target',
      (tester) async {
        final state = MpStateManager()
          ..set('files.result', <String, dynamic>{'existing': true});
        final action = _jsonAction(
          MpFile.download(
            endpoint: 'files/download',
            expectedMimeType: 'application/pdf',
            progressState: 'files.progress',
            targetState: 'files.result',
            statusState: 'files.status',
            errorState: 'files.error',
          ),
        );
        final denied =
            await _runMpAction(tester, action, stateManager: state)
                as HostActionResult;
        expect(denied.errorCode, MiniProgramErrorCodes.fileNotAccepted);
        expect(
          state.get<Map<String, dynamic>>('files.result'),
          <String, dynamic>{'existing': true},
        );

        final provider = _TestFileTransferProvider();
        final manager = MiniProgramFileTransferManager(provider);
        final rejected =
            await _runMpAction(
                  tester,
                  action,
                  stateManager: state,
                  backendConnector: _TestFileBackendConnector(),
                  fileTransferManager: manager,
                  filePolicy: const MiniProgramFilePolicy(
                    enabled: true,
                    allowDownload: true,
                    allowedMimeTypes: <String>{'image/*'},
                  ),
                )
                as HostActionResult;
        expect(rejected.errorCode, MiniProgramErrorCodes.fileTypeNotAccepted);
        expect(
          state.get<Map<String, dynamic>>('files.result'),
          <String, dynamic>{'existing': true},
        );

        final accepted =
            await _runMpAction(
                  tester,
                  action,
                  stateManager: state,
                  backendConnector: _TestFileBackendConnector(),
                  fileTransferManager: manager,
                  filePolicy: const MiniProgramFilePolicy(
                    enabled: true,
                    allowDownload: true,
                    allowedMimeTypes: <String>{'application/pdf'},
                    allowedDestinations: <MiniProgramFileDownloadDestination>{
                      MiniProgramFileDownloadDestination.downloads,
                    },
                  ),
                )
                as HostActionResult;
        expect(accepted.isSuccess, isTrue);
        expect(accepted.data['destination'], 'downloads');

        await manager.dispose();
        state.dispose();
      },
    );

    testWidgets('file download rejects a provider destination mismatch', (
      tester,
    ) async {
      final state = MpStateManager()
        ..set('files.result', <String, dynamic>{'existing': true});
      final provider = _TestFileTransferProvider(
        downloadDestinationOverride: 'choose',
      );
      final manager = MiniProgramFileTransferManager(provider);
      final result =
          await _runMpAction(
                tester,
                _jsonAction(
                  MpFile.download(
                    endpoint: 'files/download',
                    progressState: 'files.progress',
                    targetState: 'files.result',
                    errorState: 'files.error',
                  ),
                ),
                stateManager: state,
                backendConnector: _TestFileBackendConnector(),
                fileTransferManager: manager,
                filePolicy: const MiniProgramFilePolicy(
                  enabled: true,
                  allowDownload: true,
                ),
              )
              as HostActionResult;

      expect(result.errorCode, MiniProgramErrorCodes.fileInvalidResult);
      expect(state.get<Map<String, dynamic>>('files.result'), <String, dynamic>{
        'existing': true,
      });
      await manager.dispose();
      state.dispose();
    });

    testWidgets(
      'math evaluate covers parser precedence functions and bindings',
      (tester) async {
        final state = MpStateManager()..set('input.x', 9);
        final cases = <(String, num)>[
          ('2 + 3 * 4', 14),
          ('2^3^2', 512),
          ('-2^2', -4),
          ('50%', 0.5),
          ('sqrt(81) + mod(10, 4)', 11),
          ('0.1 + 0.2', 0.3),
        ];

        for (final (expression, expected) in cases) {
          final result =
              await _runMpAction(
                    tester,
                    _jsonAction(
                      MpMath.evaluate(
                        expression: expression,
                        targetState: 'math.result',
                      ),
                    ),
                    stateManager: state,
                  )
                  as HostActionResult;
          expect(result.isSuccess, isTrue, reason: expression);
          expect(state.get<num>('math.result'), expected, reason: expression);
        }

        await _runMpAction(
          tester,
          _jsonAction(
            MpMath.evaluate(
              expression: 'sin(30) + x',
              variables: const <String, Object?>{'x': '{{state.input.x}}'},
              targetState: 'math.result',
              angleMode: 'degrees',
            ),
          ),
          stateManager: state,
        );
        expect(state.get<num>('math.result'), 9.5);

        state.dispose();
      },
    );

    testWidgets(
      'math failures preserve targets and successful runs clear errors',
      (tester) async {
        final state = MpStateManager()
          ..set('math.result', 99)
          ..set('math.error', <String, Object?>{'code': 'stale'});

        final failure =
            await _runMpAction(
                  tester,
                  _jsonAction(
                    MpMath.evaluate(
                      expression: '1 / 0',
                      targetState: 'math.result',
                      errorState: 'math.error',
                    ),
                  ),
                  stateManager: state,
                )
                as HostActionResult;
        expect(failure.errorCode, MiniProgramErrorCodes.mathDivisionByZero);
        expect(state.get<num>('math.result'), 99);
        expect(
          state.get<Map<String, dynamic>>('math.error')?['code'],
          MiniProgramErrorCodes.mathDivisionByZero,
        );

        final success =
            await _runMpAction(
                  tester,
                  _jsonAction(
                    MpMath.evaluate(
                      expression: 'sqrt(16)',
                      targetState: 'math.result',
                      errorState: 'math.error',
                    ),
                  ),
                  stateManager: state,
                )
                as HostActionResult;
        expect(success.isSuccess, isTrue);
        expect(state.get<num>('math.result'), 4);
        expect(state.get<Object?>('math.error'), isNull);

        final failures = <(String, String)>[
          ('sqrt(-1)', MiniProgramErrorCodes.mathDomainError),
          ('exp(10000)', MiniProgramErrorCodes.mathResultNotFinite),
          ('2pi', MiniProgramErrorCodes.mathInvalidExpression),
        ];
        for (final (expression, errorCode) in failures) {
          final result =
              await _runMpAction(
                    tester,
                    _jsonAction(
                      MpMath.evaluate(
                        expression: expression,
                        targetState: 'math.result',
                        errorState: 'math.error',
                      ),
                    ),
                    stateManager: state,
                  )
                  as HostActionResult;
          expect(result.errorCode, errorCode, reason: expression);
          expect(state.get<num>('math.result'), 4, reason: expression);
        }

        final complexity = List<String>.filled(130, '1').join('+');
        final complexityFailure =
            await _runMpAction(
                  tester,
                  _jsonAction(
                    MpMath.evaluate(
                      expression: complexity,
                      targetState: 'math.result',
                      errorState: 'math.error',
                    ),
                  ),
                  stateManager: state,
                )
                as HostActionResult;
        expect(
          complexityFailure.errorCode,
          MiniProgramErrorCodes.mathComplexityExceeded,
        );

        state.dispose();
      },
    );

    testWidgets('math compare random and aggregate actions update state', (
      tester,
    ) async {
      final state = MpStateManager()..set('scores', <num>[1, 2, 8, 9]);

      await _runMpAction(
        tester,
        _jsonAction(
          MpMath.compare(
            left: '0.1 + 0.2',
            right: 0.3,
            targetState: 'math.equal',
          ),
        ),
        stateManager: state,
      );
      expect(state.get<bool>('math.equal'), isTrue);

      await _runMpAction(
        tester,
        _jsonAction(
          MpMath.randomInt(
            min: 5,
            max: 10,
            seed: 44,
            targetState: 'random.first',
          ),
        ),
        stateManager: state,
      );
      await _runMpAction(
        tester,
        _jsonAction(
          MpMath.randomInt(
            min: 5,
            max: 10,
            seed: 44,
            targetState: 'random.second',
          ),
        ),
        stateManager: state,
      );
      expect(state.get<int>('random.first'), state.get<int>('random.second'));
      expect(state.get<int>('random.first'), inInclusiveRange(5, 10));

      await _runMpAction(
        tester,
        _jsonAction(
          MpMath.randomDouble(
            min: 1,
            max: 2,
            seed: 9,
            decimalPlaces: 3,
            targetState: 'random.double',
          ),
        ),
        stateManager: state,
      );
      expect(state.get<num>('random.double'), inInclusiveRange(1, 2));

      await _runMpAction(
        tester,
        _jsonAction(
          MpMath.aggregate(
            values: '{{state.scores}}',
            operation: 'median',
            targetState: 'scores.median',
          ),
        ),
        stateManager: state,
      );
      expect(state.get<num>('scores.median'), 5);

      await _runMpAction(
        tester,
        _jsonAction(
          MpMath.aggregate(
            values: const <Object?>[],
            operation: 'sum',
            targetState: 'scores.sum',
          ),
        ),
        stateManager: state,
      );
      expect(state.get<num>('scores.sum'), 0);

      state.dispose();
    });

    testWidgets(
      'sequence resolves math output before history and cache steps',
      (tester) async {
        final state = MpStateManager()..set('calc.expression', '7 + 5');
        final cache = MiniProgramCacheManager.inMemory();
        final result =
            await _runMpAction(
                  tester,
                  _jsonAction(
                    MpAction.sequence(<MpAction>[
                      MpMath.evaluate(
                        expression: '{{state.calc.expression}}',
                        targetState: 'calc.result',
                      ),
                      MpState.listPrepend('calc.history', <String, Object?>{
                        'expression': '{{state.calc.expression}}',
                        'result': '{{state.calc.result}}',
                      }, maxItems: 50),
                      MpCache.state.set(
                        'calculator_history',
                        '{{state.calc.history}}',
                      ),
                    ]),
                  ),
                  miniProgramId: 'calculator',
                  cacheManager: cache,
                  cachePolicy: const MiniProgramCachePolicy(
                    allowedMiniProgramCacheBuckets: <MiniProgramCacheBucket>{
                      MiniProgramCacheBucket.state,
                    },
                  ),
                  stateManager: state,
                )
                as HostActionResult;
        expect(result.isSuccess, isTrue);
        expect(state.get<num>('calc.result'), 12);
        expect(state.get<List<Object?>>('calc.history'), <Object?>[
          <String, Object?>{'expression': '7 + 5', 'result': 12},
        ]);
        final appCache = cache.forApp('calculator');
        expect(
          await appCache.get<Object?>(
            'calculator_history',
            bucket: MiniProgramCacheBucket.state,
          ),
          <Object?>[
            <String, Object?>{'expression': '7 + 5', 'result': 12},
          ],
        );

        state.dispose();
      },
    );

    testWidgets('repeat renders state lists maps scalars index and nesting', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpColumn(
              children: <MpNode>[
                MpStateBuilder(
                  keys: const <String>['area.results'],
                  child: MpRepeat(
                    source: '{{state.area.results.items}}',
                    itemTemplate: MpListTile(
                      title: '{{index}}. {{item.name}}',
                      subtitle: '{{item.lat}}, {{item.lon}}',
                    ),
                    empty: MpEmptyState(title: 'No area found'),
                    separator: MpDivider(spacing: 0),
                    limit: 2,
                  ),
                ),
                MpStateBuilder(
                  keys: const <String>['tags'],
                  child: MpRepeat(
                    source: '{{state.tags}}',
                    itemTemplate: MpChip(label: '{{item.value}}'),
                    spacing: 6,
                  ),
                ),
                MpStateBuilder(
                  keys: const <String>['groups'],
                  child: MpRepeat(
                    source: '{{state.groups}}',
                    itemTemplate: MpColumn(
                      children: <MpNode>[
                        MpText('{{item.name}}'),
                        MpRepeat(
                          source: '{{item.children}}',
                          itemTemplate: MpText('{{item.name}}'),
                        ),
                      ],
                    ),
                    empty: MpText('No groups'),
                  ),
                ),
              ],
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: stateManager,
          screenJson: screenJson,
        ),
      );

      expect(find.text('No area found'), findsOneWidget);
      expect(find.text('No groups'), findsOneWidget);

      stateManager.set('area.results', <String, Object?>{
        'items': <Object?>[
          <String, Object?>{'name': 'Dhaka', 'lat': 23.81, 'lon': 90.41},
          <String, Object?>{'name': 'Khulna', 'lat': 22.82, 'lon': 89.55},
          <String, Object?>{'name': 'Sylhet', 'lat': 24.89, 'lon': 91.87},
        ],
      });
      stateManager.set('tags', <Object?>['Popular', 'Nearby']);
      stateManager.set('groups', <Object?>[
        <String, Object?>{
          'name': 'Dhaka group',
          'children': <Object?>[
            <String, Object?>{'name': 'Dhanmondi'},
          ],
        },
      ]);
      await tester.pump();

      expect(find.text('0. Dhaka'), findsOneWidget);
      expect(find.text('23.81, 90.41'), findsOneWidget);
      expect(find.text('1. Khulna'), findsOneWidget);
      expect(find.text('Sylhet'), findsNothing);
      expect(find.text('Popular'), findsOneWidget);
      expect(find.text('Nearby'), findsOneWidget);
      expect(find.text('Dhaka group'), findsOneWidget);
      expect(find.text('Dhanmondi'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is SizedBox && widget.height == 1,
        ),
        findsAtLeastNWidgets(1),
      );
      expect(
        find.byWidgetPredicate(
          (widget) => widget is SizedBox && widget.height == 6,
        ),
        findsOneWidget,
      );

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets(
      'searchInput debounces backend search and repeat renders results',
      (tester) async {
        final backendStore = MiniProgramBackendStore();
        final stateManager = MpStateManager();
        final connector = _RecordingBackendConnector(
          responses: <MiniProgramBackendResult>[
            MiniProgramBackendResult.success(
              endpoint: '/areas/search',
              method: 'GET',
              data: const <String, dynamic>{
                'items': <Object?>[
                  <String, Object?>{
                    'name': 'Dhaka',
                    'lat': 23.81,
                    'lon': 90.41,
                    'code': 'BD-13',
                  },
                ],
              },
            ),
          ],
        );
        final screenJson = _jsonMap(
          MpProgram(
            screens: <String, MpScreenBuilder>{
              'coupon_home': () => MpColumn(
                children: <MpNode>[
                  MpSearchInput(
                    stateKey: 'area.query',
                    targetState: 'area.results',
                    statusState: 'area.search_status',
                    endpoint: '/areas/search?country=bd',
                    hint: 'Search area',
                    debounce: const Duration(milliseconds: 100),
                    minLength: 2,
                    limit: 10,
                  ),
                  MpStateBuilder(
                    keys: const <String>['area.results', 'area.search_status'],
                    child: MpColumn(
                      children: <MpNode>[
                        MpText('Status: {{state.area.search_status}}'),
                        MpRepeat(
                          source: '{{state.area.results.items}}',
                          itemTemplate: MpListTile(
                            title: '{{item.name}}',
                            subtitle:
                                '{{item.lat}}, {{item.lon}} - {{item.code}}',
                          ),
                          empty: MpEmptyState(title: 'No area found'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            },
          ).buildScreensJson()['coupon_home']!,
        );

        await tester.pumpWidget(
          _scopedApp(
            backendStore: backendStore,
            backendConnector: connector,
            stateManager: stateManager,
            screenJson: screenJson,
          ),
        );
        await tester.pump();

        expect(connector.calls, isEmpty);
        expect(find.text('Status: idle'), findsOneWidget);

        await tester.enterText(find.byType(EditableText), 'd');
        await tester.pump(const Duration(milliseconds: 150));

        expect(connector.calls, isEmpty);
        expect(find.text('No area found'), findsOneWidget);

        await tester.enterText(find.byType(EditableText), 'dh');
        await tester.pump(const Duration(milliseconds: 50));

        expect(connector.calls, isEmpty);

        await tester.pump(const Duration(milliseconds: 60));
        await tester.pump();

        expect(connector.calls, hasLength(1));
        expect(
          connector.calls.single.endpoint,
          '/areas/search?country=bd&q=dh&limit=10',
        );
        expect(stateManager.get<String>('area.query'), 'dh');
        expect(find.text('Status: success'), findsOneWidget);
        expect(find.text('Dhaka'), findsOneWidget);
        expect(find.text('23.81, 90.41 - BD-13'), findsOneWidget);

        stateManager.dispose();
        backendStore.dispose();
      },
    );

    testWidgets('searchInput POST merges query limit and cache policy', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();
      final connector = _RecordingBackendConnector(
        responses: <MiniProgramBackendResult>[
          MiniProgramBackendResult.success(
            endpoint: '/products/search',
            method: 'POST',
            data: const <String, dynamic>{'items': <Object?>[]},
          ),
        ],
      );
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpSearchInput(
              stateKey: 'product.query',
              targetState: 'product.results',
              endpoint: '/products/search',
              queryParam: 'term',
              limitParam: 'take',
              method: 'POST',
              body: const <String, Object?>{'category': 'books'},
              minLength: 1,
              limit: 5,
              debounce: Duration.zero,
              cacheTtlSeconds: 30,
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          backendConnector: connector,
          stateManager: stateManager,
          screenJson: screenJson,
        ),
      );
      await tester.pump();
      await tester.enterText(find.byType(EditableText), 'dart');
      await tester.pump();
      await tester.pump();

      expect(connector.calls, hasLength(1));
      expect(connector.calls.single.endpoint, '/products/search');
      expect(connector.calls.single.method, 'POST');
      expect(connector.calls.single.body, <String, dynamic>{
        'category': 'books',
        'term': 'dart',
        'take': 5,
      });
      expect(
        connector.calls.single.cachePolicy.ttl,
        const Duration(seconds: 30),
      );

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets('searchInput ignores stale slower responses', (tester) async {
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();
      final first = Completer<MiniProgramBackendResult>();
      final second = Completer<MiniProgramBackendResult>();
      final connector = _FutureBackendConnector(
        responses: <FutureOr<MiniProgramBackendResult>>[
          first.future,
          second.future,
        ],
      );
      final screenJson = _searchScreenJson(debounce: Duration.zero);

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          backendConnector: connector,
          stateManager: stateManager,
          screenJson: screenJson,
        ),
      );
      await tester.pump();

      await tester.enterText(find.byType(EditableText), 'dh');
      await tester.pump();
      await tester.enterText(find.byType(EditableText), 'dhaka');
      await tester.pump();

      expect(connector.calls, hasLength(2));

      second.complete(
        MiniProgramBackendResult.success(
          endpoint: '/areas/search',
          method: 'GET',
          data: const <String, dynamic>{
            'items': <Object?>[
              <String, Object?>{'name': 'Dhaka'},
            ],
          },
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Dhaka'), findsOneWidget);

      first.complete(
        MiniProgramBackendResult.success(
          endpoint: '/areas/search',
          method: 'GET',
          data: const <String, dynamic>{
            'items': <Object?>[
              <String, Object?>{'name': 'Old Dhaka'},
            ],
          },
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Dhaka'), findsOneWidget);
      expect(find.text('Old Dhaka'), findsNothing);

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets('searchInput failure keeps previous results and writes error', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();
      final connector = _RecordingBackendConnector(
        responses: <MiniProgramBackendResult>[
          MiniProgramBackendResult.success(
            endpoint: '/areas/search',
            method: 'GET',
            data: const <String, dynamic>{
              'items': <Object?>[
                <String, Object?>{'name': 'Dhaka'},
              ],
            },
          ),
          MiniProgramBackendResult.failed(
            endpoint: '/areas/search',
            method: 'GET',
            message: 'Backend down',
            errorCode: 'backend_down',
          ),
        ],
      );
      final screenJson = _searchScreenJson(
        debounce: Duration.zero,
        includeError: true,
      );

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          backendConnector: connector,
          stateManager: stateManager,
          screenJson: screenJson,
        ),
      );
      await tester.pump();

      await tester.enterText(find.byType(EditableText), 'dh');
      await tester.pump();
      await tester.pump();

      expect(find.text('Dhaka'), findsOneWidget);
      expect(find.text('Status: success'), findsOneWidget);

      await tester.enterText(find.byType(EditableText), 'zz');
      await tester.pump();
      await tester.pump();

      expect(find.text('Dhaka'), findsOneWidget);
      expect(find.text('Status: error'), findsOneWidget);
      expect(find.text('Error: Backend down'), findsOneWidget);

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets('searchInput writes a graceful no-API error state', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();
      final screenJson = _searchScreenJson(
        debounce: Duration.zero,
        includeError: true,
      );

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: stateManager,
          screenJson: screenJson,
        ),
      );
      await tester.pump();

      await tester.enterText(find.byType(EditableText), 'dh');
      await tester.pump();
      await tester.pump();

      expect(find.text('Status: error'), findsOneWidget);
      expect(
        find.text(
          'Error: Publisher API is not configured for mini-program "coupon".',
        ),
        findsOneWidget,
      );
      expect(stateManager.get<Map<String, dynamic>>('area.results'), {
        'items': <Object?>[],
      });

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets('search.loadMore appends GET results into target state', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();
      stateManager.set('area.query', 'dhaka');
      stateManager.set('area.results', <String, Object?>{
        'items': <Object?>[
          <String, Object?>{'name': 'Dhaka'},
        ],
        'nextCursor': 'cursor-1',
        'hasMore': true,
        'pageCount': 1,
      });
      final connector = _RecordingBackendConnector(
        responses: <MiniProgramBackendResult>[
          MiniProgramBackendResult.success(
            endpoint: '/areas/search',
            method: 'GET',
            data: const <String, dynamic>{
              'items': <Object?>[
                <String, Object?>{'name': 'Dhanmondi'},
              ],
              'nextCursor': 'cursor-2',
              'hasMore': true,
            },
          ),
        ],
      );
      final screenJson = _searchLoadMoreScreenJson();

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          backendConnector: connector,
          stateManager: stateManager,
          screenJson: screenJson,
        ),
      );
      await tester.pump();

      expect(find.text('Dhaka'), findsOneWidget);

      await tester.tap(find.text('Load more'));
      await tester.pump();
      await tester.pump();

      expect(connector.calls, hasLength(1));
      expect(
        connector.calls.single.endpoint,
        '/areas/search?country=bd&q=dhaka&limit=2&cursor=cursor-1',
      );
      expect(find.text('Dhaka'), findsOneWidget);
      expect(find.text('Dhanmondi'), findsOneWidget);
      expect(find.text('Status: success'), findsOneWidget);
      final results = stateManager.get<Map<String, dynamic>>('area.results')!;
      expect(results['itemCount'], 2);
      expect(results['pageCount'], 2);
      expect(results['nextCursor'], 'cursor-2');
      expect(results['hasMore'], true);
      expect(results['loadingMore'], false);

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets('search.loadMore POST merges body query limit and cursor', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();
      stateManager.set('product.query', 'dart');
      stateManager.set('product.results', <String, Object?>{
        'items': <Object?>[
          <String, Object?>{'name': 'Dart book'},
        ],
        'nextCursor': 10,
        'hasMore': true,
      });
      final connector = _RecordingBackendConnector(
        responses: <MiniProgramBackendResult>[
          MiniProgramBackendResult.success(
            endpoint: '/products/search',
            method: 'POST',
            data: const <String, dynamic>{
              'data': <String, Object?>{
                'items': <Object?>[
                  <String, Object?>{'name': 'Flutter book'},
                ],
                'cursor': 20,
                'hasMore': false,
              },
            },
          ),
        ],
      );
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpSecondaryButton(
              label: 'Load products',
              onPressed: MpSearch.loadMore(
                queryState: 'product.query',
                targetState: 'product.results',
                endpoint: '/products/search',
                queryParam: 'term',
                cursorParam: 'after',
                limitParam: 'take',
                method: 'POST',
                body: const <String, Object?>{'category': 'books'},
                limit: 5,
                itemsPath: 'data.items',
                nextCursorPath: 'data.cursor',
                hasMorePath: 'data.hasMore',
              ),
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          backendConnector: connector,
          stateManager: stateManager,
          screenJson: screenJson,
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Load products'));
      await tester.pump();
      await tester.pump();

      expect(connector.calls, hasLength(1));
      expect(connector.calls.single.endpoint, '/products/search');
      expect(connector.calls.single.method, 'POST');
      expect(connector.calls.single.body, <String, dynamic>{
        'category': 'books',
        'term': 'dart',
        'take': 5,
        'after': '10',
      });
      final results = stateManager.get<Map<String, dynamic>>(
        'product.results',
      )!;
      expect(results['itemCount'], 2);
      expect(results['nextCursor'], 20);
      expect(results['hasMore'], false);

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets('search.loadMore skips empty query and no-more states', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();
      final connector = _RecordingBackendConnector(
        responses: const <MiniProgramBackendResult>[],
      );
      var result =
          await _runMpAction(
                tester,
                _jsonAction(
                  MpSearch.loadMore(
                    queryState: 'area.query',
                    targetState: 'area.results',
                    endpoint: '/areas/search',
                  ),
                ),
                backendConnector: connector,
                backendStore: backendStore,
                stateManager: stateManager,
              )
              as HostActionResult;

      expect(result.isSuccess, true);
      expect(result.data['reason'], 'no_query');
      expect(connector.calls, isEmpty);

      stateManager.set('area.query', 'dhaka');
      stateManager.set('area.results', <String, Object?>{
        'items': <Object?>[
          <String, Object?>{'name': 'Dhaka'},
        ],
        'hasMore': false,
      });
      result =
          await _runMpAction(
                tester,
                _jsonAction(
                  MpSearch.loadMore(
                    queryState: 'area.query',
                    targetState: 'area.results',
                    endpoint: '/areas/search',
                  ),
                ),
                backendConnector: connector,
                backendStore: backendStore,
                stateManager: stateManager,
              )
              as HostActionResult;

      expect(result.isSuccess, true);
      expect(result.data['reason'], 'no_more');
      expect(connector.calls, isEmpty);

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets(
      'search.loadMore failure keeps previous items and writes error',
      (tester) async {
        final backendStore = MiniProgramBackendStore();
        final stateManager = MpStateManager();
        stateManager.set('area.query', 'dhaka');
        stateManager.set('area.results', <String, Object?>{
          'items': <Object?>[
            <String, Object?>{'name': 'Dhaka'},
          ],
          'nextCursor': 'cursor-1',
          'hasMore': true,
        });
        final connector = _RecordingBackendConnector(
          responses: <MiniProgramBackendResult>[
            _runtimeApiError(
              endpoint: '/areas/search',
              method: 'GET',
              message: 'Backend down',
              errorCode: 'backend_down',
            ),
          ],
        );
        final screenJson = _searchLoadMoreScreenJson();

        await tester.pumpWidget(
          _scopedApp(
            backendStore: backendStore,
            backendConnector: connector,
            stateManager: stateManager,
            screenJson: screenJson,
          ),
        );
        await tester.pump();
        await tester.tap(find.text('Load more'));
        await tester.pump();
        await tester.pump();

        expect(find.text('Dhaka'), findsOneWidget);
        expect(find.text('Status: error'), findsOneWidget);
        expect(find.text('Error: Backend down'), findsOneWidget);
        final results = stateManager.get<Map<String, dynamic>>('area.results')!;
        expect(results['items'], hasLength(1));
        expect(results['loadingMore'], false);

        stateManager.dispose();
        backendStore.dispose();
      },
    );

    testWidgets('search.loadMore keeps items and writes no-API error', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();
      stateManager.set('area.query', 'dhaka');
      stateManager.set('area.results', <String, Object?>{
        'items': <Object?>[
          <String, Object?>{'name': 'Dhaka'},
        ],
        'nextCursor': 'cursor-1',
        'hasMore': true,
      });
      final screenJson = _searchLoadMoreScreenJson();

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: stateManager,
          screenJson: screenJson,
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Load more'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Dhaka'), findsOneWidget);
      expect(find.text('Status: error'), findsOneWidget);
      expect(
        find.text(
          'Error: Publisher API is not configured for search.loadMore.',
        ),
        findsOneWidget,
      );
      final results = stateManager.get<Map<String, dynamic>>('area.results')!;
      expect(results['items'], hasLength(1));
      expect(results['loadingMore'], false);

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets('search.clear clears query results status and error', (
      tester,
    ) async {
      final stateManager = MpStateManager();
      stateManager.set('area.query', 'dhaka');
      stateManager.set('area.results', <String, Object?>{
        'items': <Object?>[
          <String, Object?>{'name': 'Dhaka'},
        ],
        'nextCursor': 'cursor-1',
        'hasMore': true,
        'pageCount': 2,
        'loadingMore': true,
        'status': 'error',
      });
      stateManager.set('area.search_status', 'error');
      stateManager.set('area.search_error', <String, Object?>{
        'message': 'Backend down',
      });

      final result =
          await _runMpAction(
                tester,
                _jsonAction(
                  MpSearch.clear(
                    queryState: 'area.query',
                    targetState: 'area.results',
                    statusState: 'area.search_status',
                    errorState: 'area.search_error',
                  ),
                ),
                stateManager: stateManager,
              )
              as HostActionResult;

      expect(result.isSuccess, isTrue);
      expect(stateManager.get<String>('area.query'), '');
      expect(stateManager.get<String>('area.search_status'), 'idle');
      expect(stateManager.get<Object?>('area.search_error'), isNull);
      expect(
        stateManager.get<Map<String, dynamic>>('area.results'),
        <String, dynamic>{
          'items': <Object?>[],
          'itemCount': 0,
          'pageCount': 0,
          'hasMore': false,
          'nextCursor': null,
          'loadingMore': false,
          'status': 'idle',
        },
      );

      stateManager.dispose();
    });

    testWidgets('search.refresh replaces GET results with first page', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();
      stateManager.set('area.query', 'dhaka');
      stateManager.set('area.results', <String, Object?>{
        'items': <Object?>[
          <String, Object?>{'name': 'Old Dhaka'},
        ],
        'nextCursor': 'old-cursor',
        'hasMore': true,
        'pageCount': 3,
      });
      final connector = _RecordingBackendConnector(
        responses: <MiniProgramBackendResult>[
          MiniProgramBackendResult.success(
            endpoint: '/areas/search',
            method: 'GET',
            data: const <String, dynamic>{
              'items': <Object?>[
                <String, Object?>{'name': 'Dhaka'},
              ],
              'nextCursor': 'cursor-1',
              'hasMore': true,
            },
          ),
        ],
      );

      final result =
          await _runMpAction(
                tester,
                _jsonAction(
                  MpSearch.refresh(
                    queryState: 'area.query',
                    targetState: 'area.results',
                    statusState: 'area.search_status',
                    errorState: 'area.search_error',
                    endpoint: '/areas/search?country=bd',
                    limit: 2,
                  ),
                ),
                backendConnector: connector,
                backendStore: backendStore,
                stateManager: stateManager,
              )
              as HostActionResult;

      expect(result.isSuccess, isTrue);
      expect(connector.calls, hasLength(1));
      expect(
        connector.calls.single.endpoint,
        '/areas/search?country=bd&q=dhaka&limit=2',
      );
      final results = stateManager.get<Map<String, dynamic>>('area.results')!;
      expect(results['items'], <Object?>[
        <String, Object?>{'name': 'Dhaka'},
      ]);
      expect(results['itemCount'], 1);
      expect(results['pageCount'], 1);
      expect(results['nextCursor'], 'cursor-1');
      expect(results['hasMore'], true);
      expect(results['loadingMore'], false);
      expect(results['status'], 'success');
      expect(stateManager.get<String>('area.search_status'), 'success');
      expect(stateManager.get<Object?>('area.search_error'), isNull);

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets('search.refresh POST merges body query and limit', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();
      stateManager.set('product.query', 'dart');
      stateManager.set('product.results', <String, Object?>{
        'items': <Object?>[
          <String, Object?>{'name': 'Old book'},
        ],
      });
      final connector = _RecordingBackendConnector(
        responses: <MiniProgramBackendResult>[
          MiniProgramBackendResult.success(
            endpoint: '/products/search',
            method: 'POST',
            data: const <String, dynamic>{
              'data': <String, Object?>{
                'items': <Object?>[],
                'cursor': null,
                'hasMore': false,
              },
            },
          ),
        ],
      );

      final result =
          await _runMpAction(
                tester,
                _jsonAction(
                  MpSearch.refresh(
                    queryState: 'product.query',
                    targetState: 'product.results',
                    endpoint: '/products/search',
                    queryParam: 'term',
                    limitParam: 'take',
                    method: 'POST',
                    body: const <String, Object?>{'category': 'books'},
                    limit: 5,
                    itemsPath: 'data.items',
                    nextCursorPath: 'data.cursor',
                    hasMorePath: 'data.hasMore',
                  ),
                ),
                backendConnector: connector,
                backendStore: backendStore,
                stateManager: stateManager,
              )
              as HostActionResult;

      expect(result.isSuccess, isTrue);
      expect(connector.calls, hasLength(1));
      expect(connector.calls.single.endpoint, '/products/search');
      expect(connector.calls.single.method, 'POST');
      expect(connector.calls.single.body, <String, dynamic>{
        'category': 'books',
        'term': 'dart',
        'take': 5,
      });
      final results = stateManager.get<Map<String, dynamic>>(
        'product.results',
      )!;
      expect(results['items'], isEmpty);
      expect(results['itemCount'], 0);
      expect(results['pageCount'], 1);
      expect(results['hasMore'], false);
      expect(results['status'], 'empty');

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets('search.refresh skips empty query without backend call', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();
      final connector = _RecordingBackendConnector(
        responses: const <MiniProgramBackendResult>[],
      );

      final result =
          await _runMpAction(
                tester,
                _jsonAction(
                  MpSearch.refresh(
                    queryState: 'area.query',
                    targetState: 'area.results',
                    endpoint: '/areas/search',
                  ),
                ),
                backendConnector: connector,
                backendStore: backendStore,
                stateManager: stateManager,
              )
              as HostActionResult;

      expect(result.isSuccess, isTrue);
      expect(result.data['reason'], 'no_query');
      expect(connector.calls, isEmpty);

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets(
      'search.refresh failure keeps previous results and writes error',
      (tester) async {
        final backendStore = MiniProgramBackendStore();
        final stateManager = MpStateManager();
        stateManager.set('area.query', 'dhaka');
        stateManager.set('area.results', <String, Object?>{
          'items': <Object?>[
            <String, Object?>{'name': 'Dhaka'},
          ],
          'nextCursor': 'cursor-1',
          'hasMore': true,
          'pageCount': 1,
        });
        final connector = _RecordingBackendConnector(
          responses: <MiniProgramBackendResult>[
            MiniProgramBackendResult.failed(
              endpoint: '/areas/search',
              method: 'GET',
              message: 'Backend down',
              errorCode: 'backend_down',
            ),
          ],
        );

        final result =
            await _runMpAction(
                  tester,
                  _jsonAction(
                    MpSearch.refresh(
                      queryState: 'area.query',
                      targetState: 'area.results',
                      statusState: 'area.search_status',
                      errorState: 'area.search_error',
                      endpoint: '/areas/search',
                    ),
                  ),
                  backendConnector: connector,
                  backendStore: backendStore,
                  stateManager: stateManager,
                )
                as HostActionResult;

        expect(result.isSuccess, isFalse);
        final results = stateManager.get<Map<String, dynamic>>('area.results')!;
        expect(results['items'], <Object?>[
          <String, Object?>{'name': 'Dhaka'},
        ]);
        expect(results['itemCount'], 1);
        expect(results['loadingMore'], false);
        expect(results['status'], 'error');
        expect(stateManager.get<String>('area.search_status'), 'error');
        expect(
          stateManager.get<Map<String, dynamic>>('area.search_error'),
          <String, dynamic>{'message': 'Backend down', 'code': 'backend_down'},
        );

        stateManager.dispose();
        backendStore.dispose();
      },
    );

    testWidgets('cache actions store read update state remove and clear', (
      tester,
    ) async {
      final cacheManager = MiniProgramCacheManager.inMemory();
      final stateManager = MpStateManager();

      final result =
          await _runMpAction(
                tester,
                <String, dynamic>{
                  'type': 'sequence',
                  'props': <String, dynamic>{
                    'steps': <Object?>[
                      <String, dynamic>{
                        'type': 'state.set',
                        'props': <String, dynamic>{
                          'key': 'source.products',
                          'value': <String, Object?>{
                            'items': <Object?>['one', 'two'],
                          },
                        },
                      },
                      <String, dynamic>{
                        'type': 'cache.set',
                        'props': <String, dynamic>{
                          'requestId': 'set-products',
                          'key': 'products_page_1',
                          'value': '{{state.source.products}}',
                          'ttlMs': 86400000,
                          'priority': 'normal',
                        },
                      },
                      <String, dynamic>{
                        'type': 'cache.has',
                        'props': <String, dynamic>{
                          'key': 'products_page_1',
                          'targetState': 'cache.has_products',
                        },
                      },
                      <String, dynamic>{
                        'type': 'cache.get',
                        'props': <String, dynamic>{
                          'key': 'products_page_1',
                          'targetState': 'cache.products',
                        },
                      },
                      <String, dynamic>{
                        'type': 'cache.remove',
                        'props': <String, dynamic>{'key': 'products_page_1'},
                      },
                      <String, dynamic>{
                        'type': 'cache.has',
                        'props': <String, dynamic>{
                          'key': 'products_page_1',
                          'targetState': 'cache.has_after_remove',
                        },
                      },
                    ],
                  },
                },
                cacheManager: cacheManager,
                stateManager: stateManager,
              )
              as HostActionResult;

      expect(result.isSuccess, isTrue);
      expect(stateManager.get<bool>('cache.has_products'), isTrue);
      expect(
        stateManager.get<Map<String, dynamic>>('cache.products'),
        <String, dynamic>{
          'items': <Object?>['one', 'two'],
        },
      );
      expect(stateManager.get<bool>('cache.has_after_remove'), isFalse);

      await cacheManager.set(
        appId: 'coupon',
        key: 'session',
        value: 'keep',
        bucket: MiniProgramCacheBucket.session,
      );
      await cacheManager
          .forApp('coupon')
          .set('state', 'drop', bucket: MiniProgramCacheBucket.state);
      await cacheManager
          .forApp('coupon')
          .set('image', 'drop', bucket: MiniProgramCacheBucket.image);
      await cacheManager
          .forApp('coupon')
          .set('memory', 'drop', bucket: MiniProgramCacheBucket.memory);

      final clearResult =
          await _runMpAction(
                tester,
                <String, dynamic>{
                  'type': 'cache.clear',
                  'props': <String, dynamic>{'requestId': 'clear-all'},
                },
                cacheManager: cacheManager,
                stateManager: stateManager,
              )
              as HostActionResult;

      expect(clearResult.isSuccess, isTrue);
      expect(clearResult.requestId, 'clear-all');
      expect(clearResult.data['clearedBuckets'], <String>[
        'memory',
        'data',
        'image',
        'state',
      ]);
      expect(
        await cacheManager.has(
          appId: 'coupon',
          key: 'session',
          bucket: MiniProgramCacheBucket.session,
        ),
        isTrue,
      );
      expect(
        await cacheManager
            .forApp('coupon')
            .has('state', bucket: MiniProgramCacheBucket.state),
        isFalse,
      );
      expect(
        await cacheManager
            .forApp('coupon')
            .has('image', bucket: MiniProgramCacheBucket.image),
        isFalse,
      );
      expect(
        await cacheManager
            .forApp('coupon')
            .has('memory', bucket: MiniProgramCacheBucket.memory),
        isFalse,
      );

      stateManager.dispose();
    });

    testWidgets(
      'local JSON data actions load search and preserve failed targets',
      (tester) async {
        final cacheManager = MiniProgramCacheManager.inMemory();
        final stateManager = MpStateManager();
        final dataManager = MiniProgramDataResourceManager();
        final source = _TestJsonAssetSource(<String, Object?>{
          'data/locations.json': <String, Object?>{
            'locations': <Object?>[
              <String, Object?>{'name': 'Dhaka', 'district': 'Dhaka'},
              <String, Object?>{'name': 'Dhamrai', 'district': 'Dhaka'},
            ],
          },
          'data/large.json': <Object?>[
            <String, Object?>{
              'name': 'Dhaka ${List<String>.filled(700, 'x').join()}',
            },
          ],
        });

        final loadResult = await _runMpAction(
          tester,
          MpData.loadJsonAsset(
            id: 'locations',
            asset: 'data/locations.json',
            statusState: 'location.resource_status',
            errorState: 'location.resource_error',
          ).toJson(),
          miniProgramId: 'weather',
          miniProgramVersion: '1.0.0',
          cacheManager: cacheManager,
          stateManager: stateManager,
          dataResourceManager: dataManager,
          jsonAssetSource: source,
        );
        expect(loadResult, isA<HostActionResult>());
        expect((loadResult as HostActionResult).isSuccess, isTrue);
        expect(stateManager.get<String>('location.resource_status'), 'success');

        final searchResult = await _runMpAction(
          tester,
          MpData.search(
            resourceId: 'locations',
            query: 'dha',
            fields: const <String>['name', 'district'],
            itemsPath: 'locations',
            targetState: 'location.results',
            statusState: 'location.search_status',
            errorState: 'location.search_error',
          ).toJson(),
          miniProgramId: 'weather',
          miniProgramVersion: '1.0.0',
          cacheManager: cacheManager,
          stateManager: stateManager,
          dataResourceManager: dataManager,
        );
        expect((searchResult as HostActionResult).isSuccess, isTrue);
        expect(
          stateManager.get<Map<String, dynamic>>(
            'location.results',
          )?['matchCount'],
          2,
        );
        expect(stateManager.get<String>('location.search_status'), 'success');

        final previous = stateManager.get<Object?>('location.results');
        final failedResult = await _runMpAction(
          tester,
          MpData.search(
            resourceId: 'missing',
            query: 'dha',
            fields: const <String>['name'],
            targetState: 'location.results',
            statusState: 'location.search_status',
            errorState: 'location.search_error',
          ).toJson(),
          miniProgramId: 'weather',
          miniProgramVersion: '1.0.0',
          cacheManager: cacheManager,
          stateManager: stateManager,
          dataResourceManager: dataManager,
        );
        expect((failedResult as HostActionResult).isSuccess, isFalse);
        expect(stateManager.get<Object?>('location.results'), previous);
        expect(
          stateManager.get<Map<String, dynamic>>(
            'location.search_error',
          )?['code'],
          MiniProgramErrorCodes.dataResourceNotFound,
        );

        final limitedState = MpStateManager(
          policy: const MiniProgramLiveStatePolicy(
            maxBytes: 2048,
            maxEntries: 100,
            maxValueBytes: 512,
          ),
        )..set('location.results', 'previous');
        await _runMpAction(
          tester,
          MpData.loadJsonAsset(id: 'large', asset: 'data/large.json').toJson(),
          miniProgramId: 'weather',
          miniProgramVersion: '1.0.0',
          cacheManager: cacheManager,
          stateManager: limitedState,
          dataResourceManager: dataManager,
          jsonAssetSource: source,
        );
        final quotaResult = await _runMpAction(
          tester,
          MpData.search(
            resourceId: 'large',
            query: 'dhaka',
            fields: const <String>['name'],
            targetState: 'location.results',
            statusState: 'location.search_status',
            errorState: 'location.search_error',
          ).toJson(),
          miniProgramId: 'weather',
          miniProgramVersion: '1.0.0',
          cacheManager: cacheManager,
          stateManager: limitedState,
          dataResourceManager: dataManager,
        );
        expect((quotaResult as HostActionResult).isSuccess, isFalse);
        expect(quotaResult.errorCode, MiniProgramErrorCodes.stateLimitExceeded);
        expect(limitedState.get<String>('location.results'), 'previous');
        expect(
          limitedState.get<Map<String, dynamic>>(
            'location.search_error',
          )?['code'],
          MiniProgramErrorCodes.stateLimitExceeded,
        );

        limitedState.dispose();
        stateManager.dispose();
      },
    );

    testWidgets('cache get handles missing and cached null values', (
      tester,
    ) async {
      final stateManager = MpStateManager();
      final cacheManager = MiniProgramCacheManager.inMemory();
      stateManager.set('cache.missing', 'keep');

      await _runMpAction(
        tester,
        <String, dynamic>{
          'type': 'cache.get',
          'props': <String, dynamic>{
            'key': 'missing',
            'targetState': 'cache.missing',
            'skipMissing': true,
          },
        },
        cacheManager: cacheManager,
        stateManager: stateManager,
      );
      expect(stateManager.get<String>('cache.missing'), 'keep');

      await _runMpAction(
        tester,
        <String, dynamic>{
          'type': 'cache.get',
          'props': <String, dynamic>{
            'key': 'missing',
            'targetState': 'cache.missing',
          },
        },
        cacheManager: cacheManager,
        stateManager: stateManager,
      );
      final stateDataAfterMissing = stateManager.toBindingData();
      expect(
        (stateDataAfterMissing['cache'] as Map<String, dynamic>).containsKey(
          'missing',
        ),
        isTrue,
      );
      expect(stateManager.get<Object?>('cache.missing'), isNull);

      await _runMpAction(
        tester,
        <String, dynamic>{
          'type': 'cache.set',
          'props': <String, dynamic>{'key': 'nullable', 'value': null},
        },
        cacheManager: cacheManager,
        stateManager: stateManager,
      );
      final result =
          await _runMpAction(
                tester,
                <String, dynamic>{
                  'type': 'cache.get',
                  'props': <String, dynamic>{
                    'key': 'nullable',
                    'targetState': 'cache.nullable',
                    'skipMissing': true,
                  },
                },
                cacheManager: cacheManager,
                stateManager: stateManager,
              )
              as HostActionResult;

      expect(result.data['found'], isTrue);
      expect(result.data['value'], isNull);
      final stateDataAfterNull = stateManager.toBindingData();
      expect(
        (stateDataAfterNull['cache'] as Map<String, dynamic>).containsKey(
          'nullable',
        ),
        isTrue,
      );
      expect(stateManager.get<Object?>('cache.nullable'), isNull);

      stateManager.dispose();
    });

    testWidgets('cache action TTL is clamped by host policy', (tester) async {
      final clock = _TestClock(DateTime.utc(2026, 6, 7, 8));
      final stateManager = MpStateManager();
      final cacheManager = MiniProgramCacheManager.inMemory(clock: clock.now);
      const policy = MiniProgramCachePolicy(dataTtl: Duration(milliseconds: 1));

      await _runMpAction(
        tester,
        <String, dynamic>{
          'type': 'cache.set',
          'props': <String, dynamic>{
            'key': 'short_lived',
            'value': 'live',
            'ttlMs': 60000,
          },
        },
        cacheManager: cacheManager,
        cachePolicy: policy,
        stateManager: stateManager,
      );

      clock.advance(const Duration(milliseconds: 2));

      final result =
          await _runMpAction(
                tester,
                <String, dynamic>{
                  'type': 'cache.get',
                  'props': <String, dynamic>{
                    'key': 'short_lived',
                    'targetState': 'cache.expired',
                  },
                },
                cacheManager: cacheManager,
                cachePolicy: policy,
                stateManager: stateManager,
              )
              as HostActionResult;

      expect(result.data['found'], isFalse);
      expect(stateManager.get<Object?>('cache.expired'), isNull);

      stateManager.dispose();
    });

    testWidgets('cache actions fail when host disables a bucket', (
      tester,
    ) async {
      const policy = MiniProgramCachePolicy(
        allowedMiniProgramCacheBuckets: <MiniProgramCacheBucket>{
          MiniProgramCacheBucket.data,
        },
      );

      final setResult =
          await _runMpAction(tester, <String, dynamic>{
                'type': 'cache.set',
                'props': <String, dynamic>{
                  'requestId': 'set-state',
                  'bucket': 'state',
                  'key': 'history',
                  'value': '1 + 1 = 2',
                },
              }, cachePolicy: policy)
              as HostActionResult;
      expect(setResult.isSuccess, isFalse);
      expect(setResult.requestId, 'set-state');
      expect(setResult.errorCode, 'cache_bucket_disabled');

      final getResult =
          await _runMpAction(tester, <String, dynamic>{
                'type': 'cache.get',
                'props': <String, dynamic>{
                  'requestId': 'get-state',
                  'bucket': 'state',
                  'key': 'history',
                },
              }, cachePolicy: policy)
              as HostActionResult;
      expect(getResult.isSuccess, isFalse);
      expect(getResult.requestId, 'get-state');
      expect(getResult.errorCode, 'cache_bucket_disabled');

      final clearResult =
          await _runMpAction(tester, <String, dynamic>{
                'type': 'cache.clear',
                'props': <String, dynamic>{
                  'requestId': 'clear-state',
                  'bucket': 'state',
                },
              }, cachePolicy: policy)
              as HostActionResult;
      expect(clearResult.isSuccess, isFalse);
      expect(clearResult.requestId, 'clear-state');
      expect(clearResult.errorCode, 'cache_bucket_disabled');
    });

    testWidgets('cache actions are scoped by mini-program id', (tester) async {
      final cacheManager = MiniProgramCacheManager.inMemory();

      await _runMpAction(
        tester,
        <String, dynamic>{
          'type': 'cache.set',
          'props': <String, dynamic>{'key': 'shared', 'value': 'coupon'},
        },
        cacheManager: cacheManager,
        miniProgramId: 'coupon',
      );
      await _runMpAction(
        tester,
        <String, dynamic>{
          'type': 'cache.set',
          'props': <String, dynamic>{'key': 'shared', 'value': 'shop'},
        },
        cacheManager: cacheManager,
        miniProgramId: 'shop',
      );

      expect(
        await cacheManager.forApp('coupon').get<String>('shared'),
        'coupon',
      );
      expect(await cacheManager.forApp('shop').get<String>('shared'), 'shop');
    });

    testWidgets('cache actions work with file-backed persistent cache', (
      tester,
    ) async {
      final directory = (await tester.runAsync<Directory>(
        () =>
            Directory.systemTemp.createTemp('mini_program_cache_action_test_'),
      ))!;
      try {
        await _runMpAction(tester, <String, dynamic>{
          'type': 'sequence',
          'props': <String, dynamic>{
            'steps': <Object?>[
              <String, dynamic>{
                'type': 'cache.set',
                'props': <String, dynamic>{
                  'key': 'products',
                  'value': 'persisted_data',
                },
              },
              <String, dynamic>{
                'type': 'cache.set',
                'props': <String, dynamic>{
                  'key': 'selected_tab',
                  'bucket': 'state',
                  'value': 'saved_state',
                },
              },
              <String, dynamic>{
                'type': 'cache.set',
                'props': <String, dynamic>{
                  'key': 'runtime',
                  'bucket': 'memory',
                  'value': 'memory_only',
                },
              },
            ],
          },
        }, cacheManager: _fileCacheManager(directory));

        final coldState = MpStateManager();
        await _runMpAction(
          tester,
          <String, dynamic>{
            'type': 'sequence',
            'props': <String, dynamic>{
              'steps': <Object?>[
                <String, dynamic>{
                  'type': 'cache.get',
                  'props': <String, dynamic>{
                    'key': 'products',
                    'targetState': 'cache.products',
                  },
                },
                <String, dynamic>{
                  'type': 'cache.get',
                  'props': <String, dynamic>{
                    'key': 'selected_tab',
                    'bucket': 'state',
                    'targetState': 'cache.tab',
                  },
                },
                <String, dynamic>{
                  'type': 'cache.get',
                  'props': <String, dynamic>{
                    'key': 'runtime',
                    'bucket': 'memory',
                    'targetState': 'cache.runtime',
                  },
                },
                <String, dynamic>{
                  'type': 'cache.clear',
                  'props': <String, dynamic>{'bucket': 'data'},
                },
              ],
            },
          },
          cacheManager: _fileCacheManager(directory),
          stateManager: coldState,
        );

        expect(coldState.get<String>('cache.products'), 'persisted_data');
        expect(coldState.get<String>('cache.tab'), 'saved_state');
        expect(coldState.get<Object?>('cache.runtime'), isNull);
        final productsAfterClear = await tester.runAsync(
          () => _fileCacheManager(
            directory,
          ).forApp('coupon').get<String>('products'),
        );
        final stateAfterClear = await tester.runAsync(
          () => _fileCacheManager(directory)
              .forApp('coupon')
              .get<String>(
                'selected_tab',
                bucket: MiniProgramCacheBucket.state,
              ),
        );
        expect(productsAfterClear, isNull);
        expect(stateAfterClear, 'saved_state');

        coldState.dispose();
      } finally {
        await tester.runAsync(() async {
          if (await directory.exists()) {
            await directory.delete(recursive: true);
          }
        });
      }
    });

    testWidgets(
      'lazy section shows placeholder then writes backend query data',
      (tester) async {
        final completer = Completer<MiniProgramBackendResult>();
        final connector = _FutureBackendConnector(
          responses: <FutureOr<MiniProgramBackendResult>>[completer.future],
        );
        final backendStore = MiniProgramBackendStore();
        final stateManager = MpStateManager();

        await tester.pumpWidget(
          _scopedApp(
            backendStore: backendStore,
            backendConnector: connector,
            stateManager: stateManager,
            screenJson: _lazySectionScreen(
              id: 'lazy_backend_query',
              placeholder: MpText('Loading products'),
              targetState: 'products',
              statusState: 'products_status',
              actions: <MpAction>[
                MpBackend.query(
                  requestId: 'products_query',
                  endpoint: '/products',
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Loading products'), findsOneWidget);
        expect(connector.calls.single.requestId, 'products_query');
        expect(connector.calls.single.endpoint, '/products');
        expect(stateManager.get<String>('products_status'), 'loading');

        completer.complete(
          MiniProgramBackendResult.success(
            requestId: 'products_query',
            endpoint: '/products',
            data: const <String, dynamic>{'title': 'Loaded products'},
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Loaded products'), findsOneWidget);
        expect(
          stateManager.get<Map<String, dynamic>>('products'),
          <String, dynamic>{'title': 'Loaded products'},
        );
        expect(stateManager.get<String>('products_status'), 'success');

        stateManager.dispose();
        backendStore.dispose();
      },
    );

    testWidgets('lazy section renders child immediately for empty actions', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          screenJson: _lazySectionScreen(
            id: 'lazy_empty_actions',
            child: MpText('Static lazy content'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Static lazy content'), findsOneWidget);

      backendStore.dispose();
    });

    testWidgets('lazy section renders error fallback after action failure', (
      tester,
    ) async {
      final connector = _RecordingBackendConnector(
        responses: <MiniProgramBackendResult>[
          MiniProgramBackendResult.failed(
            requestId: 'products_query',
            endpoint: '/products',
            message: 'Nope',
          ),
        ],
      );
      final backendStore = MiniProgramBackendStore();

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          backendConnector: connector,
          screenJson: _lazySectionScreen(
            id: 'lazy_error_fallback',
            error: MpText('Could not load products'),
            actions: <MpAction>[
              MpBackend.query(
                requestId: 'products_query',
                endpoint: '/products',
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Could not load products'), findsOneWidget);
      expect(find.text('Loaded products'), findsNothing);

      backendStore.dispose();
    });

    testWidgets('lazy section hydrates from cache and supports cached null', (
      tester,
    ) async {
      final cacheManager = MiniProgramCacheManager.inMemory();
      final stateManager = MpStateManager();
      await cacheManager.forApp('coupon').set(
        'lazy_cached_products',
        <String, dynamic>{'title': 'Cached products'},
      );
      await cacheManager.forApp('coupon').set('lazy_cached_null', null);
      final connector = _RecordingBackendConnector(
        responses: <MiniProgramBackendResult>[],
      );
      final backendStore = MiniProgramBackendStore();

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          backendConnector: connector,
          cacheManager: cacheManager,
          stateManager: stateManager,
          screenJson: _lazySectionScreen(
            id: 'lazy_cache_hit',
            cacheKey: 'lazy_cached_products',
            targetState: 'products',
            placeholder: MpText('Loading from cache'),
            actions: <MpAction>[
              MpBackend.query(
                requestId: 'products_query',
                endpoint: '/products',
              ),
            ],
          ),
        ),
      );
      expect(find.text('Loading from cache'), findsNothing);
      await tester.pumpAndSettle();

      expect(find.text('Cached products'), findsOneWidget);
      expect(connector.calls, isEmpty);

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          backendConnector: connector,
          cacheManager: cacheManager,
          stateManager: stateManager,
          screenJson: _lazySectionScreen(
            id: 'lazy_cache_null_hit',
            cacheKey: 'lazy_cached_null',
            targetState: 'nullable',
            child: MpText('Cached null ready'),
            actions: <MpAction>[
              MpBackend.query(
                requestId: 'nullable_query',
                endpoint: '/nullable',
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cached null ready'), findsOneWidget);
      expect(connector.calls, isEmpty);
      expect(stateManager.toBindingData().containsKey('nullable'), isTrue);
      expect(stateManager.get<Object?>('nullable'), isNull);

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets('lazy section refreshes cached content in background safely', (
      tester,
    ) async {
      final cacheManager = MiniProgramCacheManager.inMemory();
      final stateManager = MpStateManager();
      await cacheManager.forApp('coupon').set(
        'lazy_refresh_products',
        <String, dynamic>{'title': 'Cached products'},
      );
      final connector = _RecordingBackendConnector(
        responses: <MiniProgramBackendResult>[
          MiniProgramBackendResult.failed(
            requestId: 'products_refresh',
            endpoint: '/products',
            message: 'Refresh failed',
          ),
        ],
      );
      final backendStore = MiniProgramBackendStore();

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          backendConnector: connector,
          cacheManager: cacheManager,
          stateManager: stateManager,
          screenJson: _lazySectionScreen(
            id: 'lazy_refresh_cached',
            cacheKey: 'lazy_refresh_products',
            targetState: 'products',
            refreshIfCached: true,
            actions: <MpAction>[
              MpBackend.query(
                requestId: 'products_refresh',
                endpoint: '/products',
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cached products'), findsOneWidget);
      expect(connector.calls, hasLength(1));
      expect(
        stateManager.get<Map<String, dynamic>>('products'),
        <String, dynamic>{'title': 'Cached products'},
      );

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets('lazy section saves success data to cache with policy TTL', (
      tester,
    ) async {
      final clock = _TestClock(DateTime.utc(2026, 6, 7, 12));
      final cacheManager = MiniProgramCacheManager.inMemory(clock: clock.now);
      const policy = MiniProgramCachePolicy(dataTtl: Duration(milliseconds: 1));
      final stateManager = MpStateManager();
      final connector = _RecordingBackendConnector(
        responses: <MiniProgramBackendResult>[
          MiniProgramBackendResult.success(
            endpoint: '/products',
            data: const <String, dynamic>{'title': 'Fresh products'},
          ),
        ],
      );
      final backendStore = MiniProgramBackendStore();

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          backendConnector: connector,
          cacheManager: cacheManager,
          cachePolicy: policy,
          stateManager: stateManager,
          screenJson: _lazySectionScreen(
            id: 'lazy_cache_save',
            cacheKey: 'lazy_cache_save_products',
            targetState: 'products',
            ttl: const Duration(days: 1),
            actions: <MpAction>[MpBackend.call(endpoint: '/products')],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Fresh products'), findsOneWidget);
      final appCache = cacheManager.forApp('coupon', policy: policy);
      expect(await appCache.has('lazy_cache_save_products'), isTrue);
      clock.advance(const Duration(milliseconds: 2));
      expect(await appCache.has('lazy_cache_save_products'), isFalse);

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets('lazy section retries failed actions before success', (
      tester,
    ) async {
      final connector = _RecordingBackendConnector(
        responses: <MiniProgramBackendResult>[
          MiniProgramBackendResult.failed(endpoint: '/products'),
          MiniProgramBackendResult.success(
            endpoint: '/products',
            data: const <String, dynamic>{'title': 'Retried products'},
          ),
        ],
      );
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          backendConnector: connector,
          stateManager: stateManager,
          screenJson: _lazySectionScreen(
            id: 'lazy_retry_success',
            targetState: 'products',
            retry: 1,
            retryDelay: Duration.zero,
            actions: <MpAction>[MpBackend.call(endpoint: '/products')],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(connector.calls, hasLength(2));
      expect(find.text('Retried products'), findsOneWidget);

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets(
      'lazy section once skips duplicate action runs for same screen',
      (tester) async {
        final connector = _RecordingBackendConnector(
          responses: <MiniProgramBackendResult>[
            MiniProgramBackendResult.success(
              endpoint: '/products',
              data: const <String, dynamic>{'title': 'Once products'},
            ),
            MiniProgramBackendResult.success(
              endpoint: '/products',
              data: const <String, dynamic>{'title': 'Unexpected products'},
            ),
          ],
        );
        final backendStore = MiniProgramBackendStore();
        final stateManager = MpStateManager();
        final screenJson = _lazySectionScreen(
          id: 'lazy_once_products',
          targetState: 'products',
          actions: <MpAction>[MpBackend.call(endpoint: '/products')],
        );

        await tester.pumpWidget(
          _scopedApp(
            backendStore: backendStore,
            backendConnector: connector,
            stateManager: stateManager,
            screenJson: screenJson,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Once products'), findsOneWidget);
        expect(connector.calls, hasLength(1));

        await tester.pumpWidget(
          _scopedApp(
            backendStore: backendStore,
            backendConnector: connector,
            stateManager: stateManager,
            screenJson: screenJson,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Once products'), findsOneWidget);
        expect(connector.calls, hasLength(1));

        stateManager.dispose();
        backendStore.dispose();
      },
    );

    testWidgets(
      'lazy chunk initial load accepts runtime API pagination envelope',
      (tester) async {
        final connector = _RecordingBackendConnector(
          responses: <MiniProgramBackendResult>[
            _runtimeApiPage(
              requestId: 'rewards',
              endpoint: '/rewards',
              items: const <Object?>[
                <String, dynamic>{'title': 'Reward A'},
              ],
              nextCursor: 'cursor-2',
              hasMore: true,
              traceId: 'trace_rewards_page_1',
            ),
          ],
        );
        final backendStore = MiniProgramBackendStore();
        final stateManager = MpStateManager();

        await tester.pumpWidget(
          _scopedApp(
            backendStore: backendStore,
            backendConnector: connector,
            stateManager: stateManager,
            screenJson: _lazyChunkScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Reward A'), findsOneWidget);
        expect(find.text('Load more rewards'), findsOneWidget);
        expect(connector.calls.single.requestId, 'rewards');
        expect(connector.calls.single.endpoint, '/rewards?limit=1');
        expect(stateManager.get<Object?>('rewards.items'), <Object?>[
          <String, dynamic>{'title': 'Reward A'},
        ]);
        expect(stateManager.get<String>('rewards.next_cursor'), 'cursor-2');
        expect(stateManager.get<bool>('rewards.has_more'), isTrue);
        expect(stateManager.get<String>('rewards.status'), 'success');

        stateManager.dispose();
        backendStore.dispose();
      },
    );

    testWidgets('lazy chunk rejects a repeated pagination cursor', (
      tester,
    ) async {
      final backend = MiniProgramBackendStore();
      final state = MpStateManager();
      final connector = _RecordingBackendConnector(
        responses: [
          for (final title in ['First', 'Duplicate'])
            MiniProgramBackendResult.success(
              endpoint: '/rewards',
              data: {
                'items': [
                  {'title': title},
                ],
                'nextCursor': 'same',
                'hasMore': true,
              },
            ),
        ],
      );
      await tester.pumpWidget(
        _scopedApp(
          backendStore: backend,
          stateManager: state,
          backendConnector: connector,
          screenJson: _lazyChunkScreen(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Load more rewards'));
      await tester.pumpAndSettle();
      expect(find.text('Duplicate'), findsNothing);
      expect(find.text('First'), findsOneWidget);
      expect(state.get<List>('rewards.items'), hasLength(1));
      await tester.pumpWidget(const SizedBox.shrink());
      state.dispose();
      backend.dispose();
    });

    testWidgets('lazy chunk load more appends and guards duplicate taps', (
      tester,
    ) async {
      final loadMoreCompleter = Completer<MiniProgramBackendResult>();
      final connector = _FutureBackendConnector(
        responses: <FutureOr<MiniProgramBackendResult>>[
          MiniProgramBackendResult.success(
            endpoint: '/rewards',
            data: const <String, dynamic>{
              'items': <Object?>[
                <String, dynamic>{'title': 'Reward A'},
              ],
              'nextCursor': 'cursor-2',
              'hasMore': true,
            },
          ),
          loadMoreCompleter.future,
        ],
      );
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          backendConnector: connector,
          stateManager: stateManager,
          screenJson: _lazyChunkScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Load more rewards'));
      await tester.tap(find.text('Load more rewards'));
      await tester.pump();

      expect(connector.calls, hasLength(2));
      expect(connector.calls.last.endpoint, '/rewards?limit=1&cursor=cursor-2');
      expect(find.text('Loading more rewards'), findsOneWidget);

      loadMoreCompleter.complete(
        MiniProgramBackendResult.success(
          endpoint: '/rewards',
          data: const <String, dynamic>{
            'items': <Object?>[
              <String, dynamic>{'title': 'Reward B'},
            ],
            'nextCursor': null,
            'hasMore': false,
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Reward A'), findsOneWidget);
      expect(find.text('Reward B'), findsOneWidget);
      expect(find.text('No more rewards'), findsOneWidget);
      expect(stateManager.get<Object?>('rewards.items'), <Object?>[
        <String, dynamic>{'title': 'Reward A'},
        <String, dynamic>{'title': 'Reward B'},
      ]);
      expect(stateManager.get<bool>('rewards.has_more'), isFalse);

      stateManager.dispose();
      backendStore.dispose();
    });

    for (final replace in [true, false]) {
      testWidgets(
        'lazy chunk rejects ${replace ? 'stale response' : 'oversized cursor'} without partially appending',
        (tester) async {
          final pending = Completer<MiniProgramBackendResult>();
          MiniProgramBackendResult page(String title, String cursor) =>
              MiniProgramBackendResult.success(
                endpoint: '/rewards',
                data: {
                  'items': [
                    {'title': title},
                  ],
                  'nextCursor': cursor,
                  'hasMore': true,
                },
              );
          final connector = _FutureBackendConnector(
            responses: [
              page('First', 'cursor'),
              pending.future,
              page('Replacement', 'fresh'),
            ],
          );
          final state = MpStateManager(
            policy: const MiniProgramLiveStatePolicy(maxValueBytes: 256),
          );
          final stores = <MiniProgramBackendStore>[];
          Future<void> open(String id) async {
            final store = MiniProgramBackendStore();
            stores.add(store);
            await tester.pumpWidget(
              _scopedApp(
                backendStore: store,
                backendConnector: connector,
                stateManager: state,
                screenJson: _lazyChunkScreen(id: id),
              ),
            );
            await tester.pumpAndSettle();
          }

          await open('initial');
          await tester.tap(find.text('Load more rewards'));
          await tester.pump();
          expect(connector.calls, hasLength(2));
          if (replace) await open('replacement');
          pending.complete(page('Rejected', replace ? 'next' : 'x' * 512));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final title = replace ? 'Replacement' : 'First';
          expect(find.text(title), findsOneWidget);
          expect(find.text('Rejected'), findsNothing);
          expect(state.get<Object?>('rewards.items'), [
            {'title': title},
          ]);
          expect(
            state.get<String>('rewards.next_cursor'),
            replace ? 'fresh' : 'cursor',
          );
          expect(state.get<bool>('rewards.has_more'), isTrue);
          state.dispose();
          for (final store in stores) {
            store.dispose();
          }
        },
      );
    }

    testWidgets('lazy chunk hydrates first page from cache', (tester) async {
      final cacheManager = MiniProgramCacheManager.inMemory();
      await cacheManager.forApp('coupon').set(
        'rewards_chunk__initial',
        <String, dynamic>{
          'items': <Object?>[
            <String, dynamic>{'title': 'Cached Reward'},
          ],
          'nextCursor': 'cached-cursor',
          'hasMore': true,
          'pageCount': 1,
        },
      );
      final connector = _RecordingBackendConnector(
        responses: <MiniProgramBackendResult>[],
      );
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          backendConnector: connector,
          cacheManager: cacheManager,
          stateManager: stateManager,
          screenJson: _lazyChunkScreen(cacheKeyPrefix: 'rewards_chunk'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cached Reward'), findsOneWidget);
      expect(find.text('Load more rewards'), findsOneWidget);
      expect(connector.calls, isEmpty);
      expect(stateManager.get<String>('rewards.next_cursor'), 'cached-cursor');

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets('lazy chunk load more failure keeps previous items', (
      tester,
    ) async {
      final connector = _RecordingBackendConnector(
        responses: <MiniProgramBackendResult>[
          MiniProgramBackendResult.success(
            endpoint: '/rewards',
            data: const <String, dynamic>{
              'items': <Object?>[
                <String, dynamic>{'title': 'Reward A'},
              ],
              'nextCursor': 'cursor-2',
              'hasMore': true,
            },
          ),
          MiniProgramBackendResult.failed(
            endpoint: '/rewards',
            message: 'Backend failed',
          ),
        ],
      );
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          backendConnector: connector,
          stateManager: stateManager,
          screenJson: _lazyChunkScreen(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Load more rewards'));
      await tester.pumpAndSettle();

      expect(find.text('Reward A'), findsOneWidget);
      expect(find.text('Rewards failed'), findsOneWidget);
      expect(stateManager.get<Object?>('rewards.items'), <Object?>[
        <String, dynamic>{'title': 'Reward A'},
      ]);
      expect(stateManager.get<String>('rewards.status'), 'error');

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets('lazy chunk renders empty and end states', (tester) async {
      final emptyStore = MiniProgramBackendStore();
      final emptyState = MpStateManager();
      final emptyConnector = _RecordingBackendConnector(
        responses: <MiniProgramBackendResult>[
          MiniProgramBackendResult.success(
            endpoint: '/rewards',
            data: const <String, dynamic>{
              'items': <Object?>[],
              'nextCursor': null,
              'hasMore': false,
            },
          ),
        ],
      );
      await tester.pumpWidget(
        _scopedApp(
          backendStore: emptyStore,
          backendConnector: emptyConnector,
          stateManager: emptyState,
          screenJson: _lazyChunkScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No rewards'), findsOneWidget);
      expect(emptyState.get<String>('rewards.status'), 'empty');
      emptyState.dispose();
      emptyStore.dispose();

      final endStore = MiniProgramBackendStore();
      final endState = MpStateManager();
      final endConnector = _RecordingBackendConnector(
        responses: <MiniProgramBackendResult>[
          MiniProgramBackendResult.success(
            endpoint: '/rewards',
            data: const <String, dynamic>{
              'items': <Object?>[
                <String, dynamic>{'title': 'Final Reward'},
              ],
              'nextCursor': null,
              'hasMore': false,
            },
          ),
        ],
      );
      await tester.pumpWidget(
        _scopedApp(
          backendStore: endStore,
          backendConnector: endConnector,
          stateManager: endState,
          screenJson: _lazyChunkScreen(id: 'rewards_chunk_end'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Final Reward'), findsOneWidget);
      expect(find.text('No more rewards'), findsOneWidget);
      endState.dispose();
      endStore.dispose();
    });

    testWidgets('lazy chunk shows error when backend is not configured', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: stateManager,
          screenJson: _lazyChunkScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rewards failed'), findsOneWidget);
      expect(stateManager.get<String>('rewards.status'), 'error');

      stateManager.dispose();
      backendStore.dispose();
    });

    testWidgets('form controls validate and submit through backend connector', (
      tester,
    ) async {
      final connector = _RecordingBackendConnector(
        responses: <MiniProgramBackendResult>[
          MiniProgramBackendResult.success(
            endpoint: 'applications/submit',
            method: 'POST',
            data: const <String, dynamic>{'ok': true},
          ),
        ],
      );
      final backendStore = MiniProgramBackendStore();

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          backendConnector: connector,
          screenJson: _formScreen,
        ),
      );

      await tester.tap(find.text('Submit application'));
      await tester.pump();

      expect(connector.calls, isEmpty);
      expect(find.text('Check the highlighted fields.'), findsOneWidget);
      expect(find.text('This field is required.'), findsWidgets);

      await tester.enterText(find.byType(EditableText).at(0), 'Mehedi Hasan');
      await tester.enterText(
        find.byType(EditableText).at(1),
        'Scholarship essay',
      );
      await tester.tap(find.text('Choose a program').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('STEM'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Undergraduate'));
      await tester.tap(find.text('I confirm this application is accurate'));
      await tester.pump();
      await tester.tap(find.text('Submit application'));
      await tester.pump();
      await tester.pump();

      expect(connector.calls, hasLength(1));
      expect(connector.calls.single.endpoint, 'applications/submit');
      expect(connector.calls.single.method, 'POST');
      expect(connector.calls.single.body, <String, dynamic>{
        'full_name': 'Mehedi Hasan',
        'essay': 'Scholarship essay',
        'program': 'stem',
        'level': 'undergraduate',
        'terms': true,
      });
      expect(find.text('Submitted'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();

      backendStore.dispose();
    });

    testWidgets('form submit shows no-API failure state', (tester) async {
      final backendStore = MiniProgramBackendStore();

      await tester.pumpWidget(
        _scopedApp(backendStore: backendStore, screenJson: _formScreen),
      );

      await tester.enterText(find.byType(EditableText).at(0), 'Mehedi Hasan');
      await tester.enterText(
        find.byType(EditableText).at(1),
        'Scholarship essay',
      );
      await tester.tap(find.text('Choose a program').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('STEM'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Undergraduate'));
      await tester.tap(find.text('I confirm this application is accurate'));
      await tester.pump();
      await tester.tap(find.text('Submit application'));
      await tester.pump();
      await tester.pump();

      expect(
        find.text('Publisher API is not configured for mini-program "coupon".'),
        findsOneWidget,
      );

      backendStore.dispose();
    });

    testWidgets('toast and dialog actions render SDK-owned feedback', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();

      await tester.pumpWidget(
        _scopedApp(backendStore: backendStore, screenJson: _feedbackScreen),
      );

      await tester.tap(find.text('Show toast'));
      await tester.pump();
      expect(find.text('Saved'), findsOneWidget);
      final toast = tester.widget<Text>(find.text('Saved'));
      expect(toast.style?.inherit, isFalse);
      expect(toast.style?.decoration, TextDecoration.none);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();

      await tester.tap(find.text('Show dialog'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm'), findsOneWidget);
      expect(find.text('Continue?'), findsOneWidget);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Continue?'), findsNothing);

      backendStore.dispose();
    });

    testWidgets('styled buttons render and dispatch actions', (tester) async {
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpColumn(
              children: <MpNode>[
                MpButton(
                  label: 'Memory add',
                  onPressed: MpState.set('controls.memory', true),
                  height: 68,
                  backgroundColor: '#FF252525',
                  foregroundColor: '#FFF5F5F5',
                  borderColor: '#FF252525',
                  borderRadius: 999,
                ),
                MpIconButton(
                  'history',
                  semanticLabel: 'Open history',
                  onPressed: MpState.set('controls.history', true),
                  color: '#FF9A9A9A',
                ),
              ],
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: stateManager,
          screenJson: screenJson,
        ),
      );

      await tester.tap(find.text('Memory add'));
      await tester.pump();
      expect(stateManager.get<bool>('controls.memory'), isTrue);

      await tester.tap(find.bySemanticsLabel('Open history'));
      await tester.pump();
      expect(stateManager.get<bool>('controls.history'), isTrue);

      backendStore.dispose();
    });

    testWidgets(
      'renders controlled search, chart, horizontal lists, and refresh',
      (tester) async {
        final backendStore = MiniProgramBackendStore();
        final stateManager = MpStateManager();
        stateManager.set('forecast.hourly', <Object?>[
          <String, Object?>{'timeLabel': '10 AM', 'temperature': 30},
          <String, Object?>{'timeLabel': '11 AM', 'temperature': 32},
          <String, Object?>{'timeLabel': '12 PM', 'temperature': 31},
        ]);
        final screenJson = _jsonMap(
          MpProgram(
            screens: <String, MpScreenBuilder>{
              'coupon_home': () => MpRefreshIndicator(
                action: MpState.increment('refresh.count'),
                semanticsLabel: 'Refresh forecast',
                child: MpColumn(
                  children: <MpNode>[
                    MpSearchField(
                      stateKey: 'location.query',
                      hint: 'Dhaka',
                      onChanged: MpState.copy(
                        from: 'location.query',
                        to: 'location.last_search',
                        convertTo: 'text',
                      ),
                    ),
                    MpListView(
                      direction: 'horizontal',
                      height: 80,
                      children: <MpNode>[
                        MpContainer(width: 100, child: MpText('Today')),
                        MpContainer(width: 100, child: MpText('Tomorrow')),
                      ],
                    ),
                    MpLineChart(
                      source: '{{state.forecast.hourly}}',
                      valueField: 'temperature',
                      labelField: 'timeLabel',
                      semanticLabel: 'Hourly temperature',
                    ),
                  ],
                ),
              ),
            },
          ).buildScreensJson()['coupon_home']!,
        );

        await tester.pumpWidget(
          _scopedApp(
            backendStore: backendStore,
            stateManager: stateManager,
            screenJson: screenJson,
          ),
        );
        await tester.pump();

        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                widget.properties.label ==
                    'Hourly temperature, 3 points, minimum 30, maximum 32, latest 31',
          ),
          findsOneWidget,
        );
        expect(
          tester
              .widgetList<ListView>(find.byType(ListView))
              .any((list) => list.scrollDirection == Axis.horizontal),
          isTrue,
        );

        await tester.enterText(find.byType(EditableText), 'Dhaka');
        await tester.pump(const Duration(milliseconds: 301));
        expect(stateManager.get<String>('location.last_search'), 'Dhaka');

        stateManager.set('location.query', 'Chattogram');
        await tester.pump();
        expect(
          tester
              .widget<EditableText>(find.byType(EditableText))
              .controller
              .text,
          'Chattogram',
        );

        await tester.tap(find.bySemanticsLabel('Clear search'));
        await tester.pump();
        expect(stateManager.get<String>('location.query'), '');

        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, 320),
        );
        await tester.pumpAndSettle();
        expect(stateManager.get<num>('refresh.count'), 1);

        backendStore.dispose();
      },
    );

    testWidgets('keeps a multiline state text field synchronized', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final stateManager = MpStateManager();
      stateManager.set('editor.body', 'Initial note');
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpColumn(
              children: <MpNode>[
                MpTap(
                  semanticLabel: 'Open note',
                  action: MpState.set('editor.opened', true),
                  child: MpText('Note title'),
                ),
                MpStateTextField(
                  stateKey: 'editor.body',
                  hint: 'Write your note',
                  maxLength: 32768,
                  minLines: 4,
                  maxLines: 12,
                  keyboardType: 'multiline',
                  textInputAction: 'newline',
                  textColor: '#FFF5F5F5',
                  hintColor: '#FF999999',
                  cursorColor: '#FF8EAD7C',
                  backgroundColor: '#FF121212',
                  borderColor: '#FF4A4A4A',
                  focusedBorderColor: '#FF8EAD7C',
                  onChanged: MpState.copy(
                    from: 'editor.body',
                    to: 'editor.last_body',
                    convertTo: 'text',
                  ),
                ),
              ],
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: stateManager,
          screenJson: screenJson,
        ),
      );
      await tester.pump();

      final field = find.byType(EditableText);
      expect(field, findsOneWidget);
      expect(
        tester.widget<EditableText>(field).controller.text,
        'Initial note',
      );

      await tester.enterText(field, 'Updated\nnote');
      await tester.pump();
      expect(stateManager.get<String>('editor.body'), 'Updated\nnote');
      expect(stateManager.get<String>('editor.last_body'), 'Updated\nnote');

      stateManager.set('editor.body', 'Programmatic update');
      await tester.pump();
      expect(
        tester.widget<EditableText>(field).controller.text,
        'Programmatic update',
      );

      await tester.tap(find.text('Note title'));
      await tester.pump();
      expect(stateManager.get<bool>('editor.opened'), isTrue);

      backendStore.dispose();
    });

    testWidgets('renders generated QR values without a host capability', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpQr.generate(
              value: 'https://example.com/qr',
              size: 180,
              semanticLabel: 'Example QR code',
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(backendStore: backendStore, screenJson: screenJson),
      );
      await tester.pump();

      expect(find.bySemanticsLabel('Example QR code'), findsOneWidget);
      expect(find.byType(CustomPaint), findsWidgets);
      backendStore.dispose();
    });

    testWidgets(
      'QR scan requires a gesture and applies accepted torch policy',
      (tester) async {
        final state = MpStateManager()
          ..set('qr.result', <String, dynamic>{'old': true});
        final provider = _ResultQrProvider();
        final manager = MiniProgramQrManager(provider);
        final action = _jsonAction(
          MpQr.scan(
            targetState: 'qr.result',
            statusState: 'qr.status',
            errorState: 'qr.error',
            requestId: 'scan-one',
          ),
        );

        final automatic =
            await _runMpAction(
                  tester,
                  action,
                  stateManager: state,
                  qrManager: manager,
                  qrPolicy: const MiniProgramQrPolicy(
                    enabled: true,
                    allowTorch: true,
                  ),
                )
                as HostActionResult;
        expect(
          automatic.errorCode,
          MiniProgramErrorCodes.qrUserGestureRequired,
        );
        expect(provider.request, isNull);
        expect(state.get<Map<String, dynamic>>('qr.result'), <String, dynamic>{
          'old': true,
        });

        final success =
            await _runMpAction(
                  tester,
                  action,
                  stateManager: state,
                  qrManager: manager,
                  qrPolicy: const MiniProgramQrPolicy(
                    enabled: true,
                    allowTorch: false,
                  ),
                  userGesture: true,
                )
                as HostActionResult;
        expect(success.isSuccess, isTrue);
        expect(success.requestId, 'scan-one');
        expect(provider.request?.allowTorch, isFalse);
        expect(state.get<String>('qr.status'), 'success');
        expect(state.contains('qr.error'), isFalse);
        expect(
          state.get<Map<String, dynamic>>('qr.result')?['rawValue'],
          'https://example.com/qr',
        );
        await manager.dispose();
        state.dispose();
      },
    );

    testWidgets(
      'system sharing requires a gesture and reports chooser opening',
      (tester) async {
        final state = MpStateManager()
          ..set('share.result', <String, dynamic>{'old': true});
        final provider = _ResultShareProvider();
        final manager = MiniProgramShareManager(provider);
        final action = _jsonAction(
          MpShare.open(
            text: '{{state.note}}',
            url: 'https://example.com/note',
            targetState: 'share.result',
            statusState: 'share.status',
            errorState: 'share.error',
            requestId: 'share-one',
          ),
        );
        state.set('note', 'Hello');

        final automatic =
            await _runMpAction(
                  tester,
                  action,
                  stateManager: state,
                  shareManager: manager,
                  sharePolicy: const MiniProgramSharePolicy(enabled: true),
                )
                as HostActionResult;
        expect(
          automatic.errorCode,
          MiniProgramErrorCodes.shareUserGestureRequired,
        );
        expect(provider.request, isNull);
        expect(
          state.get<Map<String, dynamic>>('share.result'),
          <String, dynamic>{'old': true},
        );

        final success =
            await _runMpAction(
                  tester,
                  action,
                  stateManager: state,
                  shareManager: manager,
                  sharePolicy: const MiniProgramSharePolicy(enabled: true),
                  userGesture: true,
                )
                as HostActionResult;
        expect(success.isSuccess, isTrue);
        expect(success.requestId, 'share-one');
        expect(provider.request?.text, 'Hello');
        expect(provider.request?.url, Uri.parse('https://example.com/note'));
        expect(state.get<String>('share.status'), 'success');
        expect(state.contains('share.error'), isFalse);
        expect(
          state.get<Map<String, dynamic>>('share.result'),
          <String, dynamic>{'chooserOpened': true},
        );
        manager.dispose();
        state.dispose();
      },
    );

    testWidgets('brightness scope clamps, mounts, and restores safely', (
      tester,
    ) async {
      final backendStore = MiniProgramBackendStore();
      final state = MpStateManager();
      final provider = _ResultDisplayBrightnessProvider();
      final manager = MiniProgramDisplayBrightnessManager(provider);
      final screenJson = _jsonMap(
        MpProgram(
          screens: <String, MpScreenBuilder>{
            'coupon_home': () => MpDisplay.brightnessScope(
              level: 1,
              statusState: 'display.status',
              errorState: 'display.error',
              child: MpText('Visible QR'),
            ),
          },
        ).buildScreensJson()['coupon_home']!,
      );

      await tester.pumpWidget(
        _scopedApp(
          backendStore: backendStore,
          stateManager: state,
          screenJson: screenJson,
          displayBrightnessManager: manager,
          displayBrightnessPolicy: const MiniProgramDisplayBrightnessPolicy(
            enabled: true,
            maxLevel: 0.8,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Visible QR'), findsOneWidget);
      expect(provider.levels, <double>[0.8]);
      expect(state.get<String>('display.status'), 'active');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(provider.restoreCount, 1);

      backendStore.dispose();
      state.dispose();
      await manager.dispose();
    });
  });
}

// Detach the images before advancing the fake clock past the HTTP deadline.
Future<void> _finishImageRequests(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 16));
}
