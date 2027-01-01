import 'performance/resources.dart';
import 'compatibility_policy.dart';

/// Host limits for public static UI delivery. Publisher rules can further restrict reuse.
class MiniProgramLaunchPolicy {
  const MiniProgramLaunchPolicy({
    this.compatibility = const MiniProgramCompatibilityPolicy(),
    this.cacheFirst = true,
    this.prefetchLimit = 3,
    this.smallProgramScreenLimit = 0,
    this.immutableScreens = false,
    this.prefetchOnNavigation = false,
    this.prefetchConcurrency = 2,
    this.priorityRoutes = const [],
    this.onMetric,
    this.resources,
    this.onLifecycle,
    this.trackFrames = false,
  });
  final MiniProgramResources? resources;
  final void Function(MiniProgramLifecycle state)? onLifecycle;
  final bool trackFrames;
  final bool cacheFirst;
  final MiniProgramCompatibilityPolicy compatibility;

  /// Opt in to warming all eligible routes in small registries (at most 12).
  /// Set prefetchLimit to zero to disable all speculative loads.
  final int smallProgramScreenLimit;

  /// Only for hosts that never replace a published screen within a version.
  final bool immutableScreens;

  /// Advance the window in registry order after a successful forward visit.
  final bool prefetchOnNavigation;
  final int prefetchLimit, prefetchConcurrency;
  final List<String> priorityRoutes;
  final void Function(String event, Duration elapsed)? onMetric;
}
