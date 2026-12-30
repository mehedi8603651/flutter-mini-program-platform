/// Bounded hot entries. A miss falls through to disk in persistent stores.
class RecentEntries<T extends Object> {
  RecentEntries(
    this.limit, {
    this.maxBytes = 8 * 1024 * 1024,
    int Function(T value)? bytesOf,
  }) : _bytesOf = bytesOf ?? _defaultBytes {
    if (limit < 1) throw ArgumentError.value(limit, 'limit');
    if (maxBytes < 1) throw ArgumentError.value(maxBytes, 'maxBytes');
  }
  final int limit;
  final int maxBytes;
  final int Function(T value) _bytesOf;
  final _items = <String, T>{};
  final _sizes = <String, int>{};
  int _retainedBytes = 0;

  int get retainedBytes => _retainedBytes;

  static int _defaultBytes(Object value) => value.toString().length * 2 + 128;

  T? operator [](String key) {
    final value = _items.remove(key);
    if (value != null) _items[key] = value;
    return value;
  }

  void operator []=(String key, T value) {
    final measured = _bytesOf(value);
    if (measured > maxBytes) return;
    final oldSize = _sizes.remove(key);
    if (oldSize != null) _retainedBytes -= oldSize;
    _items.remove(key);
    final size = measured.clamp(1, maxBytes);
    if (size == maxBytes) {
      _items.clear();
      _sizes.clear();
      _retainedBytes = 0;
    }
    while (_items.isNotEmpty &&
        (_items.length >= limit || _retainedBytes + size > maxBytes)) {
      final oldest = _items.keys.first;
      _items.remove(oldest);
      _retainedBytes -= _sizes.remove(oldest)!;
    }
    _items[key] = value;
    _sizes[key] = size;
    _retainedBytes += size;
  }

  void remove(String key) {
    _items.remove(key);
    final size = _sizes.remove(key);
    if (size != null) _retainedBytes -= size;
  }

  void clear() {
    _items.clear();
    _sizes.clear();
    _retainedBytes = 0;
  }
}
