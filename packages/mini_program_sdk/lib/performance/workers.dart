import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'resources.dart';

// Independent lanes avoid waiting for a child decode on the same queue as
// the parent download. Only top-level functions and plain data cross isolates.
final _workers = MiniProgramResources(concurrency: 2);

Future<R> runDataWork<M, R>(
  ComputeCallback<M, R> callback,
  M input,
  String label,
) {
  if (kIsWeb) return Future<R>.sync(() => callback(input));
  return _workers.schedule(
    label,
    () => compute(callback, input, debugLabel: label),
    priority: MiniProgramPriority.data,
  );
}

Object? _decode(List<int> bytes) => jsonDecode(utf8.decode(bytes));

Future<Object?> decodeDocument(List<int> bytes) async {
  if (bytes.length < 65536) return _decode(bytes);
  return runDataWork(_decode, bytes, 'mp.json');
}
