part of '../mp_state.dart';

/// In-memory state store for one active mini-program host instance.
///
/// Values are intentionally memory-only. Persistent data belongs in a future
/// storage layer, while private data should remain behind publisher APIs.
class MpStore {
  MpStore({
    MiniProgramLiveStatePolicy policy = const MiniProgramLiveStatePolicy(),
  }) : _policy = policy;

  final Map<String, dynamic> _values = <String, dynamic>{};
  final _watchers = <String, WeakReference<_StateWatcher>>{};
  // Active listeners must survive even if callers drop their listenable.
  final _listening = <_StateWatcher>{};
  int _resetGeneration = 0;
  int get resetGeneration => _resetGeneration;
  final Map<String, _StateBranchMetrics> _branchMetrics =
      <String, _StateBranchMetrics>{};
  final Set<String> _pendingChangedPaths = <String>{};
  MiniProgramLiveStatePolicy _policy;
  int _batchDepth = 0;
  bool _disposed = false;
  int _revision = 0;

  /// Optional aggregate-only observer for committed updates.
  void Function(MpStateDiagnostics)? onDiagnostics;

  /// Monotonic accepted-write counter; contains no state values.
  int get revision => _revision;

  MiniProgramLiveStatePolicy get policy => _policy;

  void updatePolicy(MiniProgramLiveStatePolicy policy) {
    _ensureActive();
    if (_batchDepth > 0) {
      throw StateError('Cannot update live-state policy during a batch.');
    }
    _validateMetrics(_branchMetrics, policy);
    _policy = policy;
  }

  /// Creates or replaces [key] with [value].
  void put(String key, Object? value) => set(key, value);

  /// Reads [key] and casts it to [T] when possible.
  T? get<T>(String key) {
    _ensureActive();
    final value = _readStatePath(_values, validateStateKey(key));
    final cloned = _cloneStateValue(value);
    return cloned is T ? cloned : null;
  }

  /// Replaces [key] with [value].
  void set(String key, Object? value) {
    _ensureActive();
    final normalizedKey = validateStateKey(key);
    final normalizedValue = _normalizeStateValue(value);
    if (_batchDepth > 0) {
      _writeStatePath(_values, normalizedKey, normalizedValue);
      _pendingChangedPaths.add(normalizedKey);
      return;
    }
    _applySingleStoreChange(this, normalizedKey, () {
      _writeStatePath(_values, normalizedKey, normalizedValue);
    });
  }

  /// Whether [key] currently exists, including values explicitly set to null.
  bool contains(String key) {
    _ensureActive();
    return _containsStatePath(_values, validateStateKey(key));
  }

  /// Removes [key] if present.
  void remove(String key) {
    _ensureActive();
    final normalizedKey = validateStateKey(key);
    if (!_containsStatePath(_values, normalizedKey)) {
      return;
    }
    if (_batchDepth > 0) {
      _removeStatePath(_values, normalizedKey);
      _pendingChangedPaths.add(normalizedKey);
      return;
    }
    _applySingleStoreChange(this, normalizedKey, () {
      _removeStatePath(_values, normalizedKey);
    });
  }

  /// Clears all state values for the current mini-program instance.
  void clear() {
    _ensureActive();
    _resetGeneration++;
    if (_values.isEmpty) {
      return;
    }
    final changedPaths = _values.keys.toSet();
    _values.clear();
    if (_batchDepth > 0) {
      _pendingChangedPaths.addAll(changedPaths);
      return;
    }
    _branchMetrics.clear();
    _notifyStoreChangedPaths(this, changedPaths);
  }

  /// Applies synchronous updates atomically and coalesces watcher changes.
  void batchUpdates(void Function() updates) {
    _batchStoreUpdates(this, updates);
  }

  /// Watches [key]. The returned listenable only updates for related paths.
  ValueListenable<Object?> watch(String key) {
    _ensureActive();
    final normalizedKey = validateStateKey(key);
    final existing = _watchers[normalizedKey]?.target;
    if (existing != null) return existing;
    if (_watchers.length % 64 == 63) _pruneWatchers();
    final watcher = _StateWatcher(
      _cloneStateValue(_readStatePath(_values, normalizedKey)),
      _listening,
    );
    _watchers[normalizedKey] = WeakReference(watcher);
    return watcher;
  }

  /// Returns a defensive copy of the state namespace for binding resolution.
  Map<String, dynamic> toBindingData() {
    _ensureActive();
    return Map<String, dynamic>.from(_cloneStateValue(_values) as Map);
  }

  /// Releases watcher resources.
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    for (final watcher in _watchers.values) {
      watcher.target?.dispose();
    }
    onDiagnostics = null;
    _watchers.clear();
    _listening.clear();
    _values.clear();
    _branchMetrics.clear();
    _pendingChangedPaths.clear();
  }

  void _pruneWatchers() =>
      _watchers.removeWhere((_, ref) => ref.target == null);

  void _ensureActive() {
    if (_disposed) {
      throw StateError('MpStore has been disposed.');
    }
  }
}

class _StateWatcher extends ValueNotifier<Object?> {
  _StateWatcher(super.value, this._listening);
  final Set<_StateWatcher> _listening;

  @override
  void addListener(VoidCallback listener) {
    super.addListener(listener);
    _listening.add(this);
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (!hasListeners) _listening.remove(this);
  }
}

/// Immutable counters only. No state keys or values cross this boundary.
final class MpStateDiagnostics {
  const MpStateDiagnostics._(
    this.revision,
    this.changedPaths,
    this.entries,
    this.bytes,
  );
  final int revision, changedPaths, entries, bytes;
  @override
  String toString() =>
      'revision=$revision changes=$changedPaths entries=$entries bytes=$bytes';
}
