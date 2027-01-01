import 'package:flutter/foundation.dart';
import 'package:mini_program_contracts/mini_program_contracts.dart';
import '../native_capability_coordinator.dart';

/// Host authority for foreground flashlight control.
@immutable
class MiniProgramFlashlightPolicy {
  const MiniProgramFlashlightPolicy({this.enabled = false});

  final bool enabled;

  @override
  bool operator ==(Object other) =>
      other is MiniProgramFlashlightPolicy && enabled == other.enabled;

  @override
  int get hashCode => enabled.hashCode;
}

/// Resolves accepted flashlight policy for one mini-program endpoint.
abstract interface class MiniProgramFlashlightPolicyProvider {
  MiniProgramFlashlightPolicy flashlightPolicyFor(String miniProgramId);
}

/// Controls the device torch without exposing camera identifiers.
abstract interface class MiniProgramFlashlightProvider {
  Future<MiniProgramFlashlightStatus> setEnabled(bool enabled);

  Future<MiniProgramFlashlightStatus> getStatus();
}

/// Structured flashlight provider failure.
class MiniProgramFlashlightException implements Exception {
  const MiniProgramFlashlightException({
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

/// Tracks flashlight ownership and guarantees foreground cleanup.
class MiniProgramFlashlightManager {
  MiniProgramFlashlightManager(
    this.provider, {
    MiniProgramNativeCapabilityCoordinator? coordinator,
  }) : coordinator =
           coordinator ?? MiniProgramNativeCapabilityCoordinator.shared;

  final MiniProgramFlashlightProvider provider;
  final MiniProgramNativeCapabilityCoordinator coordinator;
  MiniProgramNativeLease? _lease;
  bool _enabled = false;
  int _revision = 0;
  bool _changing = false;
  bool _enabling = false;
  bool _cancelled = false;
  bool _disposed = false;
  Future<void>? _cleanup;

  static const _busy = MiniProgramFlashlightException(
    errorCode: MiniProgramErrorCodes.flashlightInUse,
    message: 'The camera or flashlight is already in use.',
  );
  static const _stopped = MiniProgramFlashlightException(
    errorCode: MiniProgramErrorCodes.flashlightOperationFailed,
    message: 'The flashlight request is no longer active.',
  );

  Future<MiniProgramFlashlightStatus> turnOn(String appId) =>
      _change(appId, true);
  Future<MiniProgramFlashlightStatus> turnOff(String appId) =>
      _change(appId, false);
  Future<MiniProgramFlashlightStatus> toggle(String appId) =>
      _change(appId, null);

  Future<MiniProgramFlashlightStatus> _change(
    String appId,
    bool? target,
  ) async {
    _ensureActive();
    if (_changing ||
        _cleanup != null ||
        (_lease != null && _lease!.appId != appId)) {
      throw _busy;
    }
    final lease =
        _lease ?? coordinator.reserve(MiniProgramNativeResource.camera, appId);
    if (lease == null) throw _busy;
    _lease = lease;
    _revision++;
    _changing = true;
    _cancelled = false;
    try {
      final status = await _read();
      if (_cancelled || _disposed) throw _stopped;
      if (status.enabled && !_enabled) throw _busy;
      if (!status.enabled) _enabled = false;
      final enable = target ?? !status.enabled;
      if (enable == status.enabled) return status;
      if (!status.available) {
        throw const MiniProgramFlashlightException(
          errorCode: MiniProgramErrorCodes.flashlightUnavailable,
          message: 'The flashlight is unavailable.',
        );
      }
      _enabling = enable;
      final next = await provider
          .setEnabled(enable)
          .timeout(
            const Duration(seconds: 65),
            onTimeout: () async {
              await _disable();
              throw _stopped;
            },
          );
      _enabled = next.enabled;
      if (_cancelled || _disposed) {
        if (_enabled) await _disable();
        throw _stopped;
      }
      next.validate();
      if (next.enabled != enable) throw _stopped;
      return next;
    } finally {
      _changing = false;
      _enabling = false;
      if ((!_enabled || _cancelled) && _cleanup == null) _drop(lease);
    }
  }

  Future<MiniProgramFlashlightStatus> _read() async {
    final status = await provider.getStatus().timeout(
      const Duration(seconds: 3),
    );
    status.validate();
    return status;
  }

  Future<MiniProgramFlashlightStatus> getStatus() async {
    _ensureActive();
    final lease = _lease;
    final revision = _changing ? null : _revision;
    final status = await _read();
    if (revision == _revision &&
        lease != null &&
        !_changing &&
        !status.enabled) {
      _drop(lease);
    }
    return status;
  }

  void _drop(MiniProgramNativeLease lease) {
    if (!identical(_lease, lease)) return;
    lease.release();
    _lease = null;
    _enabled = false;
  }

  Future<void> _disable() async {
    try {
      await provider.setEnabled(false).timeout(const Duration(seconds: 2));
    } on Object {
      // Native lifecycle cleanup independently checks channel ownership.
    }
    _enabled = false;
  }

  Future<void> releaseFor(String appId) async {
    final lease = _lease;
    if (lease == null || lease.appId != appId) return;
    _cancelled = true;
    if (_changing && !_enabling && !_enabled) return;
    await (_cleanup ??= _disable());
    _cleanup = null;
    if (!_changing) _drop(lease);
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    final lease = _lease;
    if (lease != null) await releaseFor(lease.appId);
  }

  void _ensureActive() {
    if (_disposed) {
      throw StateError('MiniProgramFlashlightManager is disposed.');
    }
  }
}
