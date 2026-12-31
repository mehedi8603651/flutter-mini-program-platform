import 'package:flutter/services.dart';

import 'package:mini_program_sdk/mini_program_sdk.dart';

/// Host-owned Android adapter. Tooling preserves this file on subsequent runs.
class AppAndroidClipboardProvider implements MiniProgramClipboardProvider {
  const AppAndroidClipboardProvider({
    MethodChannel channel = const MethodChannel('mini_program/clipboard'),
  }) : _channel = channel;
  final MethodChannel _channel;
  @override
  Future<String?> readText({
    required String miniProgramId,
    required int maxTextLength,
  }) => _invoke<String>('readText', {
    'miniProgramId': miniProgramId,
    'maxTextLength': maxTextLength,
  });

  @override
  Future<void> writeText({
    required String miniProgramId,
    required String text,
    required bool sensitive,
  }) async {
    await _invoke<void>('writeText', {
      'miniProgramId': miniProgramId,
      'text': text,
      'sensitive': sensitive,
    });
  }

  Future<T?> _invoke<T>(String method, Map<String, Object?> arguments) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on MissingPluginException {
      throw const MiniProgramSystemException(
        errorCode: 'clipboard_unavailable',
        message: 'The Android clipboard adapter is unavailable.',
      );
    } on PlatformException catch (error) {
      const codes = {
        'clipboard_unavailable',
        'clipboard_foreground_required',
        'clipboard_invalid_request',
        'clipboard_operation_failed',
      };
      throw MiniProgramSystemException(
        errorCode: codes.contains(error.code)
            ? error.code
            : 'clipboard_operation_failed',
        message: 'The Android clipboard operation failed.',
      );
    }
  }
}
