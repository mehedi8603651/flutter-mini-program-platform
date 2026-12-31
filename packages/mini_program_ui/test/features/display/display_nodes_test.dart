import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  test('brightness scope serializes deterministic lifecycle ownership', () {
    expect(
      MpDisplay.brightnessScope(
        level: 0.85,
        statusState: 'invite.brightness_status',
        errorState: 'invite.brightness_error',
        child: MpText('QR'),
      ).toJson(),
      <String, Object?>{
        'type': 'brightnessScope',
        'props': <String, Object?>{
          'level': 0.85,
          'statusState': 'invite.brightness_status',
          'errorState': 'invite.brightness_error',
        },
        'children': <Object?>[
          <String, Object?>{
            'type': 'text',
            'props': <String, Object?>{'data': 'QR'},
            'children': <Object?>[],
          },
        ],
      },
    );
  });

  test('brightness scope rejects unsafe levels and state keys', () {
    expect(
      () => MpDisplay.brightnessScope(level: 0, child: MpText('QR')),
      throwsArgumentError,
    );
    expect(
      () => MpDisplay.brightnessScope(level: 1.01, child: MpText('QR')),
      throwsArgumentError,
    );
    expect(
      () => MpDisplay.brightnessScope(
        child: MpText('QR'),
        statusState: 'invite..brightness',
      ),
      throwsArgumentError,
    );
  });
}
