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
  MpAction? onTap,
  MpAction? onDoubleTap,
  MpAction? onDragStart,
  MpAction? onDragUpdate,
  MpAction? onSwipeUp,
  MpAction? onSwipeDown,
  MpAction? onScaleStart,
  MpAction? onScaleUpdate,
  MpAction? onScaleEnd,
  MpAction? onPanStart,
  MpAction? onPanUpdate,
  MpAction? onPanEnd,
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
  final free =
      onScaleStart != null ||
      onScaleUpdate != null ||
      onScaleEnd != null ||
      onPanStart != null ||
      onPanUpdate != null ||
      onPanEnd != null;
  if (free &&
      (hasSwipe ||
          onSwipeUp != null ||
          onSwipeDown != null ||
          onDragEnd != null ||
          onDragStart != null ||
          onDragUpdate != null)) {
    throw ArgumentError('Use free pan/scale or one-axis gestures.');
  }
  if ((onSwipeUp != null || onSwipeDown != null) && dragAxis != 'vertical') {
    throw ArgumentError('Use vertical dragAxis.');
  }
  for (final action in [onDragUpdate, onPanUpdate, onScaleUpdate]) {
    if (action != null &&
        !const {'state.set', 'state.put', 'state.patch'}.contains(action.type)) {
      throw ArgumentError('Continuous gestures only update state.');
    }
  }
  if (onTap == null &&
      onDoubleTap == null &&
      onDragStart == null &&
      onDragUpdate == null &&
      onSwipeUp == null &&
      onSwipeDown == null &&
      onScaleStart == null &&
      onScaleUpdate == null &&
      onScaleEnd == null &&
      onPanStart == null &&
      onPanUpdate == null &&
      onPanEnd == null &&
      onLongPress == null &&
      !hasSwipe &&
      onDragEnd == null) {
    throw ArgumentError('MpGesture requires at least one action.');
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
      if (onTap != null) 'onTap': onTap,
      if (onDoubleTap != null) 'onDoubleTap': onDoubleTap,
      if (onDragStart != null) 'onDragStart': onDragStart,
      if (onDragUpdate != null) 'onDragUpdate': onDragUpdate,
      if (onSwipeUp != null) 'onSwipeUp': onSwipeUp,
      if (onSwipeDown != null) 'onSwipeDown': onSwipeDown,
      if (onScaleStart != null) 'onScaleStart': onScaleStart,
      if (onScaleUpdate != null) 'onScaleUpdate': onScaleUpdate,
      if (onScaleEnd != null) 'onScaleEnd': onScaleEnd,
      if (onPanStart != null) 'onPanStart': onPanStart,
      if (onPanUpdate != null) 'onPanUpdate': onPanUpdate,
      if (onPanEnd != null) 'onPanEnd': onPanEnd,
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
