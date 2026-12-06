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

void main() {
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
