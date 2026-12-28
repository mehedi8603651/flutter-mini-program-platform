import 'package:flutter_test/flutter_test.dart';
import 'package:mini_program_sdk/mini_program_sdk.dart';

void main() {
  test('provider bundle keeps platform adapters grouped and optional', () {
    const providers = MiniProgramHostProviders();
    expect(providers.cameraProvider, isNull);
    expect(providers.bluetoothProvider, isNull);
    expect(providers.nfcProvider, isNull);
  });
}
