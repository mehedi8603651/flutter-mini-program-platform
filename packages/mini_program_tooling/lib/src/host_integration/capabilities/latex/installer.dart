import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:path/path.dart' as p;

import '../../embedding/pubspec_editor.dart';
import '../file_transaction.dart';
import '../models.dart';
import 'renderer_template.dart';

const String latexCapability = 'latex';

Future<MiniProgramHostCapabilityInitResult> initializeHostLatex(
  MiniProgramHostCapabilityInitRequest request,
) async {
  final platform = request.platform.trim().toLowerCase();
  if (platform.isNotEmpty && platform != 'android' && platform != 'flutter') {
    throw const MiniProgramHostCapabilityException(
      'Use miniprogram host capability init latex for a Flutter host.',
    );
  }
  final root = p.normalize(p.absolute(request.projectRootPath));
  final integration = p.join(root, 'lib', 'mini_program');
  final pubspec = File(p.join(root, 'pubspec.yaml'));
  final host = File(p.join(integration, 'mini_program_host_setup.dart'));
  final runtime = File(p.join(integration, 'mini_program_runtime_setup.dart'));
  final adapter = File(p.join(integration, 'app_latex_renderer.dart'));
  if (!await pubspec.exists() ||
      !await host.exists() ||
      !await runtime.exists()) {
    throw const MiniProgramHostCapabilityException(
      'Install the Flutter host embedding before enabling LaTeX.',
    );
  }

  final pubspecSource = await pubspec.readAsString();
  final hostSource = await host.readAsString();
  final runtimeSource = await runtime.readAsString();
  final updatedPubspec = _updatePubspec(pubspecSource);
  final updatedHost = _patchHost(hostSource);
  final updatedRuntime = _patchRuntime(runtimeSource);
  return writeCapabilityFiles(
    projectRootPath: root,
    capability: latexCapability,
    platform: 'flutter',
    writes: {
      if (updatedPubspec != pubspecSource) pubspec.path: updatedPubspec,
      if (updatedHost != hostSource) host.path: updatedHost,
      if (updatedRuntime != runtimeSource) runtime.path: updatedRuntime,
      if (!await adapter.exists()) adapter.path: latexRendererSource,
    },
  );
}

String _updatePubspec(String source) {
  try {
    return ensureEmbeddingLatexDependency(source);
  } on FormatException catch (error) {
    throw MiniProgramHostCapabilityException(error.message);
  }
}

String _patchHost(String source) {
  const importLine = "import 'app_latex_renderer.dart' as mini_program_latex;";
  final function = _function(source, 'buildHostMiniProgramConfig');
  final call = _returnArguments(function, 'buildMiniProgramConfig');
  if (_hasLatexArgument(call)) return source;
  final newline = _newline(source);
  final offset = call.leftParenthesis.end;
  final patched = source.replaceRange(
    offset,
    offset,
    '$newline    latexRenderer: mini_program_latex.buildMiniProgramLatex,',
  );
  final unit = function.parent! as CompilationUnit;
  final imports = unit.directives.whereType<ImportDirective>();
  final matchingPrefix = imports.where(
    (directive) => directive.prefix?.name == 'mini_program_latex',
  );
  if (matchingPrefix.isNotEmpty) {
    if (matchingPrefix.singleOrNull?.uri.stringValue !=
        'app_latex_renderer.dart') {
      throw const MiniProgramHostCapabilityException(
        'The mini_program_latex import prefix is already in use.',
      );
    }
    return patched;
  }
  final importOffset = imports.firstOrNull?.offset ?? function.offset;
  return patched.replaceRange(
    importOffset,
    importOffset,
    '$importLine$newline',
  );
}

String _patchRuntime(String source) {
  final function = _function(source, 'buildMiniProgramConfig');
  final call = _returnArguments(function, 'MiniProgramConfig');
  final body = function.functionExpression.body as BlockFunctionBody;
  final capabilities = body.block.statements
      .whereType<VariableDeclarationStatement>()
      .expand((statement) => statement.variables.variables)
      .where((variable) => variable.name.lexeme == 'supportedCapabilities')
      .singleOrNull
      ?.initializer;
  final parameters = function.functionExpression.parameters;
  final first = parameters?.parameters.firstOrNull;
  final parameterOffset = first?.beginToken.previous;
  if (capabilities is! SetOrMapLiteral || parameterOffset?.lexeme != '{') {
    throw const MiniProgramHostCapabilityException(
      'Could not locate the generated host capability list and configuration parameters.',
    );
  }
  final newline = _newline(source);
  final edits = <int, String>{
    if (!_hasLatexArgument(call))
      call.leftParenthesis.end: '$newline    latexRenderer: latexRenderer,',
    if (!capabilities.elements.any(
      (element) => element.toSource().contains('CapabilityIds.renderLatex'),
    ))
      capabilities.leftBracket.end:
          '$newline    if (latexRenderer != null) CapabilityIds.renderLatex,',
    if (!parameters!.parameters.any(
      (parameter) => parameter.name?.lexeme == 'latexRenderer',
    ))
      parameterOffset!.end:
          '$newline  MiniProgramLatexRenderer? latexRenderer,',
  };
  final offsets = edits.keys.toList()..sort((a, b) => b.compareTo(a));
  var result = source;
  for (final offset in offsets) {
    result = result.replaceRange(offset, offset, edits[offset]!);
  }
  return result;
}

FunctionDeclaration _function(String source, String name) {
  final parsed = parseString(content: source, throwIfDiagnostics: false);
  final function = parsed.unit.declarations
      .whereType<FunctionDeclaration>()
      .where((declaration) => declaration.name.lexeme == name)
      .singleOrNull;
  if (parsed.errors.isNotEmpty ||
      function == null ||
      function.functionExpression.body is! BlockFunctionBody) {
    throw MiniProgramHostCapabilityException(
      'Could not safely edit the generated $name function.',
    );
  }
  return function;
}

ArgumentList _returnArguments(FunctionDeclaration function, String name) {
  final body = function.functionExpression.body as BlockFunctionBody;
  final candidates = [
    for (final statement in body.block.statements.whereType<ReturnStatement>())
      switch (statement.expression) {
        MethodInvocation call when call.methodName.name == name =>
          call.argumentList,
        InstanceCreationExpression call
            when call.constructorName.type.toSource() == name =>
          call.argumentList,
        _ => null,
      },
  ].whereType<ArgumentList>();
  final result = candidates.singleOrNull;
  if (result == null) {
    throw MiniProgramHostCapabilityException(
      'Could not safely wire LaTeX into the $name call.',
    );
  }
  return result;
}

bool _hasLatexArgument(ArgumentList call) => call.arguments
    .whereType<NamedExpression>()
    .any((argument) => argument.name.label.name == 'latexRenderer');

String _newline(String source) => source.contains('\r\n') ? '\r\n' : '\n';
