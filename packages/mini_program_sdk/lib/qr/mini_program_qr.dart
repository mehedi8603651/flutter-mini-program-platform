import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:mini_program_contracts/mini_program_contracts.dart';
import '../native_capability_coordinator.dart';

/// Host authority for one-time QR scanning.
@immutable
class MiniProgramQrPolicy {
  const MiniProgramQrPolicy({this.enabled = false, this.allowTorch = false});

  final bool enabled;
  final bool allowTorch;

  @override
  bool operator ==(Object other) =>
      other is MiniProgramQrPolicy &&
      enabled == other.enabled &&
      allowTorch == other.allowTorch;

  @override
  int get hashCode => Object.hash(enabled, allowTorch);
}

/// Resolves accepted QR scanner policy for one mini-program endpoint.
abstract interface class MiniProgramQrPolicyProvider {
  MiniProgramQrPolicy qrPolicyFor(String miniProgramId);
}

/// Trusted request passed to a host QR scanner implementation.
@immutable
class MiniProgramQrScanRequest {
  const MiniProgramQrScanRequest({
    required this.scanId,
    required this.miniProgramId,
    required this.allowTorch,
    required this.timeout,
  });

  final String scanId;
  final String miniProgramId;
  final bool allowTorch;
  final Duration timeout;
}

/// Opens trusted host UI that scans only QR codes.
abstract interface class MiniProgramQrScannerProvider {
  Future<MiniProgramQrScanResult> scan(MiniProgramQrScanRequest request);

  Future<bool> cancel(String scanId);
}

/// Structured QR provider failure mapped to a stable contract error.
class MiniProgramQrException implements Exception {
  const MiniProgramQrException({
    required this.errorCode,
    required this.message,
    this.details = const <String, Object?>{},
  });

  final String errorCode;
  final String message;
  final Map<String, Object?> details;

  @override
  String toString() => message;
}

/// Owns one active scanner request and enforces app-scoped cancellation.
class MiniProgramQrManager {
  MiniProgramQrManager(
    this.provider, {
    MiniProgramNativeCapabilityCoordinator? coordinator,
  }) : coordinator =
           coordinator ?? MiniProgramNativeCapabilityCoordinator.shared;

  final MiniProgramQrScannerProvider provider;
  final MiniProgramNativeCapabilityCoordinator coordinator;
  final Map<String, String> _activeByApp = <String, String>{};
  MiniProgramNativeLease? _lease;
  int _sequence = 0;
  bool _disposed = false;

  Future<MiniProgramQrScanResult> scan({
    required String miniProgramId,
    required bool allowTorch,
    required Duration timeout,
  }) async {
    _ensureActive();
    if (_activeByApp.isNotEmpty) {
      throw const MiniProgramQrException(
        errorCode: MiniProgramErrorCodes.qrRequestInProgress,
        message: 'A QR scan request is already in progress.',
      );
    }
    _sequence++;
    final scanId = 'qr_${DateTime.now().microsecondsSinceEpoch}_$_sequence';
    final lease = coordinator.reserve(
      MiniProgramNativeResource.camera,
      miniProgramId,
    );
    if (lease == null) {
      throw const MiniProgramQrException(
        errorCode: MiniProgramErrorCodes.qrCameraInUse,
        message: 'The camera is in use by another host capability.',
      );
    }
    _lease = lease;
    _activeByApp[miniProgramId] = scanId;
    try {
      final result = await provider
          .scan(
            MiniProgramQrScanRequest(
              scanId: scanId,
              miniProgramId: miniProgramId,
              allowTorch: allowTorch,
              timeout: timeout,
            ),
          )
          .timeout(
            timeout + const Duration(seconds: 2),
            onTimeout: () async {
              await _cancelBestEffort(scanId);
              throw const MiniProgramQrException(
                errorCode: MiniProgramErrorCodes.qrTimeout,
                message: 'The QR scan request timed out.',
              );
            },
          );
      if (_disposed || _activeByApp[miniProgramId] != scanId) {
        throw const MiniProgramQrException(
          errorCode: MiniProgramErrorCodes.qrScanCancelled,
          message: 'QR scanning was cancelled.',
        );
      }
      result.validate();
      return result;
    } on FormatException catch (error) {
      throw MiniProgramQrException(
        errorCode: MiniProgramErrorCodes.qrInvalidResult,
        message: error.message.toString(),
      );
    } finally {
      if (_activeByApp[miniProgramId] == scanId) {
        _activeByApp.remove(miniProgramId);
        _lease = null;
      }
      lease.release();
    }
  }

  Future<void> releaseFor(String miniProgramId) async {
    final scanId = _activeByApp.remove(miniProgramId);
    if (scanId != null) {
      final lease = _lease;
      _lease = null;
      await _cancelBestEffort(scanId);
      lease?.release();
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    if (_activeByApp.isNotEmpty) await releaseFor(_activeByApp.keys.first);
  }

  Future<void> _cancelBestEffort(String scanId) async {
    try {
      await provider.cancel(scanId).timeout(const Duration(seconds: 2));
    } on Object {
      // Host lifecycle cleanup must not leak provider failures.
    }
  }

  void _ensureActive() {
    if (_disposed) throw StateError('MiniProgramQrManager is disposed.');
  }
}
