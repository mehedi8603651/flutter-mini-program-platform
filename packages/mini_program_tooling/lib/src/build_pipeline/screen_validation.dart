import 'dart:convert';
import 'dart:io';

import 'package:mini_program_contracts/mini_program_contracts.dart';
import 'package:path/path.dart' as p;

import '../screen_bundle.dart';
import 'images.dart';
import 'models.dart';
import 'paths.dart';

Future<Map<String, dynamic>> validateMiniProgramBuildEntryScreen({
  required String entryScreenJsonPath,
  required String entryScreenId,
  required int? screenSchemaVersion,
}) async {
  Object? decoded;
  try {
    decoded = jsonDecode(await File(entryScreenJsonPath).readAsString());
  } on FormatException catch (error) {
    throw MiniProgramBuildException(
      'Mp entry screen JSON could not be parsed: $entryScreenJsonPath\n'
      '${error.message}',
    );
  }

  if (decoded is! Map) {
    throw MiniProgramBuildException(
      'Mp entry screen JSON must be an object: $entryScreenJsonPath',
    );
  }
  final json = Map<String, dynamic>.from(decoded);
  if (json['schemaVersion'] != screenSchemaVersion) {
    throw MiniProgramBuildException(
      'Mp entry screen schemaVersion "${json['schemaVersion']}" does not '
      'match manifest screenSchemaVersion "$screenSchemaVersion": '
      '$entryScreenJsonPath',
    );
  }
  if (json['screenId'] != entryScreenId) {
    throw MiniProgramBuildException(
      'Mp entry screenId "${json['screenId']}" does not match manifest entry '
      '"$entryScreenId": $entryScreenJsonPath',
    );
  }
  if (json['root'] is! Map) {
    throw MiniProgramBuildException(
      'Mp entry screen root must be an object: $entryScreenJsonPath',
    );
  }
  try {
    MpScreenLimits.validate(json, screenId: entryScreenId);
  } on FormatException catch (error) {
    throw MiniProgramBuildException('${error.message} ($entryScreenJsonPath)');
  }
  return json;
}

Future<(Map<String, int>?, Map<String, dynamic>)>
validateMiniProgramBuildScreens({
  required MiniProgramBuildPaths paths,
  required String miniProgramId,
  required String? sdkVersionRange,
  required String screensDirectoryPath,
  required String entryScreenJsonPath,
  required String entryScreenId,
  required int? screenSchemaVersion,
}) async {
  final entry = await validateMiniProgramBuildEntryScreen(
    entryScreenJsonPath: entryScreenJsonPath,
    entryScreenId: entryScreenId,
    screenSchemaVersion: screenSchemaVersion,
  );
  final screens = {entryScreenId: entry};
  await for (final file in Directory(
    screensDirectoryPath,
  ).list(recursive: true, followLinks: false)) {
    if (file is File &&
        p.extension(file.path) == '.json' &&
        !p.equals(file.path, entryScreenJsonPath)) {
      final id = p.basenameWithoutExtension(file.path);
      if (screens.containsKey(id)) {
        throw MiniProgramBuildException('Duplicate screen "$id".');
      }
      screens[id] = await validateMiniProgramBuildEntryScreen(
        entryScreenJsonPath: file.path,
        entryScreenId: id,
        screenSchemaVersion: screenSchemaVersion,
      );
    }
  }
  try {
    final declared = sdkVersionRange ?? '>=1.0.0';
    for (final id in screens.keys.toList()) {
      final screen = screens[id]!;
      if (jsonEncode(screen).contains('"compatible"')) {
        final resolved = MpRuntime.resolveAlternatives(screen, declared);
        screens[id] = resolved;
        await File(
          p.join(screensDirectoryPath, '$id.json'),
        ).writeAsString(jsonEncode(resolved));
      }
    }
    final report = await buildImages(paths, screens);
    final requirements = MpRuntime.inspect(screens.values);
    final effective = requirements.effectiveRange(declared);
    if (requirements.features.contains(MpRuntimeFeature.realtime.id)) {
      final file = File(
        p.join(paths.miniProgramRootPath, 'publisher_backend.json'),
      );
      if (!await file.exists()) {
        throw const FormatException(
          'Realtime requires publisher_backend.json.',
        );
      }
      final publisher = MiniProgramPublisherBackendContract.fromJson(
        jsonDecode(await file.readAsString()),
      );
      if (publisher.appId != miniProgramId) {
        throw const FormatException(
          'Publisher API appId does not match this mini-program.',
        );
      }
      validateRealtimePublisher(publisher);
    }
    if (report != null) {
      screens.forEach(
        (id, screen) => MpScreenLimits.validate(screen, screenId: id),
      );
    }
    validateScreenBundle(
      entry: entryScreenId,
      schemaVersion: screenSchemaVersion ?? 1,
      screens: screens,
      sdkVersionRange: sdkVersionRange,
    );
    return (report, {'sdkVersionRange': effective, ...requirements.toJson()});
  } on FormatException catch (e) {
    throw MiniProgramBuildException(e.message);
  }
}
