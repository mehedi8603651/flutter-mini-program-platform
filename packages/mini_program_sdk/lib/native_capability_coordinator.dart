/// Providers that launch their own foreground Activity retain the request
/// during an OS pause. Hiding or replacing the host surface still cancels it.
abstract interface class MiniProgramDelegatedActivity {}

enum MiniProgramNativeResource { camera, microphone }

/// A grant belongs to one operation, even if the same app reopens immediately.
final class MiniProgramNativeLease {
  MiniProgramNativeLease._(this._coordinator, this.resource, this.appId);
  final MiniProgramNativeCapabilityCoordinator _coordinator;
  final MiniProgramNativeResource resource;
  final String appId;

  bool get active => identical(_coordinator._owners[resource], this);

  void release() {
    if (active) _coordinator._owners.remove(resource);
  }
}

/// Shared by all host widgets in this Dart isolate. Native bridges must also
/// arbitrate hardware across separate Flutter engines.
final class MiniProgramNativeCapabilityCoordinator {
  static final shared = MiniProgramNativeCapabilityCoordinator();
  final _owners = <MiniProgramNativeResource, MiniProgramNativeLease>{};
  final _players = <Object, Future<void> Function()>{};

  MiniProgramNativeLease? reserve(
    MiniProgramNativeResource resource,
    String appId,
  ) {
    if (_owners.containsKey(resource)) return null;
    return _owners[resource] = MiniProgramNativeLease._(this, resource, appId);
  }

  String? ownerOf(MiniProgramNativeResource resource) =>
      _owners[resource]?.appId;

  bool get recording =>
      _owners.containsKey(MiniProgramNativeResource.microphone);

  void registerPlayback(Object owner, Future<void> Function() pause) {
    _players[owner] = pause;
  }

  void unregisterPlayback(Object owner) => _players.remove(owner);

  bool get hasPlayers => _players.isNotEmpty;

  Future<void> pauseForRecording() => Future.wait(
    _players.values.toList().map((pause) => pause()),
  ).timeout(const Duration(seconds: 3));
}
