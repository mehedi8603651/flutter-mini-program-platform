import 'package:path/path.dart' as p;
import 'support.dart';
import '../scaffolding/validation.dart';

const _kinds = [
  'feature',
  'page',
  'route',
  'component',
  'widget',
  'controller',
  'repository',
  'cubit',
  'bloc',
];

extension GenerateCommands on CliContext {
  Future<int> runGenerate(List<String> args) async {
    final parser = ArgParser()
      ..addOption('feature')
      ..addOption('mini-program-root')
      ..addFlag('help', abbr: 'h', negatable: false);
    final options = parser.parse(args);
    if (options.flag('help') || options.rest.length != 2) {
      stdoutSink.writeln(
        "Usage: miniprogram generate ${_kinds.join('|')} <name> [--feature name] [--mini-program-root path]",
      );
      return options.flag('help') ? 0 : 64;
    }
    final kind = options.rest.first;
    final name = options.rest.last;
    final feature = options.option('feature') ?? name;
    if (!_kinds.contains(kind) ||
        [name, feature].any(
          (s) =>
              !RegExp(r'^[a-z][a-z0-9]*(?:_[a-z0-9]+)*$').hasMatch(s) ||
              s.length > 48,
        ) ||
        (kind == 'feature' && options.option('feature') != null)) {
      throw const FormatException(
        'Expected a supported generator and lower_snake_case names.',
      );
    }
    final root = p.absolute(
      options.option('mini-program-root') ?? currentWorkingDirectory(),
    );
    if (!File(p.join(root, 'manifest.json')).existsSync() ||
        !File(p.join(root, 'mp', 'program.dart')).existsSync()) {
      throw const FormatException(
        'Select a mini-program root with manifest.json and mp/program.dart.',
      );
    }
    final prefix =
        (kind == 'component' || kind == 'widget') &&
            options.option('feature') == null
        ? 'mp/shared'
        : 'mp/features/$feature';
    final files = _sources(kind, name);
    final pending = <File, String>{};
    for (final entry in files.entries) {
      var path = root;
      for (final part in '$prefix/${entry.key}'.split('/')) {
        path = p.join(path, part);
        if (FileSystemEntity.typeSync(path, followLinks: false) ==
            FileSystemEntityType.link) {
          throw const FormatException('Cannot generate through a link.');
        }
      }
      if (FileSystemEntity.typeSync(path, followLinks: false) !=
          FileSystemEntityType.notFound) {
        throw FormatException('Already exists: $path');
      }
      pending[File(path)] = entry.value;
    }
    final created = <File>[];
    try {
      for (final entry in pending.entries) {
        await entry.key.parent.create(recursive: true);
        await entry.key.create(exclusive: true);
        created.add(entry.key);
        await entry.key.writeAsString(entry.value);
      }
    } on FileSystemException catch (e) {
      for (final file in created) {
        if (await file.exists()) await file.delete();
      }
      stderrSink.writeln(e.message);
      return 1;
    }
    for (final file in created) {
      stdoutSink.writeln(p.relative(file.path, from: root));
    }
    if (kind == 'feature' || kind == 'route') {
      stdoutSink.writeln(
        'Register ${scaffoldPascalCase(name)}Routes.feature in MpFeature.compose.',
      );
    }
    return 0;
  }
}

Map<String, String> _sources(String kind, String name) {
  final c = scaffoldPascalCase(name);
  const ui = "import 'package:mini_program_ui/mini_program_ui.dart';\n\n";
  final page = 'presentation/pages/${name}_page.dart';
  final all = kind == 'feature';
  return {
    if (all || kind == 'page' || kind == 'route')
      page:
          '''${ui}class ${c}Page extends MpStatelessWidget {
  const ${c}Page();
  @override
  MpWidget build(MpContext context) => MpPage(child: MpHeading('$c'));
}
''',
    if (all || kind == 'route')
      '${name}_routes.dart':
          """${ui}import '$page';

abstract final class ${c}Routes {
  static final feature = MpFeature('$name', [
    MpRoute(name: '$name', path: '/$name', screen: () => const ${c}Page()),
  ]);
}
""",
    if (all) '$name.dart': "export '${name}_routes.dart';\n",
    if (all)
      'domain/${name}_state.dart':
          """${ui}final ${c[0].toLowerCase()}${c.substring(1)}Scope = MpNamespace.feature('$name');
""",
    if (all || kind == 'controller')
      'application/${name}_controller.dart':
          """${ui}class ${c}Controller extends MpController {
  ${c}Controller() : super(namespace: 'feature.$name');
  late final busy = field<bool>('busy', initialValue: false);
}
""",
    if (all || kind == 'repository')
      'data/${name}_repository.dart':
          """${ui}class ${c}Repository implements MpRepository {
  const ${c}Repository();
  @override
  MpResource get resource => const MpResource('$name', '$name');
  MpAction refresh() => resource.fetch(refresh: true);
}
""",
    if (kind == 'widget')
      'components/$name.dart':
          """$ui/// A reusable build-time component. Pass data and actions from the parent.
class $c extends MpStatelessWidget {
  const $c({required this.label, required this.onPressed});

  final String label;
  final MpAction onPressed;

  @override
  MpWidget build(MpContext context) =>
      MpButton(label: label, onPressed: onPressed);
}
""",
    if (kind == 'component')
      'components/$name.dart':
          """${ui}class $c extends MpStatelessWidget {
  const $c();
  @override
  MpWidget build(MpContext context) => MpText('$c');
}
""",
    if (kind == 'cubit')
      'application/${name}_cubit.dart':
          """${ui}class ${c}Cubit extends MpCubit {
  ${c}Cubit() : super(namespace: 'feature.$name');
  late final count = field<int>('count', initialValue: 0);
  MpAction increment() => emit(count, count.value + 1);
}
""",
    if (kind == 'bloc')
      'application/${name}_bloc.dart':
          """${ui}class ${c}Bloc extends MpBloc {
  ${c}Bloc() : super(namespace: 'feature.$name');
  final changed = const MpEvent<bool>('changed');
  late final selected = field<bool>('selected', initialValue: false);
  @override
  void configure() => on(changed, (event) => selected.set(event.value));
}
""",
  };
}
