import 'authoring_validation.dart';
import 'binding_validation.dart';
import 'value_normalization.dart';
import 'mp_json.dart';

/// Serializable action descriptor used by Mp widgets.
final class MpAction implements MpJsonEncodable {
  /// Creates a serializable action descriptor.
  MpAction(
    String type, {
    Map<String, Object?> props = const <String, Object?>{},
  }) : type = _normalizeType(type),
       props = Map<String, Object?>.unmodifiable(encodeMpMap(props));

  /// Stable action type, for example `auth.showEmailAuth`.
  final String type;

  /// Serializable action properties.
  final Map<String, Object?> props;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type,
    'props': props,
  };

  static String _normalizeType(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(value, 'type', 'Action type cannot be empty.');
    }
    return normalized;
  }

  static MpAction toast({required String message, int durationMs = 2400}) {
    return MpAction(
      'ui.toast',
      props: <String, Object?>{
        'message': requiredAuthoringString(message, 'message'),
        'durationMs': positiveInt(durationMs, 'durationMs'),
      },
    );
  }

  /// Runs [steps] in order and stops when a step fails.
  static MpAction sequence(List<MpAction> steps) => MpAction(
    'sequence',
    props: <String, Object?>{'steps': requiredActions(steps)},
  );

  /// Dispatches exactly one action branch from a boolean literal or binding.
  static MpAction ifElse({
    required Object condition,
    required MpAction thenAction,
    required MpAction elseAction,
  }) => MpAction(
    'action.ifElse',
    props: <String, Object?>{
      'condition': _booleanOrBinding(condition, 'condition'),
      'then': thenAction,
      'else': elseAction,
    },
  );

  /// Runs the nearest scoped action registered under [name].
  static MpAction call(String name) => MpAction(
    'action.call',
    props: <String, Object?>{'name': requiredActionName(name, 'name')},
  );
}

Object _booleanOrBinding(Object value, String name) {
  if (value is bool || isFullBinding(value)) {
    return value;
  }
  throw ArgumentError.value(
    value,
    name,
    'Value must be a boolean or full binding.',
  );
}
