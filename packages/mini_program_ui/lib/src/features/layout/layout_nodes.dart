import 'package:mini_program_contracts/mini_program_contracts.dart';
import '../../core/mp_action.dart';
import '../../core/mp_node.dart';
import '../shared/presentation_validation.dart';
import '../shared/design_models.dart';
import 'decoration_models.dart';
import 'responsive_models.dart';

MpNode buildColumnNode({
  required List<MpNode> children,
  MpMainAxisAlignment? mainAxisAlignment,
  MpCrossAxisAlignment? crossAxisAlignment,
  MpMainAxisSize? mainAxisSize,
  Object? spacing,
  String? textDirection,
  String? verticalDirection,
}) => buildFlexNode(
  direction: 'vertical',
  children: children,
  mainAxisAlignment: mainAxisAlignment,
  crossAxisAlignment: crossAxisAlignment,
  mainAxisSize: mainAxisSize,
  spacing: spacing,
  textDirection: textDirection,
  verticalDirection: verticalDirection,
);

MpNode buildRowNode({
  required List<MpNode> children,
  MpMainAxisAlignment? mainAxisAlignment,
  MpCrossAxisAlignment? crossAxisAlignment,
  MpMainAxisSize? mainAxisSize,
  Object? spacing,
  String? textDirection,
  String? verticalDirection,
}) => buildFlexNode(
  direction: 'horizontal',
  children: children,
  mainAxisAlignment: mainAxisAlignment,
  crossAxisAlignment: crossAxisAlignment,
  mainAxisSize: mainAxisSize,
  spacing: spacing,
  textDirection: textDirection,
  verticalDirection: verticalDirection,
);

MpNode buildFlexNode({
  required String direction,
  required List<MpNode> children,
  MpMainAxisAlignment? mainAxisAlignment,
  MpCrossAxisAlignment? crossAxisAlignment,
  MpMainAxisSize? mainAxisSize,
  Object? spacing,
  String? textDirection,
  String? verticalDirection,
}) {
  if (direction != 'horizontal' && direction != 'vertical') {
    throw ArgumentError.value(direction, 'direction');
  }
  if (direction == 'vertical' &&
      crossAxisAlignment == MpCrossAxisAlignment.baseline) {
    throw ArgumentError(
      'Baseline alignment is only supported by horizontal rows.',
    );
  }
  if (textDirection != null && !{'ltr', 'rtl'}.contains(textDirection)) {
    throw ArgumentError.value(textDirection, 'textDirection');
  }
  if (verticalDirection != null &&
      !{'up', 'down'}.contains(verticalDirection)) {
    throw ArgumentError.value(verticalDirection, 'verticalDirection');
  }
  if (spacing != null) {
    try {
      MpDesignValidation.metric(spacing, 'spacing', max: 1024);
    } on FormatException catch (e) {
      throw ArgumentError(e.message);
    }
  }
  return MpNode(
    direction == 'horizontal' ? 'row' : 'column',
    props: <String, Object?>{
      if (mainAxisAlignment != null)
        'mainAxisAlignment': mainAxisAlignment.name,
      if (crossAxisAlignment != null)
        'crossAxisAlignment': crossAxisAlignment.name,
      if (mainAxisSize != null) 'mainAxisSize': mainAxisSize.name,
      if (spacing != null) 'spacing': spacing,
      if (textDirection != null) 'textDirection': textDirection,
      if (verticalDirection != null) 'verticalDirection': verticalDirection,
    },
    children: children,
  );
}

MpNode buildDesignBox(String type, MpNode? child, Map<String, Object?> props) {
  if (props['alignment'] is String) {
    widgetAlignment(props['alignment'] as String);
  }
  final fit = props['fit'];
  if (fit is String &&
      !{
        'fill',
        'contain',
        'cover',
        'fitWidth',
        'fitHeight',
        'none',
        'scaleDown',
      }.contains(fit)) {
    throw ArgumentError.value(fit, 'fit');
  }
  if (type == 'fractionallySizedBox' &&
      props['widthFactor'] == null &&
      props['heightFactor'] == null) {
    throw ArgumentError('At least one fractional dimension is required.');
  }
  for (final key in const ['widthFactor', 'heightFactor', 'dimension']) {
    final value = props[key];
    if (value is num &&
        (!value.isFinite ||
            value < 0 ||
            value > (key == 'dimension' ? 4096 : 1))) {
      throw ArgumentError.value(value, key);
    }
  }
  return MpNode(
    type,
    props: props,
    children: <MpNode>[if (child != null) child],
  );
}

MpNode buildPageNode({
  required MpNode child,
  String? backgroundColor,
  bool safeArea = true,
  MpResponsiveBreakpoints? breakpoints,
}) {
  return MpNode(
    'page',
    props: <String, Object?>{
      if (backgroundColor != null)
        'backgroundColor': widgetColor(backgroundColor, 'backgroundColor'),
      if (breakpoints != null) 'breakpoints': breakpoints.toJson(),
      'safeArea': safeArea,
    },
    children: <MpNode>[child],
  );
}

MpNode buildResponsiveNode({
  required MpNode compact,
  MpNode? medium,
  MpNode? expanded,
}) {
  return MpNode(
    'responsive',
    props: <String, Object?>{
      'hasExpanded': expanded != null,
      'hasMedium': medium != null,
    },
    children: <MpNode>[
      compact,
      if (medium != null) medium,
      if (expanded != null) expanded,
    ],
  );
}

MpNode buildConstrainedContentNode({
  required MpNode child,
  num maxWidth = 1200,
  num paddingHorizontal = 16,
}) {
  if (!maxWidth.isFinite || maxWidth <= 0 || maxWidth > 10000) {
    throw ArgumentError.value(
      maxWidth,
      'maxWidth',
      'Content maxWidth must be finite and between 1 and 10000.',
    );
  }
  if (!paddingHorizontal.isFinite ||
      paddingHorizontal < 0 ||
      paddingHorizontal > 256) {
    throw ArgumentError.value(
      paddingHorizontal,
      'paddingHorizontal',
      'Horizontal padding must be finite and between 0 and 256.',
    );
  }
  return MpNode(
    'constrainedContent',
    props: <String, Object?>{
      'maxWidth': maxWidth,
      'paddingHorizontal': paddingHorizontal,
    },
    children: <MpNode>[child],
  );
}

MpNode buildSizedBoxNode({num? width, num? height}) {
  if (width == null && height == null) {
    throw ArgumentError('Provide width, height, or both for Mp.sizedBox.');
  }
  return MpNode(
    'sizedBox',
    props: <String, Object?>{
      if (width != null) 'width': width,
      if (height != null) 'height': height,
    },
  );
}

MpNode buildPaddingNode({
  required MpNode child,
  num? all,
  num? horizontal,
  num? vertical,
  num? left,
  num? top,
  num? right,
  num? bottom,
}) {
  return MpNode(
    'padding',
    props: <String, Object?>{
      'padding': widgetSpacing(
        all: all,
        horizontal: horizontal,
        vertical: vertical,
        left: left,
        top: top,
        right: right,
        bottom: bottom,
      ),
    },
    children: <MpNode>[child],
  );
}

MpNode buildAlignNode({required MpNode child, String alignment = 'center'}) {
  return MpNode(
    'align',
    props: <String, Object?>{'alignment': widgetAlignment(alignment)},
    children: <MpNode>[child],
  );
}

MpNode buildCenterNode({required MpNode child}) {
  return MpNode('center', children: <MpNode>[child]);
}

MpNode buildSpacerNode({int flex = 1}) {
  return MpNode(
    'spacer',
    props: <String, Object?>{'flex': positiveWidgetInt(flex, 'flex')},
  );
}

MpNode buildExpandedNode({required MpNode child, int flex = 1}) {
  return MpNode(
    'expanded',
    props: <String, Object?>{'flex': positiveWidgetInt(flex, 'flex')},
    children: <MpNode>[child],
  );
}

MpNode buildFlexibleNode({
  required MpNode child,
  int flex = 1,
  String fit = 'loose',
}) {
  return MpNode(
    'flexible',
    props: <String, Object?>{
      'fit': widgetFlexFit(fit),
      'flex': positiveWidgetInt(flex, 'flex'),
    },
    children: <MpNode>[child],
  );
}

MpNode buildContainerNode({
  required MpNode child,
  MpInsets? padding,
  MpInsets? margin,
  MpDecoration? decoration,
  MpConstraints? constraints,
  String? alignment,
  num? width,
  num? height,
  num? paddingAll,
  num? paddingHorizontal,
  num? paddingVertical,
  num? paddingLeft,
  num? paddingTop,
  num? paddingRight,
  num? paddingBottom,
  String? backgroundColor,
  String? borderColor,
  num? borderWidth,
  num? borderRadius,
  MpLinearGradient? gradient,
  List<MpBoxShadow> shadows = const [],
  bool clip = false,
}) {
  if (shadows.length > 4) {
    throw ArgumentError.value(
      shadows.length,
      'shadows',
      'Use at most four shadows.',
    );
  }
  final legacyPadding = widgetSpacing(
    all: paddingAll,
    horizontal: paddingHorizontal,
    vertical: paddingVertical,
    left: paddingLeft,
    top: paddingTop,
    right: paddingRight,
    bottom: paddingBottom,
  );
  return MpNode(
    'container',
    props: <String, Object?>{
      if (padding != null) 'padding': padding,
      if (margin != null) 'margin': margin,
      if (decoration != null) 'decoration': decoration,
      if (constraints != null) 'constraints': constraints,
      if (alignment != null) 'alignment': widgetAlignment(alignment),
      if (backgroundColor != null)
        'backgroundColor': _designColor(backgroundColor),
      if (borderColor != null) 'borderColor': _designColor(borderColor),
      if (borderRadius != null)
        'borderRadius': nonNegativeWidgetNumber(borderRadius, 'borderRadius'),
      if (borderWidth != null)
        'borderWidth': nonNegativeWidgetNumber(borderWidth, 'borderWidth'),
      if (height != null) 'height': nonNegativeWidgetNumber(height, 'height'),
      if (legacyPadding.isNotEmpty && padding == null) 'padding': legacyPadding,
      if (width != null) 'width': nonNegativeWidgetNumber(width, 'width'),
      if (gradient != null) 'gradient': gradient,
      if (shadows.isNotEmpty) 'shadows': shadows,
      if (clip) 'clip': true,
    },
    children: <MpNode>[child],
  );
}

String _designColor(String value) =>
    (MpDesignValidation.binding(value) || MpDesignValidation.token(value))
    ? value
    : themeTypographyColor(value);

MpNode buildScrollViewNode({
  required MpNode child,
  String direction = 'vertical',
  bool reverse = false,
  bool scrollable = true,
  num? paddingAll,
  num? paddingHorizontal,
  num? paddingVertical,
  num? paddingLeft,
  num? paddingTop,
  num? paddingRight,
  num? paddingBottom,
}) {
  final padding = widgetSpacing(
    all: paddingAll,
    horizontal: paddingHorizontal,
    vertical: paddingVertical,
    left: paddingLeft,
    top: paddingTop,
    right: paddingRight,
    bottom: paddingBottom,
  );
  if (!{'vertical', 'horizontal'}.contains(direction)) {
    throw ArgumentError.value(direction, 'direction');
  }
  return MpNode(
    'scrollView',
    props: <String, Object?>{
      if (direction != 'vertical') 'direction': direction,
      if (reverse) 'reverse': true,
      if (!scrollable) 'scrollable': false,
      if (padding.isNotEmpty) 'padding': padding,
    },
    children: <MpNode>[child],
  );
}

MpNode buildSafeAreaNode({
  required MpNode child,
  bool left = true,
  bool top = true,
  bool right = true,
  bool bottom = true,
}) {
  return MpNode(
    'safeArea',
    props: <String, Object?>{
      'bottom': bottom,
      'left': left,
      'right': right,
      'top': top,
    },
    children: <MpNode>[child],
  );
}

MpNode buildVisibilityNode({
  required MpNode child,
  bool visible = true,
  bool maintainSize = false,
  bool maintainState = false,
}) {
  return MpNode(
    'visibility',
    props: <String, Object?>{
      'maintainSize': maintainSize,
      'maintainState': maintainState,
      'visible': visible,
    },
    children: <MpNode>[child],
  );
}

MpNode buildOpacityNode({
  required MpNode child,
  num opacity = 1,
  bool alwaysIncludeSemantics = false,
}) {
  return MpNode(
    'opacity',
    props: <String, Object?>{
      'alwaysIncludeSemantics': alwaysIncludeSemantics,
      'opacity': unitIntervalWidgetNumber(opacity, 'opacity'),
    },
    children: <MpNode>[child],
  );
}

MpNode buildAspectRatioNode({required MpNode child, required num aspectRatio}) {
  return MpNode(
    'aspectRatio',
    props: <String, Object?>{
      'aspectRatio': positiveWidgetNumber(aspectRatio, 'aspectRatio'),
    },
    children: <MpNode>[child],
  );
}

MpNode buildStackNode({
  String fit = 'loose',
  required List<MpNode> children,
  String alignment = 'topLeft',
  bool clip = true,
}) {
  return MpNode(
    'stack',
    props: <String, Object?>{
      'fit': {'loose', 'expand', 'passthrough'}.contains(fit)
          ? fit
          : (throw ArgumentError.value(fit, 'fit')),
      'alignment': widgetAlignment(alignment),
      'clip': clip,
    },
    children: requiredWidgetList(children, 'children'),
  );
}

MpNode buildPositionedNode({
  required MpNode child,
  num? left,
  num? top,
  num? right,
  num? bottom,
  num? width,
  num? height,
}) {
  return MpNode(
    'positioned',
    props: positionedConstraints(
      left: left,
      top: top,
      right: right,
      bottom: bottom,
      width: width,
      height: height,
    ),
    children: <MpNode>[child],
  );
}

MpNode buildDividerNode({
  num thickness = 1,
  num spacing = 12,
  String color = '#E5E7EB',
}) {
  return MpNode(
    'divider',
    props: <String, Object?>{
      'color': widgetColor(color, 'color'),
      'spacing': nonNegativeWidgetNumber(spacing, 'spacing'),
      'thickness': nonNegativeWidgetNumber(thickness, 'thickness'),
    },
  );
}

MpNode buildSectionNode({
  required String title,
  String? subtitle,
  required MpNode child,
  String? actionLabel,
  MpAction? action,
}) {
  final normalizedActionLabel = pairedActionLabel(
    action: action,
    actionLabel: actionLabel,
    owner: 'section',
  );
  return MpNode(
    'section',
    props: <String, Object?>{
      if (action != null) 'action': action,
      if (normalizedActionLabel != null) 'actionLabel': normalizedActionLabel,
      if (subtitle != null)
        'subtitle': requiredWidgetString(subtitle, 'subtitle'),
      'title': requiredWidgetString(title, 'title'),
    },
    children: <MpNode>[child],
  );
}
