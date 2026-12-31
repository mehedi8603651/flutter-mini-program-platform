import 'dart:convert';
import 'dart:io';
import 'package:args/args.dart';
import 'package:path/path.dart' as p;
import '../source_analysis.dart';
import 'context.dart';

Future<int> runSourceAnalysis(CliContext context, List<String> args) async {
  final parser = ArgParser()
    ..addOption('mini-program-root')
    ..addFlag('json', negatable: false)
    ..addFlag('stdio', negatable: false)
    ..addFlag('help', abbr: 'h', negatable: false);
  final out = context.stdoutSink;
  try {
    final flags = parser.parse(args);
    if (flags['help'] == true) {
      out.writeln(
        'miniprogram analyze — Check source without running build scripts.\n${parser.usage}',
      );
      return 0;
    }
    if (flags.rest.isNotEmpty) {
      throw const FormatException('Use --mini-program-root <path>.');
    }
    final base = context.workingDirectory ?? Directory.current.path;
    final root = p.normalize(
      p.join(base, flags['mini-program-root'] as String? ?? '.'),
    );
    final index = SourceIndex();
    final disk = <String, String>{};
    final manifest = File(p.join(root, 'manifest.json'));
    void refresh() {
      disk.clear();
      for (final area in ['mp', 'lib']) {
        final folder = Directory(p.join(root, area));
        if (!folder.existsSync()) continue;
        for (final file
            in folder
                .listSync(recursive: true, followLinks: false)
                .whereType<File>()) {
          final relative = p.posix.joinAll(
            p.split(p.relative(file.path, from: root)),
          );
          if (relative.endsWith('.dart') &&
              !relative.startsWith('mp/.build/')) {
            disk[relative] = file.readAsStringSync();
          }
        }
      }
    }

    if (!manifest.existsSync() || !Directory(p.join(root, 'mp')).existsSync()) {
      throw const FormatException(
        'Expected manifest.json and mp/ in mini-program root.',
      );
    }
    refresh();
    Map<String, Object?> analyze(Map<String, String> edits) {
      final data = jsonDecode(
        edits['manifest.json'] ?? manifest.readAsStringSync(),
      );
      if (data is! Map) {
        throw const FormatException('Expected manifest object.');
      }
      final caps = data['requiredCapabilities'] ?? [];
      if (caps is! List) {
        throw const FormatException('Invalid requiredCapabilities.');
      }
      final sources = {...disk, ...edits}..remove('manifest.json');
      final result = inspectSources(
        sources,
        index: index,
        capabilities: caps.whereType<String>().toSet(),
      );
      final lines = <String, List<int>>{};
      for (final issue in result['issues'] as List) {
        final path = issue['file'] as String;
        final starts = lines.putIfAbsent(
          path,
          () => [
            0,
            for (final match in '\n'.allMatches(sources[path]!)) match.end,
          ],
        );
        final offset = issue['offset'] as int;
        final row = starts.lastIndexWhere((x) => x <= offset);
        issue['line'] = row + 1;
        issue['column'] = offset - starts[row] + 1;
      }
      return {'schemaVersion': 1, ...result};
    }

    if (flags['stdio'] == true) {
      await for (final line
          in stdin.transform(utf8.decoder).transform(const LineSplitter())) {
        Object? id;
        try {
          final request = jsonDecode(line) as Map;
          id = request['id'];
          if (request['refresh'] == true) refresh();
          out.writeln(
            jsonEncode({
              'id': id,
              ...analyze(Map<String, String>.from(request['edits'] as Map)),
            }),
          );
        } catch (_) {
          out.writeln(
            jsonEncode({
              'id': id,
              'error': 'Check manifest.json and source files.',
            }),
          );
        }
      }
      return 0;
    }
    final report = analyze({});
    final issues = report['issues'] as List;
    if (flags['json'] == true) {
      out.writeln(jsonEncode(report));
    } else {
      for (final issue in issues) {
        out.writeln(
          "${issue['file']}:${issue['line']}:${issue['column']} ${issue['severity']} ${issue['code']} ${issue['message']}",
        );
      }
      out.writeln('${issues.length} finding(s) in ${disk.length} Dart files.');
    }
    return issues.any((e) => e['severity'] == 'error') ? 1 : 0;
  } on FormatException catch (e) {
    context.stderrSink.writeln(e.message);
    return 64;
  } on FileSystemException catch (e) {
    context.stderrSink.writeln(e.message);
    return 1;
  }
}
