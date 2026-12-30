import 'package:mini_program_contracts/mini_program_contracts.dart';

import '../../core/mp_node.dart';
import '../shared/presentation_validation.dart';
import '../shared/design_models.dart';

MpNode buildTextNode(
  String data, {
  int? level,
  bool selectable = false,
  MpTextStyle? style,
  MpTextStyle? medium,
  MpTextStyle? expanded,
  String? semanticLabel,
  MpTextWidthBasis? textWidthBasis,
  MpLeadingDistribution? leadingDistribution,
  bool? applyHeightToFirstAscent,
  bool? applyHeightToLastDescent,
  num? strutHeight,
  bool autoSize = false,
  num? minFontSize,
  bool expandable = false,
  String? moreLabel,
  String? lessLabel,
  String? ellipsis,
  num? size,
  String? color,
  String weight = 'regular',
  String align = 'start',
  int? maxLines,
  String overflow = 'clip',
  bool softWrap = true,
  num? lineHeight,
  String textDirection = 'auto',
  String? locale,
  String? variant,
}) {
  final normalizedLevel = level == null ? null : headingLevel(level);
  return _paragraph(level == null ? 'text' : 'heading', <String, Object?>{
    if (medium != null) 'medium': medium.toJson(),
    if (expanded != null) 'expanded': expanded.toJson(),
    if (semanticLabel != null) 'semanticLabel': semanticLabel,
    if (textWidthBasis != null) 'textWidthBasis': textWidthBasis.name,
    if (leadingDistribution != null)
      'leadingDistribution': leadingDistribution.name,
    if (applyHeightToFirstAscent != null)
      'applyHeightToFirstAscent': applyHeightToFirstAscent,
    if (applyHeightToLastDescent != null)
      'applyHeightToLastDescent': applyHeightToLastDescent,
    if (strutHeight != null) 'strutHeight': strutHeight,
    if (autoSize) 'autoSize': true,
    if (minFontSize != null) 'minFontSize': minFontSize,
    if (expandable) 'expandable': true,
    if (moreLabel != null) 'moreLabel': moreLabel,
    if (lessLabel != null) 'lessLabel': lessLabel,
    if (ellipsis != null) 'ellipsis': ellipsis,
    ..._textProps(
      data: data,
      defaultWeight: level == null ? 'regular' : 'bold',
      size: size,
      color: color,
      weight: weight,
      align: align,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
      lineHeight: lineHeight,
      textDirection: textDirection,
      locale: locale,
      variant: variant,
    ),
    if (selectable) 'selectable': true,
    if (style != null) 'style': style,
    if (normalizedLevel != null && normalizedLevel != 1)
      'level': normalizedLevel,
  });
}

MpNode buildRichTextNode({
  bool selectable = false,
  MpTextStyle? style,
  MpTextStyle? medium,
  MpTextStyle? expanded,
  String? semanticLabel,
  MpTextWidthBasis? textWidthBasis,
  MpLeadingDistribution? leadingDistribution,
  bool? applyHeightToFirstAscent,
  bool? applyHeightToLastDescent,
  num? strutHeight,
  int? maxLines,
  String overflow = 'clip',
  bool softWrap = true,
  String? locale,
  String? variant,
  required List<MpInlineSpan> spans,
  String align = 'start',
  String textDirection = 'auto',
}) {
  var count = 0;
  void check(List<MpInlineSpan> items, int depth) {
    if (depth > MpDesignValidation.maxSpanDepth ||
        (count += items.length) > MpDesignValidation.maxSpans) {
      throw ArgumentError('Too many nested spans');
    }
    for (final item in items.whereType<MpTextSpan>()) {
      if (item.children.isNotEmpty) check(item.children, depth + 1);
    }
  }

  check(spans, 1);
  return _paragraph('richText', <String, Object?>{
    if (medium != null) 'medium': medium.toJson(),
    if (expanded != null) 'expanded': expanded.toJson(),
    if (semanticLabel != null) 'semanticLabel': semanticLabel,
    if (textWidthBasis != null) 'textWidthBasis': textWidthBasis.name,
    if (leadingDistribution != null)
      'leadingDistribution': leadingDistribution.name,
    if (applyHeightToFirstAscent != null)
      'applyHeightToFirstAscent': applyHeightToFirstAscent,
    if (applyHeightToLastDescent != null)
      'applyHeightToLastDescent': applyHeightToLastDescent,
    if (strutHeight != null) 'strutHeight': strutHeight,
    if (maxLines != null) 'maxLines': maxLines,
    if (overflow != 'clip') 'overflow': widgetTextOverflow(overflow),
    if (!softWrap) 'softWrap': false,
    if (locale != null) 'locale': widgetLocale(locale),
    if (variant != null) 'variant': requiredWidgetString(variant, 'variant'),
    'align': widgetTextAlign(align),
    'textDirection': widgetTextDirection(textDirection),
    'spans': spans,
    if (selectable) 'selectable': true,
    if (style != null) 'style': style,
  });
}

MpNode buildMathNode(
  String data, {
  required bool display,
  required num? size,
  required String? color,
  required String weight,
  required String align,
  num? lineHeight,
  String? variant,
}) {
  if (data.length > MiniProgramLatexLimits.maxSourceLength) {
    throw ArgumentError('LaTeX content exceeds the maximum length.');
  }
  return MpNode(
    display ? 'formula' : 'mathText',
    props: _textProps(
      data: data,
      defaultWeight: 'regular',
      size: size,
      color: color,
      weight: weight,
      align: align,
      maxLines: null,
      overflow: 'clip',
      softWrap: true,
      lineHeight: lineHeight,
      textDirection: 'auto',
      locale: null,
      variant: variant,
    ),
  );
}

Map<String, Object?> _textProps({
  required String data,
  required String defaultWeight,
  required num? size,
  required String? color,
  required String weight,
  required String align,
  required int? maxLines,
  required String overflow,
  required bool softWrap,
  required num? lineHeight,
  required String textDirection,
  required String? locale,
  required String? variant,
}) {
  final normalizedWeight = widgetTextWeight(weight);
  final normalizedAlign = widgetTextAlign(align);
  final normalizedOverflow = widgetTextOverflow(overflow);
  final normalizedDirection = widgetTextDirection(textDirection);
  return <String, Object?>{
    'data': requiredWidgetString(data, 'data'),
    if (normalizedAlign != 'start') 'align': normalizedAlign,
    if (color != null) 'color': widgetColor(color, 'color'),
    if (lineHeight != null)
      'lineHeight': positiveWidgetNumber(lineHeight, 'lineHeight'),
    if (locale != null) 'locale': widgetLocale(locale),
    if (maxLines != null) 'maxLines': positiveWidgetInt(maxLines, 'maxLines'),
    if (normalizedOverflow != 'clip') 'overflow': normalizedOverflow,
    if (size != null) 'size': positiveWidgetNumber(size, 'size'),
    if (!softWrap) 'softWrap': false,
    if (normalizedDirection != 'auto') 'textDirection': normalizedDirection,
    if (variant != null) 'variant': requiredWidgetString(variant, 'variant'),
    if (normalizedWeight != defaultWeight) 'weight': normalizedWeight,
  };
}

MpNode _paragraph(String type, Map<String, Object?> props) {
  final node = MpNode(type, props: props);
  try {
    MpDesignValidation.paragraph(node.props, type);
    if (type == 'richText') MpDesignValidation.spans(node.props['spans'], type);
  } on FormatException catch (e) {
    throw ArgumentError(e.message);
  }
  return node;
}
