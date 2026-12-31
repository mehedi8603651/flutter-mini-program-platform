import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

class _Counter extends MpStatelessWidget {
  const _Counter(this.count);
  final MpStateField<int> count;
  @override
  MpWidget build(MpContext context) => MpColumn(
    children: [
      MpText.bind(count),
      MpButton(label: 'Add', onPressed: count.assign(count.value + 1)),
      MpText('Legacy'),
    ],
  );
}

class _ScreenId extends MpStatelessWidget {
  const _ScreenId();
  @override
  MpWidget build(MpContext context) => MpText(context.screenId!);
}

void main() {
  test('route roots propagate context through reusable widgets', () {
    final program = MpProgram(
      routes: [
        MpRoute(
          name: 'home',
          path: '/',
          screen: () => MpPage(child: MpContainer(child: _ScreenId())),
        ),
      ],
    );
    expect(
      program.buildScreensJson()['home']!['root'],
      MpPage(child: MpContainer(child: MpText('home'))).toJson(),
    );
  });
  test(
    'typed fields copy a binding and preserve conditional button output',
    () {
      final source = MpStateField<String>('draft', initialValue: '');
      final target = MpStateField<String>('name', initialValue: '');
      final enabled = MpStateField<bool>('ready', initialValue: true);
      expect(
        MpButton(
          label: 'Save',
          onPressed: target.setFrom(source),
          enabledWhen: enabled,
        ).toNode().toJson(),
        MpButton(
          label: 'Save',
          onPressed: MpState.set('name', source.bind()),
          enabled: enabled.bind(),
        ).toJson(),
      );
    },
  );
  test('components preserve typed bindings and existing JSON', () {
    final count = MpStateField<int>('cart.count', initialValue: 0);
    final widget = _Counter(count);
    expect(
      widget.toNode().toJson(),
      MpColumn(
        children: [
          MpText(count.bind()),
          MpButton(label: 'Add', onPressed: count.assign(count.value + 1)),
          MpText('Legacy'),
        ],
      ).toJson(),
    );
  });
  test('route targets keep parameters and screen registration together', () {
    final target = MpRouteTarget<int>(
      route: MpRoute(
        name: 'product',
        path: '/product/:id',
        screen: () => MpText('Product').toNode(),
      ),
      pathParameters: (id) => {'id': id},
    );
    expect(
      target.push(3).toJson(),
      MpRouter.pushNamed('product', pathParameters: {'id': 3}).toJson(),
    );
  });
}
