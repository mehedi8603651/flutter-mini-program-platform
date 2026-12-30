part of '../../mp_screen_renderer.dart';

class _MpText extends StatelessWidget {
  const _MpText({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) =>
      _paragraphLayout(context, node, bindings, _build);

  Widget _build(BuildContext context, double? width) {
    final isLatex = node.type == 'mathText' || node.type == 'formula';
    final source = _string(node, 'data');
    final data = !isLatex || _MpBindingResolver.isLatexDataBinding(source)
        ? bindings.resolveText(source)
        : source;
    final isHeading = node.type == 'heading';
    final defaultColor = isHeading
        ? const Color(0xFF111827)
        : const Color(0xFF263238);
    final defaultHeight = isHeading ? 1.2 : 1.35;
    final toolbar = _MpAppBarScope.maybeOf(context);
    final toolbarTextStyle = toolbar == null || isHeading
        ? null
        : DefaultTextStyle.of(context).style;
    final properties = _paragraphStyle(context, node, bindings, width);
    final effectiveStyle = _mpDesignTextStyle(
      context,
      properties,
      bindings,
      TextStyle(
        color: toolbar?.foregroundColor ?? defaultColor,
        fontSize: toolbarTextStyle?.fontSize ?? _defaultTextSize(node),
        fontWeight:
            toolbarTextStyle?.fontWeight ??
            _mpFontWeight(_string(node, 'weight')),
        height: toolbarTextStyle?.height ?? defaultHeight,
      ),
      width: width,
    );
    final textAlign = _mpTextAlign(_string(node, 'align'));
    final direction = _mpTextDirection(_string(node, 'textDirection'), data);
    if (isLatex) {
      if (data.length > MiniProgramLatexLimits.maxSourceLength) {
        return Text('LaTeX content is too long.', style: effectiveStyle);
      }
      final renderer = MiniProgramSdkScope.maybeOf(context)?.latexRenderer;
      if (renderer != null && data.isNotEmpty) {
        return Directionality(
          textDirection: direction,
          child: Builder(
            builder: (context) => renderer(
              context,
              data: data,
              display: node.type == 'formula',
              style: effectiveStyle,
              textAlign: textAlign,
            ),
          ),
        );
      }
    }
    Widget render(String value, TextStyle style, bool expanded) {
      final text = Text(
        value,
        semanticsLabel:
            _textLabel(bindings, node.props) ?? (value != data ? data : null),
        maxLines: expanded ? null : node.props['maxLines'] as int?,
        overflow: _mpTextOverflow(_string(node, 'overflow')),
        softWrap: expanded || _bool(node, 'softWrap'),
        textAlign: textAlign,
        textDirection: direction,
        locale: _mpLocale(node.props['locale'] as String?),
        textWidthBasis: _widthBasis(node.props),
        textHeightBehavior: _heightBehavior(node.props),
        strutStyle: _strut(node.props, style),
        style: style,
      );
      return _bool(node, 'selectable') ? SelectionArea(child: text) : text;
    }

    if (node.props['autoSize'] == true ||
        node.props['expandable'] == true ||
        node.props['ellipsis'] != null) {
      return _FittedParagraph(
        data: data,
        node: node,
        bindings: bindings,
        style: effectiveStyle,
        direction: direction,
        render: render,
      );
    }
    return render(data, effectiveStyle, false);
  }
}

/// Host-provided map of allowed font aliases to locally installed families.
class MpFontRegistry extends InheritedWidget {
  const MpFontRegistry({
    super.key,
    required this.families,
    required super.child,
  });
  final Map<String, String> families;
  static String? resolve(BuildContext context, String key) => context
      .dependOnInheritedWidgetOfExactType<MpFontRegistry>()
      ?.families[key];
  @override
  bool updateShouldNotify(MpFontRegistry oldWidget) =>
      !mapEquals(families, oldWidget.families);
}

class _MpRichText extends StatefulWidget {
  const _MpRichText({required this.node, required this.bindings});
  final _MpNode node;
  final _MpRenderBindings bindings;
  @override
  State<_MpRichText> createState() => _MpRichTextState();
}

class _MpRichTextState extends State<_MpRichText> {
  final _taps = <int, TapGestureRecognizer>{};
  @override
  void dispose() {
    for (final tap in _taps.values) {
      tap.dispose();
    }
    super.dispose();
  }

  void _dispatch(_MpAction action) {
    if (!mounted ||
        MiniProgramSdkScope.maybeOf(context)?.isForeground != true) {
      return;
    }
    MiniProgramInteractionSurface.userInput(context);
    unawaited(
      _MpActionDispatcher.dispatch(
        context,
        action,
        widget.bindings,
        const _MpActionCallContext(userGesture: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      _paragraphLayout(context, widget.node, widget.bindings, _build);

  Widget _build(BuildContext context, double? width) {
    final node = widget.node, bindings = widget.bindings;
    final base = _mpDesignTextStyle(
      context,
      _paragraphStyle(context, node, bindings, width),
      bindings,
      DefaultTextStyle.of(context).style,
      width: width,
    );
    final used = <int>{};
    var next = 0;
    var budget = MpDesignValidation.maxTextLength;
    List<InlineSpan> buildSpans(List raw, TextStyle parent) {
      final result = <InlineSpan>[];
      for (final span in raw.cast<Map>()) {
        final index = next++;
        if (span['child'] case final _MpNode child) {
          result.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.values.byName(
                span['alignment'] as String? ?? 'middle',
              ),
              baseline: TextBaseline.values.byName(
                span['baseline'] as String? ?? 'alphabetic',
              ),
              child: _MpNodeView(node: child, bindings: bindings),
            ),
          );
          continue;
        }
        TapGestureRecognizer? tap;
        if (span['action'] case final _MpAction action) {
          used.add(index);
          tap = _taps.putIfAbsent(index, TapGestureRecognizer.new)
            ..onTap = () => _dispatch(action);
        }
        final value = bindings.resolveText(
          span['text'] as String,
          limit: budget,
        );
        budget -= value.length;
        final local = span['style'] as Map?;
        final style = local == null
            ? parent
            : _mpDesignTextStyle(
                context,
                _styleLayers(context, bindings, local, width: width),
                bindings,
                parent,
                width: width,
              );
        result.add(
          TextSpan(
            text: value,
            style: style,
            recognizer: tap,
            semanticsLabel: _textLabel(bindings, span),
            children: span['children'] == null
                ? null
                : buildSpans(span['children'] as List, style),
          ),
        );
      }
      return result;
    }

    final children = buildSpans(node.props['spans'] as List, base);
    _taps.removeWhere((i, tap) {
      if (used.contains(i)) return false;
      tap.dispose();
      return true;
    });
    final direction = _mpTextDirection(
      _string(node, 'textDirection'),
      children.map((e) => e.toPlainText()).join(),
    );
    final text = Text.rich(
      TextSpan(children: children),
      semanticsLabel: _textLabel(bindings, node.props),
      maxLines: node.props['maxLines'] as int?,
      overflow: _mpTextOverflow(_string(node, 'overflow')),
      softWrap: _bool(node, 'softWrap'),
      locale: _mpLocale(node.props['locale'] as String?),
      textWidthBasis: _widthBasis(node.props),
      textHeightBehavior: _heightBehavior(node.props),
      strutStyle: _strut(node.props, base),
      style: base,
      textDirection: direction,
      textAlign: _mpTextAlign(_string(node, 'align')),
    );
    return _bool(node, 'selectable') ? SelectionArea(child: text) : text;
  }
}

TextStyle _mpDesignTextStyle(
  BuildContext context,
  Map<String, dynamic> style,
  _MpRenderBindings bindings,
  TextStyle base, {
  double? width,
}) {
  if (style.isEmpty) return base;
  final font = style['fontFamily'] as String?;
  final italic = style['italic'] as bool?;
  Color? optionalColor(String key) => style[key] == null
      ? null
      : _mpDesignColor(
          style[key] as String,
          bindings,
          base.color ?? const Color(0xff263238),
        );
  final fallback = style['fontFamilyFallback'] as List?;
  final features = style['fontFeatures'] as Map?;
  final axes = style['fontVariations'] as Map?;
  final result = base.copyWith(
    backgroundColor: optionalColor('backgroundColor'),
    decorationColor: optionalColor('decorationColor'),
    decorationThickness: (style['decorationThickness'] as num?)?.toDouble(),
    decorationStyle: style['decorationStyle'] == null
        ? null
        : TextDecorationStyle.values.byName(style['decorationStyle'] as String),
    fontFamilyFallback: fallback
        ?.cast<String>()
        .map((key) => MpFontRegistry.resolve(context, key))
        .whereType<String>()
        .toList(),
    fontFeatures: features == null
        ? null
        : [
            for (final e in features.entries)
              ui.FontFeature(e.key as String, e.value as int),
          ],
    fontVariations: axes == null
        ? null
        : [
            for (final e in axes.entries)
              ui.FontVariation(e.key as String, (e.value as num).toDouble()),
          ],
    color: style['color'] is String
        ? _mpDesignColor(
            style['color'] as String,
            bindings,
            base.color ?? const Color(0xFF263238),
          )
        : null,
    fontFamily: font == null ? null : MpFontRegistry.resolve(context, font),
    fontSize: style.containsKey('size')
        ? _mpMetric(
            style['size'],
            bindings,
            min: 1,
            max: 256,
            fallback: base.fontSize ?? 15,
          )
        : null,
    height: style.containsKey('lineHeight')
        ? _mpMetric(
            style['lineHeight'],
            bindings,
            min: 0.1,
            max: 10,
            fallback: base.height ?? 1.35,
          )
        : null,
    letterSpacing: style.containsKey('letterSpacing')
        ? _mpMetric(style['letterSpacing'], bindings, min: -16, max: 64)
        : null,
    wordSpacing: style.containsKey('wordSpacing')
        ? _mpMetric(style['wordSpacing'], bindings, min: -16, max: 64)
        : null,
    fontStyle: italic == null
        ? null
        : italic
        ? FontStyle.italic
        : FontStyle.normal,
    fontWeight: style['weight'] == null
        ? null
        : _mpFontWeight(style['weight'] as String),
    decoration: switch (style['decoration']) {
      'underline' => TextDecoration.underline,
      'lineThrough' => TextDecoration.lineThrough,
      'overline' => TextDecoration.overline,
      'none' => TextDecoration.none,
      _ => null,
    },
    shadows: _mpShadows(style['shadows'], bindings),
  );
  if (style['gradient'] == null && style['strokeWidth'] == null) return result;
  return result.copyWith(
    foreground: _textPaint(
      style,
      bindings,
      result,
      width ?? MediaQuery.sizeOf(context).width,
    ),
  );
}

class _MpSkeleton extends StatelessWidget {
  const _MpSkeleton({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    final color = _mpSkeletonColor(
      bindings.theme,
      node.props['colorToken'] as String?,
    );
    return switch (_string(node, 'variant')) {
      'circle' => _block(
        width: _double(node, 'size', fallback: 40),
        height: _double(node, 'size', fallback: 40),
        color: color,
        shape: BoxShape.circle,
      ),
      'text' => _block(
        width: _optionalDouble(node, 'width'),
        height: _double(node, 'height', fallback: 14),
        radius: _double(node, 'radius', fallback: 4),
        color: color,
      ),
      'card' => _block(
        width: _optionalDouble(node, 'width'),
        height: _double(node, 'height', fallback: 160),
        radius: _double(node, 'radius', fallback: 12),
        color: color,
      ),
      'list' => _list(color),
      _ => _block(
        width: _optionalDouble(node, 'width'),
        height: _optionalDouble(node, 'height'),
        radius: _double(node, 'radius', fallback: 8),
        color: color,
      ),
    };
  }

  Widget _list(Color color) {
    final count = _int(node, 'count', fallback: 3);
    final spacing = _double(node, 'spacing', fallback: 12);
    final children = <Widget>[];
    for (var index = 0; index < count; index += 1) {
      if (index > 0 && spacing > 0) {
        children.add(SizedBox(height: spacing));
      }
      children.add(
        _block(
          width: _optionalDouble(node, 'width'),
          height: _double(node, 'itemHeight', fallback: 72),
          radius: _double(node, 'radius', fallback: 8),
          color: color,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }

  static Widget _block({
    required Color color,
    double? width,
    double? height,
    double radius = 0,
    BoxShape shape = BoxShape.rectangle,
  }) {
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          shape: shape,
          borderRadius: shape == BoxShape.circle
              ? null
              : BorderRadius.circular(radius),
        ),
      ),
    );
  }
}

class _MpCard extends StatelessWidget {
  const _MpCard({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    final theme = bindings.theme ?? const _MpThemeData();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: _mpThemeColor(
          (node.props['backgroundColor'] as String?) ?? 'surface',
          theme,
          fallback: const Color(0xFFFFFFFF),
        ),
        border: Border.all(
          width: _double(node, 'borderWidth', fallback: 1),
          color: node.props['borderColor'] != null
              ? _mpThemeColor(
                  node.props['borderColor'] as String,
                  theme,
                  fallback: const Color(0xffe5e7eb),
                )
              : _mpThemeToken(
                  bindings.theme,
                  'border',
                  fallback: const Color(0xFFE5E7EB),
                ),
        ),
        borderRadius: BorderRadius.circular(
          _double(node, 'borderRadius', fallback: theme.radius('card', 8)),
        ),
      ),
      child: Padding(
        padding: node.props['padding'] != null
            ? _mpInsets(node.props['padding'] as Map<String, dynamic>)
            : EdgeInsets.all(
                _double(node, 'paddingAll', fallback: theme.space('card', 14)),
              ),
        child: node.props['slots'] == null
            ? _MpNodeView(node: node.children.single, bindings: bindings)
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_slot(node, bindings, 'header') case final h?) h,
                  _MpNodeView(node: node.children.single, bindings: bindings),
                  if (_slot(node, bindings, 'footer') case final f?) f,
                ],
              ),
      ),
    );
  }
}

class _MpDivider extends StatelessWidget {
  const _MpDivider({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    final spacing = _double(node, 'spacing', fallback: 12);
    final thickness = _double(node, 'thickness', fallback: 1);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: spacing / 2),
      child: SizedBox(
        height: thickness,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: node.props['color'] == null
                ? _mpThemeToken(
                    bindings.theme,
                    'border',
                    fallback: const Color(0xFFE5E7EB),
                  )
                : _mpColor(
                    node.props['color'] as String?,
                    fallback: const Color(0xFFE5E7EB),
                  ),
          ),
        ),
      ),
    );
  }
}

class _MpChip extends StatelessWidget {
  const _MpChip({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    final label = bindings.resolveString(_string(node, 'label'));
    Widget child = _MpChipPill(
      label: label,
      tone: _string(node, 'tone'),
      leadingIcon: node.props['leadingIcon'] as String?,
      theme: bindings.theme,
    );
    final action = node.props['action'] as _MpAction?;
    if (action != null) {
      child = _MpActionTap(
        label: label,
        action: action,
        bindings: bindings,
        child: child,
      );
    }
    return Align(alignment: Alignment.centerLeft, child: child);
  }
}

class _MpBadge extends StatelessWidget {
  const _MpBadge({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: _MpBadgePill(
        label: bindings.resolveString(_string(node, 'label')),
        tone: _string(node, 'tone'),
        theme: bindings.theme,
      ),
    );
  }
}

class _MpAlert extends StatelessWidget {
  const _MpAlert({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    final tone = _string(node, 'tone');
    final colors = _mpToneStyle(tone, bindings.theme);
    final message = _optionalResolvedString(node, bindings, 'message');
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.background,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _MpIconGlyph(
              name: _string(node, 'icon'),
              size: 20,
              color: colors.foreground,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    bindings.resolveString(_string(node, 'title')),
                    style: _mpThemeTextStyle(
                      context,
                      bindings,
                      'alertTitle',
                      defaultColor: colors.foreground,
                      defaultSize: 14,
                      defaultWeight: 'bold',
                    ),
                  ),
                  if (message != null) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      message,
                      style: _mpThemeTextStyle(
                        context,
                        bindings,
                        'alertMessage',
                        defaultColor: colors.foreground,
                        defaultSize: 13,
                        defaultWeight: 'regular',
                        defaultHeight: 1.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MpAvatar extends StatelessWidget {
  const _MpAvatar({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    final size = _double(node, 'size', fallback: 40);
    final semanticLabel = _optionalResolvedString(
      node,
      bindings,
      'semanticLabel',
    );
    return Semantics(
      image: true,
      label: semanticLabel,
      child: ClipOval(
        child: SizedBox(
          width: size,
          height: size,
          child: _avatarChild(context, size),
        ),
      ),
    );
  }

  Widget _avatarChild(BuildContext context, double size) {
    final imageUrl = node.props['imageUrl'] as String?;
    if (imageUrl != null) {
      final resolvedUrl = bindings.resolveString(imageUrl);
      final provider = _imageProvider(
        context,
        BoxConstraints.tightFor(width: size, height: size),
        node,
        'network',
        resolvedUrl,
      );
      if (provider == null) {
        return _avatarFallback(size);
      }
      return Image(
        image: provider,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _avatarFallback(size),
      );
    }
    return _avatarFallback(size);
  }

  Widget _avatarFallback(double size) {
    final initials = node.props['initials'] as String?;
    final icon = node.props['icon'] as String?;
    return DecoratedBox(
      decoration: const BoxDecoration(color: Color(0xFFEFF6FF)),
      child: Center(
        child: initials != null
            ? Text(
                bindings.resolveString(initials),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: const Color(0xFF1D4ED8),
                  fontSize: size <= 32 ? 12 : 15,
                  fontWeight: FontWeight.w700,
                ),
              )
            : _MpIconGlyph(
                name: icon ?? 'person',
                size: size * 0.55,
                color: const Color(0xFF1D4ED8),
              ),
      ),
    );
  }
}

class _MpProgress extends StatelessWidget {
  const _MpProgress({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    final colors = _mpToneStyle(_string(node, 'tone'), bindings.theme);
    final value = _double(node, 'value', fallback: 0);
    final max = _double(node, 'max', fallback: 1);
    final fraction = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    final label = _optionalResolvedString(node, bindings, 'label');
    final fg = node.props['progressColor'] == null
        ? colors.foreground
        : _mpThemeColor(
            node.props['progressColor'] as String,
            bindings.theme,
            fallback: colors.foreground,
          );
    final bar = node.props['circular'] == true
        ? SizedBox.square(
            dimension: _double(node, 'size', fallback: 36),
            child: CircularProgressIndicator(
              value: fraction,
              color: fg,
              strokeWidth: _double(node, 'thickness', fallback: 3),
            ),
          )
        : ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: _double(node, 'thickness', fallback: 8),
              child: DecoratedBox(
                decoration: BoxDecoration(color: colors.background),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: fraction,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: fg),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          );
    if (label == null) {
      return bar;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: _mpThemeTextStyle(
            context,
            bindings,
            'progressLabel',
            defaultColor: _mpThemeToken(
              bindings.theme,
              'text',
              fallback: const Color(0xFF374151),
            ),
            defaultSize: 13,
            defaultWeight: 'semibold',
          ),
        ),
        const SizedBox(height: 6),
        bar,
      ],
    );
  }
}

class _MpEmptyState extends StatelessWidget {
  const _MpEmptyState({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    final action = node.props['action'] as _MpAction?;
    final actionLabel = _optionalResolvedString(node, bindings, 'actionLabel');
    final message = _optionalResolvedString(node, bindings, 'message');
    final text = _mpThemeToken(
      bindings.theme,
      'text',
      fallback: const Color(0xFF111827),
    );
    final textMuted = _mpThemeToken(
      bindings.theme,
      'textMuted',
      fallback: const Color(0xFF6B7280),
    );
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _MpIconGlyph(
              name: _string(node, 'icon'),
              size: 34,
              color: _mpThemeToken(bindings.theme, 'icon', fallback: textMuted),
            ),
            const SizedBox(height: 10),
            Text(
              bindings.resolveString(_string(node, 'title')),
              textAlign: TextAlign.center,
              style: _mpThemeTextStyle(
                context,
                bindings,
                'emptyStateTitle',
                defaultColor: text,
                defaultSize: 16,
                defaultWeight: 'bold',
              ),
            ),
            if (message != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                message,
                textAlign: TextAlign.center,
                style: _mpThemeTextStyle(
                  context,
                  bindings,
                  'emptyStateMessage',
                  defaultColor: textMuted,
                  defaultSize: 14,
                  defaultWeight: 'regular',
                  defaultHeight: 1.35,
                ),
              ),
            ],
            if (action != null && actionLabel != null) ...<Widget>[
              const SizedBox(height: 14),
              _MpTapButton(
                label: actionLabel,
                primary: false,
                theme: bindings.theme,
                onTap: () => unawaited(
                  _MpActionDispatcher.dispatch(
                    context,
                    action,
                    bindings,
                    const _MpActionCallContext(userGesture: true),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MpSection extends StatelessWidget {
  const _MpSection({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    final action = node.props['action'] as _MpAction?;
    final actionLabel = _optionalResolvedString(node, bindings, 'actionLabel');
    final subtitle = _optionalResolvedString(node, bindings, 'subtitle');
    final text = _mpThemeToken(
      bindings.theme,
      'text',
      fallback: const Color(0xFF111827),
    );
    final textMuted = _mpThemeToken(
      bindings.theme,
      'textMuted',
      fallback: const Color(0xFF6B7280),
    );
    final primary = _mpThemeToken(
      bindings.theme,
      'primary',
      fallback: const Color(0xFF0B7A75),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    bindings.resolveString(_string(node, 'title')),
                    style: _mpThemeTextStyle(
                      context,
                      bindings,
                      'sectionTitle',
                      defaultColor: text,
                      defaultSize: 17,
                      defaultWeight: 'bold',
                    ),
                  ),
                  if (subtitle != null) ...<Widget>[
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: _mpThemeTextStyle(
                        context,
                        bindings,
                        'sectionSubtitle',
                        defaultColor: textMuted,
                        defaultSize: 13,
                        defaultWeight: 'regular',
                        defaultHeight: 1.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (action != null && actionLabel != null) ...<Widget>[
              const SizedBox(width: 12),
              _MpActionTap(
                label: actionLabel,
                action: action,
                bindings: bindings,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    actionLabel,
                    style: _mpThemeTextStyle(
                      context,
                      bindings,
                      'sectionAction',
                      defaultColor: primary,
                      defaultSize: 13,
                      defaultWeight: 'bold',
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        _MpNodeView(node: node.children.single, bindings: bindings),
      ],
    );
  }
}

class _MpChipPill extends StatelessWidget {
  const _MpChipPill({
    required this.label,
    required this.tone,
    this.leadingIcon,
    this.theme,
  });

  final String label;
  final String tone;
  final String? leadingIcon;
  final _MpThemeData? theme;

  @override
  Widget build(BuildContext context) {
    final colors = _mpToneStyle(tone, theme);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.background,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (leadingIcon != null) ...<Widget>[
              _MpIconGlyph(
                name: leadingIcon!,
                size: 14,
                color: colors.foreground,
              ),
              const SizedBox(width: 5),
            ],
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 240),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _mpThemeTextStyle(
                  context,
                  _MpRenderBindings(theme: theme),
                  'chip',
                  defaultColor: colors.foreground,
                  defaultSize: 13,
                  defaultWeight: 'semibold',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MpBadgePill extends StatelessWidget {
  const _MpBadgePill({required this.label, required this.tone, this.theme});

  final String label;
  final String tone;
  final _MpThemeData? theme;

  @override
  Widget build(BuildContext context) {
    final colors = _mpToneStyle(tone, theme);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.background,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 160),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _mpThemeTextStyle(
              context,
              _MpRenderBindings(theme: theme),
              'badge',
              defaultColor: colors.foreground,
              defaultSize: 12,
              defaultWeight: 'bold',
            ),
          ),
        ),
      ),
    );
  }
}
