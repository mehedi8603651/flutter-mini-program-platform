import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../models.dart';

class AndroidGeneratedSourceMigration {
  const AndroidGeneratedSourceMigration({
    required this.source,
    required this.writes,
    required this.deletes,
  });

  final String source;
  final Map<String, String> writes;
  final Set<String> deletes;
}

Future<AndroidGeneratedSourceMigration> resolveAndroidGeneratedSource({
  required File generatedFile,
  required File legacyFile,
  required String requiredMarker,
  required String Function() buildSource,
  String? toolingGeneratedMarker,
}) async {
  final generatedSource = await _readIfExists(generatedFile);
  final legacySource = generatedFile.path == legacyFile.path
      ? null
      : await _readIfExists(legacyFile);
  _validateRecognizedFile(generatedFile, generatedSource, requiredMarker);
  _validateRecognizedFile(legacyFile, legacySource, requiredMarker);

  if (generatedSource != null) {
    if (legacySource != null &&
        _normalized(legacySource) != _normalized(generatedSource)) {
      throw MiniProgramHostCapabilityException(
        'Both legacy and generated Android capability files exist with '
        'different content: ${legacyFile.path} and ${generatedFile.path}. '
        'Reconcile them before retrying.',
      );
    }
    final canUpgrade =
        (toolingGeneratedMarker != null &&
            generatedSource.contains(toolingGeneratedMarker)) ||
        _unmodifiedAdapter(generatedSource);
    final upgradedSource = canUpgrade ? buildSource() : generatedSource;
    return AndroidGeneratedSourceMigration(
      source: upgradedSource,
      writes: _normalized(upgradedSource) == _normalized(generatedSource)
          ? const <String, String>{}
          : <String, String>{generatedFile.path: upgradedSource},
      deletes: legacySource == null
          ? const <String>{}
          : <String>{legacyFile.path},
    );
  }

  final source = legacySource == null || _unmodifiedAdapter(legacySource)
      ? buildSource()
      : legacySource;
  return AndroidGeneratedSourceMigration(
    source: source,
    writes: <String, String>{generatedFile.path: source},
    deletes: legacySource == null
        ? const <String>{}
        : <String>{legacyFile.path},
  );
}

Future<String?> _readIfExists(File file) async =>
    await file.exists() ? file.readAsString() : null;

void _validateRecognizedFile(File file, String? source, String requiredMarker) {
  if (source != null && !source.contains(requiredMarker)) {
    throw MiniProgramHostCapabilityException(
      'Refusing to migrate or overwrite the unrecognized Android integration '
      'file ${file.path}. '
      'Move or reconcile it before retrying.',
    );
  }
}

String _normalized(String source) => source.replaceAll('\r\n', '\n').trim();

// Old templates lacked a replaceable-file marker. Upgrade only exact generated
// bodies so a host's edits survive the migration regardless of its package.
bool _unmodifiedAdapter(String source) {
  final body = _normalized(
    source,
  ).replaceFirst(RegExp(r'^package [^\n]+\n'), '').trim();
  return _previousAdapters.contains(
    sha256.convert(utf8.encode(body)).toString(),
  );
}

const _previousAdapters = {
  // camera MiniProgramCameraChannel
  '8a3271a3122631915990bdaf79c31465b9adc162225bd7fcd72008396d4ed25f',
  // qr MiniProgramQrScannerChannel
  '08ad4316fb4461e0d865c3b76ebfef8d565f878e9c44147caee441f77609f205',
  // qr MiniProgramQrScannerActivity
  '231e5860daca6f6b002916890fbf990607e34954e7f61a1f1df251ac0b6d684b',
  // flashlight MiniProgramFlashlightChannel
  '93a82f8bc466e94d43f23a01cdcc1f543c85f686671fc3ef39f21bf5b8122db7',
  // file_transfer MiniProgramFileTransferChannel
  'b78457ee7500ef3ed1b13035d8307568e81fa7dbc11f8a40ff20e6fb6649fa80',
  // location MiniProgramLocationChannel
  '282fdf4880cda2b1faf1a5ba71eb4397ed21f30a21a7c295901f73261b7248d9',
};

bool needsDelegatedActivityMarker(String? current, String generated) =>
    current == null ||
    _normalized(current) ==
        _normalized(
          generated.replaceFirst(', MiniProgramDelegatedActivity', ''),
        );
