import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mini_program_sdk/cache/asset_cache.dart';

void main() {
  test(
    'extensioned downloads use a content-hash file and deduplicate bytes',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'asset_hash_cache',
      );
      addTearDown(() => directory.delete(recursive: true));
      final cache = FileAssetCache(directory: directory);
      final first = await cache.write(
        sourceUri: 'https://cdn.example/a.png',
        bytes: const [1, 2, 3],
        cachedAt: DateTime.now(),
        contentType: 'image/png',
        suggestedFileExtension: '.png',
      );
      final second = await cache.write(
        sourceUri: 'https://cdn.example/b.png',
        bytes: const [1, 2, 3],
        cachedAt: DateTime.now(),
        contentType: 'image/png',
        suggestedFileExtension: '.png',
      );
      expect(first!.contentHash, isNotNull);
      expect(second!.filePath, first.filePath);
      expect(first.filePath, contains(first.contentHash!));
      expect(await File(first.filePath).readAsBytes(), const [1, 2, 3]);
    },
  );
}
