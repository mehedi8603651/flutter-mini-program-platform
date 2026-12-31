import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:mini_program_contracts/mini_program_contracts.dart';

typedef _Json = Map<String, Object?>;

/// Reuse facts from unchanged editor buffers, without retaining syntax trees.
final class SourceIndex {
  final _cache = <String, _Visitor>{};
}

/// Parse only. Never import or execute the developer's source.
Map<String, Object?> inspectSources(
  Map<String, String> sources, {
  Set<String>? capabilities,
  SourceIndex? index,
}) {
  final cache = (index ?? SourceIndex())._cache;
  cache.removeWhere((key, _) => !sources.containsKey(key));
  final symbols = <_Json>[], issues = <_Json>[], references = <_Json>[];
  final names = <String, Set<String>>{};
  for (final path in sources.keys.toList()..sort()) {
    final src = sources[path]!;
    var file = cache[path];
    if (file == null || file.src != src) {
      file = _Visitor(path, src);
      parseString(content: src, throwIfDiagnostics: false).unit.accept(file);
      cache[path] = file;
    }
    issues.addAll(file.errors);
    references.addAll(file.refs);
    for (final symbol in file.symbols) {
      final kind = symbol['kind'] as String;
      final name = symbol['name'] as String;
      if (!(names[kind] ??= <String>{}).add(name) && kind != 'state') {
        issues.add({
          ...symbol,
          'code': kind == 'screen' ? 'mp.duplicateScreen' : 'mp.duplicateRoute',
          'severity': 'error',
          'message': 'Duplicate $kind "$name". Choose a unique $kind.',
        });
      }
      symbols.add(symbol);
    }
  }
  for (final ref in references) {
    final kind = ref['kind'] as String;
    final name = ref['name'] as String;
    final declared = kind == 'capability' ? capabilities : names[kind];
    if (declared == null || declared.contains(name)) continue;
    if (kind == 'path' &&
        declared.any((path) {
          final pattern = path.split('/'), parts = name.split('/');
          return pattern.length == parts.length &&
              pattern.asMap().entries.every(
                (entry) =>
                    entry.value.startsWith(':') ||
                    entry.value == parts[entry.key],
              );
        })) {
      continue;
    }
    if (kind == 'state' && declared.any((k) => name.startsWith('$k.'))) {
      continue;
    }
    issues.add({
      ...ref,
      'severity': 'warning',
      'code': switch (kind) {
        'capability' => 'mp.capability',
        'state' => 'mp.unknownState',
        _ => 'mp.unknownRoute',
      },
      'message': kind == 'capability'
          ? 'Check host support for $name. Declare it in requiredCapabilities if essential.'
          : 'No literal $kind declaration for "$name" found. Check spelling or dynamic registration.',
    });
  }
  return {'issues': issues, 'symbols': symbols, 'references': references};
}

class _Visitor extends RecursiveAstVisitor<void> {
  _Visitor(this.path, this.src);
  final String path, src;
  final errors = <_Json>[], symbols = <_Json>[], refs = <_Json>[];
  int pageDepth = 0;
  _Json span(AstNode n) => {
    'file': path,
    'offset': n.offset,
    'length': n.length,
  };
  void error(AstNode n, String code, String message, [String? replacement]) {
    if (n.length > 0) {
      errors.add({
        ...span(n),
        'code': 'mp.$code',
        'message': message,
        'severity': 'error',
        if (replacement != null) 'replacement': replacement,
      });
    }
  }

  void record(List<_Json> list, String kind, AstNode? node, [String? name]) {
    if (node == null) return;
    final value = name ?? (node is SimpleStringLiteral ? node.value : null);
    if (value == null || value.isEmpty || value.contains('{{')) return;
    list.add({...span(node), 'kind': kind, 'name': value});
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final target = node.target;
    final method = node.methodName.name;
    final name = target == null
        ? method
        : target is SimpleIdentifier ||
              target is PrefixedIdentifier ||
              target is PropertyAccess
        ? '${target.toSource()}.$method'
        : '';
    check(name, node.argumentList, () => super.visitMethodInvocation(node));
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    check(
      node.constructorName.toSource().split('<').first,
      node.argumentList,
      () => super.visitInstanceCreationExpression(node),
    );
  }

  void check(String call, ArgumentList args, void Function() visit) {
    if (!call.startsWith('Mp')) {
      visit();
      return;
    }
    final named = {
      for (final arg in args.arguments.whereType<NamedExpression>())
        arg.name.label.name: arg.expression,
    };
    final first = args.arguments.firstOrNull;
    final page = call == 'MpPage' || call == 'Mp.page';
    if (page && pageDepth > 0) {
      error(
        args,
        'nestedPage',
        'Use a single page root. Place content in a column or container.',
      );
    }
    if (call == 'MpRoute') {
      record(symbols, 'route', named['name']);
      record(symbols, 'screen', named['screenId'] ?? named['name']);
      record(symbols, 'path', named['path']);
    }
    if ({
      'MpStateField',
      'Mp.state.set',
      'Mp.state.setDefault',
    }.contains(call)) {
      if (first is SimpleStringLiteral &&
          !RegExp(
            r'^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)*$',
          ).hasMatch(first.value.trim())) {
        error(
          first,
          'stateKey',
          'Use lowercase dotted state keys such as cart.item_count.',
        );
      }
      record(symbols, 'state', first);
    }
    if ({
      'Mp.router.pushNamed',
      'Mp.router.goNamed',
      'Mp.router.replaceNamed',
    }.contains(call)) {
      record(refs, 'route', first);
    }
    if ({
      'Mp.router.push',
      'Mp.router.replace',
      'Mp.router.reset',
    }.contains(call)) {
      record(refs, 'screen', first);
    }
    if (call == 'Mp.router.go' &&
        first is SimpleStringLiteral &&
        !first.value.contains('?')) {
      record(refs, 'path', first);
    }
    if (call == 'Mp.action.sequence' &&
        first is ListLiteral &&
        first.elements.isEmpty &&
        !first.rightBracket.isSynthetic) {
      error(
        first,
        'emptySequence',
        'Add at least one action to this sequence.',
      );
    }
    final capability = switch (call) {
      'Mp.formula' || 'Mp.mathText' => CapabilityIds.renderLatex,
      'Mp.camera.capturePhoto' => CapabilityIds.cameraCapturePhoto,
      'Mp.location.getCurrent' => CapabilityIds.locationCurrent,
      'Mp.qr.scan' => CapabilityIds.qrScanner,
      _ => null,
    };
    if (capability != null) record(refs, 'capability', args, capability);
    if ({
      'MpText',
      'Mp.text',
      'Mp.heading',
      'MpTextStyle',
      'Mp.button',
      'MpButton',
      'MpTextField',
      'Mp.stateTextField',
    }.contains(call)) {
      for (final key in [
        'fontSize',
        'size',
        'maxLines',
        'maxLength',
        'height',
      ]) {
        final expr = named[key];
        if (expr == null) continue;
        final value = num.tryParse(expr.toSource());
        if (value != null && value <= 0) {
          error(
            expr,
            'positive',
            '$key must be positive.',
            value < 0 ? value.abs().toString() : null,
          );
        }
      }
    }
    if (call == 'MpImage.network' || call == 'Mp.image') {
      final url = call == 'Mp.image' ? named['src'] : first;
      if (url is SimpleStringLiteral &&
          url.value.startsWith('http://') &&
          !{
            'localhost',
            '127.0.0.1',
            '::1',
          }.contains(Uri.tryParse(url.value)?.host)) {
        error(
          url,
          'https',
          'Use HTTPS for remote images.',
          url.toSource().replaceFirst('http://', 'https://'),
        );
      }
      final opacity = named['opacity'];
      if (opacity != null) {
        final value = num.tryParse(opacity.toSource());
        if (value != null && (value < 0 || value > 1)) {
          error(opacity, 'opacity', 'Opacity must be between 0 and 1.');
        }
      }
    }
    if ({
      'MpText',
      'Mp.text',
      'Mp.heading',
      'MpButton',
      'Mp.button',
    }.contains(call)) {
      final label = named['label'] ?? first;
      if (label is SimpleStringLiteral) {
        for (final m in RegExp(
          r'\{\{state\.([\w.]+)\}\}',
        ).allMatches(label.value)) {
          record(refs, 'state', label, m[1]);
        }
      }
    }
    if (page) pageDepth++;
    visit();
    if (page) pageDepth--;
  }
}
