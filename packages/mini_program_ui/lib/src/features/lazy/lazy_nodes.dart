import '../../core/mp_action.dart';
import '../../core/mp_node.dart';
import 'lazy_node_builders.dart';

/// Authoring helpers for lazy-loading Mp sections.
abstract final class MpLazy {
  /// Loads a section on first mount, with optional cache hydration.
  static MpNode section({
    required String id,
    required MpWidget child,
    List<MpAction> actions = const <MpAction>[],
    MpWidget? placeholder,
    MpWidget? error,
    bool once = true,
    String? statusState,
    String? cacheKey,
    String bucket = 'data',
    String? targetState,
    Duration? ttl,
    bool refreshIfCached = false,
    int retry = 0,
    Duration retryDelay = const Duration(milliseconds: 300),
  }) => buildLazySectionNode(
    id: id,
    child: child.toNode(MpContext.current),
    actions: actions,
    placeholder: placeholder?.toNode(MpContext.current),
    error: error?.toNode(MpContext.current),
    once: once,
    statusState: statusState,
    cacheKey: cacheKey,
    bucket: bucket,
    targetState: targetState,
    ttl: ttl,
    refreshIfCached: refreshIfCached,
    retry: retry,
    retryDelay: retryDelay,
  );

  /// Loads repeated backend data in chunks, with manual load-more support.
  static MpNode chunk({
    required String id,
    required MpWidget itemTemplate,
    String? itemKeyPath,
    required List<MpAction> initialActions,
    required List<MpAction> loadMoreActions,
    required String itemsState,
    String? cursorState,
    String? hasMoreState,
    String? statusState,
    String? cacheKeyPrefix,
    String bucket = 'data',
    MpWidget? placeholder,
    MpWidget? empty,
    MpWidget? error,
    MpWidget? loadingMore,
    MpWidget? loadMore,
    MpWidget? end,
    bool once = true,
    bool refreshIfCached = false,
    Duration? ttl,
    int retry = 0,
    Duration retryDelay = const Duration(milliseconds: 300),
  }) => buildLazyChunkNode(
    id: id,
    itemTemplate: itemTemplate.toNode(MpContext.current),
    itemKeyPath: itemKeyPath,
    initialActions: initialActions,
    loadMoreActions: loadMoreActions,
    itemsState: itemsState,
    cursorState: cursorState,
    hasMoreState: hasMoreState,
    statusState: statusState,
    cacheKeyPrefix: cacheKeyPrefix,
    bucket: bucket,
    placeholder: placeholder?.toNode(MpContext.current),
    empty: empty?.toNode(MpContext.current),
    error: error?.toNode(MpContext.current),
    loadingMore: loadingMore?.toNode(MpContext.current),
    loadMore: loadMore?.toNode(MpContext.current),
    end: end?.toNode(MpContext.current),
    once: once,
    refreshIfCached: refreshIfCached,
    ttl: ttl,
    retry: retry,
    retryDelay: retryDelay,
  );

  /// Triggers a rendered lazy chunk to load the next chunk.
  static MpAction loadMore({required String id}) =>
      buildLazyChunkLoadMoreAction(id: id);
}
