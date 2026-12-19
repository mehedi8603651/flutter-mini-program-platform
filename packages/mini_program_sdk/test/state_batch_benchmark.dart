// Run explicitly with flutter test --no-pub test/state_batch_benchmark.dart.
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_program_sdk/mini_program_sdk.dart';

void main() {
  test('measure cart updates independently of unrelated state', () {
    for (final count in [0, 4, 8]) {
      final state = MpStateManager(
        policy: const MiniProgramLiveStatePolicy(maxEntries: 1500),
      );
      for (var k = 0; k < count; k++) {
        state.set('data$k', List.filled(150, 'x' * 850));
      }
      void update(int i) => state.batchUpdates(() {
        state.set('qty', i);
        state.set('total', i * 2);
      });
      for (var i = 0; i < 10; i++) {
        update(i);
      }
      for (final iterations in [100, 1000]) {
        final sw = Stopwatch()..start();
        for (var i = 0; i < iterations; i++) {
          update(i);
        }
        sw.stop();
        debugPrintSynchronously(
          'BENCH bytes=${count * 150 * 850} updates=$iterations us=${sw.elapsedMicroseconds}',
        );
        expect(state.get<int>('total'), 2 * (iterations - 1));
      }
      state.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
