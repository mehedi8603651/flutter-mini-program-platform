import '../../core/mp_json.dart';
import '../../core/mp_node.dart';
import '../shared/design_models.dart';
import '../shared/presentation_validation.dart';

/// Build-time composition. Only the resulting nodes enter the artifact.

MpNode withPresentation(
  MpNode node, {
  MpJsonEncodable? style,
  Map<String, MpWidget?> slots = const {},
  Map<String, Object?> options = const {},
}) {
  final present = {
    for (final entry in slots.entries)
      if (entry.value != null) entry.key: MpContext.resolve(entry.value!),
  };
  return MpNode(
    node.type,
    children: node.children,
    props: {
      ...node.props,
      if (style != null) 'componentStyle': style,
      if (present.isNotEmpty) 'slots': present,
      for (final e in options.entries)
        if (e.value != null) e.key: e.value,
    },
  );
}

Object _property(String name, Object value) {
  if (value is String && value.startsWith('{{')) {
    return widgetBindingExpression(value, name);
  }
  if (name.endsWith('Color')) return themeTypographyColor(value as String);
  if (value is num) {
    if (!value.isFinite ||
        value < 0 ||
        value > 4096 ||
        (name == 'fontSize' && value == 0)) {
      throw ArgumentError.value(value, name);
    }
  }
  return value;
}

final class MpButtonStyle implements MpJsonEncodable {
  const MpButtonStyle({
    this.backgroundColor,
    this.foregroundColor,
    this.pressedColor,
    this.disabledColor,
    this.focusedColor,
    this.borderColor,
    this.borderWidth,
    this.borderRadius,
    this.fontSize,
    this.minWidth,
    this.minHeight,
    this.padding,
  });
  final String? backgroundColor;
  final String? foregroundColor;
  final String? pressedColor;
  final String? disabledColor;
  final String? focusedColor;
  final String? borderColor;
  final Object? borderWidth;
  final Object? borderRadius;
  final Object? fontSize;
  final Object? minWidth;
  final Object? minHeight;
  final MpInsets? padding;
  @override
  Map<String, Object?> toJson() => encodeMpMap({
    if (backgroundColor != null)
      'backgroundColor': _property('backgroundColor', backgroundColor!),
    if (foregroundColor != null)
      'foregroundColor': _property('foregroundColor', foregroundColor!),
    if (pressedColor != null)
      'pressedColor': _property('pressedColor', pressedColor!),
    if (disabledColor != null)
      'disabledColor': _property('disabledColor', disabledColor!),
    if (focusedColor != null)
      'focusedColor': _property('focusedColor', focusedColor!),
    if (borderColor != null)
      'borderColor': _property('borderColor', borderColor!),
    if (borderWidth != null)
      'borderWidth': _property('borderWidth', borderWidth!),
    if (borderRadius != null)
      'borderRadius': _property('borderRadius', borderRadius!),
    if (fontSize != null) 'fontSize': _property('fontSize', fontSize!),
    if (minWidth != null) 'minWidth': _property('minWidth', minWidth!),
    if (minHeight != null) 'minHeight': _property('minHeight', minHeight!),
    if (padding != null) 'padding': _property('padding', padding!),
  });
}

final class MpCardStyle implements MpJsonEncodable {
  const MpCardStyle({
    this.backgroundColor,
    this.borderColor,
    this.borderWidth,
    this.borderRadius,
    this.padding,
  });
  final String? backgroundColor;
  final String? borderColor;
  final Object? borderWidth;
  final Object? borderRadius;
  final MpInsets? padding;
  @override
  Map<String, Object?> toJson() => encodeMpMap({
    if (backgroundColor != null)
      'backgroundColor': _property('backgroundColor', backgroundColor!),
    if (borderColor != null)
      'borderColor': _property('borderColor', borderColor!),
    if (borderWidth != null)
      'borderWidth': _property('borderWidth', borderWidth!),
    if (borderRadius != null)
      'borderRadius': _property('borderRadius', borderRadius!),
    if (padding != null) 'padding': _property('padding', padding!),
  });
}

final class MpNavigationStyle implements MpJsonEncodable {
  const MpNavigationStyle({
    this.indicatorColor,
    this.backgroundColor,
    this.selectedItemColor,
    this.unselectedItemColor,
    this.borderRadius,
    this.indicatorRadius,
    this.floating,
    this.vertical,
    this.scrollable,
    this.padding,
  });
  final String? indicatorColor;
  final String? backgroundColor;
  final String? selectedItemColor;
  final String? unselectedItemColor;
  final Object? borderRadius;
  final Object? indicatorRadius;
  final bool? floating;
  final bool? vertical;
  final bool? scrollable;
  final MpInsets? padding;
  @override
  Map<String, Object?> toJson() => encodeMpMap({
    if (indicatorColor != null)
      'indicatorColor': _property('indicatorColor', indicatorColor!),
    if (backgroundColor != null)
      'backgroundColor': _property('backgroundColor', backgroundColor!),
    if (selectedItemColor != null)
      'selectedItemColor': _property('selectedItemColor', selectedItemColor!),
    if (unselectedItemColor != null)
      'unselectedItemColor': _property(
        'unselectedItemColor',
        unselectedItemColor!,
      ),
    if (borderRadius != null)
      'borderRadius': _property('borderRadius', borderRadius!),
    if (indicatorRadius != null)
      'indicatorRadius': _property('indicatorRadius', indicatorRadius!),
    if (floating != null) 'floating': _property('floating', floating!),
    if (vertical != null) 'vertical': _property('vertical', vertical!),
    if (scrollable != null) 'scrollable': _property('scrollable', scrollable!),
    if (padding != null) 'padding': _property('padding', padding!),
  });
}

final class MpInputDecoration implements MpJsonEncodable {
  const MpInputDecoration({
    this.backgroundColor,
    this.textColor,
    this.cursorColor,
    this.hintColor,
    this.borderColor,
    this.focusedBorderColor,
    this.errorColor,
    this.labelColor,
    this.helperColor,
    this.selectionColor,
    this.indicatorColor,
    this.disabledColor,
    this.borderRadius,
    this.borderWidth,
    this.fontSize,
    this.padding,
    this.prefix,
    this.suffix,
    this.error,
    this.helper,
    this.counter,
    this.selectedIndicator,
    this.unselectedIndicator,
  });
  final String? backgroundColor;
  final String? textColor;
  final String? cursorColor;
  final String? hintColor;
  final String? borderColor;
  final String? focusedBorderColor;
  final String? errorColor;
  final String? labelColor;
  final String? helperColor;
  final String? selectionColor;
  final String? indicatorColor;
  final String? disabledColor;
  final Object? borderRadius;
  final Object? borderWidth;
  final Object? fontSize;
  final MpInsets? padding;
  final MpWidget? prefix;
  final MpWidget? suffix;
  final MpWidget? error;
  final MpWidget? helper;
  final MpWidget? counter;
  final MpWidget? selectedIndicator;
  final MpWidget? unselectedIndicator;
  @override
  Map<String, Object?> toJson() => encodeMpMap({
    if (backgroundColor != null)
      'backgroundColor': _property('backgroundColor', backgroundColor!),
    if (textColor != null) 'textColor': _property('textColor', textColor!),
    if (cursorColor != null)
      'cursorColor': _property('cursorColor', cursorColor!),
    if (hintColor != null) 'hintColor': _property('hintColor', hintColor!),
    if (borderColor != null)
      'borderColor': _property('borderColor', borderColor!),
    if (focusedBorderColor != null)
      'focusedBorderColor': _property(
        'focusedBorderColor',
        focusedBorderColor!,
      ),
    if (errorColor != null) 'errorColor': _property('errorColor', errorColor!),
    if (labelColor != null) 'labelColor': _property('labelColor', labelColor!),
    if (helperColor != null)
      'helperColor': _property('helperColor', helperColor!),
    if (selectionColor != null)
      'selectionColor': _property('selectionColor', selectionColor!),
    if (indicatorColor != null)
      'indicatorColor': _property('indicatorColor', indicatorColor!),
    if (disabledColor != null)
      'disabledColor': _property('disabledColor', disabledColor!),
    if (borderRadius != null)
      'borderRadius': _property('borderRadius', borderRadius!),
    if (borderWidth != null)
      'borderWidth': _property('borderWidth', borderWidth!),
    if (fontSize != null) 'fontSize': _property('fontSize', fontSize!),
    if (padding != null) 'padding': _property('padding', padding!),
  });
  Map<String, MpWidget?> get slots => {
    'prefix': prefix,
    'suffix': suffix,
    'error': error,
    'helper': helper,
    'counter': counter,
    'selectedIndicator': selectedIndicator,
    'unselectedIndicator': unselectedIndicator,
  };
}

final class MpDialogStyle implements MpJsonEncodable {
  const MpDialogStyle({this.backgroundColor, this.borderRadius, this.padding});
  final String? backgroundColor;
  final Object? borderRadius;
  final MpInsets? padding;
  @override
  Map<String, Object?> toJson() => encodeMpMap({
    if (backgroundColor != null)
      'backgroundColor': _property('backgroundColor', backgroundColor!),
    if (borderRadius != null)
      'borderRadius': _property('borderRadius', borderRadius!),
    if (padding != null) 'padding': _property('padding', padding!),
  });
}
