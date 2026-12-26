import 'package:flutter_test/flutter_test.dart';
import 'package:mini_program_sdk/mini_program_sdk.dart';

void main() {
  test('inspector coalesces commits, excludes values and ignores rollback', () {
    final store = MpStore();
    addTearDown(store.dispose);
    final events = <MpStateDiagnostics>[];
    store.onDiagnostics = events.add;
    store.batchUpdates(() {
      store.set('cart.note', 'private');
      store.set('cart.qty', 1);
    });
    expect(events.single.changedPaths, 2);
    expect(events.single.entries, 3);
    expect(events.single.toString(), isNot(contains('private')));
    expect(
      () => store.batchUpdates(() {
        store.set('cart.qty', 3);
        throw StateError('cancel');
      }),
      throwsStateError,
    );
    expect(events, hasLength(1));
  });
  test('one thousand writes in a batch notify one affected selector once', () {
    final store = MpStore();
    addTearDown(store.dispose);
    var signals = 0;
    store.watch('cart.qty').addListener(() => signals++);
    store.watch('other.qty').addListener(() => fail('unrelated watcher'));
    store.batchUpdates(() {
      for (var i = 0; i < 1000; i++) {
        store.set('cart.qty', i);
      }
    });
    expect(signals, 1);
    expect(store.get('cart.qty'), 999);
  });

  test('outer rollback undoes a successful nested batch and clear', () {
    final s = MpStore()
      ..set('item.qty', 1)
      ..set('other', null);
    final rev = s.revision;
    expect(
      () => s.batchUpdates(() {
        s.set('item.qty', 2);
        s.batchUpdates(() {
          s.remove('item.qty');
          s.clear();
          s.set('newkey', 3);
        });
        throw StateError('rollback');
      }),
      throwsStateError,
    );
    expect(s.toBindingData(), {
      'item': {'qty': 1},
      'other': null,
    });
    expect(s.revision, rev);
    expect(s.resetGeneration, 0);
    s.batchUpdates(() {
      s.set('item.qty', 2);
      expect(
        () => s.batchUpdates(() {
          s.set('item.qty', 3);
          s.remove('other');
          throw StateError('nested');
        }),
        throwsStateError,
      );
      expect(s.get<int>('item.qty'), 2);
    });
    expect(s.contains('other'), isTrue);
    expect(s.revision, rev + 1);
    s.dispose();
  });
  group('MpStore', () {
    test('puts, reads, sets, removes, and clears nested state', () {
      final store = MpStore();

      store.put('product.selected', <String, Object?>{
        'id': 'p1',
        'name': 'Scholarship',
      });
      expect(
        store.get<Map<String, dynamic>>('product.selected'),
        <String, dynamic>{'id': 'p1', 'name': 'Scholarship'},
      );

      store.set('product.selected.name', 'Updated');
      expect(store.get<String>('product.selected.name'), 'Updated');

      store.remove('product.selected.name');
      expect(store.get<String>('product.selected.name'), isNull);

      store.clear();
      expect(store.get<Map<String, dynamic>>('product.selected'), isNull);

      store.dispose();
    });

    test('watchers update only for related state paths', () {
      final store = MpStore();
      final count = store.watch('count');
      final product = store.watch('product.selected');

      var countNotifications = 0;
      var productNotifications = 0;
      count.addListener(() => countNotifications += 1);
      product.addListener(() => productNotifications += 1);

      store.set('other', 1);
      expect(countNotifications, 0);
      expect(productNotifications, 0);

      store.set('count', 1);
      expect(count.value, 1);
      expect(countNotifications, 1);
      expect(productNotifications, 0);

      store.set('product.selected.name', 'Award');
      expect(product.value, <String, dynamic>{'name': 'Award'});
      expect(productNotifications, 1);

      store.clear();
      expect(count.value, isNull);
      expect(product.value, isNull);

      store.dispose();
    });

    test(
      'collection reads are defensive and parent watchers see nested writes',
      () {
        final store = MpStore()
          ..set('profile', <String, Object?>{'name': 'Ada'});
        final profile = store.watch('profile');
        var notifications = 0;
        profile.addListener(() => notifications += 1);

        final read = store.get<Map<String, dynamic>>('profile')!;
        read['name'] = 'Mutated outside store';
        expect(store.get<String>('profile.name'), 'Ada');

        store.set('profile.name', 'Grace');
        expect(profile.value, <String, dynamic>{'name': 'Grace'});
        expect(notifications, 1);
        store.dispose();
      },
    );

    test('rejects unsafe keys and disposed access', () {
      final store = MpStore();
      expect(() => store.set('auth.token', 'secret'), throwsArgumentError);
      expect(() => store.set('Count', 1), throwsArgumentError);

      store.dispose();
      expect(() => store.get<Object?>('count'), throwsStateError);
    });

    test('batches updates atomically and notifies each watcher once', () {
      final store = MpStore();
      final cart = store.watch('cart');
      var notifications = 0;
      cart.addListener(() => notifications += 1);

      store.batchUpdates(() {
        store.set('cart.count', 2);
        store.batchUpdates(() {
          store.set('cart.total', 80);
          store.set('cart.ready', true);
        });
      });

      expect(cart.value, <String, dynamic>{
        'count': 2,
        'total': 80,
        'ready': true,
      });
      expect(notifications, 1);

      expect(
        () => store.batchUpdates(() {
          store.set('cart.count', 9);
          throw StateError('rollback');
        }),
        throwsStateError,
      );
      expect(store.get<int>('cart.count'), 2);
      expect(notifications, 1);
    });

    test('adding a watcher during a batch notification keeps the commit', () {
      final store = MpStore()
        ..set('first', 0)
        ..set('second', 0);
      addTearDown(store.dispose);
      final first = store.watch('first');
      final second = store.watch('second');
      final seen = <Object?>[];
      first.addListener(() {
        seen.add(store.watch('third').value);
      });
      second.addListener(() => seen.add(second.value));
      final revision = store.revision;

      store.batchUpdates(() {
        store.set('first', 1);
        store.set('second', 2);
        store.set('third', 3);
      });

      expect(store.get<int>('first'), 1);
      expect(store.get<int>('second'), 2);
      expect(first.value, 1);
      expect(second.value, 2);
      expect(seen, [3, 2]);
      expect(store.revision, revision + 1);
    });

    test('enforces every live-state limit and preserves prior values', () {
      final valueLimited = MpStore(
        policy: const MiniProgramLiveStatePolicy(
          maxBytes: 100,
          maxEntries: 20,
          maxValueBytes: 5,
          maxDepth: 10,
        ),
      )..set('value', 'ok');
      expect(
        () => valueLimited.set('value', '123456'),
        throwsA(isA<MiniProgramStateLimitException>()),
      );
      expect(valueLimited.get<String>('value'), 'ok');

      final entryLimited = MpStore(
        policy: const MiniProgramLiveStatePolicy(
          maxBytes: 100,
          maxEntries: 2,
          maxValueBytes: 50,
          maxDepth: 10,
        ),
      );
      expect(
        () => entryLimited.set('items', <int>[1, 2]),
        throwsA(isA<MiniProgramStateLimitException>()),
      );

      final depthLimited = MpStore(
        policy: const MiniProgramLiveStatePolicy(
          maxBytes: 100,
          maxEntries: 10,
          maxValueBytes: 50,
          maxDepth: 2,
        ),
      );
      expect(
        () => depthLimited.set('root', <String, Object?>{
          'child': <String, Object?>{'leaf': true},
        }),
        throwsA(isA<MiniProgramStateLimitException>()),
      );

      final byteLimited = MpStore(
        policy: const MiniProgramLiveStatePolicy(
          maxBytes: 12,
          maxEntries: 10,
          maxValueBytes: 10,
          maxDepth: 10,
        ),
      );
      expect(
        () => byteLimited.set('value', 'long'),
        throwsA(isA<MiniProgramStateLimitException>()),
      );
      expect(() => valueLimited.set('number', double.nan), throwsArgumentError);
    });

    test('rolls back a batch when its final state exceeds policy', () {
      final store = MpStore(
        policy: const MiniProgramLiveStatePolicy(
          maxBytes: 30,
          maxEntries: 10,
          maxValueBytes: 20,
          maxDepth: 10,
        ),
      )..set('stable', 1);

      expect(
        () => store.batchUpdates(() {
          store.set('first', '1234567890');
          store.set('second', '1234567890');
        }),
        throwsA(isA<MiniProgramStateLimitException>()),
      );
      expect(store.toBindingData(), <String, dynamic>{'stable': 1});
    });
  });
}
