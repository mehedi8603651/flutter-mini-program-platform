import '../../core/authoring_validation.dart';
import '../../core/mp_action.dart';
import '../../core/mp_node.dart';
import '../shared/presentation_validation.dart';

MpNode buildGestureNode({
  required MpNode child,
  required String dragAxis,
  required num swipeThreshold,
  MpAction? onLongPress,
  MpAction? onSwipeLeft,
  MpAction? onSwipeRight,
  MpAction? onDragEnd,
  String? semanticLabel,
  String? longPressHint,
  String? swipeLeftLabel,
  String? swipeRightLabel,
}) {
  final hasSwipe = onSwipeLeft != null || onSwipeRight != null;
  if (dragAxis != 'horizontal' && (dragAxis != 'vertical' || hasSwipe)) {
    throw ArgumentError.value(
      dragAxis,
      'dragAxis',
      'Swipes require horizontal drag.',
    );
  }
  if (onLongPress == null && !hasSwipe && onDragEnd == null) {
    throw ArgumentError('Mp.gesture requires at least one action.');
  }
  if ((longPressHint != null && onLongPress == null) ||
      (swipeLeftLabel != null && onSwipeLeft == null) ||
      (swipeRightLabel != null && onSwipeRight == null)) {
    throw ArgumentError('Gesture labels require their matching action.');
  }
  return MpNode(
    'gesture',
    props: {
      'dragAxis': dragAxis,
      'swipeThreshold': _numberOrBinding(
        swipeThreshold,
        'swipeThreshold',
        24,
        512,
      ),
      if (onLongPress != null) 'onLongPress': onLongPress,
      if (onSwipeLeft != null) 'onSwipeLeft': onSwipeLeft,
      if (onSwipeRight != null) 'onSwipeRight': onSwipeRight,
      if (onDragEnd != null) 'onDragEnd': onDragEnd,
      if (semanticLabel != null)
        'semanticLabel': stableAuthoringString(semanticLabel, 'semanticLabel'),
      if (longPressHint != null)
        'longPressHint': stableAuthoringString(longPressHint, 'longPressHint'),
      if (swipeLeftLabel != null)
        'swipeLeftLabel': stableAuthoringString(
          swipeLeftLabel,
          'swipeLeftLabel',
        ),
      if (swipeRightLabel != null)
        'swipeRightLabel': stableAuthoringString(
          swipeRightLabel,
          'swipeRightLabel',
        ),
    },
    children: [child],
  );
}

MpNode buildTransformNode({
  required MpNode child,
  required Object translateX,
  required Object translateY,
  required Object scale,
  required Object rotationDegrees,
  required String alignment,
}) => MpNode(
  'transform',
  props: {
    'translateX': _numberOrBinding(translateX, 'translateX', -4096, 4096),
    'translateY': _numberOrBinding(translateY, 'translateY', -4096, 4096),
    'scale': _numberOrBinding(scale, 'scale', 0.05, 8),
    'rotationDegrees': _numberOrBinding(
      rotationDegrees,
      'rotationDegrees',
      -360,
      360,
    ),
    'alignment': widgetAlignment(alignment),
  },
  children: [child],
);

Object _numberOrBinding(Object value, String name, num min, num max) {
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
