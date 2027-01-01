part of '../manifest_loader.dart';

extension ReleaseSelection on ManifestLoader {
  /// Applies the same gates for discovery, cold launch and older releases.
  Future<MiniProgramManifest> selectRelease({
    required MiniProgramManifest latest,
    required String miniProgramId,
    required MiniProgramSource source,
    required String sdkVersion,
    required CapabilityRegistry capabilityRegistry,
    required FeatureFlagEvaluator featureFlagEvaluator,
    required SdkLogger logger,
    bool allowFallback = true,
  }) async {
    void validate(MiniProgramManifest manifest) {
      _checkIdentity(miniProgramId, manifest);
      _validateManifestForHost(
        manifest: manifest,
        sdkVersion: sdkVersion,
        capabilityRegistry: capabilityRegistry,
        featureFlagEvaluator: featureFlagEvaluator,
        logger: logger,
      );
    }

    const eligible = {
      MiniProgramErrorCodes.unsupportedSdkVersion,
      MiniProgramErrorCodes.unsupportedCapability,
      'unsupported_schema',
      'feature_disabled',
    };
    try {
      validate(latest);
      return latest;
    } on MiniProgramLoadException catch (error) {
      final approved = compatibility.approvedFallbacks[miniProgramId];
      if (!allowFallback ||
          approved == null ||
          approved.isEmpty ||
          source is! MiniProgramReleaseSource ||
          !latest.sdkVersionRange.isValid ||
          !eligible.contains(error.failure.errorCode) ||
          (source is MiniProgramDeliveryContextProvider &&
              (source as MiniProgramDeliveryContextProvider)
                      .deliveryContext
                      ?.pinnedVersion !=
                  null)) {
        rethrow;
      }
      final releases = source as MiniProgramReleaseSource;
      final versions = await releases.loadReleaseVersions(
        miniProgramId,
        latest.version,
      );
      for (final version
          in MpRuntime.olderVersions(versions, latest.version)
              .where(
                (v) =>
                    approved.contains(v) &&
                    compatibility.denied(miniProgramId, v) == null,
              )
              .take(8)) {
        final candidate = await releases.loadReleaseManifest(
          miniProgramId,
          version,
        );
        if (candidate.version != version || candidate.id != miniProgramId) {
          throw const MiniProgramLoadException(
            MiniProgramFailure(
              errorCode: MiniProgramErrorCodes.manifestIdentityMismatch,
              message: 'Release identity mismatch.',
            ),
          );
        }
        try {
          validate(candidate);
        } on MiniProgramLoadException catch (e) {
          if (!eligible.contains(e.failure.errorCode)) rethrow;
          continue;
        }
        logger.info(
          'Using host-approved compatible release.',
          context: {'miniProgramId': miniProgramId, 'version': version},
        );
        return candidate;
      }
      rethrow;
    }
  }
}
