import 'dart:io';

import 'package:path/path.dart' as p;

import '../shared/errors.dart';

/// Serialize cooperating publishers across isolates and CLI processes.
Future<T> withPublishLock<T>(
  String output,
  Future<T> Function() publish,
) async {
  await Directory(output).create(recursive: true);
  final lock = File(p.join(output, '.publish.lock'));
  try {
    await lock.create(exclusive: true);
  } on FileSystemException {
    throw MiniProgramPublishException(
      'Cannot acquire publish lock: ${lock.path}. Check for another publisher or a stale lock.',
    );
  }
  try {
    return await publish();
  } finally {
    await lock.delete();
  }
}

/// Keep backups outside staging until the entire replacement succeeds.
Future<void> installVerifiedOutput(
  String stage,
  String output,
  String appId,
) async {
  final artifacts = p.join(output, 'artifacts');
  await Directory(artifacts).create(recursive: true);
  final backup = await Directory(output).createTemp('.previous-');
  final undo = <Future<void> Function()>[];
  try {
    for (final relative in [
      p.join('artifacts', appId),
      'PUBLISH_INSTRUCTIONS.md',
      '.nojekyll',
    ]) {
      final live = p.join(output, relative);
      final saved = p.join(backup.path, p.basename(relative));
      final staged = p.join(stage, relative);
      final app = relative.startsWith('artifacts');
      Future<void> move(String from, String to) async {
        if (app) {
          await Directory(from).rename(to);
        } else {
          await File(from).rename(to);
        }
      }

      if (await FileSystemEntity.type(live, followLinks: false) !=
          FileSystemEntityType.notFound) {
        await move(live, saved);
        undo.add(() => move(saved, live));
      }
      await move(staged, live);
      undo.add(() => move(live, staged));
    }
  } catch (error) {
    for (final restore in undo.reversed) {
      try {
        await restore();
      } on FileSystemException {
        throw MiniProgramPublishException(
          'Publish failed ($error). Restore previous files from ${backup.path}.',
        );
      }
    }
    await backup.delete(recursive: true);
    rethrow;
  }
  await backup.delete(recursive: true);
}

void assertStaticPublishTargetContained({
  required String candidatePath,
  required String rootPath,
}) {
  final candidate = p.normalize(p.absolute(candidatePath));
  final root = p.normalize(p.absolute(rootPath));
  if (!p.equals(p.dirname(candidate), root) || candidate == root) {
    throw MiniProgramPublishException(
      'Static publish target escaped output root: $candidate',
    );
  }
}
