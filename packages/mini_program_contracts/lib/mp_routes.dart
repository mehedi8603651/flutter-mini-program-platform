import 'dart:convert';

/// Shared validated route metadata. External locations never become network paths.
final class MpRouteRegistry {
  MpRouteRegistry._(this.initialRoute, this.entries, this.branches);
  final String initialRoute;
  final List<Map<String, dynamic>> entries;
  final List<Map<String, dynamic>> branches;
  static const events = {
    'onEnter',
    'onLeave',
    'onPause',
    'onResume',
    'onResult',
    'onDispose',
  };
  static final _id = RegExp(r'^[a-zA-Z][a-zA-Z0-9_]{0,63}$');
  static final _segment = RegExp(r'^[a-zA-Z0-9_-]+$');
  static Never _bad(String message) =>
      throw FormatException('Mp routes: $message');
  static Map<String, dynamic> _map(
    Object? o,
    String label, [
    Set<String>? keys,
  ]) {
    if (o is! Map || o.keys.any((k) => k is! String)) {
      _bad('Expected object at $label.');
    }
    final m = Map<String, dynamic>.from(o);
    if (keys != null && !keys.containsAll(m.keys)) {
      _bad('Unknown field at $label: ${m.keys.toSet().difference(keys)}.');
    }
    return m;
  }

  static String _string(Object? o, String label) {
    if (o is! String || o.trim().isEmpty || o.length > 2048) {
      _bad('Invalid $label.');
    }
    return o;
  }

  static String _identifier(Object? o, String label) {
    final id = _string(o, label);
    if (!_id.hasMatch(id)) _bad('Invalid $label "$id".');
    return id;
  }

  static List<Map<String, dynamic>> _array(
    Object? raw,
    String label,
    int max,
    Set<String> fields,
  ) {
    if (raw is! List || raw.length > max) {
      _bad('Expected $label list of at most $max.');
    }
    return [
      for (var i = 0; i < raw.length; i++) _map(raw[i], '$label[$i]', fields),
    ];
  }

  factory MpRouteRegistry.fromJson(Map<String, dynamic> json) {
    _map(json, 'registry', {'initialRoute', 'entries', 'branches'});
    final entries = _array(json['entries'], 'entries', 256, {
      'name',
      'path',
      'screenId',
      'parameters',
      'results',
      'guard',
      'onExit',
      'branch',
      'parent',
      'restorable',
      'transition',
      ...events,
    });
    final branches = _array(json['branches'] ?? const [], 'branches', 12, {
      'name',
      'initialRoute',
      'preserveOnReselect',
    });
    final registry = MpRouteRegistry._(
      _string(json['initialRoute'], 'initialRoute'),
      entries,
      branches,
    );
    final branchNames = <String>{};
    for (final branch in branches) {
      if (!branchNames.add(_identifier(branch['name'], 'branch.name'))) {
        _bad('Duplicate branch.');
      }
      if (branch.containsKey('preserveOnReselect') &&
          branch['preserveOnReselect'] is! bool) {
        _bad('Invalid preserveOnReselect.');
      }
    }
    final names = <String>{}, screens = <String>{};
    final paths = <List<String>>[];
    for (final route in entries) {
      final name = _identifier(route['name'], 'name');
      final screen = _string(route['screenId'], 'screenId');
      if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(screen) ||
          !names.add(name) ||
          !screens.add(screen)) {
        _bad('Invalid or duplicate route $name / $screen.');
      }
      if (route.containsKey('branch') &&
          !branchNames.contains(route['branch'])) {
        _bad('$name references an unknown branch.');
      }
      if (route.containsKey('restorable') && route['restorable'] is! bool) {
        _bad('Invalid restorable at $name.');
      }
      final path = _string(route['path'], '$name.path');
      if (!path.startsWith('/') || path.length > 512) {
        _bad('Invalid path $path.');
      }
      final parts = _parts(path);
      final keys = <String>{};
      for (final part in parts) {
        if (part.startsWith(':')) {
          if (!keys.add(_identifier(part.substring(1), 'path key'))) {
            _bad('Duplicate parameter in $path.');
          }
        } else if (!_segment.hasMatch(part)) {
          _bad('Invalid segment in $path.');
        }
      }
      for (final pattern in paths) {
        if (pattern.length == parts.length &&
            pattern.asMap().entries.every(
              (p) =>
                  p.value == parts[p.key] ||
                  p.value.startsWith(':') ||
                  parts[p.key].startsWith(':'),
            )) {
          _bad('Ambiguous path $path.');
        }
      }
      paths.add(parts);
      for (final field in ['parameters', 'results']) {
        final schema = _map(route[field] ?? const {}, '$name.$field');
        for (final e in schema.entries) {
          _identifier(e.key, 'parameter key');
          final spec = _map(e.value, '$name.${e.key}', {
            'type',
            'values',
            'required',
            'default',
            'safe',
          });
          if (!const {
            'string',
            'integer',
            'double',
            'boolean',
            'enum',
          }.contains(spec['type'])) {
            _bad('Invalid type for ${e.key}.');
          }
          for (final k in ['required', 'safe']) {
            if (spec.containsKey(k) && spec[k] is! bool) {
              _bad('Invalid $k for ${e.key}.');
            }
          }
          if (spec['type'] == 'enum') {
            final values = spec['values'];
            if (values is! List ||
                values.isEmpty ||
                values.any((x) => x is! String)) {
              _bad('Invalid enum ${e.key}.');
            }
          }
          if (spec.containsKey('default')) _value(e.key, spec, spec['default']);
        }
      }
      if (route.containsKey('guard')) {
        final guard = _map(route['guard'], '$name.guard', {
          'kind',
          'key',
          'redirect',
          'resumeAfterLogin',
        });
        final kind = guard['kind'];
        if (!const {
          'guest',
          'authenticated',
          'state',
          'capability',
          'featureFlag',
          'onboarding',
        }.contains(kind)) {
          _bad('Invalid guard at $name.');
        }
        if (kind != 'guest' && kind != 'authenticated') {
          _string(guard['key'], 'guard.key');
        }
        if (guard.containsKey('resumeAfterLogin') &&
            guard['resumeAfterLogin'] is! bool) {
          _bad('Invalid resumeAfterLogin.');
        }
        _string(guard['redirect'], 'guard.redirect');
      }
      if (route.containsKey('onExit')) {
        final g = _map(route['onExit'], '$name.onExit', {
          'condition',
          'title',
          'message',
        });
        if (!RegExp(
          r'^\{\{(?:state|local)\.[a-zA-Z0-9_.]+\}\}$',
        ).hasMatch(_string(g['condition'], 'condition'))) {
          _bad('Invalid exit condition.');
        }
        _string(g['title'], 'title');
        _string(g['message'], 'message');
      }
      if (route.containsKey('transition')) {
        final t = _map(route['transition'], '$name.transition', {
          'type',
          'durationMs',
          'curve',
        });
        final duration = t['durationMs'];
        if (!const {
              'none',
              'fade',
              'slideLeft',
              'slideRight',
              'slideUp',
              'slideDown',
              'scale',
              'fadeScale',
            }.contains(t['type']) ||
            duration is! int ||
            duration < 0 ||
            duration > 2000 ||
            !const {
              'linear',
              'easeIn',
              'easeOut',
              'easeInOut',
              'easeOutCubic',
              'easeInCubic',
            }.contains(t['curve'])) {
          _bad('Invalid transition at $name.');
        }
      }
      for (final event in events.where(route.containsKey)) {
        final action = _map(route[event], '$name.$event', {'type', 'props'});
        final type = _string(action['type'], 'action.type');
        if (event == 'onDispose' && type != 'state.remove') {
          _bad('Only state.remove may run during disposal.');
        }
        if (!type.startsWith('state.') &&
            !const {
              'backend.query',
              'backend.call',
              'backend.loadMore',
              'cache.read',
              'cache.write',
              'cache.remove',
              'cache.clear',
            }.contains(type)) {
          _bad('Unsupported lifecycle action "$type" at $name.$event.');
        }
        _map(action['props'], 'action.props');
      }
    }
    final entry = registry.entry;
    if (entry.containsKey('guard') || entry.containsKey('parent')) {
      _bad('The entry must be an unguarded root.');
    }
    for (final branch in branches) {
      final target = registry.resolve(
        _string(branch['initialRoute'], 'branch.initialRoute'),
      );
      if (target['branch'] != branch['name'] ||
          registry.byName(target['name']).containsKey('parent')) {
        _bad('Invalid branch root.');
      }
    }
    for (final route in entries) {
      for (final edge in ['parent', 'guard']) {
        var current = route;
        final seen = <String>{};
        while (current.containsKey(edge)) {
          if (!seen.add(current['name']) || seen.length > 8) {
            _bad('$edge cycle or depth exceeded at ${route['name']}.');
          }
          if (edge == 'parent') {
            current = registry.byName(_identifier(current[edge], 'parent'));
            if (current['branch'] != route['branch']) {
              _bad('Parent crosses branches.');
            }
          } else {
            current = registry.byName(
              registry.resolve(current['guard']['redirect'])['name'],
            );
          }
        }
      }
    }
    return registry;
  }

  Map<String, dynamic> get entry => byName(resolve(initialRoute)['name']);
  Map<String, dynamic> byName(String name) => entries.firstWhere(
    (e) => e['name'] == name,
    orElse: () => _bad('Unknown route "$name".'),
  );
  Map<String, dynamic> byScreen(String screenId) => entries.firstWhere(
    (e) => e['screenId'] == screenId,
    orElse: () => _bad('Unknown screen "$screenId".'),
  );
  Map<String, dynamic> branch(String name) => branches.firstWhere(
    (e) => e['name'] == name,
    orElse: () => _bad('Unknown branch "$name".'),
  );
  static List<String> _parts(String path) =>
      path == '/' ? [] : path.substring(1).split('/');
  static Set<String> _keys(Map<String, dynamic> route) => {
    for (final part in _parts(route['path']))
      if (part.startsWith(':')) part.substring(1),
  };
  static Object _value(
    String key,
    Map<String, dynamic> spec,
    Object? raw, {
    bool build = false,
  }) {
    if (build && raw is String && RegExp(r'^\{\{[^{}]+\}\}$').hasMatch(raw)) {
      return raw;
    }
    final value = switch (spec['type']) {
      'integer' =>
        raw is int
            ? raw
            : raw is String
            ? int.tryParse(raw, radix: 10)
            : null,
      'double' =>
        raw is num
            ? raw.toDouble()
            : raw is String
            ? double.tryParse(raw)
            : null,
      'boolean' =>
        raw is bool
            ? raw
            : raw == 'true'
            ? true
            : raw == 'false'
            ? false
            : null,
      'enum' =>
        raw is String && (spec['values'] as List).contains(raw) ? raw : null,
      _ => raw is String ? raw : null,
    };
    if (value == null ||
        (value is num && !value.isFinite) ||
        (value is String && value.length > 2048)) {
      _bad('Expected ${spec['type']} for "$key".');
    }
    return value;
  }

  static Map<String, dynamic> _typed(
    Map<String, dynamic> schema,
    Map<String, dynamic> given, {
    bool build = false,
  }) {
    final out = <String, dynamic>{};
    for (final key in given.keys) {
      if (!schema.containsKey(key)) _bad('Unknown parameter "$key".');
    }
    for (final key in schema.keys) {
      final spec = _map(schema[key], key);
      if (given.containsKey(key) || spec.containsKey('default')) {
        out[key] = _value(
          key,
          spec,
          given.containsKey(key) ? given[key] : spec['default'],
          build: build,
        );
      } else if (spec['required'] == true) {
        _bad('Missing parameter "$key".');
      }
    }
    return out;
  }

  Map<String, dynamic> result(
    String screenId,
    Map<String, dynamic> raw, {
    bool build = false,
  }) {
    final schema = byScreen(screenId)['results'];
    return schema == null
        ? raw
        : _typed(_map(schema, 'results'), raw, build: build);
  }

  /// Resolve an internal absolute path. Reject noncanonical/traversal segments.
  Map<String, dynamic> resolve(
    String location, {
    Map<String, dynamic> extra = const {},
  }) {
    if (!location.startsWith('/') ||
        location.contains('//') ||
        location.contains('#') ||
        location.length > 2048) {
      _bad('Invalid internal location.');
    }
    final path = location.split('?').first;
    final parts = _parts(path).map(Uri.decodeComponent).toList();
    for (final part in parts) {
      _safeSegment(part);
    }
    final query = Uri.parse(location).queryParametersAll;
    if (query.values.any((v) => v.length != 1)) {
      _bad('Duplicate query parameter.');
    }
    for (final route in entries) {
      final pattern = _parts(route['path']);
      if (pattern.length != parts.length) continue;
      final params = <String, dynamic>{};
      var match = true;
      for (var i = 0; i < parts.length; i++) {
        if (pattern[i].startsWith(':')) {
          params[pattern[i].substring(1)] = parts[i];
        } else if (pattern[i] != parts[i]) {
          match = false;
          break;
        }
      }
      if (match) {
        return named(
          route['name'],
          path: params,
          query: {for (final e in query.entries) e.key: e.value.single},
          extra: extra,
        );
      }
    }
    _bad('Unknown internal location.');
  }

  static void _safeSegment(String value) {
    if (value.isEmpty ||
        value == '.' ||
        value == '..' ||
        value.contains(RegExp(r'[\\/\x00-\x1F]'))) {
      _bad('Invalid path segment.');
    }
  }

  Map<String, dynamic> named(
    String name, {
    Map<String, dynamic> path = const {},
    Map<String, dynamic> query = const {},
    Map<String, dynamic> extra = const {},
    bool build = false,
  }) {
    final route = byName(name);
    final keys = _keys(route);
    if (keys.length != path.length ||
        !keys.containsAll(path.keys) ||
        query.keys.any(keys.contains)) {
      _bad('Expected path keys $keys for $name.');
    }
    final schema = _map(route['parameters'] ?? const {}, 'parameters');
    for (final key in keys) {
      schema.putIfAbsent(key, () => {'type': 'string'});
    }
    final typed = _typed(schema, {...path, ...query}, build: build);
    final segments = _parts(route['path']).map((part) {
      if (!part.startsWith(':')) return part;
      final value = typed[part.substring(1)].toString();
      _safeSegment(value);
      return Uri.encodeComponent(value);
    });
    final params = {
      for (final e in typed.entries)
        if (!keys.contains(e.key)) e.key: e.value,
    };
    final suffix = Uri(
      queryParameters: {
        for (final e in params.entries) e.key: e.value.toString(),
      },
    ).query;
    final location =
        '/${segments.join('/')}${suffix.isEmpty ? '' : '?$suffix'}';
    if (location.length > 2048 ||
        utf8.encode(jsonEncode(extra)).length > 65536) {
      _bad('Oversized route payload.');
    }
    final branchName = route['branch'];
    final branchIndex = branchName == null
        ? null
        : branches.indexWhere((entry) => entry['name'] == branchName);
    return {
      'name': name,
      'location': location,
      'path': {for (final key in keys) key: typed[key]},
      'query': params,
      'extra': extra,
      if (branchName != null) 'branch': branchName,
      if (branchIndex != null && branchIndex >= 0) 'branchIndex': branchIndex,
    };
  }

  /// Validate targets in all nested templates and action scopes before delivery.
  void validateScreens(Map<String, dynamic> screens) {
    for (final route in entries) {
      if (!screens.containsKey(route['screenId'])) {
        _bad('Missing screen "${route['screenId']}".');
      }
    }
    void visit(Object? node) {
      if (node is List) {
        node.forEach(visit);
        return;
      }
      if (node is! Map) return;
      if (node['type'] is String && node['props'] is Map) {
        final props = _map(node['props'], 'props');
        switch (node['type']) {
          case 'router.pushNamed' || 'router.goNamed' || 'router.replaceNamed':
            named(
              _identifier(props['name'], 'name'),
              path: _map(props['pathParameters'] ?? const {}, 'path'),
              query: _map(props['queryParameters'] ?? const {}, 'query'),
              build: true,
            );
          case 'router.go':
            resolve(_string(props['location'], 'location'));
          case 'router.goBranch':
            branch(_identifier(props['branch'], 'branch'));
          case 'router.push' ||
              'router.replace' ||
              'router.reset' ||
              'router.popToScreen':
            byScreen(_string(props['screenId'], 'screenId'));
        }
      }
      node.values.forEach(visit);
    }

    for (final e in screens.entries) {
      try {
        visit(e.value);
      } on FormatException catch (error) {
        _bad('${e.key}: ${error.message}');
      }
    }
  }
}
