part of '../../mini_program_auth.dart';

Future<MiniProgramAuthResult> _refreshAuthSession(
  MiniProgramAuthController controller, {
  required String miniProgramId,
  required MiniProgramBackendConnector connector,
  required int generation,
}) async {
  final appId = miniProgramId.trim();
  final current =
      controller._sessions[appId] ??
      await controller._storage(appId, () => controller._store.read(appId));
  if (controller._generation(appId) != generation) {
    return controller._superseded(appId);
  }
  if (current == null) {
    final snapshot = const MiniProgramAuthSnapshot.signedOut();
    controller._setSnapshot(appId, snapshot);
    return MiniProgramAuthResult(success: false, snapshot: snapshot);
  }

  controller._setSnapshot(
    appId,
    MiniProgramAuthSnapshot(
      status: MiniProgramAuthStatus.refreshing,
      user: current.user,
      expiresAtUtc: current.expiresAtUtc,
    ),
  );
  late final MiniProgramBackendResult result;
  try {
    result = await connector.call(
      MiniProgramBackendRequest(
        miniProgramId: appId,
        endpoint: controller.paths.refresh,
        method: 'POST',
        body: <String, dynamic>{'refreshToken': current.refreshToken},
      ),
    );
  } on Exception {
    if (controller._generation(appId) != generation) {
      return controller._superseded(appId);
    }
    return _refreshUnavailable(controller, appId);
  }
  if (controller._generation(appId) != generation) {
    return controller._superseded(appId);
  }
  if (result.isFailure) {
    if (result.statusCode != 401) {
      return _refreshUnavailable(controller, appId, result);
    }
    controller._sessions.remove(appId);
    _invalidateAuthCache(connector, appId);
    await controller._storage(appId, () => controller._store.delete(appId));
    if (controller._generation(appId) != generation) {
      return controller._superseded(appId);
    }
    final snapshot = MiniProgramAuthSnapshot(
      status: MiniProgramAuthStatus.error,
      message: result.message ?? 'Failed to refresh auth session.',
      errorCode: result.errorCode ?? 'auth_refresh_failed',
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
  return _storeBackendAuthSession(
    controller,
    connector: connector,
    appId: appId,
    generation: generation,
    result: result,
  );
}

MiniProgramAuthResult _refreshUnavailable(
  MiniProgramAuthController controller,
  String appId, [
  MiniProgramBackendResult? result,
]) {
  final snapshot = MiniProgramAuthSnapshot(
    status: MiniProgramAuthStatus.temporarilyUnavailable,
    message: 'Session refresh temporarily unavailable.',
    errorCode: result?.errorCode ?? 'auth_refresh_unavailable',
  );
  controller._setSnapshot(appId, snapshot);
  return MiniProgramAuthResult(
    success: false,
    snapshot: snapshot,
    message: snapshot.message,
    errorCode: snapshot.errorCode,
    statusCode: result?.statusCode,
  );
}

Future<MiniProgramAuthResult> _signOutAuthSession(
  MiniProgramAuthController controller, {
  required String miniProgramId,
  required MiniProgramBackendConnector? connector,
}) async {
  final appId = miniProgramId.trim();
  controller._begin(appId);
  _invalidateAuthCache(connector, appId);
  final session = controller._sessions.remove(appId);
  final clearing = controller._storage(appId, () async {
    try {
      return session ??
          (connector == null ? null : await controller._store.read(appId));
    } finally {
      await controller._store.delete(appId);
    }
  });
  const snapshot = MiniProgramAuthSnapshot.signedOut();
  controller._setSnapshot(appId, snapshot);
  final current = await clearing;
  if (connector != null && current != null) {
    try {
      await connector.call(
        MiniProgramBackendRequest(
          miniProgramId: appId,
          endpoint: controller.paths.signOut,
          method: 'POST',
          body: <String, dynamic>{'refreshToken': current.refreshToken},
        ),
      );
    } on Exception {
      // Remote revocation is best effort. Local logout already completed.
    }
  }
  return MiniProgramAuthResult(success: true, snapshot: snapshot);
}
