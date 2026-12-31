part of '../mp_screen_renderer_test.dart';

void _typographyTests() {
  group('advanced typography', () {
    test('rejects unsafe raw documents', () {
      for (final props in [
        {
          'style': {
            'fontFamilyFallback': ['file:///unsafe'],
          },
        },
        {'data': 'x' * 65537},
        {
          'expanded': {'strokeWidth': 500},
        },
        {
          'style': {
            'fontFeatures': {'tnum': -1},
          },
        },
        {'autoSize': true, 'minFontSize': -1},
      ]) {
        final screen = _screenWith((m) {
          m['root'] = {
            'type': 'text',
            'props': {'data': 'ok', ...props},
            'children': [],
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

    Future<void> show(WidgetTester tester, MpNode node) async {
      final store = MiniProgramBackendStore();
      addTearDown(store.dispose);
      await tester.pumpWidget(
        MpFontRegistry(
          families: const {'local': 'Ahem'},
          child: _scopedApp(
            backendStore: store,
            screenJson: _screenWith((json) {
              json['root'] = node.toJson();
            }),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('nested span uses container width and inherited state', (
      tester,
    ) async {
      final state = MpStateManager()..set('sz', 13);
      final store = MiniProgramBackendStore();
      addTearDown(store.dispose);
      addTearDown(state.dispose);
      final node = MpTheme(
        data: const MpThemeData(
          typography: {
            'caption': MpTextStyle(
              size: '{{state.sz}}',
              medium: MpTextStyle(size: 28),
            ),
          },
        ),
        child: MpAlign(
          child: MpConstrainedBox(
            constraints: const MpConstraints(maxWidth: 200),
            child: MpRichText(
              spans: const [
                MpTextSpan(
                  text: 'A',
                  children: [
                    MpTextSpan(
                      text: 'B',
                      style: MpTextStyle(inherit: 'caption'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpWidget(
        _scopedApp(
          backendStore: store,
          stateManager: state,
          screenJson: _screenWith((m) {
            m['root'] = node.toJson();
          }),
        ),
      );
      double? size() {
        final rich = tester
            .widgetList<Text>(find.byType(Text))
            .firstWhere((e) => e.textSpan != null);
        final parent = (rich.textSpan as TextSpan).children!.first as TextSpan;
        return parent.children!.first.style?.fontSize;
      }

      expect(size(), 13);
      state.set('sz', 18);
      await tester.pump();
      expect(size(), 18);
    });
    testWidgets(
      'component typography uses advanced style and accessibility scaling',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await show(
          tester,
          MpTheme(
            data: const MpThemeData(
              typography: {
                'button': MpTextStyle(
                  letterSpacing: 2,
                  italic: true,
                  fontFamily: 'local',
                ),
              },
            ),
            child: MpPrimaryButton(
              label: 'Pay',
              onPressed: MpState.set('paid', true),
            ),
          ),
        );
        final text = tester.widget<Text>(find.text('Pay'));
        expect(text.style!.fontFamily, 'Ahem');
        expect(text.style!.letterSpacing, 2);
        expect(text.style!.fontStyle, FontStyle.italic);
        final rich = tester.widget<RichText>(
          find.descendant(
            of: find.text('Pay'),
            matching: find.byType(RichText),
          ),
        );
        expect(rich.textScaler.scale(10), 16);
      },
    );
    testWidgets('inherits theme, scales at breakpoints and filters aliases', (
      tester,
    ) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final node = MpTheme(
        data: const MpThemeData(
          typography: {
            'base': MpTextStyle(
              weight: MpFontWeight.w800,
              backgroundColor: '#FFEECC',
              medium: MpTextStyle(size: 24),
            ),
            'title': MpTextStyle(
              inherit: 'base',
              decoration: MpTextDecoration.underline,
              decorationColor: '#FF0000',
              decorationStyle: MpDecorationStyle.wavy,
            ),
          },
        ),
        child: MpText(
          'Sample',
          variant: 'title',
          expanded: const MpTextStyle(size: 32),
          semanticLabel: 'Title',
          style: const MpTextStyle(
            fontFamilyFallback: ['missing', 'local'],
            fontFeatures: {'tnum': 1},
            fontVariations: {'wght': 600},
          ),
        ),
      );
      await tester.binding.setSurfaceSize(const Size(700, 600));
      await show(tester, node);
      Text sample() => tester.widget<Text>(find.text('Sample'));
      expect(sample().style!.fontSize, 24);
      expect(sample().style!.fontFamilyFallback, ['Ahem']);
      expect(sample().style!.fontWeight, FontWeight.w800);
      expect(sample().style!.decorationStyle, TextDecorationStyle.wavy);
      expect(sample().style!.backgroundColor, const Color(0xffffeecc));
      expect(sample().style!.fontFeatures!.single.feature, 'tnum');
      expect(sample().style!.fontVariations!.single.axis, 'wght');
      expect(sample().semanticsLabel, 'Title');
      await tester.binding.setSurfaceSize(const Size(1000, 600));
      await tester.pump();
      expect(sample().style!.fontSize, 32);
    });

    testWidgets(
      'rich spans inherit layout, style, semantics and inline baseline',
      (tester) async {
        await show(
          tester,
          MpRichText(
            maxLines: 2,
            overflow: MpTextOverflow.ellipsis,
            locale: 'en',
            strutHeight: 1.4,
            textWidthBasis: MpTextWidthBasis.longestLine,
            applyHeightToFirstAscent: false,
            spans: [
              MpTextSpan(
                text: 'Hello ',
                style: const MpTextStyle(italic: true),
                children: [
                  const MpTextSpan(text: 'there', semanticLabel: 'world'),
                  MpWidgetSpan(
                    child: MpText('inline'),
                    alignment: MpPlaceholderAlignment.baseline,
                  ),
                ],
              ),
            ],
          ),
        );
        final rich = tester
            .widgetList<Text>(find.byType(Text))
            .firstWhere((e) => e.textSpan != null);
        expect(rich.maxLines, 2);
        expect(rich.overflow, TextOverflow.ellipsis);
        expect(rich.textWidthBasis, TextWidthBasis.longestLine);
        expect(rich.strutStyle!.height, 1.4);
        expect(rich.textHeightBehavior!.applyHeightToFirstAscent, isFalse);
        final parent = (rich.textSpan as TextSpan).children!.first as TextSpan;
        expect((parent.children!.first as TextSpan).semanticsLabel, 'world');
        expect(
          (parent.children!.last as WidgetSpan).baseline,
          TextBaseline.alphabetic,
        );
        expect(find.text('inline'), findsOneWidget);
      },
    );
    testWidgets('fits text and supports custom truncation and expansion', (
      tester,
    ) async {
      await show(
        tester,
        MpText(
          'W' * 40,
          autoSize: true,
          minFontSize: 9,
          fontSize: 40,
          maxLines: 1,
        ),
      );
      final size = tester.widget<Text>(find.text('W' * 40)).style!.fontSize!;
      expect(size, inInclusiveRange(9, 39));
      final original = ('Hello ' * 100).trim();
      await show(
        tester,
        MpText(
          original,
          maxLines: 1,
          ellipsis: '...',
          expandable: true,
          moreLabel: 'Expand',
          lessLabel: 'Collapse',
        ),
      );
      expect(find.textContaining('...'), findsOneWidget);
      await tester.tap(find.text('Expand'));
      await tester.pump();
      expect(find.text(original), findsOneWidget);
      await tester.tap(find.text('Collapse'));
      await tester.pump();
      expect(find.text('Expand'), findsOneWidget);
    });
    testWidgets('renders gradient outline through foreground paint', (
      tester,
    ) async {
      await show(
        tester,
        MpText(
          'Brand',
          style: const MpTextStyle(
            strokeWidth: 2,
            gradient: MpLinearGradient(colors: ['#FF0000', '#0000FF']),
          ),
        ),
      );
      final paint = tester.widget<Text>(find.text('Brand')).style!.foreground!;
      expect(paint.shader, isNotNull);
      expect(paint.strokeWidth, 2);
      expect(paint.style, PaintingStyle.stroke);
    });
  });
}
