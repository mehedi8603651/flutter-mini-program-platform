part of '../../mp_screen_renderer.dart';

abstract final class _MpRealtimeActionHandler {
  static Future<HostActionResult> run(
    BuildContext context,
    MiniProgramSdkScope scope,
    String type,
    Map<String, dynamic> props,
  ) async {
    final owner = _NativeActionOwner(context, scope, type);
    if (!scope.isForeground || !owner.current) return owner.cancelled;
    final manager = scope.realtimeManager;
    if (manager == null ||
        manager.appId != scope.miniProgramId ||
        !identical(manager.state, scope.stateManager) ||
        !scope.capabilityRegistry.supports(CapabilityIds.realtime)) {
      return HostActionResult.failed(
        actionName: type,
        errorCode: MiniProgramErrorCodes.realtimeNotAccepted,
        message: 'Realtime access is not accepted for this mini-program.',
      );
    }
    try {
      await manager.run(type, props);
      if (!owner.current) return owner.cancelled;
      return HostActionResult.success(actionName: type);
    } on MiniProgramRealtimeException catch (error) {
      if (!owner.current ||
          error.code == MiniProgramErrorCodes.realtimeCancelled) {
        return owner.cancelled;
      }
      return HostActionResult.failed(
        actionName: type,
        errorCode: error.code,
        message: 'The realtime operation could not be completed.',
      );
    }
  }
}
