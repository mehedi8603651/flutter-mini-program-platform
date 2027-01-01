enum MiniProgramNativeResource { camera }

/// App-scoped, synchronous ownership for native resources shared by providers.
class MiniProgramNativeCapabilityCoordinator {
  final Map<MiniProgramNativeResource, String> _owners = {};

  bool acquire(MiniProgramNativeResource resource, String appId) {
    final owner = _owners[resource];
    if (owner != null) return false;
    _owners[resource] = appId;
    return true;
  }

  void release(MiniProgramNativeResource resource, String appId) {
    if (_owners[resource] == appId) _owners.remove(resource);
  }

  String? ownerOf(MiniProgramNativeResource resource) => _owners[resource];
  void clear() => _owners.clear();
}
