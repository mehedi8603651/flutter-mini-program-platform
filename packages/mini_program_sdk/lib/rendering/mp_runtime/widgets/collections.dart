part of '../../mp_screen_renderer.dart';

class _MpListView extends StatelessWidget {
  const _MpListView({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    final spacing = _double(node, 'spacing', fallback: 0);
    final horizontal = _string(node, 'direction') == 'horizontal';
    final height = _optionalDouble(node, 'height');
    final bounded = height != null;
    final list = ListView.separated(
      scrollDirection: horizontal ? Axis.horizontal : Axis.vertical,
      shrinkWrap: !bounded,
      primary: false,
      physics: horizontal || bounded
          ? const ClampingScrollPhysics()
          : const NeverScrollableScrollPhysics(),
      padding: _mpInsets(node.props['padding'] as Map<String, dynamic>?),
      itemCount: node.children.length,
      separatorBuilder: (context, index) =>
          horizontal ? SizedBox(width: spacing) : SizedBox(height: spacing),
      itemBuilder: (context, index) =>
          _MpNodeView(node: node.children[index], bindings: bindings),
    );
    return height == null ? list : SizedBox(height: height, child: list);
  }
}

class _MpRepeat extends StatelessWidget {
  const _MpRepeat({
    required this.node,
    required this.bindings,
    required this.asSliver,
  });
  final bool asSliver;

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    final resolved = bindings.resolveStringValue(_string(node, 'source'));
    if (resolved is! List || resolved.isEmpty) {
      final empty = node.props['empty'] as _MpNode?;
      final content = empty == null
          ? const SizedBox.shrink()
          : _MpNodeView(node: empty, bindings: bindings);
      return asSliver ? SliverToBoxAdapter(child: content) : content;
    }

    final itemTemplate = node.props['itemTemplate'] as _MpNode;
    final separator = node.props['separator'] as _MpNode?;
    final spacing = _double(node, 'spacing', fallback: 0);
    final limit = _int(node, 'limit', fallback: 100);
    final visibleCount = resolved.length < limit ? resolved.length : limit;
    final horizontal = _string(node, 'direction') == 'horizontal';
    final keys = _mpItemKeys(resolved.take(visibleCount), node);
    final separated = separator != null || spacing > 0;
    final stride = separated ? 2 : 1;
    final count = visibleCount * stride - (separated ? 1 : 0);
    Widget buildRow(int slot) {
      final index = slot ~/ stride;
      final gap = separated && slot.isOdd;
      if (gap && separator == null) {
        return horizontal
            ? SizedBox(width: spacing)
            : SizedBox(height: spacing);
      }
      final key = keys?[index];
      return _MpNodeView(
        key: gap && key != null ? ValueKey<Key>(key) : key,
        node: gap ? separator! : itemTemplate,
        bindings: bindings.copyWith(
          item: _mpItemBinding(resolved[index]),
          index: index,
        ),
      );
    }

    final height = _optionalDouble(node, 'height');
    if (horizontal || asSliver || height != null) {
      final indices = keys == null
          ? null
          : {
              for (var i = 0; i < keys.length; i++) keys[i]: i * stride,
              if (separator != null)
                for (var i = 0; i < keys.length - 1; i++)
                  ValueKey<Key>(keys[i]): i * stride + 1,
            };
      final delegate = SliverChildBuilderDelegate(
        (_, index) => buildRow(index),
        childCount: count,
        semanticIndexCallback: (_, slot) =>
            separated && slot.isOdd ? null : slot ~/ stride,
        findChildIndexCallback: indices == null ? null : (key) => indices[key],
      );
      if (asSliver) return SliverList(delegate: delegate);
      return SizedBox(
        height: height ?? 1,
        child: ListView.custom(
          scrollDirection: horizontal ? Axis.horizontal : Axis.vertical,
          primary: false,
          physics: const ClampingScrollPhysics(),
          childrenDelegate: delegate,
        ),
      );
    }
    final children = List<Widget>.generate(count, buildRow, growable: false);
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
    return height == null ? column : SizedBox(height: height, child: column);
  }
}

List<Key>? _mpItemKeys(Iterable<Object?> items, _MpNode node) {
  final path = node.props['itemKeyPath'] as String?;
  if (path == null) return null;
  final ids = items
      .map((item) {
        final value = _readPath(item is Map ? item : {'value': item}, path);
        return value is int || (value is String && value.trim().isNotEmpty)
            ? value
            : null;
      })
      .toList(growable: false);
  final seen = <Object>{};
  final duplicates = <Object>{};
  for (final id in ids) {
    if (id != null && !seen.add(id)) duplicates.add(id);
  }
  // Ambiguous IDs should never reuse another row's focus or controller.
  return [
    for (final id in ids)
      if (id != null && !duplicates.contains(id))
        ValueKey<Object>(id)
      else
        UniqueKey(),
  ];
}

class _MpGrid extends StatelessWidget {
  const _MpGrid({
    required this.node,
    required this.bindings,
    required this.asSliver,
  });
  final bool asSliver;

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    final spacing = _double(node, 'spacing', fallback: 8);
    final runSpacing = _double(node, 'runSpacing', fallback: spacing);
    Widget item(_MpNode child) {
      final view = _MpNodeView(node: child, bindings: bindings);
      final aspect = _optionalDouble(node, 'childAspectRatio');
      return aspect == null
          ? view
          : AspectRatio(aspectRatio: aspect, child: view);
    }

    Widget layout(double maxWidth) {
      final minItemWidth = _optionalDouble(node, 'minItemWidth');
      final columns = minItemWidth == null
          ? _int(node, 'columns', fallback: 2)
          : math.max(
              1,
              math.min(
                _int(node, 'maxColumns', fallback: 6),
                node.props['maxItemExtent'] == null
                    ? ((maxWidth + spacing) / (minItemWidth + spacing)).floor()
                    : ((maxWidth + spacing) / (minItemWidth + spacing)).ceil(),
              ),
            );
      final itemWidth = (maxWidth - (spacing * (columns - 1))) / columns;
      if (asSliver) {
        final rows = (node.children.length + columns - 1) ~/ columns;
        return SliverList.builder(
          itemCount: rows,
          itemBuilder: (_, row) => Padding(
            padding: EdgeInsets.only(bottom: row == rows - 1 ? 0 : runSpacing),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (
                  int i = row * columns;
                  i < math.min((row + 1) * columns, node.children.length);
                  i++
                ) ...[
                  if (i % columns != 0) SizedBox(width: spacing),
                  SizedBox(
                    width: math.max(0.0, itemWidth),
                    child: item(node.children[i]),
                  ),
                ],
              ],
            ),
          ),
        );
      }
      return Wrap(
        spacing: spacing,
        runSpacing: runSpacing,
        children: <Widget>[
          for (final child in node.children)
            SizedBox(width: itemWidth < 0 ? 0 : itemWidth, child: item(child)),
        ],
      );
    }

    if (asSliver) {
      return SliverLayoutBuilder(
        builder: (_, constraints) => layout(constraints.crossAxisExtent),
      );
    }
    return LayoutBuilder(
      builder: (_, constraints) =>
          layout(constraints.maxWidth.isFinite ? constraints.maxWidth : 360.0),
    );
  }
}

class _MpWrap extends StatelessWidget {
  const _MpWrap({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      direction: node.props['direction'] == 'vertical'
          ? Axis.vertical
          : Axis.horizontal,
      alignment: WrapAlignment.values.byName(
        _nodeString(node, 'alignment', 'start'),
      ),
      runAlignment: WrapAlignment.values.byName(
        _nodeString(node, 'runAlignment', 'start'),
      ),
      crossAxisAlignment: WrapCrossAlignment.values.byName(
        _nodeString(node, 'crossAxisAlignment', 'start'),
      ),
      spacing: _double(node, 'spacing', fallback: 8),
      runSpacing: _double(node, 'runSpacing', fallback: 8),
      children: <Widget>[
        for (final child in node.children)
          _MpNodeView(node: child, bindings: bindings),
      ],
    );
  }
}

Map<String, dynamic> _mpItemBinding(Object? rawItem) {
  if (rawItem is Map) {
    return Map<String, dynamic>.from(rawItem);
  }
  return <String, dynamic>{'value': rawItem};
}
