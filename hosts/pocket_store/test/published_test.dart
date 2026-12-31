import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mini_program_sdk/mini_program_sdk.dart';
import 'package:pocket_store/catalog.dart';

void main() {
  const root = String.fromEnvironment('STORE_ROOT');
  test('validate the entire public catalog against the SDK', () {
    final apps = parseCatalog(File('$root/catalog.json').readAsStringSync());
    for (final app in apps) {
      final dir = '$root/artifacts/${app.id}';
      final manifest = jsonDecode(File('$dir/latest.json').readAsStringSync());
      expect(manifest['version'], app.version);
      final screens = Directory('$dir/${app.version}/screens');
      expect(
        File('${screens.path}/${manifest['entry']}.json').existsSync(),
        true,
        reason: app.id,
      );
      for (final f in screens.listSync().whereType<File>()) {
        if (f.path.endsWith('.json')) {
          const MpScreenValidator().validate(
            jsonDecode(f.readAsStringSync()),
            expectedScreenId: f.uri.pathSegments.last.replaceFirst('.json', ''),
          );
        }
      }
    }
  }, skip: root.isEmpty);
}
