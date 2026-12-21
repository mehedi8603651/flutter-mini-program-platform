part of '../../mp_screen_renderer.dart';

Widget? _mpCollectionViewport(
  _MpNode root,
  _MpRenderBindings bindings,
  EdgeInsets padding, {
  bool? primary,
  bool reverse = false,
  bool scrollable = true,
}) {
  final sections = root.type == 'column' ? root.children : [root];
  if (!sections.any(_mpUsesSliver) ||
      sections.any(
        (n) => const {'expanded', 'flexible', 'spacer'}.contains(n.type),
      )) {
    return null;
  }
  return CustomScrollView(
    reverse: reverse,
    physics: scrollable ? null : const NeverScrollableScrollPhysics(),
    primary: primary,
    slivers: [
      for (var i = 0; i < sections.length; i++)
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            padding.left,
            i == 0 ? padding.top : 0,
            padding.right,
            i == sections.length - 1 ? padding.bottom : 0,
          ),
          sliver: _mpSectionSliver(sections[i], bindings),
        ),
    ],
  );
}

bool _mpUsesSliver(_MpNode node) =>
    node.type == 'lazyChunk' ||
    (node.type == 'grid' && node.children.length > 24) ||
    (node.type == 'repeat' &&
        node.props['direction'] != 'horizontal' &&
        node.props['height'] == null);

Widget _mpSectionSliver(_MpNode node, _MpRenderBindings bindings) {
  final sliver = _mpUsesSliver(node);
  final view = _MpNodeView(node: node, bindings: bindings, asSliver: sliver);
  return sliver ? view : SliverToBoxAdapter(child: view);
}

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
          slivers.add(_mpSectionSliver(section, bindings));
      }
    }
    return CustomScrollView(
      key: PageStorageKey<String>('mp.sections.${_string(node, 'scrollKey')}'),
      primary: false,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      semanticChildCount: node.children.any(_mpUsesSliver)
          ? null
          : semanticItemCount,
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
