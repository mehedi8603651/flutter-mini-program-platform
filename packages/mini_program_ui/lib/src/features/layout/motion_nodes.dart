import '../../core/mp_node.dart';
import '../shared/presentation_validation.dart';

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
