part of '../../mp_screen_renderer.dart';

/// Expand at most eight inherited variants. Nested theme scopes can together
/// form a cycle even when each document was independently valid.
Iterable<Map<String, dynamic>> _variantLayers(
  _MpThemeData? theme,
  String? name,
) {
  if (theme == null || name == null || !theme.typography.containsKey(name)) {
    return const [];
  }
  final seen = <String>{};
  final layers = <Map<String, dynamic>>[];
  while (name != null && seen.length < 8 && seen.add(name)) {
    final raw = theme.typography[name]?.raw;
    if (raw == null) break;
    layers.add(raw);
    name = raw['inherit'] as String?;
  }
  return layers.reversed;
}

Map<String, dynamic> _styleLayers(
  BuildContext context,
  _MpRenderBindings bindings,
  Map? local, {
  String? variant,
  double? width,
}) {
  if (local == null && variant == null) return <String, dynamic>{};
  final result = <String, dynamic>{};
  final breakpoints = _MpResponsiveScope.of(context);
  for (final layer in [
    if (variant != null) ..._variantLayers(bindings.theme, variant),
    if (local?['inherit'] != null)
      ..._variantLayers(bindings.theme, local!['inherit'] as String),
    if (local != null) local,
  ]) {
    result.addAll(layer.cast<String, dynamic>());
    if (layer['medium'] == null && layer['expanded'] == null) continue;
    final available = width ?? MediaQuery.sizeOf(context).width;
    if (available >= breakpoints.mediumMinWidth && layer['medium'] is Map) {
      result.addAll((layer['medium'] as Map).cast<String, dynamic>());
    }
    if (available >= breakpoints.expandedMinWidth && layer['expanded'] is Map) {
      result.addAll((layer['expanded'] as Map).cast<String, dynamic>());
    }
  }
  return result;
}

Map<String, dynamic> _paragraphStyle(
  BuildContext context,
  _MpNode node,
  _MpRenderBindings bindings,
  double? width,
) {
  final props = node.props;
  final style = _styleLayers(
    context,
    bindings,
    props['style'] as Map?,
    variant: props['variant'] as String?,
    width: width,
  );
  for (final key in props['_explicitTextProps'] as List? ?? const []) {
    style[key as String] = props[key];
  }
  if (width != null) {
    final points = _MpResponsiveScope.of(context);
    if (width >= points.mediumMinWidth) {
      style.addAll(
        (props['medium'] as Map?)?.cast<String, dynamic>() ?? const {},
      );
    }
    if (width >= points.expandedMinWidth) {
      style.addAll(
        (props['expanded'] as Map?)?.cast<String, dynamic>() ?? const {},
      );
    }
  }
  return style;
}

Iterable<Map> _spanStyles(List spans) sync* {
  for (final span in spans.cast<Map>()) {
    if (span['style'] case final Map style) yield style;
    if (span['children'] case final List children) yield* _spanStyles(children);
  }
}

Widget _paragraphLayout(
  BuildContext context,
  _MpNode node,
  _MpRenderBindings bindings,
  Widget Function(BuildContext, double?) build,
) {
  final props = node.props;
  bool responsive(Map? map) =>
      map?['medium'] != null ||
      map?['expanded'] != null ||
      map?['gradient'] != null;
  final local = props['style'] as Map?;
  bool responsiveSpan(Map style) =>
      responsive(style) ||
      _variantLayers(
        bindings.theme,
        style['inherit'] as String?,
      ).any(responsive);
  if (!responsive(props) &&
      (node.type != 'richText' ||
          !_spanStyles(props['spans'] as List).any(responsiveSpan)) &&
      !responsive(local) &&
      !_variantLayers(
        bindings.theme,
        props['variant'] as String?,
      ).any(responsive) &&
      !_variantLayers(
        bindings.theme,
        local?['inherit'] as String?,
      ).any(responsive)) {
    return build(context, null);
  }
  return LayoutBuilder(
    builder: (context, box) => build(
      context,
      box.hasBoundedWidth ? box.maxWidth : MediaQuery.sizeOf(context).width,
    ),
  );
}

TextHeightBehavior? _heightBehavior(Map props) {
  if (props['leadingDistribution'] == null &&
      props['applyHeightToFirstAscent'] == null &&
      props['applyHeightToLastDescent'] == null) {
    return null;
  }
  return TextHeightBehavior(
    applyHeightToFirstAscent:
        props['applyHeightToFirstAscent'] as bool? ?? true,
    applyHeightToLastDescent:
        props['applyHeightToLastDescent'] as bool? ?? true,
    leadingDistribution: props['leadingDistribution'] == 'even'
        ? TextLeadingDistribution.even
        : TextLeadingDistribution.proportional,
  );
}

TextWidthBasis _widthBasis(Map props) =>
    props['textWidthBasis'] == 'longestLine'
    ? TextWidthBasis.longestLine
    : TextWidthBasis.parent;

StrutStyle? _strut(Map props, TextStyle style) => props['strutHeight'] == null
    ? null
    : StrutStyle.fromTextStyle(
        style,
        height: (props['strutHeight'] as num).toDouble(),
      );

String? _textLabel(_MpRenderBindings bindings, Map props) {
  final label = props['semanticLabel'] as String?;
  return label == null ? null : bindings.resolveText(label, limit: 1024);
}

Paint? _textPaint(
  Map<String, dynamic> style,
  _MpRenderBindings bindings,
  TextStyle base,
  double width,
) {
  final gradient = style['gradient'] as Map?;
  final stroke = style['strokeWidth'] as num?;
  if (gradient == null && stroke == null) return null;
  final paint = Paint();
  if (stroke != null) {
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = stroke.toDouble();
    final color = style['strokeColor'] ?? style['color'];
    paint.color = color == null
        ? base.color ?? const Color(0xff263238)
        : _mpDesignColor(
            color as String,
            bindings,
            base.color ?? const Color(0xff263238),
          );
  }
  if (gradient != null) {
    final (begin, end) = switch (gradient['direction']) {
      'horizontal' => (Alignment.centerLeft, Alignment.centerRight),
      'diagonal' => (Alignment.topLeft, Alignment.bottomRight),
      _ => (Alignment.topCenter, Alignment.bottomCenter),
    };
    paint.shader =
        LinearGradient(
          begin: begin,
          end: end,
          colors: [
            for (final c in gradient['colors'] as List)
              _mpDesignColor(c as String, bindings, const Color(0xff263238)),
          ],
        ).createShader(
          Rect.fromLTWH(
            0,
            0,
            math.max(1, width),
            math.max(1, (base.fontSize ?? 15) * (base.height ?? 1.2)),
          ),
        );
  }
  return paint;
}

/// Only opted-in text incurs additional layout work.
class _FittedParagraph extends StatefulWidget {
  const _FittedParagraph({
    required this.data,
    required this.node,
    required this.bindings,
    required this.style,
    required this.direction,
    required this.render,
  });
  final String data;
  final _MpNode node;
  final _MpRenderBindings bindings;
  final TextStyle style;
  final TextDirection direction;
  final Widget Function(String, TextStyle, bool) render;
  @override
  State<_FittedParagraph> createState() => _FittedParagraphState();
}

class _FittedParagraphState extends State<_FittedParagraph> {
  bool expanded = false;
  @override
  void didUpdateWidget(_FittedParagraph old) {
    super.didUpdateWidget(old);
    if (widget.data != old.data) expanded = false;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final props = widget.node.props;
      final lines = props['maxLines'] as int?;
      final wrap = props['softWrap'] != false;
      final scaler = MediaQuery.textScalerOf(context);
      final inherited = DefaultTextStyle.of(context).style;
      final source = widget.data;
      bool fits(String data, TextStyle style) {
        final effective = inherited.merge(style);
        final painter = TextPainter(
          text: TextSpan(text: data, style: effective),
          textDirection: widget.direction,
          textScaler: scaler,
          maxLines: lines,
          locale:
              _mpLocale(props['locale'] as String?) ??
              Localizations.maybeLocaleOf(context),
          textHeightBehavior: _heightBehavior(props),
          strutStyle: _strut(props, style),
          textWidthBasis: _widthBasis(props),
        );
        try {
          painter.layout(maxWidth: wrap ? box.maxWidth : double.infinity);
          return !painter.didExceedMaxLines &&
              painter.height <= box.maxHeight &&
              (wrap ? painter.minIntrinsicWidth : painter.width) <=
                  box.maxWidth + 0.01;
        } finally {
          painter.dispose();
        }
      }

      var style = widget.style;
      if (fits(source, style)) return widget.render(source, style, false);
      if (props['autoSize'] == true) {
        var high = style.fontSize ?? 15;
        var low = math.min(
          high,
          (props['minFontSize'] as num?)?.toDouble() ?? 10,
        );
        for (var i = 0; i < 8 && high - low > 0.25; i++) {
          final size = (low + high) / 2;
          if (fits(source, style.copyWith(fontSize: size))) {
            low = size;
          } else {
            high = size;
          }
        }
        style = style.copyWith(fontSize: low);
        if (fits(source, style)) return widget.render(source, style, false);
      }
      final canExpand = props['expandable'] == true;
      final open = canExpand && expanded;
      var visible = source;
      final suffix = props['ellipsis'] as String?;
      if (!open && suffix != null) {
        final parts = source.characters.toList();
        var lo = 0, hi = parts.length;
        while (lo < hi) {
          final mid = (lo + hi + 1) ~/ 2;
          if (fits(parts.take(mid).join() + suffix, style)) {
            lo = mid;
          } else {
            hi = mid - 1;
          }
        }
        visible = parts.take(lo).join() + suffix;
      }
      final text = widget.render(visible, style, open);
      if (!canExpand) return text;
      final label = open
          ? props['lessLabel'] as String? ?? 'Show less'
          : props['moreLabel'] as String? ?? 'Read more';
      void toggle() => setState(() => expanded = !expanded);
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          text,
          Semantics(
            button: true,
            expanded: open,
            child: FocusableActionDetector(
              shortcuts: const {
                SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
                SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
              },
              actions: {
                ActivateIntent: CallbackAction<ActivateIntent>(
                  onInvoke: (_) {
                    toggle();
                    return null;
                  },
                ),
              },
              child: GestureDetector(
                onTap: toggle,
                behavior: HitTestBehavior.opaque,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 48,
                    minWidth: 48,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: 1,
                    heightFactor: 1,
                    child: Text(
                      widget.bindings.resolveText(label, limit: 64),
                      style: const TextStyle(
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}
