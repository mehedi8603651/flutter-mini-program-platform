import 'package:mini_program_contracts/mini_program_contracts.dart';
import 'package:test/test.dart';

void main() {
  final home = {'name': 'home', 'screenId': 'home', 'path': '/'};
  final detail = {
    'name': 'product',
    'screenId': 'details',
    'path': '/item/:id',
    'parameters': {
      'id': {'type': 'integer'},
      'sort': {
        'type': 'enum',
        'values': ['new', 'old'],
      },
    },
  };
  MpRouteRegistry registry(List<Object> entries) =>
      MpRouteRegistry.fromJson({'initialRoute': '/', 'entries': entries});
  test(
    'route resolution normalizes parameter types and rejects invalid input',
    () {
      final r = registry([home, detail]);
      expect(r.resolve('/item/42?sort=new')['path'], {'id': 42});
      expect(
        r.named(
          'product',
          path: {'id': 42},
          query: {'sort': 'old'},
        )['location'],
        '/item/42?sort=old',
      );
      for (final path in [
        '/item/abc',
        '/item/1?sort=bad',
        '/item/1?sort=old&sort=new',
        '/item/1?x=y',
        '/item/..',
        '/item/%2F',
        '//external',
        'https://invalid/',
        '/unknown',
      ]) {
        expect(() => r.resolve(path), throwsFormatException, reason: path);
      }
    },
  );
  test('invalid registry, ambiguous path and redirect cycles fail', () {
    for (final entries in [
      [home, home],
      [
        home,
        detail,
        {'name': 'other', 'screenId': 'other', 'path': '/item/one'},
      ],
      [
        {
          ...home,
          'guard': {'kind': 'authenticated', 'redirect': '/'},
        },
      ],
      [
        home,
        {...detail, 'unknown': true},
      ],
    ]) {
      expect(() => registry(entries), throwsFormatException);
    }
  });
  test(
    'validateScreens checks named targets in templates and parameter types',
    () {
      final r = registry([home, detail]);
      expect(() => r.validateScreens({'home': {}}), throwsFormatException);
      for (final id in ['12', '{{item.id}}', 2]) {
        r.validateScreens({
          'home': {
            'template': {
              'type': 'router.pushNamed',
              'props': {
                'name': 'product',
                'pathParameters': {'id': id},
              },
            },
          },
          'details': {},
        });
      }
      expect(
        () => r.validateScreens({
          'home': {
            'type': 'router.pushNamed',
            'props': {
              'name': 'product',
              'pathParameters': {'id': 'abc'},
            },
          },
          'details': {},
        }),
        throwsFormatException,
      );
    },
  );
}
