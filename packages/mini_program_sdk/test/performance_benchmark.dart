import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_program_contracts/mini_program_contracts.dart';
import 'package:mini_program_sdk/mini_program_sdk.dart';
import 'package:mini_program_ui/mini_program_ui.dart';

void main() {
  testWidgets('screen parsing benchmark', (tester) async {
    await tester.pumpWidget(const SizedBox());
    const manifest = MiniProgramManifest(
      id: 'lab',
      version: '1.0.0',
      entry: 'home',
      contractVersion: '1.0.0',
      sdkVersionRange: SdkVersionRange(value: '>=1.0.0 <2.0.0'),
      requiredCapabilities: [],
      screenFormat: MiniProgramScreenFormats.mp,
      screenSchemaVersion: 1,
    );
    final json = MpProgram(
      screens: {
        'home': () => Mp.column(
          children: List.generate(
            80,
            (i) => Mp.text(
              'Product $i',
              style: const MpTextStyle(size: 16, letterSpacing: 1),
            ),
          ),
        ),
      },
    ).buildScreensJson()['home']!;
    final pool = MiniProgramResources();
    final request = MiniProgramRenderRequest(
      resources: pool,
      context: tester.element(find.byType(SizedBox).first),
      manifest: manifest,
      screenId: 'home',
      screenJson: Map<String, dynamic>.from(json),
      logger: DebugPrintSdkLogger(),
    );
    const renderer = MpScreenRenderer();
    for (int i = 0; i < 8; i++) {
      renderer.render(request);
    }
    final samples = <int>[];
    for (int i = 0; i < 50; i++) {
      final timer = Stopwatch()..start();
      renderer.render(request);
      samples.add(timer.elapsedMicroseconds);
    }
    expect(pool.hits, 57);
    samples.sort();
    debugPrint(
      'SCREEN 80 nodes x50 median_us=${samples[25]} p95_us=${samples[47]}',
    );
  });
}
