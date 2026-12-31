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

const authoringCapabilities = <String, CapabilityId>{
  'MpFormula': CapabilityIds.renderLatex,
  'MpMathText': CapabilityIds.renderLatex,
  'MpCamera.capturePhoto': CapabilityIds.cameraCapturePhoto,
  'MpLocation.getCurrent': CapabilityIds.locationCurrent,
  'MpQr.scan': CapabilityIds.qrScanner,
  'MpClipboard.readText': CapabilityIds.clipboardRead,
  'MpClipboard.writeText': CapabilityIds.clipboardWrite,
  'MpPhone.openDialer': CapabilityIds.phoneDialer,
  'MpVibration.trigger': CapabilityIds.vibration,
  'MpMaps.openLocation': CapabilityIds.mapsOpenLocation,
  'MpMaps.openDirections': CapabilityIds.mapsOpenDirections,
  'MpGallery.pickImages': CapabilityIds.galleryImages,
  'MpMicrophone.record': CapabilityIds.microphoneRecord,
  'MpFile.upload': CapabilityIds.fileUpload,
  'MpFile.download': CapabilityIds.fileDownload,
  'MpShare.open': CapabilityIds.systemShare,
  'MpDisplay.brightnessScope': CapabilityIds.displayBrightness,
  'MpNfc.read': CapabilityIds.nfcRead,
  'MpVideoView': CapabilityIds.mediaVideo,
  'MpBluetooth.getState': CapabilityIds.bluetoothBle,
  'MpBluetooth.scan': CapabilityIds.bluetoothBle,
  'MpBluetooth.stopScan': CapabilityIds.bluetoothBle,
  'MpBluetooth.connect': CapabilityIds.bluetoothBle,
  'MpBluetooth.disconnect': CapabilityIds.bluetoothBle,
  'MpBluetooth.discoverServices': CapabilityIds.bluetoothBle,
  'MpBluetooth.read': CapabilityIds.bluetoothBle,
  'MpBluetooth.write': CapabilityIds.bluetoothBle,
  'MpBluetooth.subscribe': CapabilityIds.bluetoothBle,
  'MpBluetooth.unsubscribe': CapabilityIds.bluetoothBle,
  'MpFlashlight.turnOn': CapabilityIds.flashlightControl,
  'MpFlashlight.turnOff': CapabilityIds.flashlightControl,
  'MpFlashlight.toggle': CapabilityIds.flashlightControl,
  'MpFlashlight.getStatus': CapabilityIds.flashlightControl,
  'MpAudio.play': CapabilityIds.mediaAudio,
  'MpAudio.preload': CapabilityIds.mediaAudio,
  'MpAudio.pause': CapabilityIds.mediaAudio,
  'MpAudio.seek': CapabilityIds.mediaAudio,
  'MpAudio.stop': CapabilityIds.mediaAudio,
  'MpAudio.setVolume': CapabilityIds.mediaAudio,
  'MpAudio.setSpeed': CapabilityIds.mediaAudio,
  'MpAudio.getStatus': CapabilityIds.mediaAudio,
  'MpAudio.release': CapabilityIds.mediaAudio,
  'MpVideo.play': CapabilityIds.mediaVideo,
  'MpVideo.pause': CapabilityIds.mediaVideo,
  'MpVideo.seek': CapabilityIds.mediaVideo,
  'MpVideo.stop': CapabilityIds.mediaVideo,
  'MpVideo.setMuted': CapabilityIds.mediaVideo,
  'MpVideo.setVolume': CapabilityIds.mediaVideo,
  'MpVideo.setSpeed': CapabilityIds.mediaVideo,
  'MpVideo.enterFullscreen': CapabilityIds.mediaVideo,
  'MpVideo.exitFullscreen': CapabilityIds.mediaVideo,
  'MpVideo.getStatus': CapabilityIds.mediaVideo,
  'MpVideo.release': CapabilityIds.mediaVideo,
};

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
    for (final arg in args.arguments.whereType<NamedExpression>()) {
      final label = arg.name.label;
      final fix = switch ((call, label.name)) {
        ('MpText' || 'MpHeading' || 'MpFormula' || 'MpMathText', 'size') =>
          'fontSize',
        (
          'MpButton' ||
              'MpPrimaryButton' ||
              'MpSecondaryButton' ||
              'MpIconButton' ||
              'MpFloatingActionButton',
          'action',
        ) =>
          'onPressed',
        _ => null,
      };
      if (fix != null && !named.containsKey(fix)) {
        error(label, 'parameter', 'Use $fix for $call.', fix);
      }
    }
    final page = call == 'MpPage';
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
    if ({'MpStateField', 'MpState.set', 'MpState.setDefault'}.contains(call)) {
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
      'MpRouter.pushNamed',
      'MpRouter.goNamed',
      'MpRouter.replaceNamed',
    }.contains(call)) {
      record(refs, 'route', first);
    }
    if ({
      'MpRouter.push',
      'MpRouter.replace',
      'MpRouter.reset',
      'MpRouter.popToScreen',
    }.contains(call)) {
      record(refs, 'screen', first);
    }
    if (call == 'MpRouter.go' &&
        first is SimpleStringLiteral &&
        !first.value.contains('?')) {
      record(refs, 'path', first);
    }
    if (call == 'MpAction.sequence' &&
        first is ListLiteral &&
        first.elements.isEmpty &&
        !first.rightBracket.isSynthetic) {
      error(
        first,
        'emptySequence',
        'Add at least one action to this sequence.',
      );
    }
    final capability = authoringCapabilities[call];
    if (capability != null) record(refs, 'capability', args, capability);
    if ({
      'MpText',
      'MpHeading',
      'MpFormula',
      'MpMathText',
      'MpTextStyle',
      'MpButton',
      'MpTextField',
      'MpStateTextField',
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
    if (call == 'MpImage.network' ||
        call == 'MpImage.asset' ||
        call == 'MpImage') {
      final url = call == 'MpImage' ? named['src'] : first;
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
    if ({'MpText', 'MpHeading', 'MpButton'}.contains(call)) {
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
