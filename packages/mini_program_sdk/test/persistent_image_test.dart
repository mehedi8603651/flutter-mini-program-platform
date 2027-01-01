import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mini_program_sdk/image/image_loader.dart';
import 'package:mini_program_sdk/mini_program_sdk.dart';

void main() {
  late Directory dir;
  late int calls;
  late String control;
  const url = 'https://images.example/item.png';
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('public_image');
    calls = 0;
    control = 'public, max-age=3600';
  });
  tearDown(() => dir.delete(recursive: true));
  MiniProgramImagePolicy policy() => MiniProgramImagePolicy(
    allowedDomains: {'images.example'},
    diskCache: MiniProgramImageDiskCache(
      directory: dir,
      maxEntries: 2,
      maxBytes: 256,
    ),
  );
  Future<void> get({
    String src = url,
    String app = 'food',
    String version = '1',
    bool cache = true,
    Map<String, String> headers = const {},
    String age = '0',
  }) async {
    final result = await downloadImage(
      src,
      headers,
      policy(),
      owner: cache ? (app, version) : null,
      client: MockClient((req) async {
        calls++;
        return http.Response.bytes(
          [1, 2, 3],
          200,
          headers: {
            'content-type': 'image/png',
            'age': age,
            'cache-control': control,
          },
        );
      }),
    );
    expect(result.bytes, [1, 2, 3]);
  }

  test(
    'persistent public bytes survive restart and are scoped and bounded',
    () async {
      await get();
      await get();
      expect(calls, 1);
      await get(app: 'other');
      await get(version: '2');
      expect(calls, 3);
      expect(dir.listSync(), hasLength(2));
      await get();
      expect(calls, 4);
      expect(dir.listSync().every((f) => !f.path.contains('item.png')), true);
    },
  );
  test(
    'deny before lookup and bypass headers, queries and disabled caching',
    () async {
      await get();
      await get(cache: false);
      await get(headers: {'Accept': 'image/png'});
      await get(src: '$url?token=x');
      await get(src: '$url?token=x');
      expect(calls, 5);
      await expectLater(
        get(src: 'https://elsewhere.example/item.png'),
        throwsFormatException,
      );
      expect(calls, 5);
    },
  );
  test('private, stale and uncacheable responses never persist', () async {
    for (final directive in [
      'private, max-age=30',
      'no-store, max-age=30',
      'no-cache, max-age=30',
      'max-age=0',
      'public',
      'max-age=10',
    ]) {
      control = directive;
      await get(age: '10');
      expect(dir.listSync(), isEmpty, reason: directive);
    }
  });
  test('clear fences late completions and expiry removes files', () async {
    final store = policy().diskCache!;
    final id = store.key(('food', '1'), url, null);
    final generation = store.generation;
    final data = Uint8List.fromList([1]);
    await store.clear();
    await store.write(
      id,
      data,
      DateTime.now().add(const Duration(days: 1)),
      generation,
    );
    expect(await store.read(id, 100), isNull);
    await store.write(
      id,
      data,
      DateTime.now().add(const Duration(milliseconds: 100)),
      store.generation,
    );
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(await store.read(id, 100), isNull);
    expect(dir.listSync(), isEmpty);
  });
  test('corrupt files are replaced', () async {
    await get();
    await (dir.listSync().single as File).writeAsBytes([1]);
    await get();
    await get();
    expect(calls, 2);
  });
}
