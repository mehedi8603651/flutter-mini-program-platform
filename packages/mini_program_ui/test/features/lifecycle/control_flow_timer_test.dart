import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  group('Mp control flow and timers', () {
    test('serializes condition deterministically', () {
      expect(
        MpCondition(
          condition: '{{state.form.valid}}',
          whenTrue: MpText('Valid'),
          whenFalse: MpText('Invalid'),
        ).toJson(),
        <String, Object?>{
          'type': 'condition',
          'props': <String, Object?>{
            'condition': '{{state.form.valid}}',
            'whenFalse': <String, Object?>{
              'type': 'text',
              'props': <String, Object?>{'data': 'Invalid'},
              'children': <Object?>[],
            },
            'whenTrue': <String, Object?>{
              'type': 'text',
              'props': <String, Object?>{'data': 'Valid'},
              'children': <Object?>[],
            },
          },
          'children': <Object?>[],
        },
      );
    });

    test('serializes ifElse with nested actions deterministically', () {
      expect(
        MpAction.ifElse(
          condition: '{{state.form.valid}}',
          thenAction: MpState.set('form.status', 'accepted'),
          elseAction: MpState.set('form.status', 'rejected'),
        ).toJson(),
        <String, Object?>{
          'type': 'action.ifElse',
          'props': <String, Object?>{
            'condition': '{{state.form.valid}}',
            'else': <String, Object?>{
              'type': 'state.set',
              'props': <String, Object?>{
                'key': 'form.status',
                'value': 'rejected',
              },
            },
            'then': <String, Object?>{
              'type': 'state.set',
              'props': <String, Object?>{
                'key': 'form.status',
                'value': 'accepted',
              },
            },
          },
        },
      );
    });

    test('serializes scoped actions and calls deterministically', () {
      expect(
        MpActionScope(
          actions: <String, MpAction>{
            'resetValue': MpState.set('flow.value', 0),
            'incrementValue': MpState.increment('flow.value'),
          },
          child: MpButton(
            label: 'Next',
            onPressed: MpAction.call('incrementValue'),
          ),
        ).toJson(),
        <String, Object?>{
          'type': 'actionScope',
          'props': <String, Object?>{
            'actions': <String, Object?>{
              'incrementValue': <String, Object?>{
                'type': 'state.increment',
                'props': <String, Object?>{'by': 1, 'key': 'flow.value'},
              },
              'resetValue': <String, Object?>{
                'type': 'state.set',
                'props': <String, Object?>{'key': 'flow.value', 'value': 0},
              },
            },
          },
          'children': <Object?>[
            <String, Object?>{
              'type': 'button',
              'props': <String, Object?>{
                'action': <String, Object?>{
                  'type': 'action.call',
                  'props': <String, Object?>{'name': 'incrementValue'},
                },
                'height': 56,
                'label': 'Next',
              },
              'children': <Object?>[],
            },
          ],
        },
      );
    });

    test('serializes countdown options deterministically', () {
      expect(
        MpTimer.countdown(
          duration: const Duration(seconds: 10),
          running: '{{state.screen.running}}',
          restartToken: '{{state.screen.content_id}}',
          remainingState: 'screen.remaining_seconds',
          onComplete: MpState.set('screen.expired', true),
          child: MpText('{{state.screen.remaining_seconds}}'),
        ).toJson(),
        <String, Object?>{
          'type': 'countdown',
          'props': <String, Object?>{
            'durationMs': 10000,
            'onComplete': <String, Object?>{
              'type': 'state.set',
              'props': <String, Object?>{
                'key': 'screen.expired',
                'value': true,
              },
            },
            'remainingState': 'screen.remaining_seconds',
            'restartToken': '{{state.screen.content_id}}',
            'running': '{{state.screen.running}}',
          },
          'children': <Object?>[
            <String, Object?>{
              'type': 'text',
              'props': <String, Object?>{
                'data': '{{state.screen.remaining_seconds}}',
              },
              'children': <Object?>[],
            },
          ],
        },
      );
    });

    test('rejects invalid conditions and countdown options', () {
      expect(
        () => MpCondition(condition: 1, whenTrue: MpText('True')),
        throwsArgumentError,
      );
      expect(
        () => MpAction.ifElse(
          condition: 'prefix {{state.valid}}',
          thenAction: MpState.set('status', 'yes'),
          elseAction: MpState.set('status', 'no'),
        ),
        throwsArgumentError,
      );
      expect(
        () => MpTimer.countdown(
          duration: Duration.zero,
          remainingState: 'timer.remaining',
          child: MpText('Timer'),
        ),
        throwsArgumentError,
      );
      expect(
        () => MpTimer.countdown(
          duration: const Duration(days: 8),
          remainingState: 'timer.remaining',
          child: MpText('Timer'),
        ),
        throwsArgumentError,
      );
      expect(
        () => MpTimer.countdown(
          duration: const Duration(seconds: 1),
          child: MpText('Timer'),
        ),
        throwsArgumentError,
      );
      expect(
        () => MpTimer.countdown(
          duration: const Duration(seconds: 1),
          running: 'yes',
          remainingState: 'timer.remaining',
          child: MpText('Timer'),
        ),
        throwsArgumentError,
      );
      expect(
        () => MpTimer.countdown(
          duration: const Duration(seconds: 1),
          restartToken: const <String, Object?>{'id': 1},
          remainingState: 'timer.remaining',
          child: MpText('Timer'),
        ),
        throwsArgumentError,
      );
      expect(
        () => MpActionScope(
          actions: const <String, MpAction>{},
          child: MpText('Empty'),
        ),
        throwsArgumentError,
      );
      expect(
        () => MpActionScope(
          actions: <String, MpAction>{
            'invalid-name': MpState.set('flow.ready', true),
          },
          child: MpText('Invalid'),
        ),
        throwsArgumentError,
      );
      expect(
        () => MpActionScope(
          actions: <String, MpAction>{
            for (var index = 0; index < 65; index += 1)
              'action$index': MpState.set('flow.value', index),
          },
          child: MpText('Too many'),
        ),
        throwsArgumentError,
      );
      expect(() => MpAction.call('{{state.flow.action}}'), throwsArgumentError);
    });
  });
}
