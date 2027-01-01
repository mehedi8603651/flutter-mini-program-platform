import 'package:mini_program_contracts/mini_program_contracts.dart';
import 'package:pub_semver/pub_semver.dart';

/// Validate the same origin constraints as the runtime before publishing.
void validateRealtimePublisher(MiniProgramPublisherBackendContract? publisher) {
  if (publisher == null) {
    throw const FormatException('Realtime requires publisher_backend.json.');
  }
  MpRealtimeWire.validateBase(publisher.backendBaseUri);
}

/// Cross-screen checks shared by local builds and untrusted artifact verification.
void validateScreenBundle({
  required String entry,
  required int schemaVersion,
  required Map<String, Map<String, dynamic>> screens,
  required String? sdkVersionRange,
}) {
  if (schemaVersion == 1) return;
  if (schemaVersion != 2) {
    throw FormatException('Unsupported Mp screen schema $schemaVersion.');
  }
  final supported = sdkVersionRange == null
      ? null
      : VersionConstraint.parse(sdkVersionRange);
  if (supported == null ||
      supported.isEmpty ||
      supported.allowsAny(VersionRange(max: Version(2, 0, 0)))) {
    throw FormatException(
      'Screen $entry uses schema 2. Expected a runtime range starting at 2.0.0 or later, got $sdkVersionRange.',
    );
  }
  final initial = screens[entry];
  if (initial == null) throw FormatException('Missing entry screen "$entry".');
  for (final screen in screens.entries) {
    final id = screen.key;
    for (final key in screen.value.keys) {
      if (!const {'schemaVersion', 'screenId', 'root'}.contains(key) &&
          !(id == entry && key == 'routes')) {
        throw FormatException(
          'Screen $id has unexpected field "$key". Only the entry screen can declare routes.',
        );
      }
    }
    _checkTheme(screen.value['root'], '$id.root', const {});
  }
  if (initial.containsKey('routes')) {
    final routes = initial['routes'];
    if (routes is! Map<String, dynamic>) {
      throw FormatException('$entry.routes must be an object.');
    }
    final registry = MpRouteRegistry.fromJson(routes);
    final start = registry.resolve(registry.initialRoute);
    if (registry.byName(start['name'])['screenId'] != entry) {
      throw FormatException(
        '$entry.routes.initialRoute must resolve to $entry.',
      );
    }
    registry.validateScreens(screens);
  }
}

typedef _Tokens = Map<String, Set<String>>;

_Tokens _tokens(Object? raw, String path, _Tokens inherited) {
  if (raw == null) return inherited;
  if (raw is! Map<String, dynamic>) {
    throw FormatException('$path must be an object.');
  }
  try {
    MpDesignValidation.theme(raw);
  } on FormatException catch (e) {
    throw FormatException('$path: ${e.message}');
  }
  final merged = <String, Set<String>>{...inherited};
  for (final section in raw.entries) {
    if (section.value is Map<String, dynamic>) {
      merged[section.key] = {
        ...?inherited[section.key],
        ...(section.value as Map<String, dynamic>).keys,
      };
    }
  }
  for (final name in ['components', 'typography', 'shadows']) {
    _checkTheme(raw[name], '$path.$name', merged);
  }
  return merged;
}

void _checkTheme(
  Object? node,
  String path,
  _Tokens current, [
  String? tokenGroup,
]) {
  if (node is String &&
      node.startsWith('@') &&
      tokenGroup != null &&
      current[tokenGroup]?.contains(node.substring(1)) != true) {
    throw FormatException('$path: unknown $tokenGroup token "$node".');
  }
  if (node is List) {
    for (var i = 0; i < node.length; i++) {
      _checkTheme(node[i], '$path[$i]', current, tokenGroup);
    }
    return;
  }
  if (node is! Map<String, dynamic>) return;
  final props = node['props'];
  final type = node['type'];
  if (type is String && type.startsWith('realtime.')) {
    if (props is! Map<String, dynamic> ||
        node.keys.any((key) => key != 'type' && key != 'props')) {
      throw FormatException('Invalid realtime action at $path.');
    }
    MpRealtimeWire.validate(type, props);
    return;
  }
  if (type is String && props is Map<String, dynamic>) {
    _checkProperties(type, props, '$path.props');
  }
  final isTheme = node['type'] == 'theme';
  final scope = isTheme
      ? _tokens(node['props'], '$path.props', current)
      : current;
  for (final pair in node.entries) {
    if (isTheme && pair.key == 'props') continue;
    final value = pair.value;
    final field = pair.key;
    final group = switch (field) {
      'radius' || 'borderRadius' => 'radii',
      'padding' ||
      'spacing' ||
      'margin' ||
      'paddingHorizontal' ||
      'paddingVertical' ||
      'gap' => 'spacing',
      'shadows' => 'shadows',
      'variant' => 'typography',
      _ when field == 'color' || field.endsWith('Color') || field == 'colors' =>
        'colors',
      _ => tokenGroup,
    };
    // Publisher request bodies and state values are arbitrary JSON, not styles.
    if (!const {
      'body',
      'params',
      'queryParameters',
      'pathParameters',
      'extra',
      'result',
      'headers',
      'value',
    }.contains(field)) {
      _checkTheme(value, '$path.$field', scope, group);
    }
  }
}

void _checkProperties(String type, Map<String, dynamic> props, String path) {
  if (type == 'container' || type == 'constrainedBox') {
    if (props.containsKey('decoration')) {
      MpDesignValidation.decoration(props['decoration'], '$path.decoration');
    }
    if (props.containsKey('constraints')) {
      MpDesignValidation.constraints(props['constraints'], '$path.constraints');
    }
  }
  if (type == 'row' || type == 'column' || type == 'flex') {
    if (props.containsKey('spacing')) {
      MpDesignValidation.metric(props['spacing'], '$path.spacing', max: 1024);
    }
    if (type == 'column' && props['crossAxisAlignment'] == 'baseline') {
      throw FormatException(
        '$path.crossAxisAlignment cannot be baseline on a column.',
      );
    }
  }
  if (type == 'text' || type == 'heading') {
    if (props.containsKey('style')) {
      MpDesignValidation.textStyle(props['style'], '$path.style');
    }
  }
  if (type == 'richText' && props['spans'] is List) {
    final spans = props['spans'] as List;
    for (var i = 0; i < spans.length; i++) {
      final span = spans[i];
      if (span is Map && span.containsKey('style')) {
        MpDesignValidation.textStyle(span['style'], '$path.spans[$i].style');
      }
    }
  }
  final bounds = MpMotionLimits.bounds[type];
  if (bounds != null || type == 'animatedOpacity' || type == 'animatedSize') {
    for (final field in ['durationMs', 'delayMs']) {
      final value = props[field];
      if (props.containsKey(field) &&
          (value is! int || value < 0 || value > 1000)) {
        throw FormatException(
          '$path.$field must be an integer from 0 to 1000.',
        );
      }
    }
    if (props.containsKey('curve')) {
      MpDesignValidation.choice(
        props['curve'],
        '$path.curve',
        MpMotionLimits.curves,
      );
    }
    for (final e in bounds?.entries ?? const <MapEntry<String, List<num>>>[]) {
      MpDesignValidation.metric(
        props[e.key],
        '$path.${e.key}',
        min: e.value.first,
        max: e.value.last,
      );
    }
  }
}
