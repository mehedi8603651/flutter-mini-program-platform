import 'dart:io';

/// Rename only a fully flushed file over the previous offline entry.
Future<void> writeDeliveryEntry(File target, String contents) async {
  await target.parent.create(recursive: true);
  final stage = await target.parent.createTemp('.write-');
  try {
    final file = File.fromUri(stage.uri.resolve('entry.json'));
    await file.writeAsString(contents, flush: true);
    await file.rename(target.path);
  } finally {
    await stage.delete(recursive: true);
  }
}
