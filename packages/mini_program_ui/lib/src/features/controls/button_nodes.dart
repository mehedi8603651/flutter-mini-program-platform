import '../../core/mp_action.dart';
import '../../core/mp_node.dart';
import '../shared/presentation_validation.dart';

MpNode buildTapNode({
  required String semanticLabel,
  required MpAction action,
  required MpNode child,
}) {
  return MpNode(
    'tap',
    props: <String, Object?>{
      'semanticLabel': requiredWidgetString(semanticLabel, 'semanticLabel'),
      'action': action,
    },
    children: <MpNode>[child],
  );
}

MpNode buildPrimaryButtonNode({
  required String label,
  required MpAction action,
  Object enabled = true,
}) {
  return MpNode(
    'primaryButton',
    props: <String, Object?>{
      'label': label,
      'action': action,
      if (enabled != true) 'enabled': _buttonEnabled(enabled),
    },
  );
}

MpNode buildSecondaryButtonNode({
  required String label,
  required MpAction action,
  Object enabled = true,
}) {
  return MpNode(
    'secondaryButton',
    props: <String, Object?>{
      'label': label,
      'action': action,
      if (enabled != true) 'enabled': _buttonEnabled(enabled),
    },
  );
}

MpNode buildButtonNode({
  required String label,
  required MpAction action,
  required Object enabled,
  required num height,
  required String? backgroundColor,
  required String? foregroundColor,
  required String? borderColor,
  required num? borderWidth,
  required num? borderRadius,
  required num? fontSize,
  required String? fontWeight,
}) {
  return MpNode(
    'button',
    props: <String, Object?>{
      'action': action,
      if (enabled != true) 'enabled': _buttonEnabled(enabled),
      if (backgroundColor != null)
        'backgroundColor': themeTypographyColor(backgroundColor),
      if (borderColor != null) 'borderColor': themeTypographyColor(borderColor),
      if (borderRadius != null)
        'borderRadius': nonNegativeWidgetNumber(borderRadius, 'borderRadius'),
      if (borderWidth != null)
        'borderWidth': nonNegativeWidgetNumber(borderWidth, 'borderWidth'),
      if (fontSize != null)
        'fontSize': positiveWidgetNumber(fontSize, 'fontSize'),
      if (fontWeight != null) 'fontWeight': widgetTextWeight(fontWeight),
      if (foregroundColor != null)
        'foregroundColor': themeTypographyColor(foregroundColor),
      'height': positiveWidgetNumber(height, 'height'),
      'label': requiredWidgetString(label, 'label'),
    },
  );
}

Object _buttonEnabled(Object value) {
  if (value is bool) return value;
  if (value is String) return widgetBindingExpression(value, 'enabled');
  throw ArgumentError.value(value, 'enabled', 'Use a boolean or full binding.');
}

MpNode buildIconButtonNode({
  required String name,
  required String semanticLabel,
  required MpAction action,
  required num size,
  required num iconSize,
  required String? color,
  required String backgroundColor,
  required String borderColor,
  required num borderWidth,
  required num borderRadius,
}) {
  final normalizedSize = positiveWidgetNumber(size, 'size');
  final normalizedIconSize = positiveWidgetNumber(iconSize, 'iconSize');
  if (normalizedIconSize > normalizedSize) {
    throw ArgumentError.value(
      iconSize,
      'iconSize',
      'Icon size cannot exceed the button size.',
    );
  }
  return MpNode(
    'iconButton',
    props: <String, Object?>{
      'action': action,
      'backgroundColor': widgetColor(backgroundColor, 'backgroundColor'),
      'borderColor': widgetColor(borderColor, 'borderColor'),
      'borderRadius': nonNegativeWidgetNumber(borderRadius, 'borderRadius'),
      'borderWidth': nonNegativeWidgetNumber(borderWidth, 'borderWidth'),
      if (color != null) 'color': widgetColor(color, 'color'),
      'iconSize': normalizedIconSize,
      'name': widgetIconName(name, 'name'),
      'semanticLabel': requiredWidgetString(semanticLabel, 'semanticLabel'),
      'size': normalizedSize,
    },
  );
}
