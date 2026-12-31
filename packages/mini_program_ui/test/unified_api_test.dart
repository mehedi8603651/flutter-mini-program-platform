import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  test('typed constructors and services keep the host contract', () {
    final count = MpStateField<int>('cart.count', initialValue: 0);
    final screen = MpStack(
      children: [
        MpAlign(child: MpText.bind(count, align: MpTextAlign.center)),
        MpButton(
          label: 'Add',
          onPressed: MpAction.sequence([
            count.increment(),
            MpRouter.push('cart'),
          ]),
        ),
      ],
    );
    expect(screen.children.first.children.single.props['align'], 'center');
    expect(
      count.increment().toJson(),
      MpState.increment('cart.count').toJson(),
    );
    final card = MpCard(
      header: MpText('H'),
      footer: MpText('F'),
      child: screen,
    );
    expect(
      (card.props['slots'] as Map).keys,
      unorderedEquals(['header', 'footer']),
    );
    expect(screen.children.last.props['action'], isA<Map>());
  });
}
