import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:mini_program_contracts/mini_program_contracts.dart';

import '../media/mini_program_media.dart';
import '../native_capability_coordinator.dart';

/// Host authority for delegated still-photo capture.
@immutable
class MiniProgramCameraPolicy {
  const MiniProgramCameraPolicy({
    this.enabled = false,
    this.allowPhotoCapture = false,
  });

  final bool enabled;
  final bool allowPhotoCapture;

  @override
  bool operator ==(Object other) =>
      other is MiniProgramCameraPolicy &&
      enabled == other.enabled &&
      allowPhotoCapture == other.allowPhotoCapture;

  @override
  int get hashCode => Object.hash(enabled, allowPhotoCapture);
}

/// Resolves accepted camera policy for one mini-program endpoint.
abstract interface class MiniProgramCameraPolicyProvider {
  MiniProgramCameraPolicy cameraPolicyFor(String miniProgramId);
}

/// Trusted request passed to a host camera implementation.
@immutable
class MiniProgramCameraCaptureRequest {
  const MiniProgramCameraCaptureRequest({
    required this.captureId,
    required this.miniProgramId,
    required this.quality,
    this.maxWidth,
    this.maxHeight,
  });

  final String captureId;
  final String miniProgramId;
  final int quality;
  final int? maxWidth;
  final int? maxHeight;
}

/// Delegates photo capture to trusted host platform UI.
///
/// Implementations must keep native paths, content URIs, and bytes private.
/// Returned media references remain valid until [release] is called.
abstract interface class MiniProgramCameraProvider {
  Future<MiniProgramCameraPhotoResult> capturePhoto(
    MiniProgramCameraCaptureRequest request,
  );

  Future<bool> cancel(String captureId);

  Future<void> release(String mediaRef);
}

/// Structured camera provider failure mapped to a stable contract error.
class MiniProgramCameraException implements Exception {
  const MiniProgramCameraException({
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

/// Owns camera request identity and temporary media lifetime per app.
class MiniProgramCameraManager {
  MiniProgramCameraManager(
    this.provider, {
    this.mediaManager,
    MiniProgramNativeCapabilityCoordinator? coordinator,
  }) : coordinator =
           coordinator ?? MiniProgramNativeCapabilityCoordinator.shared;

  final MiniProgramCameraProvider provider;
  final MiniProgramMediaManager? mediaManager;
  final MiniProgramNativeCapabilityCoordinator coordinator;
  final Map<String, String> _activeByApp = <String, String>{};
  final Set<String> _cancelledCaptureIds = <String>{};
  MiniProgramNativeLease? _lease;
  final Map<String, String> _mediaOwners = <String, String>{};
  int _sequence = 0;
  bool _disposed = false;

  Future<MiniProgramCameraPhotoResult> capturePhoto({
    required String miniProgramId,
    required int quality,
    int? maxWidth,
    int? maxHeight,
  }) async {
    _ensureActive();
    if (_activeByApp.isNotEmpty) {
      throw const MiniProgramCameraException(
        errorCode: MiniProgramErrorCodes.cameraRequestInProgress,
        message: 'A photo capture request is already in progress.',
      );
    }
    _sequence++;
    final captureId =
        'capture_${DateTime.now().microsecondsSinceEpoch}_$_sequence';
    final lease = coordinator.reserve(
      MiniProgramNativeResource.camera,
      miniProgramId,
    );
    if (lease == null) {
      throw const MiniProgramCameraException(
        errorCode: MiniProgramErrorCodes.cameraRequestInProgress,
        message: 'The camera is in use by another host capability.',
      );
    }
    _activeByApp[miniProgramId] = captureId;
    _lease = lease;
    try {
      final pending = provider.capturePhoto(
        MiniProgramCameraCaptureRequest(
          captureId: captureId,
          miniProgramId: miniProgramId,
          quality: quality,
          maxWidth: maxWidth,
          maxHeight: maxHeight,
        ),
      );
      final result = await pending.timeout(
        const Duration(minutes: 5),
        onTimeout: () {
          unawaited(
            pending.then<void>(
              (photo) => _discard(photo.mediaRef),
              onError: (Object _) {},
            ),
          );
          if (lease.active) unawaited(_cancelNative(captureId));
          throw const MiniProgramCameraException(
            errorCode: MiniProgramErrorCodes.cameraCaptureCancelled,
            message: 'The camera request timed out.',
          );
        },
      );
      if (_disposed ||
          !lease.active ||
          _cancelledCaptureIds.remove(captureId)) {
        await _discard(result.mediaRef);
        throw const MiniProgramCameraException(
          errorCode: MiniProgramErrorCodes.cameraCaptureCancelled,
          message: 'Photo capture was cancelled.',
        );
      }
      if (result.captureId != captureId ||
          _mediaOwners.containsKey(result.mediaRef) ||
          (mediaManager?.owns(miniProgramId, result.mediaRef) ?? false)) {
        await _discard(result.mediaRef);
        throw const MiniProgramCameraException(
          errorCode: MiniProgramErrorCodes.cameraInvalidResult,
          message: 'The host returned an invalid camera reference.',
        );
      }
      try {
        result.validate();
      } on FormatException {
        await _discard(result.mediaRef);
        rethrow;
      }
      final sharedMedia = mediaManager;
      if (sharedMedia == null) {
        _mediaOwners[result.mediaRef] = miniProgramId;
      } else {
        try {
          sharedMedia.register(
            miniProgramId: miniProgramId,
            mediaRef: result.mediaRef,
          );
        } on MiniProgramMediaException {
          await _discard(result.mediaRef);
          throw const MiniProgramCameraException(
            errorCode: MiniProgramErrorCodes.cameraInvalidResult,
            message: 'The host returned an invalid camera reference.',
          );
        }
      }
      return result;
    } on FormatException catch (error) {
      throw MiniProgramCameraException(
        errorCode: MiniProgramErrorCodes.cameraInvalidResult,
        message: error.message.toString(),
      );
    } finally {
      lease.release();
      _cancelledCaptureIds.remove(captureId);
      if (_activeByApp[miniProgramId] == captureId) {
        _activeByApp.remove(miniProgramId);
        _lease = null;
      }
    }
  }

  Future<bool> cancelFor(String miniProgramId) async {
    _ensureActive();
    final captureId = _activeByApp[miniProgramId];
    if (captureId == null) {
      return false;
    }
    return _cancelCapture(miniProgramId, captureId);
  }

  Future<bool> _cancelNative(String captureId) async {
    try {
      return await provider
          .cancel(captureId)
          .timeout(const Duration(seconds: 2));
    } on Object {
      return false;
    }
  }

  Future<bool> _cancelCapture(String appId, String captureId) async {
    _cancelledCaptureIds.add(captureId);
    final lease = _lease;
    final cancelled = await _cancelNative(captureId);
    if (_activeByApp[appId] == captureId) {
      _activeByApp.remove(appId);
      _lease = null;
      lease?.release();
    }
    return cancelled;
  }

  /// Discard a capture that could not be committed to its originating store.
  Future<void> releasePhoto(String appId, String ref) async {
    if (_mediaOwners[ref] == appId) {
      _mediaOwners.remove(ref);
      await _releaseBestEffort(ref);
    } else if (mediaManager?.owns(appId, ref) ?? false) {
      try {
        await mediaManager!.release(miniProgramId: appId, mediaRef: ref);
      } on Object {
        // The host may already be disposing its media registry.
      }
    }
  }

  Future<void> releaseAllFor(String miniProgramId) async {
    final captureId = _activeByApp[miniProgramId];
    if (captureId != null) await _cancelCapture(miniProgramId, captureId);
    final mediaRefs = _mediaOwners.entries
        .where((entry) => entry.value == miniProgramId)
        .map((entry) => entry.key)
        .toList(growable: false);
    for (final mediaRef in mediaRefs) {
      _mediaOwners.remove(mediaRef);
      await _releaseBestEffort(mediaRef);
    }
  }

  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    final appIds = <String>{..._activeByApp.keys, ..._mediaOwners.values};
    for (final appId in appIds) {
      await releaseAllFor(appId);
    }
    _activeByApp.clear();
    _lease?.release();
    _lease = null;
    _cancelledCaptureIds.clear();
    _mediaOwners.clear();
  }

  Future<void> _discard(String ref) async {
    if (!_mediaOwners.containsKey(ref) &&
        !(mediaManager?.isRegistered(ref) ?? false)) {
      await _releaseBestEffort(ref);
    }
  }

  Future<void> _releaseBestEffort(String mediaRef) async {
    try {
      await provider.release(mediaRef).timeout(const Duration(seconds: 2));
    } on Object {
      // Temporary host media cleanup must not leak provider exceptions.
    }
  }

  void _ensureActive() {
    if (_disposed) {
      throw StateError('MiniProgramCameraManager is disposed.');
    }
  }
}
