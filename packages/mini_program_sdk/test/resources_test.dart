import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_program_sdk/cache/delivery/recent_entries.dart';
import 'package:mini_program_sdk/performance/workers.dart';
import 'package:mini_program_sdk/mini_program_sdk.dart';

void main() {
  test(
    'byte LRU respects both app and host budgets and reacts to pressure',
    () {
      final pool = MiniProgramResources(maxBytes: 12, maxAppBytes: 8);
      for (final i in [1, 2, 3]) {
        pool.retain('one', i, i, 4);
      }
      expect(pool.lookup('one', 1), isNull);
      expect(pool.lookup('one', 2), 2);
      pool.retain('two', 1, 'x', 8);
      expect(pool.lookup('one', 3), isNull);
      expect(pool.retainedBytes, 12);
      pool.handleMemoryPressure();
      expect(pool.retainedBytes, 0);
    },
  );
  test(
    'scheduler limits, prioritizes, coalesces and cancels queued work',
    () async {
      final pool = MiniProgramResources(concurrency: 1);
      final order = <String>[];
      final gate = Completer<int>();
      final first = pool.schedule('a', () => gate.future);
      final owner = Object();
      final dropped = pool.schedule(
        'b',
        () async => 0,
        owner: owner,
        priority: MiniProgramPriority.prefetch,
      );
      final check = expectLater(
        dropped,
        throwsA(isA<MiniProgramTaskCancelled>()),
      );
      final low = pool.schedule('b', () async {
        order.add('low');
        return 2;
      }, priority: MiniProgramPriority.prefetch);
      final high = pool.schedule('a', () async {
        order.add('high');
        return 3;
      }, key: 'screen');
      final duplicate = pool.schedule('a', () async => 0, key: 'screen');
      pool.cancelQueued(owner);
      expect(pool.running, 1);
      gate.complete(1);
      await check;
      expect(await Future.wait([first, low, high, duplicate]), [1, 2, 3, 3]);
      expect(order, ['high', 'low']);
    },
  );
  test('parsed screens reuse identical content and reject changed JSON', () {
    final pool = MiniProgramResources();
    final data = <String, dynamic>{
      'screenId': 'home',
      'schemaVersion': 1,
      'root': <String, dynamic>{
        'type': 'text',
        'props': {'data': 'ok'},
        'children': [],
      },
    };
    void validate(String app) => const MpScreenValidator().validate(
      data,
      expectedScreenId: 'home',
      resources: pool,
      appId: app,
      version: '1',
    );
    validate('one');
    validate('one');
    validate('two');
    expect(pool.hits, 1);
    data['root']['type'] = 'unsupported';
    expect(() => validate('one'), throwsA(isA<MiniProgramRenderException>()));
    pool.handleMemoryPressure();
    expect(pool.retainedBytes, 0);
  });

  test('recent delivery entries enforce a byte budget as well as a count', () {
    final entries = RecentEntries<String>(
      4,
      maxBytes: 10,
      bytesOf: (value) => value.length,
    );
    entries['a'] = '1234';
    entries['b'] = '5678';
    expect(entries.retainedBytes, 8);
    entries['c'] = '90';
    entries['d'] = '12';
    expect(entries['a'], isNull);
    expect(entries.retainedBytes, 8);
    entries['too-large'] = '01234567890';
    expect(entries['too-large'], isNull);
    expect(entries.retainedBytes, 8);
  });

  test('large JSON decoding uses the bounded data worker lane', () async {
    final source = '{"items":[${List.filled(12000, '1').join(',')}]}'.codeUnits;
    final decoded = await decodeDocument(source);
    expect((decoded as Map)['items'], hasLength(12000));
  });

  test('large data search completes through the bounded worker lane', () async {
    final manager = MiniProgramDataResourceManager();
    final items = [
      for (var index = 0; index < 1000; index++)
        <String, Object>{'name': 'catalog item $index'},
    ];
    await manager.load(
      appId: 'lab',
      version: '1',
      resourceId: 'catalog',
      assetPath: 'data/catalog.json',
      ttl: const Duration(minutes: 5),
      forceRefresh: false,
      source: _ResourceSource(<String, Object?>{'locations': items}),
      cacheManager: MiniProgramCacheManager.inMemory(),
      cachePolicy: const MiniProgramCachePolicy(),
    );
    final result = await manager.search(
      appId: 'lab',
      version: '1',
      resourceId: 'catalog',
      query: 'item 999',
      fields: const ['name'],
      itemsPath: 'locations',
      minQueryLength: 2,
      limit: 5,
      targetState: 'results',
    );
    expect(result!['matchCount'], greaterThan(0));
  });
}

class _ResourceSource implements MiniProgramJsonAssetSource {
  const _ResourceSource(this.value);
  final Object? value;

  @override
  Future<List<int>> loadJsonAsset({
    required String miniProgramId,
    required String version,
    required String assetPath,
  }) async => utf8.encode(jsonEncode(value));
}
