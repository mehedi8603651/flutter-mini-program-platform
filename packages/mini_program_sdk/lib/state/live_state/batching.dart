part of '../mp_state.dart';

void _batchStoreUpdates(MpStore store, void Function() updates) {
  store._ensureActive();
  final checkpoint = _BatchCheckpoint(
    // Nested maps are copied on the write path. Unchanged data stays shared.
    values: Map.of(store._values),
    resetGeneration: store.resetGeneration,
    pendingPaths: Set<String>.from(store._pendingChangedPaths),
  );
  store._batchDepth += 1;
  final Set<String> changedPaths;
  try {
    updates();
    if (store._batchDepth > 1) {
      return;
    }
    changedPaths = Set<String>.from(store._pendingChangedPaths);
    final metrics = Map.of(store._branchMetrics);
    for (final key
        in changedPaths.map((path) => path.split('.').first).toSet()) {
      if (store._values.containsKey(key)) {
        metrics[key] = _measureBranch(key, store._values[key]);
      } else {
        metrics.remove(key);
      }
    }
    _validateMetrics(metrics, store._policy);
    store._branchMetrics
      ..clear()
      ..addAll(metrics);
    store._pendingChangedPaths.clear();
  } catch (_) {
    _restoreStoreCheckpoint(store, checkpoint);
    rethrow;
  } finally {
    store._batchDepth -= 1;
  }
  _notifyStoreChangedPaths(store, changedPaths);
}

void _applySingleStoreChange(
  MpStore store,
  String changedKey,
  void Function() update,
) {
  final topLevelKey = changedKey.split('.').first;
  final hadBranch = store._values.containsKey(topLevelKey);
  final previousBranch = store._values[topLevelKey];
  final previousMetrics = store._branchMetrics[topLevelKey];
  try {
    update();
    final nextMetrics = Map<String, _StateBranchMetrics>.from(
      store._branchMetrics,
    );
    if (store._values.containsKey(topLevelKey)) {
      nextMetrics[topLevelKey] = _measureBranch(
        topLevelKey,
        store._values[topLevelKey],
      );
    } else {
      nextMetrics.remove(topLevelKey);
    }
    _validateMetrics(nextMetrics, store._policy);
    store._branchMetrics
      ..clear()
      ..addAll(nextMetrics);
  } catch (_) {
    if (hadBranch) {
      store._values[topLevelKey] = previousBranch;
    } else {
      store._values.remove(topLevelKey);
    }
    if (previousMetrics == null) {
      store._branchMetrics.remove(topLevelKey);
    } else {
      store._branchMetrics[topLevelKey] = previousMetrics;
    }
    rethrow;
  }
  _notifyStoreChangedPaths(store, <String>{changedKey});
}

void _notifyStoreChangedPaths(MpStore store, Set<String> changedPaths) {
  if (changedPaths.isEmpty) {
    return;
  }
  store._revision++;
  final observer = store.onDiagnostics;
  if (observer != null) {
    final metrics = store._branchMetrics.values;
    final snapshot = MpStateDiagnostics._(
      store._revision,
      changedPaths.length,
      metrics.fold<int>(0, (n, m) => n + m.entries),
      metrics.isEmpty ? 2 : metrics.fold<int>(1, (n, m) => n + 1 + m.pairBytes),
    );
    try {
      observer(snapshot);
    } catch (_) {
      /* Observers cannot abort a commit. */
    }
  }
  // Listeners can subscribe to other paths while being notified.
  final watchers = store._watchers.entries
      .where(
        (entry) => changedPaths.any((key) => _pathsRelated(entry.key, key)),
      )
      .toList(growable: false);
  for (final entry in watchers) {
    entry.value.target?.value = _cloneStateValue(
      _readStatePath(store._values, entry.key),
    );
  }
}

void _restoreStoreCheckpoint(MpStore store, _BatchCheckpoint checkpoint) {
  store._resetGeneration = checkpoint.resetGeneration;
  store._values
    ..clear()
    ..addAll(checkpoint.values);
  store._pendingChangedPaths
    ..clear()
    ..addAll(checkpoint.pendingPaths);
}
