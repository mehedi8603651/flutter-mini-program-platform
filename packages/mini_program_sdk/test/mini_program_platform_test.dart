import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_program_sdk/mini_program_sdk.dart';

void main() {
  test('maps Flutter targets to shared host platforms', () {
    expect(
      MiniProgramPlatform.fromTargetPlatform(
        targetPlatform: TargetPlatform.android,
        isWeb: false,
      ),
      MiniProgramHostPlatform.android,
    );
    expect(
      MiniProgramPlatform.fromTargetPlatform(
        targetPlatform: TargetPlatform.iOS,
        isWeb: false,
      ),
      MiniProgramHostPlatform.ios,
    );
    expect(
      MiniProgramPlatform.fromTargetPlatform(
        targetPlatform: TargetPlatform.windows,
        isWeb: false,
      ),
      MiniProgramHostPlatform.windows,
    );
  });

  test('web takes precedence over the target platform', () {
    expect(
      MiniProgramPlatform.fromTargetPlatform(
        targetPlatform: TargetPlatform.android,
        isWeb: true,
      ),
      MiniProgramHostPlatform.web,
    );
  });

  test('mobile lifecycle helper only identifies Android and iOS', () {
    expect(MiniProgramHostPlatform.android.isPrimaryMobile, isTrue);
    expect(MiniProgramHostPlatform.ios.usesMobileLifecycle, isTrue);
    expect(MiniProgramHostPlatform.windows.isPrimaryMobile, isFalse);
  });
}
