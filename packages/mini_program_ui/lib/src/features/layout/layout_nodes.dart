import '../../core/mp_action.dart';
import '../../core/mp_node.dart';
import '../shared/presentation_validation.dart';
import 'decoration_models.dart';
import 'responsive_models.dart';

MpNode buildColumnNode({required List<MpNode> children}) {
  return MpNode('column', children: children);
}

MpNode buildRowNode({required List<MpNode> children}) {
  return MpNode('row', children: children);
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
  final padding = widgetSpacing(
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
      if (backgroundColor != null)
        'backgroundColor': themeTypographyColor(backgroundColor),
      if (borderColor != null) 'borderColor': themeTypographyColor(borderColor),
      if (borderRadius != null)
        'borderRadius': nonNegativeWidgetNumber(borderRadius, 'borderRadius'),
      if (borderWidth != null)
        'borderWidth': nonNegativeWidgetNumber(borderWidth, 'borderWidth'),
      if (height != null) 'height': nonNegativeWidgetNumber(height, 'height'),
      if (padding.isNotEmpty) 'padding': padding,
      if (width != null) 'width': nonNegativeWidgetNumber(width, 'width'),
      if (gradient != null) 'gradient': gradient,
      if (shadows.isNotEmpty) 'shadows': shadows,
      if (clip) 'clip': true,
    },
    children: <MpNode>[child],
  );
}

MpNode buildScrollViewNode({
  required MpNode child,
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
  return MpNode(
    'scrollView',
    props: <String, Object?>{if (padding.isNotEmpty) 'padding': padding},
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
  required List<MpNode> children,
  String alignment = 'topLeft',
  bool clip = true,
}) {
  return MpNode(
    'stack',
    props: <String, Object?>{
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
