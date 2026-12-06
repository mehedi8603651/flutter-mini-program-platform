import '../../core/authoring_validation.dart';
import '../../core/mp_json.dart';
import '../../core/mp_node.dart';
import '../../core/binding_validation.dart';
import '../shared/presentation_validation.dart';

/// A vertex in the canvas coordinate space.
final class MpCanvasPoint implements MpJsonEncodable {
  const MpCanvasPoint(this.x, this.y);

  final Object x;
  final Object y;

  @override
  Map<String, Object?> toJson() => {
    'x': _metric(x, 'x', -4096, 4096),
    'y': _metric(y, 'y', -4096, 4096),
  };
}

/// A drawing command. Geometry and colors accept full binding expressions.
final class MpDraw implements MpJsonEncodable {
  MpDraw._(
    String type,
    Map<String, Object?> geometry, {
    String? fill,
    String? stroke,
    Object strokeWidth = 1,
  }) : _json = Map.unmodifiable({
         'type': type,
         ...geometry,
         if (fill != null) 'fill': _color(fill),
         if (stroke != null) 'stroke': _color(stroke),
         if (stroke != null)
           'strokeWidth': _metric(strokeWidth, 'strokeWidth', 0.01, 256),
       }) {
    if (fill == null && stroke == null) {
      throw ArgumentError('MpDraw requires a fill or a stroke.');
    }
  }

  factory MpDraw.line({
    required MpCanvasPoint from,
    required MpCanvasPoint to,
    required String stroke,
    Object strokeWidth = 1,
  }) => MpDraw._(
    'line',
    {'from': from.toJson(), 'to': to.toJson()},
    stroke: stroke,
    strokeWidth: strokeWidth,
  );

  factory MpDraw.rect({
    required Object x,
    required Object y,
    required Object width,
    required Object height,
    String? fill,
    String? stroke,
    Object strokeWidth = 1,
  }) => MpDraw._(
    'rect',
    {
      ...MpCanvasPoint(x, y).toJson(),
      'width': _metric(width, 'width', 0.01, 4096),
      'height': _metric(height, 'height', 0.01, 4096),
    },
    fill: fill,
    stroke: stroke,
    strokeWidth: strokeWidth,
  );

  factory MpDraw.circle({
    required Object x,
    required Object y,
    required Object radius,
    String? fill,
    String? stroke,
    Object strokeWidth = 1,
  }) => MpDraw._(
    'circle',
    {
      ...MpCanvasPoint(x, y).toJson(),
      'radius': _metric(radius, 'radius', 0.01, 4096),
    },
    fill: fill,
    stroke: stroke,
    strokeWidth: strokeWidth,
  );

  /// Draws a stroked arc. Positive angles go clockwise from the right.
  factory MpDraw.arc({
    required Object x,
    required Object y,
    required Object radius,
    required Object startDegrees,
    required Object sweepDegrees,
    required String stroke,
    Object strokeWidth = 1,
  }) => MpDraw._(
    'arc',
    {
      ...MpCanvasPoint(x, y).toJson(),
      'radius': _metric(radius, 'radius', 0.01, 4096),
      'startDegrees': _metric(startDegrees, 'startDegrees', -360, 360),
      'sweepDegrees': _metric(sweepDegrees, 'sweepDegrees', -360, 360),
    },
    stroke: stroke,
    strokeWidth: strokeWidth,
  );

  /// Draws connected segments. Use a closed path to draw a filled polygon.
  factory MpDraw.path({
    required List<MpCanvasPoint> points,
    bool closed = false,
    String? fill,
    String? stroke,
    Object strokeWidth = 1,
  }) {
    final minimum = closed ? 3 : 2;
    if (points.length < minimum || points.length > 64) {
      throw ArgumentError.value(
        points.length,
        'points',
        'Expected $minimum to 64 points.',
      );
    }
    if (fill != null && !closed) {
      throw ArgumentError('MpDraw.path fill requires a closed path.');
    }
    return MpDraw._(
      'path',
      {
        'points': points.map((point) => point.toJson()).toList(growable: false),
        'closed': closed,
      },
      fill: fill,
      stroke: stroke,
      strokeWidth: strokeWidth,
    );
  }

  final Map<String, Object?> _json;

  @override
  Map<String, Object?> toJson() => encodeMpMap(_json);
}

MpNode buildCanvasNode({
  required List<MpDraw> commands,
  required num viewWidth,
  required num viewHeight,
  num? width,
  String? semanticLabel,
  String? semanticValue,
}) {
  if (commands.isEmpty || commands.length > 64) {
    throw ArgumentError.value(
      commands.length,
      'commands',
      'Expected 1 to 64 commands.',
    );
  }
  if (semanticValue != null && semanticLabel == null) {
    throw ArgumentError('Mp.canvas semanticValue requires semanticLabel.');
  }
  var pointCount = 0;
  for (final command in commands) {
    pointCount += (command._json['points'] as List?)?.length ?? 0;
  }
  if (pointCount > 512) {
    throw ArgumentError('Mp.canvas supports up to 512 path points in total.');
  }
  return MpNode(
    'canvas',
    props: {
      'commands': List<MpDraw>.unmodifiable(commands),
      'viewWidth': _metric(viewWidth, 'viewWidth', 1, 4096),
      'viewHeight': _metric(viewHeight, 'viewHeight', 1, 4096),
      if (width != null) 'width': _metric(width, 'width', 1, 4096),
      if (semanticLabel != null)
        'semanticLabel': requiredAuthoringString(
          semanticLabel,
          'semanticLabel',
        ),
      if (semanticValue != null)
        'semanticValue': requiredAuthoringString(
          semanticValue,
          'semanticValue',
        ),
    },
  );
}

Object _metric(Object value, String name, num min, num max) {
  if (value is String) return widgetBindingExpression(value, name);
  if (value is! num || !value.isFinite || value < min || value > max) {
    throw ArgumentError.value(
      value,
      name,
      'Expected a number from $min to $max.',
    );
  }
  return value;
}

String _color(String value) => isFullBinding(value.trim())
    ? widgetBindingExpression(value, 'color')
    : themeTypographyColor(value);
