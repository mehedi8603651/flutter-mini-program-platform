import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

class Counter extends MpCubit {
  Counter() : super(namespace: 'counter');
  late final count = field<int>('count', initialValue: 0);
  MpAction increment() => emit(count, count.value + 1);
}

class Basket extends MpBloc {
  Basket() : super(namespace: 'basket');
  final addItem = const MpEvent<String>('addItem');
  @override
  void configure() {
    on(
      addItem,
      (event) => const MpResource('cart', 'cart').post({'id': event.value}),
    );
  }
}

void main() {
  test('typed state, selectors, event payloads lower deterministically', () {
    final c = Counter();
    expect(c.count.bind(), '{{state.counter.count}}');
    expect(c.increment().toJson()['type'], 'state.compute');
    expect(c.count.set(5).toJson()['props'], {
      'key': 'counter.count',
      'value': 5,
    });
    final b = Basket();
    expect(
      b.add(b.addItem('rice')).toJson()['props'],
      containsPair('body', {'id': 'rice'}),
    );
    expect(() => b.add(const MpEvent<int>('addItem')(2)), throwsArgumentError);
    expect(() => MpNamespace.feature('bad.key'), throwsArgumentError);
    expect(
      MpNamespace.route('edit').field<bool>('dirty', initialValue: false).key,
      'local.edit.dirty',
    );
    expect(
      const MpResource('cart', 'cart').field<int>('count').bind(),
      '{{backend.cart.data.count}}',
    );
  });
  test('namespaces release exactly one owned prefix', () {
    for (final scope in [
      MpNamespace.app(),
      MpNamespace.feature('food'),
      MpNamespace.branch('home'),
      MpNamespace.route('edit'),
      MpNamespace.component('row1'),
    ]) {
      final title = scope.field<String>('title', initialValue: '');
      expect(title.key, '${scope.prefix}.title');
      expect(scope.release().toJson()['props'], {'key': scope.prefix});
      expect(
        scope.own(Mp.text('demo')).toJson()['props'],
        {'prefix': scope.prefix},
      );
    }
  });
  test('typed operations reject invalid authoring before serialization', () {
    final c = Counter();
    expect(() => c.emit(c.count, 'wrong'), throwsArgumentError);
    expect(() => c.field<int>('count', initialValue: 1), throwsArgumentError);
    expect(() => (c.count.value + 1) + 1, throwsArgumentError);
    expect(
      () => MpFeature.compose([MpFeature('shop', []), MpFeature('shop', [])]),
      throwsArgumentError,
    );
    final enabled = MpStateField<bool>('enabled', initialValue: false);
    expect(
      enabled.assign(c.count.value > 1).toJson()['props'],
      containsPair('op', 'gt'),
    );
    expect(
      enabled.assign(c.count.equals(1)).toJson()['props'],
      containsPair('op', 'eq'),
    );
    expect(
      () => const MpResource('menu', 'menu').field<int>('bad..path').bind(),
      throwsArgumentError,
    );
  });
}
