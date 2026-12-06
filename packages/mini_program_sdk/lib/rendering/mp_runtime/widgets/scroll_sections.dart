part of '../../mp_screen_renderer.dart';

class _MpScrollSections extends StatelessWidget {
  const _MpScrollSections({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    final state = bindings.scope?.stateManager;
    final sources = <String>{
      for (final section in node.children)
        if (section.type == 'sliverList' || section.type == 'sliverGrid')
          ..._stateBindingPaths(section.props['source']),
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedHeight || !constraints.hasBoundedWidth) {
          return const Text('Scroll sections require a bounded viewport.');
        }
        return state == null || sources.isEmpty
            ? _buildViewport()
            : AnimatedBuilder(
                animation: Listenable.merge(sources.map(state.watch).toList()),
                builder: (_, _) => _buildViewport(),
              );
      },
    );
  }

  Widget _buildViewport() {
    final slivers = <Widget>[];
    var semanticItemCount = 0;
    for (final section in node.children) {
      switch (section.type) {
        case 'pinnedHeader':
          slivers.add(
            PinnedHeaderSliver(
              child: _MpNodeView(
                node: section.children.single,
                bindings: bindings,
              ),
            ),
          );
        case 'sliverList' || 'sliverGrid':
          final source = bindings.resolveStringValue(
            _string(section, 'source'),
          );
          final limit = _int(section, 'limit', fallback: 100);
          if (source is List && source.isNotEmpty) {
            final count = math.min(source.length, limit);
            slivers.add(
              _buildCollection(section, source, count, semanticItemCount),
            );
            semanticItemCount += count;
          } else {
            final empty = section.props['empty'] as _MpNode?;
            slivers.add(
              SliverToBoxAdapter(
                child: empty == null
                    ? null
                    : _MpNodeView(node: empty, bindings: bindings),
              ),
            );
          }
        default:
          slivers.add(
            SliverToBoxAdapter(
              child: _MpNodeView(node: section, bindings: bindings),
            ),
          );
      }
    }
    return CustomScrollView(
      key: PageStorageKey<String>('mp.sections.${_string(node, 'scrollKey')}'),
      primary: false,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      semanticChildCount: semanticItemCount,
      slivers: slivers,
    );
  }

  Widget _buildCollection(
    _MpNode section,
    List<dynamic> source,
    int count,
    int semanticOffset,
  ) {
    final keys = _mpItemKeys(source.take(count), section);
    final indices = keys == null
        ? null
        : {for (var i = 0; i < keys.length; i++) keys[i]: i};
    final template = section.props['itemTemplate'] as _MpNode;
    final spacing = _double(section, 'spacing', fallback: 0);
    final isGrid = section.type == 'sliverGrid';
    final delegate = SliverChildBuilderDelegate(
      (context, index) {
        final row = _MpNodeView(
          node: template,
          bindings: bindings.copyWith(
            item: _mpItemBinding(source[index]),
            index: index,
          ),
        );
        return Padding(
          key: keys?[index],
          padding: EdgeInsets.only(
            bottom: isGrid || index == count - 1 ? 0 : spacing,
          ),
          child: row,
        );
      },
      childCount: count,
      findChildIndexCallback: indices == null ? null : (key) => indices[key],
      semanticIndexOffset: semanticOffset,
    );
    if (isGrid) {
      return SliverGrid(
        delegate: delegate,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: _int(section, 'columns', fallback: 2),
          mainAxisExtent: _double(section, 'itemExtent', fallback: 1),
          mainAxisSpacing: spacing,
          crossAxisSpacing: spacing,
        ),
      );
    }
    return SliverList(delegate: delegate);
  }
}
