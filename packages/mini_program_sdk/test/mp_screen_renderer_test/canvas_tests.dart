part of '../mp_screen_renderer_test.dart';

void _mpCanvasTests() {
  Map<String, dynamic> screen(MpNode root) => _jsonMap(
    MpProgram(
      screens: {'coupon_home': () => root},
    ).buildScreensJson()['coupon_home']!,
  );

  testWidgets(
    'canvas fits its view box, draws commands, and updates paint and semantics from state',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final backend = MiniProgramBackendStore();
      final state = MpStateManager()
        ..set('sweep', 90)
        ..set('percent', 25);
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _scopedApp(
          backendStore: backend,
          stateManager: state,
          screenJson: screen(
            Mp.page(
              child: Mp.theme(
                colors: {'ink': '#145E46'},
                child: Mp.center(
                  child: Mp.canvas(
                    viewWidth: 200,
                    viewHeight: 100,
                    semanticLabel: 'Delivery progress',
                    semanticValue: '{{state.percent}}%',
                    commands: [
                      MpDraw.line(
                        from: const MpCanvasPoint(0, 0),
                        to: const MpCanvasPoint(30, 20),
                        stroke: 'ink',
                      ),
                      MpDraw.rect(
                        x: 10,
                        y: 10,
                        width: 40,
                        height: 15,
                        fill: '#FFFFFF',
                        stroke: 'ink',
                      ),
                      MpDraw.circle(x: 80, y: 50, radius: 30, stroke: 'ink'),
                      MpDraw.arc(
                        x: 80,
                        y: 50,
                        radius: 30,
                        startDegrees: -90,
                        sweepDegrees: '{{state.sweep}}',
                        stroke: 'ink',
                        strokeWidth: 5,
                      ),
                      MpDraw.path(
                        points: const [
                          MpCanvasPoint(0, 80),
                          MpCanvasPoint(25, 60),
                          MpCanvasPoint(50, 80),
                        ],
                        closed: true,
                        fill: 'ink',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final canvas = find.byWidgetPredicate(
        (widget) => widget is CustomPaint && widget.painter != null,
      );
      final label = find.semantics.byLabel('Delivery progress');
      expect(tester.getSize(canvas), const Size(320, 160));
      expect(label.evaluate().single.getSemanticsData().value, '25%');
      expect(
        canvas,
        paints
          ..clipRect(rect: const Rect.fromLTWH(0, 0, 320, 160))
          ..clipRect(rect: const Rect.fromLTWH(0, 0, 200, 100))
          ..line(color: const Color(0xFF145E46))
          ..rect(color: Colors.white, style: PaintingStyle.fill)
          ..rect(color: const Color(0xFF145E46), style: PaintingStyle.stroke)
          ..circle(color: const Color(0xFF145E46))
          ..arc(sweepAngle: 1.5707963267948966, strokeWidth: 5)
          ..path(color: const Color(0xFF145E46)),
      );

      state.batchUpdates(() {
        state.set('sweep', 270);
        state.set('percent', 75);
      });
      tester.view.physicalSize = const Size(600, 800);
      await tester.pumpAndSettle();
      expect(tester.getSize(canvas), const Size(600, 300));
      expect(label.evaluate().single.getSemanticsData().value, '75%');
      expect(canvas, paints..arc(sweepAngle: 4.71238898038469, strokeWidth: 5));

      state.set('sweep', 'invalid');
      await tester.pump();
      expect(canvas, paintsExactlyCountTimes(#drawArc, 0));
      expect(canvas, paints..circle(color: const Color(0xFF145E46)));
      expect(tester.takeException(), isNull);
      semantics.dispose();
      await tester.pumpWidget(const SizedBox.shrink());
      state.dispose();
      backend.dispose();
    },
  );

  test('canvas validator rejects command, geometry, paint and path errors', () {
    final invalid = [
      {'type': 'unsupported'},
      {'type': 'circle', 'x': 20, 'y': 20, 'radius': -3, 'stroke': '#FFFFFF'},
      {
        'type': 'rect',
        'x': 10,
        'y': 10,
        'width': 25,
        'height': 25,
        'fill': '#bad!',
      },
      {
        'type': 'rect',
        'x': 10,
        'y': 10,
        'width': '{{state.width}}px',
        'height': 25,
        'fill': 'surface',
      },
      {
        'type': 'path',
        'points': [
          {'x': 0, 'y': 0},
        ],
        'stroke': 'ink',
      },
      {
        'type': 'path',
        'points': List.filled(65, {'x': 0, 'y': 0}),
        'stroke': 'ink',
      },
    ];
    for (final command in invalid) {
      final json = screen(
        MpNode(
          'canvas',
          props: {
            'commands': [command],
          },
        ),
      );
      expect(
        () => const MpScreenValidator().validate(
          json,
          expectedScreenId: 'coupon_home',
        ),
        throwsA(isA<MiniProgramRenderException>()),
      );
    }
  });
}
