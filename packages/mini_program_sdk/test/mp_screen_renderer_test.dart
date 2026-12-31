import 'dart:convert';
import 'dart:collection';
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart'
    show CustomSemanticsAction, SemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_program_contracts/mini_program_contracts.dart'
    hide MiniProgramCachePolicy;
import 'package:mini_program_sdk/mini_program_sdk.dart';
import 'package:mini_program_sdk/image/image_loader.dart';
import 'package:mini_program_ui/mini_program_ui.dart';

part 'mp_screen_renderer_test/validator_tests.dart';
part 'mp_screen_renderer_test/renderer_tests.dart';
part 'mp_screen_renderer_test/media_playback_tests.dart';
part 'mp_screen_renderer_test/gallery_tests.dart';
part 'mp_screen_renderer_test/microphone_tests.dart';
part 'mp_screen_renderer_test/system_tests.dart';
part 'mp_screen_renderer_test/maps_tests.dart';
part 'mp_screen_renderer_test/bluetooth_tests.dart';
part 'mp_screen_renderer_test/nfc_tests.dart';
part 'mp_screen_renderer_test/date_time_tests.dart';
part 'mp_screen_renderer_test/floating_action_button_tests.dart';
part 'mp_screen_renderer_test/app_bar_tests.dart';
part 'mp_screen_renderer_test/bottom_navigation_bar_tests.dart';
part 'mp_screen_renderer_test/overlay_tests.dart';
part 'mp_screen_renderer_test/design_system_tests.dart';
part 'mp_screen_renderer_test/scroll_motion_tests.dart';
part 'mp_screen_renderer_test/gesture_transform_tests.dart';
part 'mp_screen_renderer_test/canvas_tests.dart';
part 'mp_screen_renderer_test/test_fixtures.dart';

part 'mp_screen_renderer_test/typography_tests.dart';

void main() {
  _typographyTests();
  testWidgets('typed computation reads current state on every tap', (
    tester,
  ) async {
    final manager = MpStateManager();
    addTearDown(manager.dispose);
    final counter = MpController(namespace: 'counter');
    final count = counter.field<int>('count', initialValue: 1);
    await _pumpBottomBar(
      tester,
      counter.mount(
        MpButton(label: 'Plus', onPressed: count.assign(count.value + 2)),
      ),
      state: manager,
    );
    for (final value in [3, 5]) {
      await tester.tap(find.text('Plus'));
      await tester.pumpAndSettle();
      expect(manager.get('counter.count'), value);
    }
    for (final bad in <Object>['wrong', 9223372036854775807]) {
      manager.set('counter.count', bad);
      await tester.tap(find.text('Plus'));
      await tester.pumpAndSettle();
      expect(manager.get('counter.count'), bad);
    }
  });

  testWidgets(
    'V2 slot button binds loading, blocks submission and renders themed content',
    (tester) async {
      final state = MpStateManager()..set('busy', true);
      addTearDown(state.dispose);
      await _pumpBottomBar(
        tester,
        MpCard(
          header: MpText('Items'),
          footer: MpText('Summary'),
          child: MpButton(
            child: MpText('Submit'),
            loadingChild: MpText('Pending'),
            loading: '{{state.busy}}',
            style: const MpButtonStyle(backgroundColor: '{{state.color}}'),
            onPressed: MpState.set('sent', true),
          ),
        ),
        state: state,
      );
      expect(find.text('Items'), findsOneWidget);
      expect(find.text('Summary'), findsOneWidget);
      await tester.tap(find.text('Pending'), warnIfMissed: false);
      expect(state.get('sent'), isNull);
      state.set('busy', false);
      state.set('color', '#008800');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(state.get('sent'), true);
    },
  );
  test(
    'V2 rejects unknown slots, invalid styles and continuous backend dispatch',
    () {
      final screen = _bottomScreen(
        MpButton(child: MpText('Tap'), onPressed: MpRouter.pop()),
      );
      final props = (screen['root'] as Map)['props'] as Map;
      void validate() => const MpScreenValidator().validate(
        screen,
        expectedScreenId: 'coupon_home',
      );
      validate();
      props['componentStyle'] = {'fontSize': -1};
      expect(validate, throwsA(isA<MiniProgramRenderException>()));
      props.remove('componentStyle');
      (props['slots'] as Map)['typo'] = MpText('oops').toJson();
      expect(validate, throwsA(isA<MiniProgramRenderException>()));
      screen['root'] = {
        'type': 'gesture',
        'props': {'onPanUpdate': MpRouter.pop().toJson()},
        'children': [MpText('x').toJson()],
      };
      expect(validate, throwsA(isA<MiniProgramRenderException>()));
    },
  );
  testWidgets('V2 inline fields and motion targets follow state', (
    tester,
  ) async {
    final state = MpStateManager()..set('zoom', 1);
    addTearDown(state.dispose);
    await _pumpBottomBar(
      tester,
      MpColumn(
        children: [
          MpStateTextField(
            stateKey: 'query',
            readOnly: true,
            decoration: MpInputDecoration(
              prefix: MpText('Prefix'),
              suffix: MpText('Suffix'),
            ),
          ),
          MpAnimatedScale(scale: '{{state.zoom}}', child: MpText('Zoom')),
        ],
      ),
      state: state,
    );
    expect(find.text('Prefix'), findsOneWidget);
    expect(find.text('Suffix'), findsOneWidget);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).readOnly,
      true,
    );
    state.set('zoom', 1.25);
    await tester.pumpAndSettle();
    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
      1.25,
    );
  });

  test('validates mixed text and display formulas in an Mp screen', () {
    final screen = _screenWith((json) {
      json['root'] = {
        'type': 'column',
        'children': [
          {
            'type': 'mathText',
            'props': {'data': r'যেমন \(x^2\) একটি ফাংশন।', 'lineHeight': 1.4},
          },
          {
            'type': 'formula',
            'props': <String, Object?>{
              'data': r'\frac{{x+1}}{{2}}',
              'align': 'center',
            },
          },
        ],
      };
    });
    void validate() => const MpScreenValidator().validate(
      screen,
      expectedScreenId: 'coupon_home',
    );
    expect(validate, returnsNormally);
    final children = (screen['root'] as Map)['children'] as List;
    final props = (children.last as Map)['props'] as Map;
    props['maxLines'] = 1;
    expect(validate, throwsA(isA<MiniProgramRenderException>()));
    props.remove('maxLines');
    props['data'] = '{{state.token}}';
    expect(validate, throwsA(isA<MiniProgramRenderException>()));
  });

  _mpScreenValidatorTests();
  _mpScreenRendererTests();
  _mpMediaPlaybackTests();
  _mpGalleryTests();
  _mpMicrophoneTests();
  _mpSystemTests();
  _mpMapsTests();
  _mpBluetoothTests();
  _mpNfcTests();
  _mpDateTimeTests();
  _mpFloatingActionButtonTests();
  _mpAppBarTests();
  _mpBottomNavigationBarTests();
  _mpOverlayTests();
  _mpDesignSystemTests();
  _mpScrollMotionTests();
  _mpGestureTransformTests();
  _mpCanvasTests();
}
