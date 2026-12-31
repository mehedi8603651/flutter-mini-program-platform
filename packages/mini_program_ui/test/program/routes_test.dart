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
          screen: () => MpButton(
            label: 'Details',
            onPressed: MpRouter.pushNamed(
              'item',
              pathParameters: {'id': '{{item.id}}'},
            ),
          ),
        ),
        MpRoute(
          name: 'item',
          path: '/item/:id',
          screen: () => MpText('{{route.path.id}}'),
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
                MpButton(label: 'Next', onPressed: MpRouter.goNamed('b')),
          ),
        ],
      ).buildScreensJson(),
      throwsFormatException,
    );
  });
}
