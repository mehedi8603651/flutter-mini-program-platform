part of '../manifest_loader.dart';

extension _PublisherBackendContractLoading on ManifestLoader {
  Future<(MiniProgramPublisherBackendContract?, bool)>
  _loadPublisherBackendContract({
    required String miniProgramId,
    required MiniProgramManifest manifest,
    required MiniProgramSource source,
    required SdkLogger logger,
  }) async {
    if (source is! MiniProgramPublisherBackendContractSource) {
      return (null, false);
    }
    try {
      final contract = await _once(
        source,
        ('contract', miniProgramId, manifest.version),
        () => (source as MiniProgramPublisherBackendContractSource)
            .loadPublisherBackendContract(
              miniProgramId: miniProgramId,
              version: manifest.version,
            ),
      );
      if (contract != null && contract.appId != miniProgramId) {
        throw MiniProgramSourceException(
          message:
              'Publisher API contract appId "${contract.appId}" does not '
              'match "$miniProgramId".',
          errorCode: MiniProgramPublisherBackendErrorCodes.invalidContract,
        );
      }
      final contracts = _contracts[source] ??= {};
      contracts.removeWhere((k, v) => k.$1 == miniProgramId);
      if (manifest.cachePolicy.manifest.mode ==
              MiniProgramCacheMode.cacheFirst &&
          manifest.cachePolicy.entryScreen.mode ==
              MiniProgramCacheMode.cacheFirst) {
        if (contracts.length >= 32) {
          contracts.remove(contracts.keys.first);
        }
        contracts[(miniProgramId, manifest.version)] = contract;
      }
      return (contract, false);
    } on MiniProgramSourceException catch (error, stackTrace) {
      if (error.errorCode == MiniProgramErrorCodes.backendUnreachable ||
          error.errorCode == MiniProgramErrorCodes.backendTimeout) {
        logger.warn(
          'Publisher API contract could not be loaded; runtime API access '
          'will remain unavailable for this load.',
          context: <String, Object?>{
            'miniProgramId': miniProgramId,
            'version': manifest.version,
            'errorCode': error.errorCode,
          },
        );
        return (null, true);
      }
      throw MiniProgramLoadException(
        MiniProgramFailure(
          errorCode: error.errorCode,
          message: error.message,
          fallback: manifest.fallback,
          cause: error,
          stackTrace: stackTrace,
          details: <String, dynamic>{
            'miniProgramId': miniProgramId,
            'version': manifest.version,
            ...error.details,
          },
        ),
      );
    } catch (error, stackTrace) {
      throw MiniProgramLoadException(
        MiniProgramFailure(
          errorCode: MiniProgramPublisherBackendErrorCodes.invalidContract,
          message: 'Failed to load the Publisher API contract.',
          fallback: manifest.fallback,
          cause: error,
          stackTrace: stackTrace,
          details: <String, dynamic>{
            'miniProgramId': miniProgramId,
            'version': manifest.version,
          },
        ),
      );
    }
  }
}
