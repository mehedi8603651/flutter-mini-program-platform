part of '../../../mp_screen_renderer.dart';

_MpNode _parseMotionNode(
  String type,
  Map<String, dynamic> props,
  List<_MpNode> children,
  String path,
) {
  final isFade = type == 'animatedOpacity';
  _validateObjectKeys(props, {
    'durationMs',
    if (isFade) 'opacity',
  }, path: '$path.props');
  _validateSingleChild(children, nodeType: type, path: path);
  final duration = props['durationMs'] ?? 200;
  if (duration is! int || duration < 0 || duration > 1000) {
    _fail(
      'Mp durationMs must be an integer from 0 to 1000.',
      path: '$path.props.durationMs',
    );
  }
  final opacity = props['opacity'];
  return _MpNode(
    type: type,
    props: {
      'durationMs': duration,
      if (isFade)
        'opacity':
            opacity is String &&
                _MpBindingResolver.isSingleBindingExpression(opacity)
            ? opacity
            : _boundedNumber(
                opacity,
                path: '$path.props.opacity',
                minimum: 0,
                maximum: 1,
              ),
    },
    children: children,
  );
}
