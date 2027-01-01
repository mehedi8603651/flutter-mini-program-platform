import 'dart:convert';
import 'dart:io';
import 'package:args/args.dart';
import 'package:mini_program_contracts/mini_program_contracts.dart';
import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';

import 'artifact_pipeline/verify/version.dart';
import 'artifact_pipeline/shared/files.dart';

/// Audit immutable local releases without starting Flutter or running publisher scripts.
Future<int> auditRuntime(
  List<String> args,
  StringSink out, {
  String? cwd,
}) async {
  final parser = ArgParser()
    ..addOption('runtime', defaultsTo: MpRuntime.current)
    ..addOption('catalog', help: 'Local per-app catalog or site catalog.json')
    ..addMultiOption('capability', help: 'Host capability IDs, comma separated')
    ..addMultiOption('disabled-flag')
    ..addMultiOption('approve', help: 'Approved older release appId@version')
    ..addMultiOption('revoke', help: 'Withdrawn release appId@version')
    ..addMultiOption('maintenance')
    ..addFlag('json', negatable: false)
    ..addFlag('help', abbr: 'h', negatable: false);
  final options = parser.parse(args);
  if (options.flag('help')) {
    out.writeln(
      'miniprogram host compatibility check --runtime <version> --catalog <file>\n${parser.usage}',
    );
    return 0;
  }
  final file = options.option('catalog');
  if (file == null) {
    throw const FormatException('Specify --catalog <catalog.json>.');
  }
  final runtime = Version.parse(options.option('runtime')!);
  final path = p.normalize(p.join(cwd ?? Directory.current.path, file));
  final Map<String, dynamic> catalog;
  try {
    catalog = await _read(path);
  } on FileSystemException catch (e) {
    throw FormatException('Unable to read catalog: ${e.path}');
  }
  final rows =
      catalog['apps'] ??
      [
        {'id': catalog['appId'], 'version': catalog['latestVersion']},
      ];
  if (rows is! List || rows.isEmpty || rows.length > 4096) {
    throw const FormatException('Invalid app list.');
  }
  final results = <Map<String, dynamic>>[];
  final ids = <String>{};
  for (final row in rows) {
    var id = 'invalid';
    try {
      if (row is! Map ||
          row['id'] is! String ||
          !RegExp(r'^[a-zA-Z0-9_-]{1,128}$').hasMatch(row['id']) ||
          !ids.add(row['id'])) {
        throw const FormatException('Invalid or duplicate app ID.');
      }
      id = row['id'];
      final root = catalog.containsKey('apps')
          ? p.join(p.dirname(path), 'artifacts', id)
          : p.dirname(path);
      final releases = await _read(p.join(root, 'catalog.json'));
      final latest = Version.parse(row['version'] as String).toString();
      if (releases['schemaVersion'] != 1 ||
          releases['appId'] != id ||
          releases['latestVersion'] != latest) {
        throw const FormatException('Catalog identity mismatch.');
      }
      final revoked = options.multiOption('revoke');
      if (options.multiOption('maintenance').contains(id) ||
          revoked.contains('$id@$latest')) {
        results.add({
          'appId': id,
          'status': 'blocked',
          'reason': 'maintenance or revoked',
        });
        continue;
      }
      final older = MpRuntime.olderVersions(releases['versions'], latest)
          .where(
            (v) =>
                options.multiOption('approve').contains('$id@$v') &&
                !revoked.contains('$id@$v'),
          )
          .take(8);
      final rejected = <String>[];
      for (final version in [latest, ...older]) {
        final dir = p.join(root, version);
        await verifyArtifactVersion(
          dir,
          expectedAppId: id,
          expectedVersion: version,
        );
        final m = MiniProgramManifest.fromJson(
          await _read(p.join(dir, 'manifest.json')),
        );
        final missing = m.requiredCapabilities
            .where((v) => !options.multiOption('capability').contains(v))
            .toList();
        final flags = m.featureFlags
            .where(options.multiOption('disabled-flag').contains)
            .toList();
        final screens = <Map<String, dynamic>>[];
        for (final item in await listArtifactFiles(
          p.join(dir, 'screens'),
          recursive: false,
          required: true,
        )) {
          screens.add(await _read(item.path));
        }
        final report = MpRuntime.inspect(screens);
        final range = report.effectiveRange(m.sdkVersionRange.value);
        if (!VersionConstraint.parse(range).allows(runtime) ||
            missing.isNotEmpty ||
            flags.isNotEmpty) {
          rejected.add(
            '$version needs $range, missing capabilities $missing, disabled flags $flags',
          );
          continue;
        }
        results.add({
          'appId': id,
          'status': version != latest
              ? 'fallback'
              : m.screenSchemaVersion == 1
              ? 'legacy'
              : 'compatible',
          'version': version,
          'sdkVersionRange': range,
          ...report.toJson(),
          if (rejected.isNotEmpty) 'rejected': rejected,
        });
        break;
      }
      if (results.isEmpty || results.last['appId'] != id) {
        results.add({
          'appId': id,
          'status': 'blocked',
          'reason': rejected.join(' / '),
        });
      }
    } catch (e) {
      results.add({'appId': id, 'status': 'blocked', 'reason': e.toString()});
    }
  }
  final blocked = results.where((r) => r['status'] == 'blocked').length;
  if (options.flag('json')) {
    out.writeln(
      jsonEncode({
        'runtime': runtime.toString(),
        'total': results.length,
        'blocked': blocked,
        'apps': results,
      }),
    );
  } else {
    out.writeln('Runtime $runtime | ${results.length} apps | $blocked blocked');
    for (final r in results) {
      out.writeln(
        [
          r['appId'],
          r['status'],
          r['version'],
          r['sdkVersionRange'],
          r['features'],
          r['reason'],
          r['rejected'],
        ].nonNulls.join('  '),
      );
    }
  }
  return blocked == 0 ? 0 : 1;
}

Future<Map<String, dynamic>> _read(String path) async {
  final file = File(path);
  if (await FileSystemEntity.isLink(path) ||
      await file.length() > 8 * 1024 * 1024) {
    throw const FormatException('Unsafe audit file.');
  }
  final value = jsonDecode(await file.readAsString());
  if (value is! Map<String, dynamic>) {
    throw const FormatException('Expected a JSON object.');
  }
  return value;
}
