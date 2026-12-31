import 'dart:async';
import 'dart:math' as math;

/// Higher priority work takes the next free slot. Running operations are never
/// preempted, particularly writes and permission-gated operations.
enum MiniProgramPriority {
  interaction,
  screen,
  image,
  data,
  prefetch,
  refresh,
  cleanup,
}

enum MiniProgramLifecycle {
  created,
  loading,
  active,
  background,
  suspended,
  evicted,
  disposed,
}

class MiniProgramTaskCancelled implements Exception {
  const MiniProgramTaskCancelled();
}

typedef MiniProgramMetric = void Function(String event, Duration elapsed);

class _Job {
  _Job(this.app, this.owner, this.priority, this.run, this._cancel);
  final String app;
  final Object? owner;
  final MiniProgramPriority priority;
  final Future<void> Function() run;
  final void Function() _cancel;
  bool _wasCancelled = false;

  void cancel() {
    if (_wasCancelled) return;
    _wasCancelled = true;
    _cancel();
  }
}

typedef _Entry = ({Object value, int bytes, void Function()? evict});

/// Share one instance across launches. Quotas are estimated retained cache
/// bytes, not process RSS. A null session limit keeps hidden pages mounted.
final class MiniProgramResources {
  MiniProgramResources({
    this.maxBytes = 64 * 1024 * 1024,
    this.maxAppBytes = 32 * 1024 * 1024,
    this.maxSuspendedSessions,
    this.concurrency = 6,
    this.maxQueued = 128,
    this.onMetric,
  }) {
    RangeError.checkNotNegative(maxBytes);
    RangeError.checkNotNegative(maxAppBytes);
    if (maxSuspendedSessions != null) {
      RangeError.checkNotNegative(maxSuspendedSessions!);
    }
    RangeError.checkValueInInterval(concurrency, 1, 64);
    RangeError.checkValueInInterval(maxQueued, 1, 4096);
  }
  static final shared = MiniProgramResources();
  final int maxBytes, maxAppBytes, concurrency, maxQueued;
  final int? maxSuspendedSessions;
  final MiniProgramMetric? onMetric;
  final _entries = <(String, Object), _Entry>{};
  final _usage = <String, int>{};
  final _sessions = <Object, void Function()>{};
  final _queue = <_Job>[];
  final _active = <_Job>{};
  final _pending = <(String, Object?, Object, Type), Future<Object?>>{};
  int _bytes = 0, _hits = 0, _misses = 0, _running = 0, _background = 0;
  int get retainedBytes => _bytes;
  int get hits => _hits;
  int get misses => _misses;
  int get running => _running;
  int get queued => _queue.length;
  int get suspended => _sessions.length;
  final _recentApps = <MiniProgramPriority, List<String>>{};

  void metric(String event, [Duration elapsed = Duration.zero]) {
    try {
      onMetric?.call(event, elapsed);
    } catch (_) {
      /* Diagnostics never control execution. */
    }
  }

  Object? lookup(String app, Object key) {
    final id = (app, key);
    final item = _entries.remove(id);
    if (item == null) {
      _misses++;
      return null;
    }
    _hits++;
    _entries[id] = item;
    return item.value;
  }

  void remove(String app, Object key) {
    final item = _entries.remove((app, key));
    if (item == null) return;
    _bytes -= item.bytes;
    final left = _usage[app]! - item.bytes;
    if (left == 0) {
      _usage.remove(app);
    } else {
      _usage[app] = left;
    }
    item.evict?.call();
  }

  bool retain(
    String app,
    Object key,
    Object value,
    int bytes, {
    void Function()? onEvict,
  }) {
    remove(app, key);
    if (bytes <= 0 || bytes > maxBytes || bytes > maxAppBytes) return false;
    while ((_usage[app] ?? 0) + bytes > maxAppBytes) {
      final id = _entries.keys.firstWhere((k) => k.$1 == app);
      remove(app, id.$2);
    }
    while (_bytes + bytes > maxBytes || _entries.length >= 2048) {
      final id = _entries.keys.first;
      remove(id.$1, id.$2);
    }
    _entries[(app, key)] = (value: value, bytes: bytes, evict: onEvict);
    _usage[app] = (_usage[app] ?? 0) + bytes;
    _bytes += bytes;
    return true;
  }

  void suspend(Object token, void Function() evict) {
    final limit = maxSuspendedSessions;
    if (limit == null) return;
    _sessions[token] = evict;
    while (_sessions.length > limit) {
      _sessions.remove(_sessions.keys.first)!();
    }
  }

  void resume(Object token) => _sessions.remove(token);

  void handleMemoryPressure() {
    _cancelWhere(
      (job) => job.priority.index >= MiniProgramPriority.prefetch.index,
    );
    for (final id in _entries.keys.toList()) {
      remove(id.$1, id.$2);
    }
    final evictions = _sessions.values.toList();
    _sessions.clear();
    for (final evict in evictions) {
      evict();
    }
    metric('memoryPressure');
  }

  /// Cancel work owned by a host subtree, including active jobs.
  ///
  /// Active jobs are allowed to finish their cleanup, but their cancellation
  /// callback must release any host-owned operation such as an HTTP client.
  void cancelQueued(Object owner) =>
      _cancelWhere((j) => identical(j.owner, owner));

  void _cancelWhere(bool Function(_Job) predicate) {
    final removed = _queue.where(predicate).toList();
    _queue.removeWhere(predicate);
    for (final job in removed) {
      job.cancel();
    }
    for (final job in _active.where(predicate).toList()) {
      job.cancel();
    }
  }

  /// Only opt in to sharing with a key for idempotent work in the same session.
  /// A timeout ends the caller's wait. Its slot remains occupied until the
  /// underlying operation settles, so a slow source cannot bypass concurrency.
  Future<T> schedule<T>(
    String app,
    Future<T> Function() work, {
    MiniProgramPriority priority = MiniProgramPriority.screen,
    Object? owner,
    Object? key,
    Duration? timeout,
    void Function()? onCancel,
  }) {
    final id = key == null ? null : (app, owner, key, T);
    final existing = _pending[id];
    if (existing != null) return existing as Future<T>;
    if (_queue.length >= maxQueued) {
      final worst = _queue.reduce(
        (a, b) => a.priority.index > b.priority.index ? a : b,
      );
      if (worst.priority.index <= priority.index) {
        return Future<T>.error(const MiniProgramTaskCancelled());
      }
      _queue.remove(worst);
      worst.cancel();
    }
    final done = Completer<T>();
    if (id != null) _pending[id] = done.future;
    void finish() {
      if (id != null) _pending.remove(id);
    }

    final watch = onMetric == null ? null : (Stopwatch()..start());
    Timer? deadline;
    var cancelled = false;
    _queue.add(
      _Job(
        app,
        owner,
        priority,
        () async {
          if (timeout != null) {
            deadline = Timer(timeout, () {
              if (!done.isCompleted) {
                done.completeError(TimeoutException('Task timed out', timeout));
              }
            });
          }
          try {
            final value = await work();
            if (!done.isCompleted) done.complete(value);
          } catch (e, st) {
            if (!done.isCompleted) done.completeError(e, st);
          } finally {
            deadline?.cancel();
            finish();
            if (watch != null) metric('task.${priority.name}', watch.elapsed);
          }
        },
        () {
          if (cancelled) return;
          cancelled = true;
          deadline?.cancel();
          try {
            onCancel?.call();
          } catch (_) {
            /* Cancellation cleanup must not break scheduler bookkeeping. */
          }
          finish();
          done.completeError(const MiniProgramTaskCancelled());
        },
      ),
    );
    _drain();
    return done.future;
  }

  void _drain() {
    while (_running < concurrency && _queue.isNotEmpty) {
      final eligible = <_Job>[];
      for (final job in _queue) {
        if (job.priority.index >= MiniProgramPriority.prefetch.index &&
            _background >= (concurrency + 1) ~/ 2) {
          continue;
        }
        eligible.add(job);
      }
      if (eligible.isEmpty) return;
      final priority = eligible
          .map((job) => job.priority.index)
          .reduce(math.min);
      final candidates = eligible
          .where((job) => job.priority.index == priority)
          .toList(growable: false);
      final recent = _recentApps.putIfAbsent(
        candidates.first.priority,
        () => <String>[],
      );
      if (candidates.every((job) => recent.contains(job.app))) {
        recent.clear();
      }
      final next = candidates.firstWhere(
        (job) => !recent.contains(job.app),
        orElse: () => candidates.first,
      );
      recent.add(next.app);
      if (recent.length > 8) {
        recent.removeAt(0);
      }
      _queue.remove(next);
      final background =
          next.priority.index >= MiniProgramPriority.prefetch.index;
      if (background) {
        _background++;
      }
      _running++;
      _active.add(next);
      unawaited(
        next.run().whenComplete(() {
          _active.remove(next);
          _running--;
          if (background) {
            _background--;
          }
          _drain();
        }),
      );
    }
  }
}
