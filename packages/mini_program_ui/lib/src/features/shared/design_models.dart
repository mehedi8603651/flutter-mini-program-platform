import 'package:mini_program_contracts/mini_program_contracts.dart';
import '../../core/mp_json.dart';
import '../../core/mp_node.dart';
import '../../core/mp_action.dart';
import '../layout/decoration_models.dart';

enum MpTextDirection { auto, ltr, rtl }

enum MpTextAlign { left, center, right, start, end, justify }

enum MpTextOverflow { clip, ellipsis, fade, visible }

enum MpMainAxisAlignment {
  start,
  end,
  center,
  spaceBetween,
  spaceAround,
  spaceEvenly,
}

enum MpCrossAxisAlignment { start, end, center, stretch, baseline }

enum MpMainAxisSize { min, max }

enum MpTextDecoration { none, underline, overline, lineThrough }

enum MpFontWeight {
  thin,
  light,
  regular,
  medium,
  semibold,
  bold,
  black,
  w100,
  w200,
  w300,
  w400,
  w500,
  w600,
  w700,
  w800,
  w900,
}

enum MpDecorationStyle { solid, doubleLine, dotted, dashed, wavy }

enum MpPlaceholderAlignment {
  middle,
  top,
  bottom,
  baseline,
  aboveBaseline,
  belowBaseline,
}

enum MpTextBaseline { alphabetic, ideographic }

enum MpTextWidthBasis { parent, longestLine }

enum MpLeadingDistribution { proportional, even }

Map<String, Object?> _checked(
  Map<String, Object?> map,
  void Function(Map<String, dynamic>) validate,
) {
  try {
    validate(map);
  } on FormatException catch (e) {
    throw ArgumentError(e.message);
  }
  return map;
}

final class MpInsets implements MpJsonEncodable {
  const MpInsets.only({
    this.left = 0,
    this.top = 0,
    this.right = 0,
    this.bottom = 0,
  });
  const MpInsets.all(Object value)
    : this.only(left: value, top: value, right: value, bottom: value);
  const MpInsets.symmetric({Object horizontal = 0, Object vertical = 0})
    : this.only(
        left: horizontal,
        right: horizontal,
        top: vertical,
        bottom: vertical,
      );
  final Object left, right, top, bottom;
  @override
  Map<String, Object?> toJson() => _checked({
    'left': left,
    'top': top,
    'right': right,
    'bottom': bottom,
  }, (map) => MpDesignValidation.insets(map, 'insets'));
}

final class MpBorderRadius implements MpJsonEncodable {
  const MpBorderRadius.only({
    this.topLeft = 0,
    this.topRight = 0,
    this.bottomLeft = 0,
    this.bottomRight = 0,
  });
  const MpBorderRadius.all(Object value)
    : this.only(
        topLeft: value,
        topRight: value,
        bottomLeft: value,
        bottomRight: value,
      );
  final Object topLeft, topRight, bottomLeft, bottomRight;
  @override
  Map<String, Object?> toJson() => _checked({
    'topLeft': topLeft,
    'topRight': topRight,
    'bottomLeft': bottomLeft,
    'bottomRight': bottomRight,
  }, (map) => MpDesignValidation.insets(map, 'radius', corners: true));
}

final class MpConstraints implements MpJsonEncodable {
  const MpConstraints({
    this.minWidth,
    this.minHeight,
    this.maxWidth,
    this.maxHeight,
  });
  final num? minWidth, minHeight, maxWidth, maxHeight;
  @override
  Map<String, Object?> toJson() => _checked({
    if (minWidth != null) 'minWidth': minWidth,
    if (minHeight != null) 'minHeight': minHeight,
    if (maxWidth != null) 'maxWidth': maxWidth,
    if (maxHeight != null) 'maxHeight': maxHeight,
  }, (map) => MpDesignValidation.constraints(map, 'constraints'));
}

final class MpBorderSide implements MpJsonEncodable {
  const MpBorderSide({this.color = '#000000', this.width = 1});
  final String color;
  final Object width;
  @override
  Map<String, Object?> toJson() => {'color': color, 'width': width};
}

final class MpBorder implements MpJsonEncodable {
  const MpBorder({this.left, this.top, this.right, this.bottom});
  const MpBorder.all(MpBorderSide side)
    : this(left: side, top: side, right: side, bottom: side);
  final MpBorderSide? left, top, right, bottom;
  @override
  Map<String, Object?> toJson() => {
    if (left != null) 'left': left!.toJson(),
    if (top != null) 'top': top!.toJson(),
    if (right != null) 'right': right!.toJson(),
    if (bottom != null) 'bottom': bottom!.toJson(),
  };
}

final class MpRadialGradient implements MpJsonEncodable {
  const MpRadialGradient({required this.colors, this.radius = 0.5});
  final List<String> colors;
  final num radius;
  @override
  Map<String, Object?> toJson() => {
    'colors': colors,
    'radius': radius,
    'direction': 'radial',
  };
}

final class MpDecoration implements MpJsonEncodable {
  const MpDecoration({
    this.color,
    this.borderRadius,
    this.border,
    this.gradient,
    this.image,
    this.shape = 'rectangle',
    this.shadows = const [],
    this.shadowToken,
  });
  final String? color, shadowToken;
  final MpBorderRadius? borderRadius;
  final MpBorder? border;
  final MpJsonEncodable? gradient;
  final MpWidget? image;
  final String shape;
  final List<MpBoxShadow> shadows;
  @override
  Map<String, Object?> toJson() => _checked({
    if (color != null) 'color': color,
    if (borderRadius != null) 'borderRadius': borderRadius!.toJson(),
    if (border != null) 'border': border!.toJson(),
    if (gradient != null) 'gradient': gradient!.toJson(),
    if (image != null) 'image': MpContext.resolve(image!).toJson(),
    'shape': shape,
    if (shadowToken != null)
      'shadows': '@$shadowToken'
    else if (shadows.isNotEmpty)
      'shadows': shadows.map((s) => s.toJson()).toList(),
  }, (map) => MpDesignValidation.decoration(map, 'decoration'));
}

final class MpTextStyle implements MpJsonEncodable {
  const MpTextStyle({
    this.size,
    this.weight,
    this.color,
    this.medium,
    this.expanded,
    this.inherit,
    this.backgroundColor,
    this.decorationColor,
    this.decorationThickness,
    this.decorationStyle,
    this.gradient,
    this.strokeWidth,
    this.strokeColor,
    this.fontFamilyFallback = const [],
    this.fontFeatures = const {},
    this.fontVariations = const {},
    this.italic,
    this.decoration,
    this.lineHeight,
    this.letterSpacing,
    this.wordSpacing,
    this.fontFamily,
    this.shadows = const [],
    this.shadowToken,
  });
  final Object? size, lineHeight, letterSpacing, wordSpacing;
  final MpFontWeight? weight;
  final String? color, fontFamily, shadowToken;
  final MpTextStyle? medium, expanded;
  final String? inherit, backgroundColor, decorationColor, strokeColor;
  final num? decorationThickness, strokeWidth;
  final MpDecorationStyle? decorationStyle;
  final MpLinearGradient? gradient;
  final List<String> fontFamilyFallback;
  final Map<String, int> fontFeatures;
  final Map<String, num> fontVariations;
  final bool? italic;
  final MpTextDecoration? decoration;
  final List<MpBoxShadow> shadows;
  @override
  Map<String, Object?> toJson() => _checked({
    if (size != null) 'size': size,
    if (weight != null) 'weight': weight!.name,
    if (color != null) 'color': color,
    if (medium != null) 'medium': medium!.toJson(),
    if (expanded != null) 'expanded': expanded!.toJson(),
    if (inherit != null) 'inherit': inherit,
    if (backgroundColor != null) 'backgroundColor': backgroundColor,
    if (decorationColor != null) 'decorationColor': decorationColor,
    if (decorationThickness != null) 'decorationThickness': decorationThickness,
    if (decorationStyle != null)
      'decorationStyle': decorationStyle == MpDecorationStyle.doubleLine
          ? 'double'
          : decorationStyle!.name,
    if (gradient != null) 'gradient': gradient!.toJson(),
    if (strokeWidth != null) 'strokeWidth': strokeWidth,
    if (strokeColor != null) 'strokeColor': strokeColor,
    if (fontFamilyFallback.isNotEmpty) 'fontFamilyFallback': fontFamilyFallback,
    if (fontFeatures.isNotEmpty) 'fontFeatures': fontFeatures,
    if (fontVariations.isNotEmpty) 'fontVariations': fontVariations,
    if (italic != null) 'italic': italic,
    if (decoration != null) 'decoration': decoration!.name,
    if (lineHeight != null) 'lineHeight': lineHeight,
    if (letterSpacing != null) 'letterSpacing': letterSpacing,
    if (wordSpacing != null) 'wordSpacing': wordSpacing,
    if (fontFamily != null) 'fontFamily': fontFamily,
    if (shadowToken != null)
      'shadows': '@$shadowToken'
    else if (shadows.isNotEmpty)
      'shadows': shadows.map((s) => s.toJson()).toList(),
  }, (map) => MpDesignValidation.textStyle(map, 'textStyle'));
}

sealed class MpInlineSpan implements MpJsonEncodable {
  const MpInlineSpan();
}

final class MpTextSpan extends MpInlineSpan {
  const MpTextSpan({
    required this.text,
    this.style,
    this.action,
    this.semanticLabel,
    this.children = const [],
  });
  final String? semanticLabel;
  final List<MpInlineSpan> children;
  final String text;
  final MpTextStyle? style;
  final MpAction? action;
  @override
  Map<String, Object?> toJson() => {
    'text': text,
    if (semanticLabel != null) 'semanticLabel': semanticLabel,
    if (children.isNotEmpty)
      'children': children.map((s) => s.toJson()).toList(),
    if (style != null) 'style': style!.toJson(),
    if (action != null) 'action': action!.toJson(),
  };
}

final class MpWidgetSpan extends MpInlineSpan {
  const MpWidgetSpan({
    required this.child,
    this.alignment = MpPlaceholderAlignment.middle,
    this.baseline,
  });
  final MpPlaceholderAlignment alignment;
  final MpTextBaseline? baseline;
  final MpWidget child;
  @override
  Map<String, Object?> toJson() => {
    'child': MpContext.resolve(child).toJson(),
    if (alignment != MpPlaceholderAlignment.middle) 'alignment': alignment.name,
    if (baseline != null) 'baseline': baseline!.name,
  };
}

final class MpThemeData implements MpJsonEncodable {
  const MpThemeData({
    this.colors = const {},
    this.spacing = const {},
    this.radii = const {},
    this.typography = const {},
    this.shadows = const {},
    this.components = const {},
  });
  final Map<String, String> colors;
  final Map<String, num> spacing, radii;
  final Map<String, MpTextStyle> typography;
  final Map<String, List<MpBoxShadow>> shadows;
  final Map<String, MpJsonEncodable> components;
  @override
  Map<String, Object?> toJson() => _checked(
    encodeMpMap({
      if (colors.isNotEmpty) 'colors': colors,
      if (spacing.isNotEmpty) 'spacing': spacing,
      if (radii.isNotEmpty) 'radii': radii,
      if (typography.isNotEmpty) 'typography': typography,
      if (shadows.isNotEmpty) 'shadows': shadows,
      if (components.isNotEmpty) 'components': components,
    }),
    MpDesignValidation.theme,
  );
}
