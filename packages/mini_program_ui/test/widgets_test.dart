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
      Mp.text('Legacy'),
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
          screen: () => const MpPage(child: MpContainer(child: _ScreenId())),
        ),
      ],
    );
    expect(
      program.buildScreensJson()['home']!['root'],
      Mp.page(child: Mp.container(child: Mp.text('home'))).toJson(),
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
        Mp.button(
          label: 'Save',
          action: Mp.state.set('name', source.bind()),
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
      Mp.column(
        children: [
          Mp.text(count.bind()),
          Mp.button(label: 'Add', action: count.assign(count.value + 1)),
          Mp.text('Legacy'),
        ],
      ).toJson(),
    );
  });
  test('route targets keep parameters and screen registration together', () {
    final target = MpRouteTarget<int>(
      route: MpRoute(
        name: 'product',
        path: '/product/:id',
        screen: () => const MpText('Product').toNode(),
      ),
      pathParameters: (id) => {'id': id},
    );
    expect(
      target.push(3).toJson(),
      Mp.router.pushNamed('product', pathParameters: {'id': 3}).toJson(),
    );
  });
}
