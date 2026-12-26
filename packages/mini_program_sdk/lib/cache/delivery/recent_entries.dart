/// Bounded hot entries. A miss falls through to disk in persistent stores.
class RecentEntries<T extends Object> {
  RecentEntries(this.limit) {
    if (limit < 1) throw ArgumentError.value(limit, 'limit');
  }
  final int limit;
  final _items = <String, T>{};
  T? operator [](String key) {
    final value = _items.remove(key);
    if (value != null) _items[key] = value;
    return value;
  }

  void operator []=(String key, T value) {
    _items.remove(key);
    _items[key] = value;
    if (_items.length > limit) _items.remove(_items.keys.first);
  }

  void remove(String key) => _items.remove(key);
  void clear() => _items.clear();
}
