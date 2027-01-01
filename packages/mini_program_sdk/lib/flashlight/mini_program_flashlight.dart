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
  MiniProgramFlashlightManager(this.provider, {this.coordinator});

  final MiniProgramFlashlightProvider provider;
  final MiniProgramNativeCapabilityCoordinator? coordinator;
  String? _ownerAppId;
  bool _ownedBySdk = false;
  int _requestSequence = 0;
  int? _pendingRequest;
  final Set<int> _invalidatedRequests = <int>{};
  bool _disposed = false;

  Future<MiniProgramFlashlightStatus> turnOn(String miniProgramId) async {
    _ensureActive();
    final owner = _ownerAppId;
    if (owner != null && owner != miniProgramId) {
      throw const MiniProgramFlashlightException(
        errorCode: MiniProgramErrorCodes.flashlightInUse,
        message: 'The flashlight is controlled by another mini-program.',
      );
    }
    if (_pendingRequest != null) {
      throw const MiniProgramFlashlightException(
        errorCode: MiniProgramErrorCodes.flashlightInUse,
        message: 'A flashlight request is already in progress.',
      );
    }
    if (owner == miniProgramId && _ownedBySdk) {
      final existing = await provider.getStatus();
      existing.validate();
      if (existing.enabled) {
        return existing;
      }
      _ownerAppId = null;
      _ownedBySdk = false;
      coordinator?.release(MiniProgramNativeResource.camera, miniProgramId);
    }
    final status = await provider.getStatus();
    status.validate();
    if (!status.available) {
      throw const MiniProgramFlashlightException(
        errorCode: MiniProgramErrorCodes.flashlightUnavailable,
        message: 'The flashlight is unavailable.',
      );
    }
    if (status.enabled && !_ownedBySdk) {
      throw const MiniProgramFlashlightException(
        errorCode: MiniProgramErrorCodes.flashlightInUse,
        message:
            'The flashlight is already controlled outside this mini-program.',
      );
    }
    if (coordinator != null &&
        !coordinator!.acquire(
          MiniProgramNativeResource.camera,
          miniProgramId,
        )) {
      throw const MiniProgramFlashlightException(
        errorCode: MiniProgramErrorCodes.flashlightInUse,
        message: 'The camera is in use by another host capability.',
      );
    }
    final requestId = ++_requestSequence;
    _pendingRequest = requestId;
    _ownerAppId = miniProgramId;
    _ownedBySdk = true;
    try {
      final enabledStatus = await provider.setEnabled(true);
      enabledStatus.validate();
      if (_invalidatedRequests.remove(requestId) ||
          _disposed ||
          _ownerAppId != miniProgramId) {
        if (enabledStatus.enabled) {
          try {
            await provider.setEnabled(false);
          } on Object {
            // Best-effort rollback of a late native completion.
          }
        }
        throw const MiniProgramFlashlightException(
          errorCode: MiniProgramErrorCodes.flashlightOperationFailed,
          message: 'The flashlight request was cancelled.',
        );
      }
      if (!enabledStatus.available || !enabledStatus.enabled) {
        throw const MiniProgramFlashlightException(
          errorCode: MiniProgramErrorCodes.flashlightUnavailable,
          message: 'The flashlight could not be enabled.',
        );
      }
      _pendingRequest = null;
      return enabledStatus;
    } on Object {
      _pendingRequest = null;
      _ownedBySdk = false;
      _ownerAppId = null;
      coordinator?.release(MiniProgramNativeResource.camera, miniProgramId);
      rethrow;
    }
  }

  Future<MiniProgramFlashlightStatus> turnOff(String miniProgramId) async {
    _ensureActive();
    final owner = _ownerAppId;
    if (owner != null && owner != miniProgramId) {
      throw const MiniProgramFlashlightException(
        errorCode: MiniProgramErrorCodes.flashlightInUse,
        message: 'The flashlight is controlled by another mini-program.',
      );
    }
    if (owner == null || !_ownedBySdk) {
      return provider.getStatus();
    }
    if (_pendingRequest != null) {
      await releaseFor(miniProgramId);
      return provider.getStatus();
    }
    final status = await provider.setEnabled(false);
    status.validate();
    _ownerAppId = null;
    _ownedBySdk = false;
    _pendingRequest = null;
    coordinator?.release(MiniProgramNativeResource.camera, miniProgramId);
    return status;
  }

  Future<MiniProgramFlashlightStatus> toggle(String miniProgramId) async {
    final status = await getStatus();
    return status.enabled ? turnOff(miniProgramId) : turnOn(miniProgramId);
  }

  Future<MiniProgramFlashlightStatus> getStatus() async {
    _ensureActive();
    final status = await provider.getStatus();
    status.validate();
    if (!status.enabled && _pendingRequest == null) {
      final owner = _ownerAppId;
      _ownerAppId = null;
      _ownedBySdk = false;
      if (owner != null) {
        coordinator?.release(MiniProgramNativeResource.camera, owner);
      }
    }
    return status;
  }

  Future<void> releaseFor(String miniProgramId) async {
    if (_ownerAppId != miniProgramId || !_ownedBySdk) return;
    final pendingRequest = _pendingRequest;
    if (pendingRequest != null) {
      _invalidatedRequests.add(pendingRequest);
    }
    try {
      await provider.setEnabled(false);
    } on Object {
      // Foreground lifecycle cleanup is best effort.
    } finally {
      _ownerAppId = null;
      _ownedBySdk = false;
      if (pendingRequest == null) {
        coordinator?.release(MiniProgramNativeResource.camera, miniProgramId);
      }
    }
  }

  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    final owner = _ownerAppId;
    if (owner != null) {
      await releaseFor(owner);
      coordinator?.release(MiniProgramNativeResource.camera, owner);
    }
    _disposed = true;
  }

  void _ensureActive() {
    if (_disposed) {
      throw StateError('MiniProgramFlashlightManager is disposed.');
    }
  }
}
