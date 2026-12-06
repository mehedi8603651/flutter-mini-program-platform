part of '../../../mp_screen_renderer.dart';

extension _MpScrollSectionValidation on MpScreenValidator {
  _MpNode _parseScrollSectionsNode(
    Map<String, dynamic> props,
    List<_MpNode> children,
    String path,
    _MpValidationState state,
  ) {
    _validateObjectKeys(props, const {'scrollKey'}, path: '$path.props');
    _validateNonEmptyChildren(children, nodeType: 'scrollSections', path: path);
    final key = _requiredFieldName(props, 'scrollKey', path: '$path.props');
    if (!state.scrollKeys.add(key)) {
      _fail(
        'Mp scrollKey must be unique within a screen.',
        path: '$path.props.scrollKey',
      );
    }
    return _MpNode(
      type: 'scrollSections',
      props: {'scrollKey': key},
      children: children,
    );
  }

  _MpNode _parsePinnedHeaderNode(
    Map<String, dynamic> props,
    List<_MpNode> children,
    String path,
  ) {
    _validateNoProps(props, path: '$path.props');
    _validateSingleChild(children, nodeType: 'pinnedHeader', path: path);
    return _MpNode(type: 'pinnedHeader', props: const {}, children: children);
  }

  _MpNode _parseSliverCollectionNode({
    required String type,
    required Map<String, dynamic> props,
    required List<_MpNode> children,
    required String path,
    required int depth,
    required _MpValidationState state,
  }) {
    final isGrid = type == 'sliverGrid';
    _validateObjectKeys(props, {
      'source',
      'itemTemplate',
      'itemKeyPath',
      'empty',
      'limit',
      'spacing',
      if (isGrid) ...['columns', 'itemExtent'],
    }, path: '$path.props');
    _validateNoChildren(children, path: '$path.children');
    final source = _requiredString(props, 'source', path: '$path.props').trim();
    if (!_MpBindingResolver.isSingleBindingExpression(source)) {
      _fail(
        'Mp $type source must be a full binding.',
        path: '$path.props.source',
      );
    }
    final templates = _parseTemplateProps(
      props,
      const {'itemTemplate', 'empty'},
      path: '$path.props',
      depth: depth,
      state: state,
    );
    if (!templates.containsKey('itemTemplate')) {
      _fail('Mp $type requires an itemTemplate.', path: '$path.props');
    }
    return _MpNode(
      type: type,
      props: {
        ...templates,
        'source': source,
        if (props.containsKey('itemKeyPath'))
          'itemKeyPath': _dataFieldPath(
            props,
            'itemKeyPath',
            path: '$path.props',
          ),
        'limit': _optionalRepeatLimit(
          props['limit'],
          path: '$path.props.limit',
        ),
        'spacing': _boundedNumber(
          props['spacing'] ?? (isGrid ? 8 : 0),
          path: '$path.props.spacing',
          minimum: 0,
          maximum: 4096,
        ),
        if (isGrid) ...{
          'columns':
              _optionalGridColumns(
                props['columns'],
                path: '$path.props.columns',
              ) ??
              2,
          'itemExtent': _boundedNumber(
            props['itemExtent'],
            path: '$path.props.itemExtent',
            minimum: 1,
            maximum: 4096,
          ),
        },
      },
      children: const [],
    );
  }
}
