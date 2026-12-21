part of '../../../mp_screen_renderer.dart';

_MpNode _parseMotionNode(
  String type,
  Map<String, dynamic> props,
  List<_MpNode> children,
  String path,
) {
  final bounds=MpMotionLimits.bounds[type];
  if(bounds!=null){
    _validateSingleChild(children,nodeType:type,path:path);
    _validateObjectKeys(props,{'durationMs','delayMs','curve',...bounds.keys,if(type=='animatedContainer')'color',if(type=='animatedSwitcher')'value'},path:'$path.props');
    for(final key in ['durationMs','delayMs']){
      final n=props[key];
      if(n is! int || n<0||n>1000)_fail('Invalid motion timing.',path:'$path.props.$key');
    }
    if(!MpMotionLimits.curves.contains(props['curve']))_fail('Unsupported motion curve.',path:path);
    bool dynamicValue(Object? v)=>v is String && _MpBindingResolver.isSingleBindingExpression(v);
    for(final e in bounds.entries){
      final v=props[e.key];
      if(!dynamicValue(v))_boundedNumber(v,path:'$path.props.${e.key}',minimum:e.value.first.toDouble(),maximum:e.value.last.toDouble());
    }
    if(type=='animatedContainer'&&!dynamicValue(props['color']))_themeTypographyColor(props['color'],path:'$path.props.color');
    if(type=='animatedSwitcher' && props['value'] is! String && props['value'] is! bool && props['value'] is! num)_fail('Invalid switch key.',path:path);
    return _MpNode(type:type,props:props,children:children);
  }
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
