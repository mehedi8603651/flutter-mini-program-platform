import 'package:test/test.dart';
import 'package:mini_program_tooling/src/screen_bundle.dart';
import 'package:mini_program_contracts/mini_program_contracts.dart';

void main() {
  test(
    'newer schema 2 floors work and old targets resolve only the fallback',
    () {
      final screen = {
        'schemaVersion': 2,
        'screenId': 'home',
        'root': {
          'type': 'compatible',
          'props': {'feature': 'image.responsive'},
          'children': [
            {
              'type': 'image',
              'props': {
                'variants': {'thumb': 'a.png'},
              },
            },
            {
              'type': 'text',
              'props': {'data': 'fallback'},
            },
          ],
        },
      };
      for (final target in ['>=2.0.0 <3.0.0', '>=2.5.0 <3.0.0']) {
        final selected = MpRuntime.resolveAlternatives(screen, target);
        expect(
          selected['root']['type'],
          target.startsWith('>=2.0') ? 'text' : 'image',
        );
        validateScreenBundle(
          entry: 'home',
          schemaVersion: 2,
          screens: {'home': selected},
          sdkVersionRange: target,
        );
      }
    },
  );
}
