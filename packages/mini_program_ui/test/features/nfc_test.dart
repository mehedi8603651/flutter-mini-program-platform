import 'dart:convert';

import 'package:mini_program_ui/mini_program_ui.dart';
import 'package:test/test.dart';

void main() {
  test('NFC authoring produces deterministic pure-Dart actions', () {
    final read = MpNfc.read(
      targetState: 'tag.data',
      statusState: 'tag.status',
      errorState: 'tag.error',
    );
    expect(read.toJson(), {
      'type': 'nfc.read',
      'props': {
        'timeoutMs': 15000,
        'targetState': 'tag.data',
        'statusState': 'tag.status',
        'errorState': 'tag.error',
      },
    });
    expect(
      jsonEncode(read.toJson()),
      jsonEncode(
        MpNfc.read(
          targetState: 'tag.data',
          statusState: 'tag.status',
          errorState: 'tag.error',
        ).toJson(),
      ),
    );
    expect(MpNfc.cancel().toJson()['type'], 'nfc.cancel');
    expect(MpNfc.getState(targetState: 'availability').toJson()['props'], {
      'targetState': 'availability',
    });
  });
  test(
    'NFC authoring rejects invalid keys, overlapping paths and timeouts',
    () {
      for (final build in <Object Function()>[
        () => MpNfc.read(targetState: ''),
        () => MpNfc.read(targetState: 'tag', statusState: 'tag.status'),
        () => MpNfc.getState(targetState: 'data', errorState: 'data'),
        () => MpNfc.read(targetState: 'tag', timeoutMs: 30001),
        () => MpNfc.read(targetState: 'tag', timeoutMs: 0),
      ]) {
        expect(build, throwsA(anything));
      }
    },
  );
}
