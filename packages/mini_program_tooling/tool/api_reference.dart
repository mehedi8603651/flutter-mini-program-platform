import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:mini_program_contracts/mini_program_contracts.dart';
import 'package:mini_program_tooling/src/source_analysis.dart';

/// Run from packages/mini_program_tooling. Read source without executing it.
void main(List<String> args) {
  final widgets = <String, String>{};
  final actions = <String, String>{};
  final models = <String, String>{};
  final visited = <Uri>{};

  void scan(Uri uri, [Set<String>? show]) {
    if (!visited.add(uri)) return;
    final result = parseString(content: File.fromUri(uri).readAsStringSync());
    for (final export in result.unit.directives.whereType<ExportDirective>()) {
      final path = export.uri.stringValue!;
      if (path.contains(':')) continue;
      final names = export.combinators
          .whereType<ShowCombinator>()
          .expand((c) => c.shownNames.map((n) => n.name))
          .toSet();
      scan(uri.resolve(path), names.isEmpty ? null : names);
    }
    for (final type in result.unit.declarations.whereType<ClassDeclaration>()) {
      final name = type.namePart.typeName.lexeme;
      if (!name.startsWith('Mp') || (show != null && !show.contains(name))) {
        continue;
      }
      final widget = {
        'MpNode',
        'MpStatelessWidget',
      }.contains(type.extendsClause?.superclass.toSource());
      for (final member in type.body.childEntities) {
        if (member is ConstructorDeclaration) {
          final suffix = member.name?.lexeme;
          if (suffix != null && suffix.startsWith('_')) continue;
          final key = suffix == null ? name : '$name.$suffix';
          (widget ? widgets : models)[key] = member.parameters.toSource();
        } else if (member is MethodDeclaration && member.isStatic) {
          final method = member.name.lexeme;
          if (method.startsWith('_')) continue;
          final key = '$name.$method';
          final target = switch (member.returnType?.toSource()) {
            'MpAction' => actions,
            'MpNode' when name != 'MpContext' => widgets,
            _ => models,
          };
          target[key] = member.parameters?.toSource() ?? 'get';
        }
      }
    }
  }

  scan(File('../mini_program_ui/lib/mini_program_ui.dart').absolute.uri);
  final docs = Directory('../../docs/api')..createSync(recursive: true);
  void save(String file, Map<String, Object> entries) {
    final output = File('${docs.path}/$file.json');
    final sorted = {
      for (final key in entries.keys.toList()..sort()) key: entries[key],
    };
    final json = '${const JsonEncoder.withIndent('  ').convert(sorted)}\n';
    if (args.contains('--check')) {
      if (!output.existsSync() ||
          output.readAsStringSync().replaceAll('\r\n', '\n') != json) {
        throw StateError(
          'Regenerate ${output.path} with dart run tool/api_reference.dart',
        );
      }
    } else {
      output.writeAsStringSync(json);
    }
    stdout.writeln('$file: ${entries.length}');
  }

  for (final call in authoringCapabilities.keys) {
    if (!actions.containsKey(call) && !widgets.containsKey(call)) {
      throw StateError('Unknown capability API $call');
    }
  }
  save('widgets', widgets);
  save('actions', actions);
  save('models', models);
  save('capabilities', {
    for (final id in CapabilityIds.standardValues)
      id:
          authoringCapabilities.keys
              .where((k) => authoringCapabilities[k] == id)
              .toList()
            ..sort(),
  });
}
