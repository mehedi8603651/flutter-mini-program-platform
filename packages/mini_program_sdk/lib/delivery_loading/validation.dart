part of '../manifest_loader.dart';

extension _ManifestHostValidation on ManifestLoader {
  void _checkIdentity(String miniProgramId, MiniProgramManifest manifest) {
    if (manifest.id != miniProgramId) {
      throw MiniProgramLoadException(
        MiniProgramFailure(
          errorCode: MiniProgramErrorCodes.manifestIdentityMismatch,
          message: 'Manifest app ID does not match the requested mini-program.',
          details: {'miniProgramId': miniProgramId, 'manifestId': manifest.id},
        ),
      );
    }
  }

  void _validateScreen(
    MiniProgramManifest manifest,
    String screenId,
    Map<String, dynamic> json,
  ) {
    if (manifest.usesMpScreenFormat) {
      if ((manifest.screenSchemaVersion == 2 && json['schemaVersion'] != 2) ||
          (json.containsKey('routes') && screenId != manifest.entry)) {
        throw const FormatException(
          'Mp screen schema or route registry does not match the manifest.',
        );
      }
      const MpScreenValidator().validate(
        json,
        expectedScreenId: screenId,
        appId: manifest.id,
        version: manifest.version,
        resources: manifest.allowsEntryScreenStaleCache ? resources : null,
      );
    }
  }

  void _validateManifestForHost({
    required MiniProgramManifest manifest,
    required String sdkVersion,
    required CapabilityRegistry capabilityRegistry,
    required FeatureFlagEvaluator featureFlagEvaluator,
    required SdkLogger logger,
  }) {
    final denied = compatibility.denied(manifest.id, manifest.version);
    if (denied != null) throw MiniProgramLoadException(denied);
    if (manifest.usesMpScreenFormat &&
        !MpRuntime.schemas.contains(manifest.screenSchemaVersion)) {
      throw const MiniProgramLoadException(
        MiniProgramFailure(
          errorCode: 'unsupported_schema',
          message: 'Unsupported screen schema.',
        ),
      );
    }
    final versionFailure = versionValidator.validate(
      manifest: manifest,
      sdkVersion: sdkVersion,
    );
    if (versionFailure != null) {
      logger.warn(
        'Manifest rejected by SDK version validation.',
        context: <String, Object?>{
          'miniProgramId': manifest.id,
          'sdkVersionRange': manifest.sdkVersionRange.value,
          'hostSdkVersion': sdkVersion,
        },
      );
      throw MiniProgramLoadException(versionFailure);
    }

    final missingCapabilities = capabilityRegistry.missingCapabilities(
      manifest.requiredCapabilities,
    );
    if (missingCapabilities.isNotEmpty) {
      final missingWireValues = missingCapabilities.toList()..sort();

      logger.warn(
        'Manifest rejected because required capabilities are missing.',
        context: <String, Object?>{
          'miniProgramId': manifest.id,
          'missingCapabilities': missingWireValues.join(', '),
        },
      );
      throw MiniProgramLoadException(
        MiniProgramFailure(
          errorCode: MiniProgramErrorCodes.unsupportedCapability,
          message:
              'Host app does not support required capabilities: ${missingWireValues.join(', ')}.',
          fallback: manifest.fallback,
          details: <String, dynamic>{
            'miniProgramId': manifest.id,
            'missingCapabilities': missingWireValues,
          },
        ),
      );
    }

    final disabledFlags =
        manifest.featureFlags
            .where((flag) => !featureFlagEvaluator.isEnabled(flag))
            .toList()
          ..sort();
    if (disabledFlags.isNotEmpty) {
      logger.warn(
        'Manifest rejected because required feature flags are disabled.',
        context: <String, Object?>{
          'miniProgramId': manifest.id,
          'disabledFeatureFlags': disabledFlags.join(', '),
        },
      );
      throw MiniProgramLoadException(
        MiniProgramFailure(
          errorCode: 'feature_disabled',
          message:
              'Required feature flags are disabled: ${disabledFlags.join(', ')}.',
          fallback: manifest.fallback,
          details: <String, dynamic>{
            'miniProgramId': manifest.id,
            'disabledFeatureFlags': disabledFlags,
          },
        ),
      );
    }
  }
}
