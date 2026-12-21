import 'package:path/path.dart' as p;

import '../route_helpers.dart';
import 'support.dart';

extension CliInspectionCommands on CliContext {
  Future<int> runInspectionCommand(String group, List<String> args) async {
    final actions = group == 'routes'
        ? ['list', 'validate', 'generate']
        : ['validate'];
    final parser = ArgParser()
      ..addFlag('help', abbr: 'h', negatable: false)
      ..addOption('repo-root')
      ..addOption('mini-program-root')
      ..addFlag('skip-pub-get', negatable: false)
      ..addFlag('json', negatable: false);
    final options = parser.parse(args);
    if (options.flag('help') || options.rest.isEmpty) {
      stdoutSink.writeln(
        'Usage: miniprogram $group ${actions.join('|')} [mini-program-id] [options]',
      );
      stdoutSink.writeln(parser.usage);
      return options.flag('help') ? 0 : 64;
    }
    final action = options.rest.first;
    if (!actions.contains(action)) {
      throw FormatException('Unknown $group action "$action".');
    }
    final cmd = '$group $action';
    final json = options.flag('json');
    final meta = {'command': cmd, 'schemaVersion': 1};
    try {
      final root = options.option('mini-program-root');
      final id = await resolveMiniProgramId(
        commandName: cmd,
        positionalArguments: options.rest.skip(1).toList(),
        explicitMiniProgramRootPath: root,
      );
      final repo = await resolveRepoRootPath(
        explicitRepoRootPath: options.option('repo-root'),
        additionalSearchRoots: [if (root != null) root],
      );
      final resolved = await dependencies.pathResolver.resolve(
        miniProgramId: id,
        repoRootPath: repo,
        miniProgramRootPath: root,
        currentWorkingDirectory: currentWorkingDirectory(),
        requireRepoRoot: false,
      );
      final build = await dependencies.builder.build(
        MiniProgramBuildRequest(
          repoRootPath: resolved.repoRootPath,
          miniProgramId: id,
          miniProgramRootPath: resolved.miniProgramRootPath,
          skipPubGet: options.flag('skip-pub-get'),
        ),
      );
      final doc =
          jsonDecode(await File(build.entryScreenJsonPath).readAsString())
              as Map<String, dynamic>;
      final registry = doc['routes'] == null
          ? null
          : MpRouteRegistry.fromJson(doc['routes'] as Map<String, dynamic>);
      final entries = registry?.entries ?? const <Map<String, dynamic>>[];
      String? generated;
      if (action == 'generate') {
        if (registry == null) {
          throw const FormatException(
            'Declare routes on the entry screen before generating helpers.',
          );
        }
        generated = p.join(build.miniProgramRootPath, 'mp', 'routes.g.dart');
        await generateRouteHelpers(File(generated), registry);
      }
      if (json) {
        stdoutSink.writeln(
          prettyJson({
            ...meta,
            'valid': true,
            'miniProgramId': id,
            'screenSchemaVersion': build.screenSchemaVersion,
            if (group == 'routes') 'routes': entries,
            if (generated != null) 'output': generated,
          }),
        );
      } else if (action == 'list') {
        stdoutSink.writeln('NAME\tPATH\tSCREEN\tBRANCH\tGUARD');
        for (final e in entries) {
          stdoutSink.writeln(
            [
              e['name'],
              e['path'],
              e['screenId'],
              e['branch'] ?? '-',
              e['guard']?['kind'] ?? '-',
            ].join('\t'),
          );
        }
        if (entries.isEmpty) stdoutSink.writeln('No declared routes.');
      } else {
        stdoutSink.writeln(
          generated == null ? '$cmd passed for $id.' : 'Generated $generated',
        );
      }
      return 0;
    } on Exception catch (error) {
      if (json) {
        stdoutSink.writeln(
          prettyJson({...meta, 'valid': false, 'error': error.toString()}),
        );
      } else {
        stderrSink.writeln(error);
      }
      return 1;
    }
  }
}
