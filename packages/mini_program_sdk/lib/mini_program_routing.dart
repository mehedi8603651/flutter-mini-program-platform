import 'package:flutter/foundation.dart';

/// Host-owned, opt-in navigation surface. The host approves each canonical
/// internal location, including a route read from restoration storage.
@immutable
class MiniProgramRoutingPolicy {
  const MiniProgramRoutingPolicy({
    required this.allowLocation,
    this.initialLocation,
    this.locationRequests,
    this.restorableRoutes = const {},
    this.readLocation,
    this.saveLocation,
    this.onRouteChanged,
  });
  final bool Function(String appId, String location) allowLocation;
  final String? initialLocation;
  final ValueListenable<String?>? locationRequests;

  /// Maps route names to the path/query keys the host permits to persist.
  /// Authors must independently mark both the route and these parameters safe.
  final Map<String, Set<String>> restorableRoutes;
  final String? Function(String key)? readLocation;
  final void Function(String key, String? location)? saveLocation;

  /// Reports names only. This avoids leaking query parameters to logs.
  final void Function(String appId, String name)? onRouteChanged;
}
