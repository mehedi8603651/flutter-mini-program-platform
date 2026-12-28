import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mini_program_sdk/image/image_loader.dart';
import 'package:mini_program_sdk/mini_program_sdk.dart';

void main() {
  testWidgets('real decode resizes to fit and cache false bypasses reuse', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawColor(Colors.blue, BlendMode.src);
      final picture = recorder.endRecording();
      final image = await picture.toImage(120, 60);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      final src = base64Encode(png!.buffer.asUint8List());
      image.dispose();
      picture.dispose();
      for (final cache in [true, false]) {
        final provider = MpBoundedImage(
          source: 'base64',
          src: src,
          policy: MiniProgramImagePolicy.defaults,
          owner: ('demo', 'v1'),
          fit: BoxFit.contain,
          width: 40,
          height: 40,
          cache: cache,
        );
        final stream = provider.resolve(ImageConfiguration.empty);
        final frame = Completer<ImageInfo>();
        final listener = ImageStreamListener(
          (info, _) => frame.complete(info),
          onError: (e, s) => frame.completeError(e, s),
        );
        stream.addListener(listener);
        final info = await frame.future.timeout(const Duration(seconds: 5));
        expect((info.image.width, info.image.height), (40, 20));
        expect(
          PaintingBinding.instance.imageCache.containsKey(provider),
          cache,
        );
        info.dispose();
        stream.removeListener(listener);
        await provider.evict();
      }
    });
  });

  const url = 'https://cdn.example.org/logo.png';
  final policy = MiniProgramImagePolicy(
    allowedDomains: {'CDN.example.org'},
    maxDownloadBytes: 4,
  );
  test(
    'only exact approved domains and bounded public headers reach transport',
    () async {
      expect(policy.permits(url, {'Accept': 'image/png'}), isTrue);
      for (final bad in [
        'https://cdn.example.org.evil/path',
        'https://test.cdn.example.org',
        'http://cdn.example.org',
        'https://user@cdn.example.org',
        'http://127.example.org',
        'http://localhost:80',
        'https://cdn.example.org:99999',
      ]) {
        expect(policy.permits(bad, {}), isFalse);
      }
      for (final h in [
        {'Cookie': 'a'},
        {'Authorization': 'secret'},
        {'accept': 'a\r\nb'},
        {'x-image': '{{state.secret}}'},
        {'x-image': 'a' * 257},
        {'accept': 'X', 'Accept': 'Y'},
      ]) {
        expect(policy.permits(url, h), isFalse);
      }
      expect(
        MiniProgramImagePolicy(allowedDomains: {}).permits(url, {}),
        isFalse,
      );
      expect(
        MiniProgramImagePolicy(
          allowedHeaders: {},
        ).permits(url, {'Accept': 'x'}),
        isFalse,
      );
      expect(
        MiniProgramImagePolicy(
          allowLocalPreview: true,
        ).permits('http://127.0.0.1:8080/a', {}),
        isTrue,
      );
      await expectLater(
        downloadImage(
          'https://blocked.org',
          {},
          policy,
          createClient: () => throw StateError('must not create a client'),
        ),
        throwsFormatException,
      );
    },
  );
  test(
    'enforces response and chunk limits and never follows redirects',
    () async {
      var calls = 0;
      Future<({Uint8List bytes, bool reusable})> get(
        int status,
        List<List<int>> chunks, {
        int? length,
        String cache = 'public',
      }) => downloadImage(
        url,
        {},
        policy,
        createClient: () => MockClient.streaming((request, _) async {
          calls++;
          expect(request.followRedirects, isFalse);
          return http.StreamedResponse(
            Stream.fromIterable(chunks),
            status,
            contentLength: length,
            headers: {
              'cache-control': cache,
              'location': 'https://blocked.org',
            },
          );
        }),
      );
      await expectLater(
        get(302, [
          [1],
        ]),
        throwsFormatException,
      );
      await expectLater(
        get(200, [
          [1],
        ], length: 5),
        throwsFormatException,
      );
      await expectLater(
        get(200, [
          [1, 2, 3],
          [4, 5],
        ]),
        throwsFormatException,
      );
      final result = await get(200, [
        [1, 2],
        [3, 4],
      ], cache: 'no-store');
      expect(result.bytes, [1, 2, 3, 4]);
      expect(result.reusable, isFalse);
      expect(calls, 4);
    },
  );
  test('decode respects cover, contain, intrinsic ratio and pixel ceiling', () {
    final cover = imageTarget(4000, 2000, 200, 200, BoxFit.cover, 1000000);
    expect((cover.width, cover.height), (400, 200));
    final small = imageTarget(4000, 2000, 200, 200, BoxFit.contain, 1000000);
    expect((small.width, small.height), (200, 100));
    final limited = imageTarget(6000, 4000, null, null, BoxFit.cover, 100000);
    expect(limited.width! * limited.height!, lessThanOrEqualTo(100000));
    expect(
      () => imageTarget(20000, 20000, 20, 20, BoxFit.cover, 500),
      throwsFormatException,
    );
  });
  test(
    'cache identity includes source, version, owner, headers, dimensions and policy',
    () {
      MpBoundedImage make({
        String id = 'a',
        String version = '1',
        String src = url,
        bool cache = true,
        String key = 'k',
        int width = 30,
        Map<String, String> headers = const {},
        MiniProgramImagePolicy? override,
      }) => MpBoundedImage(
        source: 'network',
        src: src,
        policy: override ?? policy,
        owner: (id, version),
        fit: BoxFit.cover,
        width: width,
        height: 20,
        cache: cache,
        cacheKey: key,
        headers: headers,
      );
      expect(make(), make());
      for (final other in [
        make(id: 'b'),
        make(version: '2'),
        make(src: '$url?v=1'),
        make(width: 50),
        make(key: 'other'),
        make(headers: {'Accept': 'image/png'}),
        make(override: MiniProgramImagePolicy()),
      ]) {
        expect(other, isNot(make()));
      }
      expect(make(cache: false).reusable, isFalse);
      expect(
        make(override: MiniProgramImagePolicy(allowCache: false)).reusable,
        isFalse,
      );
    },
  );
}
