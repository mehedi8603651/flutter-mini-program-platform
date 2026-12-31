import 'package:flutter/services.dart';
import 'package:mini_program_contracts/mini_program_contracts.dart';
import 'package:mini_program_sdk/mini_program_sdk.dart';

/// Host-owned Android adapter. Tooling preserves this file on subsequent runs.
class AppAndroidVibrationProvider implements MiniProgramVibrationProvider {
  const AppAndroidVibrationProvider({
    MethodChannel channel = const MethodChannel('mini_program/vibration'),
  }) : _channel = channel;
  final MethodChannel _channel;
  @override
  Future<bool> trigger({
    required String miniProgramId,
    required MiniProgramVibrationEffect effect,
  }) async {
    final result = await _invoke<bool>('trigger', {
      'miniProgramId': miniProgramId,
      'effect': effect.name,
    });
    if (result == null) {
      throw const MiniProgramSystemException(
        errorCode: 'vibration_operation_failed',
        message: 'Android returned an invalid haptic result.',
      );
    }
    return result;
  }

  Future<T?> _invoke<T>(String method, Map<String, Object?> arguments) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on MissingPluginException {
      throw const MiniProgramSystemException(
        errorCode: 'vibration_unavailable',
        message: 'The Android vibration adapter is unavailable.',
      );
    } on PlatformException catch (error) {
      const codes = {
        'vibration_unavailable',
        'vibration_foreground_required',
        'vibration_invalid_request',
        'vibration_operation_failed',
      };
      throw MiniProgramSystemException(
        errorCode: codes.contains(error.code)
            ? error.code
            : 'vibration_operation_failed',
        message: 'The Android vibration operation failed.',
      );
    }
  }
}
