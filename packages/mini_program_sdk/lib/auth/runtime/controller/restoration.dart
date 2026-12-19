part of '../../mini_program_auth.dart';

Future<MiniProgramAuthResult> _restoreAuthSession(
  MiniProgramAuthController controller, {
  required String miniProgramId,
  required MiniProgramBackendConnector? connector,
}) async {
  final appId = miniProgramId.trim();
  final pending = controller._refreshes[appId];
  if (pending != null) return pending;
  final generation = controller._begin(appId);
  controller._setSnapshot(
    appId,
    const MiniProgramAuthSnapshot(status: MiniProgramAuthStatus.restoring),
  );
  final stored = await controller._storage(
    appId,
    () => controller._store.read(appId),
  );
  if (controller._generation(appId) != generation) {
    return controller._superseded(appId);
  }
  if (stored == null) {
    controller._sessions.remove(appId);
    final snapshot = const MiniProgramAuthSnapshot.signedOut();
    controller._setSnapshot(appId, snapshot);
    return MiniProgramAuthResult(success: true, snapshot: snapshot);
  }

  controller._sessions[appId] = stored;
  if (!stored.isExpired(nowUtc: controller._clock())) {
    final snapshot = MiniProgramAuthSnapshot.fromSession(stored);
    controller._setSnapshot(appId, snapshot);
    return MiniProgramAuthResult(success: true, snapshot: snapshot);
  }

  if (connector == null) {
    return _refreshUnavailable(controller, appId);
  }

  return controller.refresh(miniProgramId: appId, connector: connector);
}
