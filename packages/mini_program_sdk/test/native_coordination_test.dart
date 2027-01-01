import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:mini_program_contracts/mini_program_contracts.dart';
import 'package:mini_program_sdk/mini_program_sdk.dart';

class _Torch implements MiniProgramFlashlightProvider {
  bool lit = false;
  final writes = <bool>[];
  Completer<void>? permission;
  @override
  Future<MiniProgramFlashlightStatus> getStatus() async =>
      MiniProgramFlashlightStatus(available: true, enabled: lit);
  @override
  Future<MiniProgramFlashlightStatus> setEnabled(bool enabled) async {
    writes.add(enabled);
    if (enabled && permission != null) await permission!.future;
    lit = enabled;
    return getStatus();
  }
}

class _Scanner extends Fake implements MiniProgramQrScannerProvider {
  final result = Completer<MiniProgramQrScanResult>();
  int calls = 0;
  @override
  Future<MiniProgramQrScanResult> scan(MiniProgramQrScanRequest request) {
    calls++;
    return result.future;
  }

  @override
  Future<bool> cancel(String id) async => false;
}

class _Camera extends Fake implements MiniProgramCameraProvider {
  final photo = Completer<void>();
  int calls = 0;
  final released = <String>[];
  @override
  Future<MiniProgramCameraPhotoResult> capturePhoto(
    MiniProgramCameraCaptureRequest request,
  ) async {
    calls++;
    await photo.future;
    return MiniProgramCameraPhotoResult(
      captureId: request.captureId,
      mediaRef: 'photo-id',
      fileName: 'photo.jpg',
      mimeType: 'image/jpeg',
      bytes: 10,
      width: 10,
      height: 10,
      capturedAtUtc: DateTime.utc(2026),
    );
  }

  @override
  Future<bool> cancel(String id) async => false;
  @override
  Future<void> release(String ref) async {
    released.add(ref);
  }
}

void main() {
  late _Torch torch;
  late MiniProgramFlashlightManager light;
  late _Scanner scanner;
  late MiniProgramQrManager qr;
  late _Camera camera;
  late MiniProgramCameraManager capture;
  late MiniProgramNativeCapabilityCoordinator coordinator;
  Future<MiniProgramQrScanResult> scan() => qr.scan(
    miniProgramId: 'b',
    allowTorch: true,
    timeout: const Duration(seconds: 2),
  );
  setUp(() {
    torch = _Torch();
    coordinator = MiniProgramNativeCapabilityCoordinator();
    light = MiniProgramFlashlightManager(torch, coordinator: coordinator);
    scanner = _Scanner();
    qr = MiniProgramQrManager(scanner, coordinator: coordinator);
    camera = _Camera();
    capture = MiniProgramCameraManager(camera, coordinator: coordinator);
  });
  tearDown(() async {
    await light.dispose();
    await qr.dispose();
    await capture.dispose();
  });
  test('release while checking status cannot enable the torch', () async {
    final pending = light.turnOn('a');
    final check = expectLater(
      pending,
      throwsA(isA<MiniProgramFlashlightException>()),
    );
    await light.releaseFor('a');
    await check;
    expect(torch.writes, isEmpty);
    expect(coordinator.ownerOf(MiniProgramNativeResource.camera), isNull);
  });
  test(
    'hiding during a second status check turns off the owned torch',
    () async {
      await light.turnOn('a');
      final pending = light.turnOff('a');
      final cancelled = expectLater(
        pending,
        throwsA(isA<MiniProgramFlashlightException>()),
      );
      await light.releaseFor('a');
      await cancelled;
      expect(torch.writes, [true, false]);
      expect(torch.lit, isFalse);
      expect(coordinator.ownerOf(MiniProgramNativeResource.camera), isNull);
    },
  );
  test('ownership starts before the first provider await', () async {
    final pending = light.turnOn('a');
    expect(coordinator.ownerOf(MiniProgramNativeResource.camera), 'a');
    await pending;
  });
  test(
    'separate default managers coordinate even for the same app ID',
    () async {
      final one = MiniProgramFlashlightManager(_Torch());
      final two = MiniProgramFlashlightManager(_Torch());
      addTearDown(one.dispose);
      addTearDown(two.dispose);
      await one.turnOn('a');
      await expectLater(
        two.turnOn('a'),
        throwsA(isA<MiniProgramFlashlightException>()),
      );
      await one.dispose();
      await two.turnOn('a');
    },
  );
  test('never adopts a torch already lit outside the mini app', () async {
    torch.lit = true;
    await expectLater(
      light.turnOn('a'),
      throwsA(isA<MiniProgramFlashlightException>()),
    );
    await light.releaseFor('a');
    expect(torch.writes, isEmpty);
    expect(torch.lit, isTrue);
  });
  test(
    'hidden owner invalidates a delayed permission and cleanup precedes reuse',
    () async {
      torch.permission = Completer<void>();
      final pending = light.turnOn('a');
      await Future<void>.delayed(Duration.zero);
      expect(torch.writes, [true]);
      await light.releaseFor('a');
      final check = expectLater(
        pending,
        throwsA(isA<MiniProgramFlashlightException>()),
      );
      torch.permission!.complete();
      await check;
      expect(torch.writes, [true, false, false]);
      expect((await light.turnOn('b')).enabled, isTrue);
    },
  );
  test(
    'camera, torch and scanner share one reservation across managers',
    () async {
      await light.turnOn('a');
      final other = MiniProgramFlashlightManager(
        _Torch(),
        coordinator: coordinator,
      );
      await expectLater(
        other.turnOn('b'),
        throwsA(isA<MiniProgramFlashlightException>()),
      );
      await expectLater(scan(), throwsA(isA<MiniProgramQrException>()));
      await expectLater(
        capture.capturePhoto(miniProgramId: 'b', quality: 90),
        throwsA(isA<MiniProgramCameraException>()),
      );
      await expectLater(
        capture.capturePhoto(miniProgramId: 'a', quality: 90),
        throwsA(isA<MiniProgramCameraException>()),
      );
      expect(scanner.calls + camera.calls, 0);
      await light.turnOff('a');
      camera.photo.complete();
      await capture.capturePhoto(miniProgramId: 'a', quality: 90);
      await other.dispose();
    },
  );
  test(
    'late scanner completion is discarded even if native cancel failed',
    () async {
      final pending = scan();
      await expectLater(
        light.turnOn('a'),
        throwsA(isA<MiniProgramFlashlightException>()),
      );
      await qr.releaseFor('b');
      scanner.result.complete(
        MiniProgramQrScanResult(
          rawValue: 'late',
          valueType: 'text',
          scannedAtUtc: DateTime.utc(2026),
        ),
      );
      await expectLater(
        pending,
        throwsA(
          isA<MiniProgramQrException>().having(
            (e) => e.errorCode,
            'code',
            MiniProgramErrorCodes.qrScanCancelled,
          ),
        ),
      );
      await light.turnOn('a');
    },
  );
  test(
    'late capture cannot release a replacement lease for the same app',
    () async {
      final pending = capture.capturePhoto(miniProgramId: 'a', quality: 90);
      await capture.cancelFor('a');
      expect(coordinator.ownerOf(MiniProgramNativeResource.camera), isNull);
      await light.turnOn('a');
      camera.photo.complete();
      await expectLater(pending, throwsA(isA<MiniProgramCameraException>()));
      expect(camera.released, ['photo-id']);
      expect(coordinator.ownerOf(MiniProgramNativeResource.camera), 'a');
      await expectLater(scan(), throwsA(isA<MiniProgramQrException>()));
    },
  );
  test('disposed camera never registers delayed capture results', () async {
    final pending = capture.capturePhoto(miniProgramId: 'a', quality: 90);
    await capture.dispose();
    camera.photo.complete();
    await expectLater(pending, throwsA(isA<MiniProgramCameraException>()));
    expect(camera.released, ['photo-id']);
    expect(coordinator.ownerOf(MiniProgramNativeResource.camera), isNull);
  });
  test(
    'camera late completion is discarded when native cancellation fails',
    () async {
      final pending = capture.capturePhoto(miniProgramId: 'a', quality: 90);
      await Future<void>.delayed(Duration.zero);
      expect(await capture.cancelFor('a'), isFalse);
      camera.photo.complete();
      await expectLater(
        pending,
        throwsA(
          isA<MiniProgramCameraException>().having(
            (error) => error.errorCode,
            'code',
            MiniProgramErrorCodes.cameraCaptureCancelled,
          ),
        ),
      );
      expect(camera.released, ['photo-id']);
    },
  );
}
