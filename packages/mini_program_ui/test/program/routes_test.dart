import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  test('only the entry carries the checked declarative graph', () {
    final output = MpProgram(
      initialRoute: '/home',
      routes: [
        MpRoute(
          name: 'home',
          path: '/home',
          screen: () => Mp.button(
            label: 'Details',
            action: Mp.router.pushNamed(
              'item',
              pathParameters: {'id': '{{item.id}}'},
            ),
          ),
        ),
        MpRoute(
          name: 'item',
          path: '/item/:id',
          screen: () => Mp.text('{{route.path.id}}'),
          parameters: const {'id': MpRouteParam.integer(required: true)},
          transition: const MpRouteTransition.slideLeft(),
        ),
      ],
    ).buildScreensJson();
    expect((output['home']!['routes'] as Map)['initialRoute'], '/home');
    expect(output['item'], isNot(contains('routes')));
  });
  test('invalid destination fails in authoring', () {
    expect(
      () => MpProgram(
        initialRoute: '/',
        routes: [
          MpRoute(
            name: 'a',
            path: '/',
            screen: () =>
                Mp.button(label: 'Next', action: Mp.router.goNamed('b')),
          ),
        ],
      ).buildScreensJson(),
      throwsFormatException,
    );
  });
}
