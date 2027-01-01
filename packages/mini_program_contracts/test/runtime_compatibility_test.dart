import 'package:mini_program_contracts/mini_program_contracts.dart';
import 'package:test/test.dart';

void main() {
  test(
    'nested widget properties raise the minimum without widening the range',
    () {
      final report = MpRuntime.inspect([
        {
          'schemaVersion': 2,
          'root': {
            'type': 'column',
            'children': [
              {
                'type': 'image',
                'props': {
                  'variants': {'thumb': 'a.png'},
                },
              },
              {
                'type': 'button',
                'props': {
                  'action': {'type': 'router.go'},
                },
              },
            ],
          },
        },
      ]);
      expect(report.features, containsAll(['image.responsive', 'routing']));
      expect(report.effectiveRange('>=2.0.0 <2.9.0'), '>=2.1.0 <2.9.0');
      expect(report.effectiveRange('>=2.5.0 <3.0.0'), '>=2.5.0 <3.0.0');
      expect(
        () => report.effectiveRange('>=2.0.0 <2.1.0'),
        throwsFormatException,
      );
    },
  );
  test(
    'legacy adaptations do not mutate input or accept ambiguous aliases',
    () {
      final old = {
        'type': 'text',
        'props': {'text': 'hello', 'fontSize': 20},
      };
      expect(MpRuntime.adaptLegacy(old)['props'], {
        'data': 'hello',
        'size': 20,
      });
      expect((old['props'] as Map)['text'], 'hello');
      expect(
        () => MpRuntime.adaptLegacy({
          'type': 'text',
          'props': {'data': 'a', 'text': 'b'},
        }),
        throwsFormatException,
      );
    },
  );
}
