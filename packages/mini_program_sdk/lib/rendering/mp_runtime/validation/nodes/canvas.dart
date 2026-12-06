part of '../../../mp_screen_renderer.dart';

const _canvasPosition = {'x': (-4096.0, 4096.0), 'y': (-4096.0, 4096.0)};
const _canvasGeometry = {
  'line': <String, (double, double)>{},
  'rect': {
    ..._canvasPosition,
    'width': (0.01, 4096.0),
    'height': (0.01, 4096.0),
  },
  'circle': {..._canvasPosition, 'radius': (0.01, 4096.0)},
  'arc': {
    ..._canvasPosition,
    'radius': (0.01, 4096.0),
    'startDegrees': (-360.0, 360.0),
    'sweepDegrees': (-360.0, 360.0),
  },
  'path': <String, (double, double)>{},
};
const _canvasStrokeWidth = (0.01, 256.0);

_MpNode _parseCanvasNode(
  Map<String, dynamic> props,
  List<_MpNode> children,
  String path,
) {
  final propsPath = '$path.props';
  _validateObjectKeys(props, {
    'commands',
    'viewWidth',
    'viewHeight',
    'width',
    'semanticLabel',
    'semanticValue',
  }, path: propsPath);
  _validateNoChildren(children, path: '$path.children');
  final commands = props['commands'];
  if (commands is! List || commands.isEmpty || commands.length > 64) {
    _fail('Mp canvas requires 1 to 64 commands.', path: '$propsPath.commands');
  }
  if (props.containsKey('semanticValue') &&
      !props.containsKey('semanticLabel')) {
    _fail(
      'Mp canvas semanticValue requires semanticLabel.',
      path: '$propsPath.semanticValue',
    );
  }
  final parsed = [
    for (var i = 0; i < commands.length; i++)
      _parseCanvasCommand(commands[i], '$propsPath.commands[$i]'),
  ];
  var pointCount = 0;
  for (final command in parsed) {
    if (command['type'] == 'path') {
      pointCount += (command['points'] as List).length;
    }
  }
  if (pointCount > 512) {
    _fail(
      'Mp canvas supports up to 512 path points in total.',
      path: '$propsPath.commands',
    );
  }
  return _MpNode(
    type: 'canvas',
    props: {
      'commands': parsed,
      for (final key in ['viewWidth', 'viewHeight'])
        key: _boundedNumber(
          props[key] ?? 100,
          path: '$propsPath.$key',
          minimum: 1,
          maximum: 4096,
        ),
      if (props.containsKey('width'))
        'width': _boundedNumber(
          props['width'],
          path: '$propsPath.width',
          minimum: 1,
          maximum: 4096,
        ),
      for (final key in ['semanticLabel', 'semanticValue'])
        if (props.containsKey(key))
          key: _requiredString(props, key, path: propsPath),
    },
    children: const [],
  );
}

Map<String, dynamic> _parseCanvasCommand(Object? value, String path) {
  final command = _optionalMap(value, path: path);
  final type = _requiredStableString(command, 'type', path: path);
  final fields = _canvasGeometry[type];
  if (fields == null) _fail('Unknown Mp canvas command.', path: '$path.type');
  final isPath = type == 'path';
  final isLine = type == 'line';
  final closed =
      isPath &&
      (command.containsKey('closed')
          ? _requiredBoolValue(command['closed'], path: '$path.closed')
          : false);
  final canFill = type == 'rect' || type == 'circle' || closed;
  _validateObjectKeys(command, {
    'type',
    ...fields.keys,
    'stroke',
    'strokeWidth',
    if (canFill) 'fill',
    if (isLine) ...['from', 'to'],
    if (isPath) ...['closed', 'points'],
  }, path: path);
  if ((!command.containsKey('fill') && !command.containsKey('stroke')) ||
      (command.containsKey('strokeWidth') && !command.containsKey('stroke'))) {
    _fail(
      'Mp canvas paint requires a fill or stroke, and strokeWidth requires a stroke.',
      path: path,
    );
  }
  final points = command['points'];
  if (isPath &&
      (points is! List ||
          points.length < (closed ? 3 : 2) ||
          points.length > 64)) {
    _fail(
      'Mp canvas path expects 2 to 64 points, or at least 3 when closed.',
      path: '$path.points',
    );
  }
  return {
    'type': type,
    for (final field in fields.entries)
      field.key: _parseCanvasMetric(
        command[field.key],
        field.value,
        '$path.${field.key}',
      ),
    for (final key in ['fill', 'stroke'])
      if (command.containsKey(key))
        key: _canvasBinding(command[key])
            ? command[key]
            : _themeTypographyColor(command[key], path: '$path.$key'),
    if (command.containsKey('stroke'))
      'strokeWidth': _parseCanvasMetric(
        command['strokeWidth'] ?? 1,
        _canvasStrokeWidth,
        '$path.strokeWidth',
      ),
    if (isLine)
      'points': [
        _parseCanvasPoint(command['from'], '$path.from'),
        _parseCanvasPoint(command['to'], '$path.to'),
      ],
    if (isPath) ...{
      'closed': closed,
      'points': [
        for (var i = 0; i < (points as List).length; i++)
          _parseCanvasPoint(points[i], '$path.points[$i]'),
      ],
    },
  };
}

Map<String, Object> _parseCanvasPoint(Object? value, String path) {
  final point = _optionalMap(value, path: path);
  _validateObjectKeys(point, const {'x', 'y'}, path: path);
  return {
    for (final field in _canvasPosition.entries)
      field.key: _parseCanvasMetric(
        point[field.key],
        field.value,
        '$path.${field.key}',
      ),
  };
}

bool _canvasBinding(Object? value) =>
    value is String && _MpBindingResolver.isSingleBindingExpression(value);

Object _parseCanvasMetric(Object? value, (double, double) range, String path) =>
    _canvasBinding(value)
    ? value as String
    : _boundedNumber(value, path: path, minimum: range.$1, maximum: range.$2);
