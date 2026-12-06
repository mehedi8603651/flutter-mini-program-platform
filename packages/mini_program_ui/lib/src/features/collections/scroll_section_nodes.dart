import '../../core/authoring_validation.dart';
import '../../core/mp_node.dart';
import '../shared/presentation_validation.dart';

MpNode buildScrollSectionsNode({
  required String scrollKey,
  required List<MpNode> sections,
}) {
  return MpNode(
    'scrollSections',
    props: {'scrollKey': requiredFieldName(scrollKey, 'scrollKey')},
    children: requiredWidgetList(sections, 'sections'),
  );
}

MpNode buildPinnedHeaderNode({required MpNode child}) =>
    MpNode('pinnedHeader', children: [child]);

MpNode buildSliverCollectionNode({
  required String source,
  required MpNode itemTemplate,
  required int limit,
  required num spacing,
  String? itemKeyPath,
  MpNode? empty,
  int? columns,
  num? itemExtent,
}) {
  final normalizedSpacing = nonNegativeWidgetNumber(spacing, 'spacing');
  if (normalizedSpacing > 4096) {
    throw ArgumentError.value(spacing, 'spacing', 'Maximum spacing is 4096.');
  }
  if (itemExtent != null &&
      (!itemExtent.isFinite || itemExtent < 1 || itemExtent > 4096)) {
    throw ArgumentError.value(itemExtent, 'itemExtent', 'Expected 1 to 4096.');
  }
  return MpNode(
    columns == null ? 'sliverList' : 'sliverGrid',
    props: {
      'source': widgetBindingExpression(source, 'source'),
      'itemTemplate': itemTemplate,
      if (itemKeyPath != null)
        'itemKeyPath': collectionItemKeyPath(itemKeyPath),
      if (empty != null) 'empty': empty,
      'limit': repeatLimit(limit),
      'spacing': normalizedSpacing,
      if (columns != null) 'columns': gridColumnCount(columns),
      if (itemExtent != null) 'itemExtent': itemExtent,
    },
  );
}
