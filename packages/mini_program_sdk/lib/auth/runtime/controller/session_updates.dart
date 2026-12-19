part of '../../mini_program_auth.dart';

Future<MiniProgramAuthResult> _storeBackendAuthSession(
  MiniProgramAuthController controller, {
  required String appId,
  required MiniProgramBackendConnector connector,
  required int generation,
  required MiniProgramBackendResult result,
}) async {
  try {
    final session = MiniProgramAuthSession.fromBackendData(
      miniProgramId: appId,
      data: result.data,
      nowUtc: controller._clock(),
    );
    if (session.isExpired(nowUtc: controller._clock(), skew: Duration.zero)) {
      throw const FormatException('Auth session has already expired.');
    }
    await controller._storage(appId, () async {
      if (controller._generation(appId) == generation) {
        await controller._store.write(appId, session);
      }
    });
    if (controller._generation(appId) != generation) {
      return controller._superseded(appId);
    }
    controller._sessions[appId] = session;
    _invalidateAuthCache(connector, appId);
    final snapshot = MiniProgramAuthSnapshot.fromSession(session);
    controller._setSnapshot(appId, snapshot);
    return MiniProgramAuthResult(
      success: true,
      snapshot: snapshot,
      message: result.message,
      statusCode: result.statusCode,
    );
  } on FormatException catch (error) {
    if (controller._generation(appId) != generation) {
      return controller._superseded(appId);
    }
    final snapshot = MiniProgramAuthSnapshot(
      status: MiniProgramAuthStatus.error,
      message: error.message,
      errorCode: 'invalid_auth_response',
    );
    controller._setSnapshot(appId, snapshot);
    return MiniProgramAuthResult(
      success: false,
      snapshot: snapshot,
      message: snapshot.message,
      errorCode: snapshot.errorCode,
      statusCode: result.statusCode,
    );
  }
}

void _invalidateAuthCache(
  MiniProgramBackendConnector? connector,
  String appId,
) {
  if (connector is EndpointRoutingMiniProgramBackendConnector) {
    connector.invalidateCache(appId);
  }
}
