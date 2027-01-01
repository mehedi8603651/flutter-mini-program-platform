import 'package:pub_semver/pub_semver.dart';

/// Runtime features are independent of pub package versions.
enum MpRuntimeFeature {
  schema2('schema.2', '2.0.0'),
  routing('routing', '2.0.0'),
  gestures('gestures', '1.0.0'),
  drawing('drawing', '1.0.0'),
  mathTypesetting('math.typesetting', '1.0.0'),
  state('state', '1.0.0'),
  navigation('navigation', '1.0.0'),
  backend('backend', '1.0.0'),
  typography('typography', '2.0.0'),
  responsiveImage('image.responsive', '2.1.0'),
  realtime('network.realtime', '2.2.0');

  const MpRuntimeFeature(this.id, this.since);
  final String id;
  final String since;
}

class MpRuntimeRequirements {
  MpRuntimeRequirements(Set<MpRuntimeFeature> used)
    : features = List.unmodifiable(used.map((f) => f.id).toList()..sort()),
      minimum = used
          .map((f) => Version.parse(f.since))
          .fold(Version(1, 0, 0), (a, b) => a > b ? a : b);

  final List<String> features;
  final Version minimum;

  String effectiveRange(String declared) {
    final range = VersionConstraint.parse(declared);
    final effective = range.intersect(
      VersionRange(min: minimum, includeMin: true),
    );
    if (effective.isEmpty) {
      throw FormatException(
        'Features ${features.join(", ")} require runtime >=$minimum outside $declared.',
      );
    }
    return range == effective ? declared : effective.toString();
  }

  Map<String, dynamic> toJson() => {
    'minimumRuntime': minimum.toString(),
    'features': features,
  };
}

abstract final class MpRuntime {
  static const current = '2.2.0';
  static const schemas = {1, 2};

  // Existing v1 nodes/actions form the baseline. Register later wire additions here.
  static const widgets = {
    'richText': MpRuntimeFeature.typography,
    'gesture': MpRuntimeFeature.gestures,
    'transform': MpRuntimeFeature.gestures,
    'canvas': MpRuntimeFeature.drawing,
    'formula': MpRuntimeFeature.mathTypesetting,
    'mathText': MpRuntimeFeature.mathTypesetting,
  };
  static const properties = {
    'image.variants': MpRuntimeFeature.responsiveImage,
    'image.preferredVariant': MpRuntimeFeature.responsiveImage,
  };
  static const actions = {
    'router.': MpRuntimeFeature.routing,
    'navigation.': MpRuntimeFeature.navigation,
    'state.': MpRuntimeFeature.state,
    'backend.': MpRuntimeFeature.backend,
    'realtime.': MpRuntimeFeature.realtime,
  };

  static bool requiresUpdate(String range, String runtime) {
    final allowed = VersionConstraint.parse(range);
    return !allowed.isEmpty &&
        !allowed.allowsAny(
          VersionRange(max: Version.parse(runtime), includeMax: true),
        );
  }

  static List<String> olderVersions(Object? versions, String latest) {
    if (versions is! List || versions.length > 4096) {
      throw const FormatException('Invalid release catalog.');
    }
    final ceiling = Version.parse(latest);
    final entries = <Version>{};
    for (final value in versions) {
      if (value is! String || value.length > 128) {
        throw const FormatException('Invalid release version.');
      }
      final v = Version.parse(value);
      if (v < ceiling && !v.isPreRelease) entries.add(v);
    }
    return (entries.toList()..sort((a, b) => b.compareTo(a)))
        .map((v) => v.toString())
        .toList();
  }

  static MpRuntimeRequirements inspect(Iterable<Map<String, dynamic>> screens) {
    final used = <MpRuntimeFeature>{};
    void visit(Object? value) {
      if (value is List) {
        value.forEach(visit);
      }
      if (value is! Map) return;
      final type = value['type'];
      if (type is String) {
        if (widgets[type] case final feature?) used.add(feature);
        for (final entry in actions.entries) {
          if (type.startsWith(entry.key)) used.add(entry.value);
        }
        // Event payloads are inert data, even when they resemble widgets.
        if (type.startsWith('realtime.')) return;
        final props = value['props'];
        if (props is Map) {
          for (final key in props.keys) {
            if (properties['$type.$key'] case final feature?) used.add(feature);
          }
        }
      }
      value.values.forEach(visit);
    }

    for (final screen in screens) {
      if (screen['schemaVersion'] == 2) used.add(MpRuntimeFeature.schema2);
      if (screen.containsKey('routes')) used.add(MpRuntimeFeature.routing);
      visit(screen);
    }
    return MpRuntimeRequirements(used);
  }

  /// Compile alternatives out of the artifact so old renderers never parse them.
  static Map<String, dynamic> resolveAlternatives(
    Map<String, dynamic> screen,
    String target,
  ) {
    final supported = VersionConstraint.parse(target);
    Object? lower(Object? item) {
      if (item is List) return item.map(lower).toList();
      if (item is! Map) return item;
      if (item['type'] == 'compatible') {
        final props = item['props'];
        final children = item['children'];
        if (props is! Map ||
            children is! List ||
            children.length != 2 ||
            children.any((v) => v is! Map)) {
          throw const FormatException(
            'Expected a feature and two widget alternatives.',
          );
        }
        final feature = MpRuntimeFeature.values.firstWhere(
          (f) => f.id == props['feature'],
          orElse: () =>
              throw const FormatException('Unknown compatibility feature.'),
        );
        final old = supported.allowsAny(
          VersionRange(max: Version.parse(feature.since)),
        );
        return lower(children[old ? 1 : 0]);
      }
      return <String, dynamic>{
        for (final e in item.entries) e.key as String: lower(e.value),
      };
    }

    return lower(screen) as Map<String, dynamic>;
  }

  /// Only presentation aliases in schema 1 are adapted. Strict validation follows.
  static Map<String, dynamic> adaptLegacy(Map<String, dynamic> node) {
    final type = node['type'];
    final raw = node['props'];
    if (raw is! Map) return node;
    final aliases = switch (type) {
      'text' || 'heading' => const {'text': 'data', 'fontSize': 'size'},
      'button' => const {'title': 'label'},
      'ui.toast' => const {'text': 'message'},
      _ => const <String, String>{},
    };
    if (!aliases.keys.any(raw.containsKey)) return node;
    final props = Map<String, dynamic>.from(raw);
    for (final e in aliases.entries) {
      if (!props.containsKey(e.key)) continue;
      if (props.containsKey(e.value)) {
        throw FormatException('Conflicting legacy $type fields.');
      }
      props[e.value] = props.remove(e.key);
    }
    return {...node, 'props': props};
  }
}
