import 'package:mini_program_contracts/mini_program_contracts.dart';

import 'mini_program_failure.dart';
import 'network/mini_program_source_exception.dart';

/// The host owns these decisions. A public catalog cannot grant rollback.
class MiniProgramCompatibilityPolicy {
  const MiniProgramCompatibilityPolicy({
    this.maintenance = const {},
    this.removed = const {},
    this.revoked = const {},
    this.approvedFallbacks = const {},
    this.onUpdate,
    this.onClose,
  });
  final Set<String> maintenance, removed;
  final Map<String, Set<String>> revoked, approvedFallbacks;
  final void Function(String appId)? onUpdate, onClose;

  MiniProgramFailure? denied(String id, [String? version]) {
    final code = removed.contains(id)
        ? 'app_removed'
        : maintenance.contains(id)
        ? 'app_maintenance'
        : version != null && (revoked[id]?.contains(version) ?? false)
        ? 'release_revoked'
        : null;
    return code == null
        ? null
        : MiniProgramFailure(
            errorCode: code,
            message: 'Host blocked this mini-program.',
            details: {'miniProgramId': id},
          );
  }
}

enum MiniProgramAvailability {
  ready,
  maintenance,
  removed,
  updateRequired,
  incompatible,
  capabilityMissing,
  offline,
  serviceUnavailable,
  unavailable;

  static MiniProgramAvailability fromFailure(MiniProgramFailure failure) {
    final cause = failure.cause;
    if (cause is MiniProgramSourceException) {
      if ((cause.statusCode ?? 0) >= 500) return serviceUnavailable;
      if (cause.errorCode == MiniProgramErrorCodes.backendTimeout ||
          cause.errorCode == MiniProgramErrorCodes.backendUnreachable) {
        return offline;
      }
      return unavailable;
    }
    switch (failure.errorCode) {
      case 'app_maintenance':
        return maintenance;
      case 'app_removed':
        return removed;
      case MiniProgramErrorCodes.unsupportedCapability:
        return capabilityMissing;
      case MiniProgramErrorCodes.backendTimeout:
      case MiniProgramErrorCodes.backendUnreachable:
        return offline;
      case MiniProgramErrorCodes.unsupportedSdkVersion:
        final range = failure.details['sdkVersionRange'];
        final runtime = failure.details['hostSdkVersion'];
        try {
          if (range is String &&
              runtime is String &&
              MpRuntime.requiresUpdate(range, runtime)) {
            return updateRequired;
          }
        } on FormatException {
          return unavailable;
        }
        return incompatible;
      case 'unsupported_schema':
        return incompatible;
      default:
        return unavailable;
    }
  }

  String get label => switch (this) {
    ready => 'Available',
    maintenance => 'Under maintenance',
    removed => 'No longer available',
    updateRequired => 'Update required',
    capabilityMissing => 'Feature unavailable',
    offline => 'Connection problem',
    serviceUnavailable => 'Service unavailable',
    incompatible || unavailable => 'Temporarily unavailable',
  };
}
