import 'performance/resources.dart';

/// Host limits for public static UI delivery. Publisher rules can further restrict reuse.
class MiniProgramLaunchPolicy {
  const MiniProgramLaunchPolicy({
    this.cacheFirst = true,
    this.prefetchLimit = 3,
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
  final int prefetchLimit, prefetchConcurrency;
  final List<String> priorityRoutes;
  final void Function(String event, Duration elapsed)? onMetric;
}
