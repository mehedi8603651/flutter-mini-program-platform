part of '../../mp_screen_renderer.dart';

const _defaultMpResponsiveBreakpoints = _MpResponsiveBreakpoints(
  mediumMinWidth: 600,
  expandedMinWidth: 840,
);

class _MpResponsiveBreakpoints {
  const _MpResponsiveBreakpoints({
    required this.mediumMinWidth,
    required this.expandedMinWidth,
  });

  final double mediumMinWidth;
  final double expandedMinWidth;
}

class _MpResponsiveScope extends InheritedWidget {
  const _MpResponsiveScope({required this.breakpoints, required super.child});

  final _MpResponsiveBreakpoints breakpoints;

  static _MpResponsiveBreakpoints of(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<_MpResponsiveScope>()
            ?.breakpoints ??
        _defaultMpResponsiveBreakpoints;
  }

  @override
  bool updateShouldNotify(_MpResponsiveScope oldWidget) {
    return breakpoints.mediumMinWidth != oldWidget.breakpoints.mediumMinWidth ||
        breakpoints.expandedMinWidth != oldWidget.breakpoints.expandedMinWidth;
  }
}

class _MpPage extends StatelessWidget {
  const _MpPage({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    Widget child = _MpNodeView(node: node.children.single, bindings: bindings);
    final rawBreakpoints = node.props['breakpoints'] as Map<String, dynamic>?;
    final breakpoints = rawBreakpoints == null
        ? _defaultMpResponsiveBreakpoints
        : _MpResponsiveBreakpoints(
            mediumMinWidth: (rawBreakpoints['mediumMinWidth'] as num)
                .toDouble(),
            expandedMinWidth: (rawBreakpoints['expandedMinWidth'] as num)
                .toDouble(),
          );
    child = _MpResponsiveScope(breakpoints: breakpoints, child: child);
    if (_bool(node, 'safeArea')) {
      child = SafeArea(child: child);
    }
    final backgroundColor = node.props['backgroundColor'] as String?;
    return ColoredBox(
      color: _mpColor(backgroundColor, fallback: const Color(0xFFF8FAFC)),
      child: child,
    );
  }
}

class _MpResponsive extends StatelessWidget {
  const _MpResponsive({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    final breakpoints = _MpResponsiveScope.of(context);
    final compact = node.children.first;
    var index = 1;
    final medium = _bool(node, 'hasMedium') ? node.children[index++] : compact;
    final expanded = _bool(node, 'hasExpanded') ? node.children[index] : medium;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final selected = width >= breakpoints.expandedMinWidth
            ? expanded
            : width >= breakpoints.mediumMinWidth
            ? medium
            : compact;
        return _MpNodeView(node: selected, bindings: bindings);
      },
    );
  }
}

class _MpConstrainedContent extends StatelessWidget {
  const _MpConstrainedContent({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: _double(node, 'paddingHorizontal', fallback: 16),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: _double(node, 'maxWidth', fallback: 1200),
          ),
          child: SizedBox(
            width: double.infinity,
            child: _MpNodeView(node: node.children.single, bindings: bindings),
          ),
        ),
      ),
    );
  }
}

class _MpColumn extends StatelessWidget {
  const _MpColumn({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        spacing: _mpMetric(node.props['spacing'], bindings),
        mainAxisAlignment: _mpMainAxisAlignment(
          _nodeString(node, 'mainAxisAlignment', 'start'),
        ),
        crossAxisAlignment:
            !constraints.hasBoundedWidth &&
                (node.props['crossAxisAlignment'] ?? 'stretch') == 'stretch'
            ? CrossAxisAlignment.start
            : _mpCrossAxisAlignment(
                _nodeString(node, 'crossAxisAlignment', 'stretch'),
              ),
        mainAxisSize: _mpMainAxisSize(_nodeString(node, 'mainAxisSize', 'min')),
        textDirection: node.props['textDirection'] == null
            ? null
            : _mpTextDirection(node.props['textDirection'] as String, ''),
        verticalDirection: _mpVerticalDirection(
          _nodeString(node, 'verticalDirection', 'down'),
        ),
        children: _mpFlexChildren(
          node.children,
          bindings: bindings,
          isRow: false,
          hasBoundedMainAxis: constraints.hasBoundedHeight,
        ),
      ),
    );
  }
}

class _MpRow extends StatelessWidget {
  const _MpRow({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        spacing: _mpMetric(node.props['spacing'], bindings),
        mainAxisAlignment: _mpMainAxisAlignment(
          _nodeString(node, 'mainAxisAlignment', 'start'),
        ),
        crossAxisAlignment:
            !constraints.hasBoundedHeight &&
                node.props['crossAxisAlignment'] == 'stretch'
            ? CrossAxisAlignment.start
            : _mpCrossAxisAlignment(
                _nodeString(node, 'crossAxisAlignment', 'start'),
              ),
        textBaseline:
            _nodeString(node, 'crossAxisAlignment', 'start') == 'baseline'
            ? TextBaseline.alphabetic
            : null,
        mainAxisSize: _mpMainAxisSize(_nodeString(node, 'mainAxisSize', 'max')),
        textDirection: node.props['textDirection'] == null
            ? null
            : _mpTextDirection(node.props['textDirection'] as String, ''),
        verticalDirection: _mpVerticalDirection(
          _nodeString(node, 'verticalDirection', 'down'),
        ),
        children: _mpFlexChildren(
          node.children,
          bindings: bindings,
          isRow: true,
          hasBoundedMainAxis: constraints.hasBoundedWidth,
        ),
      ),
    );
  }
}

class _MpContainer extends StatelessWidget {
  const _MpContainer({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    Widget child = _MpNodeView(node: node.children.single, bindings: bindings);
    final raw = <String, dynamic>{
      ...?node.props['decoration'] as Map<String, dynamic>?,
      ...node.props,
    };
    final padding = _mpDesignInsets(raw['padding'] as Map?, bindings);
    if (raw['alignment'] != null) {
      child = Align(
        alignment: _mpAlignment(raw['alignment'] as String),
        child: child,
      );
    }
    if (padding != EdgeInsets.zero) {
      child = Padding(padding: padding, child: child);
    }
    final decoration = _containerDecoration(raw, bindings);
    if (raw['image'] case final _MpNode image) {
      child = Stack(
        children: [
          Positioned.fill(
            child: _MpNodeView(node: image, bindings: bindings),
          ),
          child,
        ],
      );
    }
    if (_bool(node, 'clip') || raw['image'] != null) {
      child = decoration?.shape == BoxShape.circle
          ? ClipOval(child: child)
          : ClipRRect(
              borderRadius: decoration?.borderRadius ?? BorderRadius.zero,
              child: child,
            );
    }
    if (decoration != null) {
      child = DecoratedBox(decoration: decoration, child: child);
    }
    final width = _optionalDouble(node, 'width'),
        height = _optionalDouble(node, 'height');
    if (width != null || height != null) {
      child = SizedBox(width: width, height: height, child: child);
    }
    if (raw['constraints'] != null) {
      child = ConstrainedBox(
        constraints: _mpConstraints(raw['constraints'] as Map),
        child: child,
      );
    }
    if (raw['margin'] != null) {
      child = Padding(
        padding: _mpDesignInsets(raw['margin'] as Map, bindings),
        child: child,
      );
    }
    return child;
  }
}

class _MpScrollView extends StatelessWidget {
  const _MpScrollView({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    final padding = _mpInsets(node.props['padding'] as Map<String, dynamic>?);
    return LayoutBuilder(
      builder: (context, constraints) {
        final child = _MpNodeView(
          node: node.children.single,
          bindings: bindings,
        );
        final horizontal = node.props['direction'] == 'horizontal';
        if (horizontal
            ? !constraints.hasBoundedWidth
            : !constraints.hasBoundedHeight) {
          return padding == EdgeInsets.zero
              ? child
              : Padding(padding: padding, child: child);
        }
        final viewport = horizontal
            ? null
            : _mpCollectionViewport(
                node.children.single,
                bindings,
                padding,
                reverse: _bool(node, 'reverse'),
                scrollable: _bool(node, 'scrollable'),
                primary: false,
              );
        if (viewport != null) return viewport;
        return SingleChildScrollView(
          scrollDirection: horizontal ? Axis.horizontal : Axis.vertical,
          reverse: _bool(node, 'reverse'),
          physics: _bool(node, 'scrollable')
              ? null
              : const NeverScrollableScrollPhysics(),
          primary: false,
          padding: padding,
          child: child,
        );
      },
    );
  }
}

class _MpVisibility extends StatelessWidget {
  const _MpVisibility({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    final maintainSize = _bool(node, 'maintainSize');
    final maintainState = maintainSize || _bool(node, 'maintainState');
    return Visibility(
      visible: _bool(node, 'visible'),
      maintainSize: maintainSize,
      maintainState: maintainState,
      maintainAnimation: maintainSize,
      child: _MpNodeView(node: node.children.single, bindings: bindings),
    );
  }
}

class _MpStack extends StatelessWidget {
  const _MpStack({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        fit:
            node.props['fit'] == 'expand' &&
                constraints.hasBoundedWidth &&
                constraints.hasBoundedHeight
            ? StackFit.expand
            : node.props['fit'] == 'passthrough'
            ? StackFit.passthrough
            : StackFit.loose,
        alignment: _mpAlignment(_string(node, 'alignment')),
        clipBehavior: _bool(node, 'clip') ? Clip.hardEdge : Clip.none,
        children: node.children
            .map(
              (child) => _MpNodeView(
                node: child,
                bindings: bindings,
                parentKind: _MpParentKind.stack,
              ),
            )
            .toList(growable: false),
      ),
    );
  }
}

class _MpPositioned extends StatelessWidget {
  const _MpPositioned({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: _optionalDouble(node, 'bottom'),
      height: _optionalDouble(node, 'height'),
      left: _optionalDouble(node, 'left'),
      right: _optionalDouble(node, 'right'),
      top: _optionalDouble(node, 'top'),
      width: _optionalDouble(node, 'width'),
      child: _MpNodeView(node: node.children.single, bindings: bindings),
    );
  }
}

BoxConstraints _mpConstraints(Map raw) => BoxConstraints(
  minWidth: (raw['minWidth'] as num?)?.toDouble() ?? 0,
  minHeight: (raw['minHeight'] as num?)?.toDouble() ?? 0,
  maxWidth: (raw['maxWidth'] as num?)?.toDouble() ?? double.infinity,
  maxHeight: (raw['maxHeight'] as num?)?.toDouble() ?? double.infinity,
);

double _mpMetric(
  Object? raw,
  _MpRenderBindings bindings, {
  double fallback = 0,
  double min = 0,
  double max = 1024,
  bool radius = false,
}) {
  if (raw == null) return fallback;
  final tokens = radius ? bindings.theme?.radii : bindings.theme?.spacing;
  final value = raw is String && raw.startsWith('@')
      ? (tokens?[raw.substring(1)])
      : raw is String
      ? bindings.resolveStringValue(raw)
      : raw;
  if (value is num && value.isFinite && value >= min && value <= max) {
    return value.toDouble();
  }
  assert(() {
    debugPrint(
      'Invalid dynamic metric in ${bindings.screenId}. Using default.',
    );
    return true;
  }());
  return fallback;
}

Color _mpDesignColor(String value, _MpRenderBindings bindings, Color fallback) {
  final resolved = bindings.resolveString(value);
  if (resolved.startsWith('#') &&
      !MpScreenValidator._hexColorPattern.hasMatch(resolved)) {
    assert(() {
      debugPrint(
        'Invalid dynamic color in ${bindings.screenId}. Using default.',
      );
      return true;
    }());
    return fallback;
  }
  return _mpThemeColor(resolved, bindings.theme, fallback: fallback);
}

BorderRadius _mpCorners(Map map, _MpRenderBindings bindings) {
  Radius radius(String key) =>
      Radius.circular(_mpMetric(map[key], bindings, radius: true));
  return BorderRadius.only(
    topLeft: radius('topLeft'),
    topRight: radius('topRight'),
    bottomLeft: radius('bottomLeft'),
    bottomRight: radius('bottomRight'),
  );
}

EdgeInsets _mpDesignInsets(Map? map, _MpRenderBindings bindings) =>
    EdgeInsets.fromLTRB(
      _mpMetric(map?['left'], bindings),
      _mpMetric(map?['top'], bindings),
      _mpMetric(map?['right'], bindings),
      _mpMetric(map?['bottom'], bindings),
    );

Widget _mpDesignBox(_MpNode node, _MpRenderBindings bindings) {
  final p = node.props;
  final child = node.children.isEmpty
      ? const SizedBox.shrink()
      : _MpNodeView(node: node.children.single, bindings: bindings);
  final alignment = _mpAlignment(p['alignment'] as String? ?? 'center');
  return switch (node.type) {
    'constrainedBox' => ConstrainedBox(
      constraints: _mpConstraints(p['constraints'] as Map),
      child: child,
    ),
    'fractionallySizedBox' => LayoutBuilder(
      builder: (_, c) => FractionallySizedBox(
        widthFactor: c.hasBoundedWidth
            ? _optionalDouble(node, 'widthFactor')
            : null,
        heightFactor: c.hasBoundedHeight
            ? _optionalDouble(node, 'heightFactor')
            : null,
        alignment: alignment,
        child: child,
      ),
    ),
    'fittedBox' => FittedBox(
      fit: BoxFit.values.byName(p['fit'] as String),
      alignment: alignment,
      clipBehavior: _bool(node, 'clip') ? Clip.hardEdge : Clip.none,
      child: child,
    ),
    'clipRect' => ClipRect(child: child),
    'clipOval' => ClipOval(child: child),
    'clipRRect' => ClipRRect(
      borderRadius: _mpCorners(p['borderRadius'] as Map, bindings),
      child: child,
    ),
    'square' => SizedBox.square(
      dimension: _optionalDouble(node, 'dimension'),
      child: child,
    ),
    'expand' => LayoutBuilder(
      builder: (_, c) => SizedBox(
        width: c.hasBoundedWidth ? c.maxWidth : null,
        height: c.hasBoundedHeight ? c.maxHeight : null,
        child: child,
      ),
    ),
    _ => SizedBox.shrink(child: child),
  };
}

List<BoxShadow>? _mpShadows(Object? raw, _MpRenderBindings bindings) {
  final items = raw is String ? bindings.theme?.shadows[raw.substring(1)] : raw;
  if (items is! List) return null;
  return [
    for (final shadow in items.cast<Map>())
      BoxShadow(
        color: _mpDesignColor(
          shadow['color'] as String? ?? '#22000000',
          bindings,
          const Color(0x22000000),
        ),
        blurRadius: (shadow['blurRadius'] as num?)?.toDouble() ?? 0,
        spreadRadius: (shadow['spreadRadius'] as num?)?.toDouble() ?? 0,
        offset: Offset(
          (shadow['offsetX'] as num?)?.toDouble() ?? 0,
          (shadow['offsetY'] as num?)?.toDouble() ?? 0,
        ),
      ),
  ];
}

BoxDecoration? _containerDecoration(
  Map<String, dynamic> p,
  _MpRenderBindings bindings,
) {
  final color = p['backgroundColor'] ?? p['color'];
  final radius = p['borderRadius'];
  final sides = p['border'];
  final circle = p['shape'] == 'circle';
  final gradient = p['gradient'] as Map?;
  if (color == null &&
      radius == null &&
      sides == null &&
      p['borderColor'] == null &&
      p['borderWidth'] == null &&
      gradient == null &&
      p['shadows'] == null &&
      !circle) {
    return null;
  }
  BorderSide side(String name) {
    final raw = sides[name] as Map?;
    if (raw == null) return BorderSide.none;
    return BorderSide(
      color: _mpDesignColor(
        raw['color'] as String,
        bindings,
        const Color(0xFFE5E7EB),
      ),
      width: _mpMetric(raw['width'], bindings, fallback: 1, max: 128),
    );
  }

  final border = sides != null
      ? Border(
          top: side('top'),
          bottom: side('bottom'),
          left: side('left'),
          right: side('right'),
        )
      : p['borderColor'] != null || p['borderWidth'] != null
      ? Border.all(
          color: _mpDesignColor(
            p['borderColor'] as String? ?? 'border',
            bindings,
            const Color(0xFFE5E7EB),
          ),
          width: (p['borderWidth'] as num?)?.toDouble() ?? 1,
        )
      : null;
  final colors = gradient == null
      ? <Color>[]
      : [
          for (final color in gradient['colors'] as List)
            _mpDesignColor(color as String, bindings, const Color(0xFFFFFFFF)),
        ];
  final (begin, end) = switch (gradient?['direction']) {
    'horizontal' => (Alignment.centerLeft, Alignment.centerRight),
    'diagonal' => (Alignment.topLeft, Alignment.bottomRight),
    _ => (Alignment.topCenter, Alignment.bottomCenter),
  };
  return BoxDecoration(
    shape: circle ? BoxShape.circle : BoxShape.rectangle,
    color: color == null
        ? null
        : _mpDesignColor(color as String, bindings, const Color(0xFFFFFFFF)),
    border: border,
    borderRadius: circle
        ? null
        : radius is Map
        ? _mpCorners(radius, bindings)
        : BorderRadius.circular((radius as num?)?.toDouble() ?? 0),
    gradient: gradient == null
        ? null
        : gradient['direction'] == 'radial'
        ? RadialGradient(
            colors: colors,
            radius: (gradient['radius'] as num?)?.toDouble() ?? 0.5,
          )
        : LinearGradient(begin: begin, end: end, colors: colors),
    boxShadow: _mpShadows(p['shadows'], bindings),
  );
}

List<Widget> _mpFlexChildren(
  List<_MpNode> children, {
  required _MpRenderBindings bindings,
  required bool isRow,
  required bool hasBoundedMainAxis,
}) {
  return children
      .map((child) {
        if (child.type == 'spacer') {
          if (!hasBoundedMainAxis) return const SizedBox.shrink();
          return Spacer(flex: _int(child, 'flex', fallback: 1));
        }
        if (child.type == 'expanded' || child.type == 'flexible') {
          final view = _MpNodeView(
            node: child.children.single,
            bindings: bindings,
          );
          if (!hasBoundedMainAxis) {
            return view;
          }
          final flex = _int(child, 'flex', fallback: 1);
          if (child.type == 'expanded') {
            return Expanded(flex: flex, child: view);
          }
          return Flexible(
            flex: flex,
            fit: _mpFlexFit(_string(child, 'fit')),
            child: view,
          );
        }
        final view = _MpNodeView(node: child, bindings: bindings);
        return isRow && hasBoundedMainAxis ? Flexible(child: view) : view;
      })
      .toList(growable: false);
}

FlexFit _mpFlexFit(String value) {
  return switch (value) {
    'tight' => FlexFit.tight,
    _ => FlexFit.loose,
  };
}

MainAxisAlignment _mpMainAxisAlignment(String value) => switch (value) {
  'end' => MainAxisAlignment.end,
  'center' => MainAxisAlignment.center,
  'spaceBetween' => MainAxisAlignment.spaceBetween,
  'spaceAround' => MainAxisAlignment.spaceAround,
  'spaceEvenly' => MainAxisAlignment.spaceEvenly,
  _ => MainAxisAlignment.start,
};

CrossAxisAlignment _mpCrossAxisAlignment(String value) => switch (value) {
  'end' => CrossAxisAlignment.end,
  'center' => CrossAxisAlignment.center,
  'stretch' => CrossAxisAlignment.stretch,
  'baseline' => CrossAxisAlignment.baseline,
  _ => CrossAxisAlignment.start,
};

MainAxisSize _mpMainAxisSize(String value) =>
    value == 'max' ? MainAxisSize.max : MainAxisSize.min;

VerticalDirection _mpVerticalDirection(String value) =>
    value == 'up' ? VerticalDirection.up : VerticalDirection.down;

Alignment _mpAlignment(String value) {
  return switch (value) {
    'topLeft' => Alignment.topLeft,
    'topCenter' => Alignment.topCenter,
    'topRight' => Alignment.topRight,
    'centerLeft' => Alignment.centerLeft,
    'centerRight' => Alignment.centerRight,
    'bottomLeft' => Alignment.bottomLeft,
    'bottomCenter' => Alignment.bottomCenter,
    'bottomRight' => Alignment.bottomRight,
    _ => Alignment.center,
  };
}

EdgeInsets _mpInsets(Map<String, dynamic>? padding) {
  return EdgeInsets.only(
    bottom: _mapDouble(padding, 'bottom'),
    left: _mapDouble(padding, 'left'),
    right: _mapDouble(padding, 'right'),
    top: _mapDouble(padding, 'top'),
  );
}

String _nodeString(_MpNode node, String key, String fallback) =>
    node.props[key] as String? ?? fallback;
