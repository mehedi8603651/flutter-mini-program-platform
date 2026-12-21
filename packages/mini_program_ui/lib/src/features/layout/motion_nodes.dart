import 'package:mini_program_contracts/mini_program_contracts.dart';
import '../../core/mp_node.dart';
import '../shared/presentation_validation.dart';

enum MpCurve {linear,easeIn,easeOut,easeInOut,easeOutCubic}

MpNode buildAnimatedOpacityNode({
  required Object opacity,
  required MpNode child,
  required int durationMs,
}) {
  if (opacity is! String &&
      (opacity is! num || !opacity.isFinite || opacity < 0 || opacity > 1)) {
    throw ArgumentError.value(
      opacity,
      'opacity',
      'Expected 0 to 1 or a binding.',
    );
  }
  return MpNode(
    'animatedOpacity',
    props: {
      'opacity': opacity is String
          ? widgetBindingExpression(opacity, 'opacity')
          : opacity,
      'durationMs': _motionDuration(durationMs),
    },
    children: [child],
  );
}

MpNode buildAnimatedSizeNode({required MpNode child, required int durationMs}) {
  return MpNode(
    'animatedSize',
    props: {'durationMs': _motionDuration(durationMs)},
    children: [child],
  );
}

int _motionDuration(int value) {
  if (value < 0 || value > 1000) {
    throw ArgumentError.value(value, 'durationMs', 'Expected 0 to 1000.');
  }
  return value;
}

MpNode buildMotionNode(String type,MpNode child,Map<String,Object> targets,int durationMs,int delayMs,MpCurve curve){
 for(final e in MpMotionLimits.bounds[type]!.entries){
 final value=targets[e.key];
 if(value is String){widgetBindingExpression(value,e.key);}
 else if(value is! num||!value.isFinite||value<e.value.first||value>e.value.last){throw ArgumentError.value(value,e.key);}
 }
 final color=targets['color'];
 if(color is String){if(color.startsWith('{{')){widgetBindingExpression(color,'color');}else{themeTypographyColor(color);}}
 return MpNode(type,props:{...targets,'durationMs':_motionDuration(durationMs),'delayMs':_motionDuration(delayMs),'curve':curve.name},children:[child]);
}
