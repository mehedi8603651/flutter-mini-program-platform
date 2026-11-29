part of '../../../mp_screen_renderer.dart';

extension _MpLayoutNodeValidation on MpScreenValidator {
  _MpNode _parsePageNode({
    required Map<String, dynamic> props,
    required List<_MpNode> children,
    required String path,
  }) {
    if (path != r'$.root') {
      _fail('Mp page is supported only as the screen root.', path: path);
    }
    _validateObjectKeys(props, const <String>{
      'backgroundColor',
      'breakpoints',
      'safeArea',
    }, path: '$path.props');
    _validateSingleChild(children, nodeType: 'page', path: path);
    return _MpNode(
      type: 'page',
      props: <String, dynamic>{
        if (props.containsKey('backgroundColor'))
          'backgroundColor': _requiredHexColor(
            props,
            'backgroundColor',
            path: '$path.props',
          ),
        if (props.containsKey('breakpoints'))
          'breakpoints': _parseResponsiveBreakpoints(
            props['breakpoints'],
            path: '$path.props.breakpoints',
          ),
        'safeArea':
            _optionalBool(props['safeArea'], path: '$path.props.safeArea') ??
            true,
      },
      children: children,
    );
  }

  _MpNode _parseResponsiveNode({
    required Map<String, dynamic> props,
    required List<_MpNode> children,
    required String path,
  }) {
    _validateObjectKeys(props, const <String>{
      'hasExpanded',
      'hasMedium',
    }, path: '$path.props');
    final hasExpanded = _requiredBoolValue(
      props['hasExpanded'],
      path: '$path.props.hasExpanded',
    );
    final hasMedium = _requiredBoolValue(
      props['hasMedium'],
      path: '$path.props.hasMedium',
    );
    final expectedChildren = 1 + (hasMedium ? 1 : 0) + (hasExpanded ? 1 : 0);
    if (children.length != expectedChildren) {
      _fail(
        'Mp responsive children do not match its variant metadata.',
        path: '$path.children',
      );
    }
    return _MpNode(
      type: 'responsive',
      props: <String, dynamic>{
        'hasExpanded': hasExpanded,
        'hasMedium': hasMedium,
      },
      children: children,
    );
  }

  _MpNode _parseConstrainedContentNode({
    required Map<String, dynamic> props,
    required List<_MpNode> children,
    required String path,
  }) {
    _validateObjectKeys(props, const <String>{
      'maxWidth',
      'paddingHorizontal',
    }, path: '$path.props');
    _validateSingleChild(children, nodeType: 'constrainedContent', path: path);
    return _MpNode(
      type: 'constrainedContent',
      props: <String, dynamic>{
        'maxWidth': _boundedNumber(
          props['maxWidth'],
          path: '$path.props.maxWidth',
          minimum: 1,
          maximum: 10000,
        ),
        'paddingHorizontal': _boundedNumber(
          props['paddingHorizontal'],
          path: '$path.props.paddingHorizontal',
          minimum: 0,
          maximum: 256,
        ),
      },
      children: children,
    );
  }

  Map<String, dynamic> _parseResponsiveBreakpoints(
    Object? value, {
    required String path,
  }) {
    final breakpoints = _optionalMap(value, path: path);
    _validateObjectKeys(breakpoints, const <String>{
      'expandedMinWidth',
      'mediumMinWidth',
    }, path: path);
    final mediumMinWidth = _boundedNumber(
      breakpoints['mediumMinWidth'],
      path: '$path.mediumMinWidth',
      minimum: 1,
      maximum: 10000,
    );
    final expandedMinWidth = _boundedNumber(
      breakpoints['expandedMinWidth'],
      path: '$path.expandedMinWidth',
      minimum: 1,
      maximum: 10000,
    );
    if (mediumMinWidth >= expandedMinWidth) {
      _fail(
        'Mp expandedMinWidth must be greater than mediumMinWidth.',
        path: '$path.expandedMinWidth',
      );
    }
    return <String, dynamic>{
      'expandedMinWidth': expandedMinWidth,
      'mediumMinWidth': mediumMinWidth,
    };
  }

  _MpNode _parseSimpleContainer({
    required String type,
    required Map<String, dynamic> props,
    required List<_MpNode> children,
    required String path,
  }) {
    _validateNoProps(props, path: '$path.props');
    return _MpNode(
      type: type,
      props: const <String, dynamic>{},
      children: children,
    );
  }

  _MpNode _parseSizedBoxNode({
    required Map<String, dynamic> props,
    required List<_MpNode> children,
    required String path,
  }) {
    _validateObjectKeys(props, const <String>{
      'width',
      'height',
    }, path: '$path.props');
    final width = props['width'];
    final height = props['height'];
    if (width == null && height == null) {
      _fail(
        'Mp sizedBox requires width, height, or both.',
        path: '$path.props',
      );
    }
    _optionalNonNegativeNumber(width, path: '$path.props.width');
    _optionalNonNegativeNumber(height, path: '$path.props.height');
    _validateNoChildren(children, path: '$path.children');
    return _MpNode(type: 'sizedBox', props: props, children: const <_MpNode>[]);
  }

  _MpNode _parsePaddingNode({
    required Map<String, dynamic> props,
    required List<_MpNode> children,
    required String path,
  }) {
    _validateObjectKeys(props, const <String>{'padding'}, path: '$path.props');
    _validateSingleChild(children, nodeType: 'padding', path: path);
    return _MpNode(
      type: 'padding',
      props: <String, dynamic>{
        'padding': _parseSpacing(props['padding'], path: '$path.props.padding'),
      },
      children: children,
    );
  }

  _MpNode _parseAlignNode({
    required Map<String, dynamic> props,
    required List<_MpNode> children,
    required String path,
  }) {
    _validateObjectKeys(props, const <String>{
      'alignment',
    }, path: '$path.props');
    _validateSingleChild(children, nodeType: 'align', path: path);
    return _MpNode(
      type: 'align',
      props: <String, dynamic>{
        'alignment':
            _optionalAlignment(props, 'alignment', path: '$path.props') ??
            'center',
      },
      children: children,
    );
  }

  _MpNode _parseCenterNode({
    required Map<String, dynamic> props,
    required List<_MpNode> children,
    required String path,
  }) {
    _validateNoProps(props, path: '$path.props');
    _validateSingleChild(children, nodeType: 'center', path: path);
    return _MpNode(
      type: 'center',
      props: const <String, dynamic>{},
      children: children,
    );
  }

  _MpNode _parseSpacerNode({
    required Map<String, dynamic> props,
    required List<_MpNode> children,
    required String path,
  }) {
    _validateObjectKeys(props, const <String>{'flex'}, path: '$path.props');
    _validateNoChildren(children, path: '$path.children');
    return _MpNode(
      type: 'spacer',
      props: <String, dynamic>{
        'flex':
            _optionalPositiveInt(props['flex'], path: '$path.props.flex') ?? 1,
      },
      children: const <_MpNode>[],
    );
  }

  _MpNode _parseExpandedNode({
    required Map<String, dynamic> props,
    required List<_MpNode> children,
    required String path,
  }) {
    _validateObjectKeys(props, const <String>{'flex'}, path: '$path.props');
    _validateSingleChild(children, nodeType: 'expanded', path: path);
    return _MpNode(
      type: 'expanded',
      props: <String, dynamic>{
        'flex':
            _optionalPositiveInt(props['flex'], path: '$path.props.flex') ?? 1,
      },
      children: children,
    );
  }

  _MpNode _parseFlexibleNode({
    required Map<String, dynamic> props,
    required List<_MpNode> children,
    required String path,
  }) {
    _validateObjectKeys(props, const <String>{
      'flex',
      'fit',
    }, path: '$path.props');
    _validateSingleChild(children, nodeType: 'flexible', path: path);
    return _MpNode(
      type: 'flexible',
      props: <String, dynamic>{
        'fit': _optionalFlexFit(props, 'fit', path: '$path.props') ?? 'loose',
        'flex':
            _optionalPositiveInt(props['flex'], path: '$path.props.flex') ?? 1,
      },
      children: children,
    );
  }

  _MpNode _parseContainerNode({
    required Map<String, dynamic> props,
    required List<_MpNode> children,
    required String path,
  }) {
    _validateObjectKeys(props, const <String>{
      'width',
      'height',
      'padding',
      'backgroundColor',
      'borderColor',
      'borderWidth',
      'borderRadius',
      'gradient',
      'shadows',
      'clip',
    }, path: '$path.props');
    _validateSingleChild(children, nodeType: 'container', path: path);
    final parsedProps = <String, dynamic>{
      if (props.containsKey('backgroundColor'))
        'backgroundColor': _themeTypographyColor(
          props['backgroundColor'],
          path: '$path.props.backgroundColor',
        ),
      if (props.containsKey('borderColor'))
        'borderColor': _themeTypographyColor(
          props['borderColor'],
          path: '$path.props.borderColor',
        ),
      if (props.containsKey('borderRadius'))
        'borderRadius': _optionalNonNegativeNumberValue(
          props['borderRadius'],
          path: '$path.props.borderRadius',
        ),
      if (props.containsKey('borderWidth'))
        'borderWidth': _optionalNonNegativeNumberValue(
          props['borderWidth'],
          path: '$path.props.borderWidth',
        ),
      if (props.containsKey('height'))
        'height': _optionalNonNegativeNumberValue(
          props['height'],
          path: '$path.props.height',
        ),
      if (props.containsKey('padding'))
        'padding': _parseSpacing(props['padding'], path: '$path.props.padding'),
      if (props.containsKey('width'))
        'width': _optionalNonNegativeNumberValue(
          props['width'],
          path: '$path.props.width',
        ),
      if (props.containsKey('gradient'))
        'gradient': _parseContainerGradient(
          props['gradient'],
          '$path.props.gradient',
        ),
      if (props.containsKey('shadows'))
        'shadows': _parseContainerShadows(
          props['shadows'],
          '$path.props.shadows',
        ),
      if (props.containsKey('clip'))
        'clip': _requiredBoolValue(props['clip'], path: '$path.props.clip'),
    };
    return _MpNode(type: 'container', props: parsedProps, children: children);
  }

  Map<String, dynamic> _parseContainerGradient(Object? value, String path) {
    if (value is! Map) {
      _fail('Mp gradient must be an object.', path: path);
    }
    final gradient = Map<String, dynamic>.from(value);
    _validateObjectKeys(gradient, const {'colors', 'direction'}, path: path);
    final colors = gradient['colors'];
    if (colors is! List || colors.length < 2 || colors.length > 8) {
      _fail('Mp gradient requires two to eight colors.', path: '$path.colors');
    }
    final direction = _requiredStableString(gradient, 'direction', path: path);
    if (!const {'horizontal', 'vertical', 'diagonal'}.contains(direction)) {
      _fail('Mp gradient direction is invalid.', path: '$path.direction');
    }
    return {
      'colors': [
        for (var i = 0; i < colors.length; i++)
          _themeTypographyColor(colors[i], path: '$path.colors[$i]'),
      ],
      'direction': direction,
    };
  }

  List<Map<String, dynamic>> _parseContainerShadows(
    Object? value,
    String path,
  ) {
    if (value is! List || value.length > 4) {
      _fail('Mp shadows must be a list of at most four shadows.', path: path);
    }
    return [
      for (var i = 0; i < value.length; i++)
        _parseContainerShadow(value[i], '$path[$i]'),
    ];
  }

  Map<String, dynamic> _parseContainerShadow(Object? value, String path) {
    if (value is! Map) {
      _fail('Mp shadow must be an object.', path: path);
    }
    final shadow = Map<String, dynamic>.from(value);
    const metrics = ['blurRadius', 'spreadRadius', 'offsetX', 'offsetY'];
    _validateObjectKeys(shadow, const {'color', ...metrics}, path: path);
    return {
      'color': _themeTypographyColor(shadow['color'], path: '$path.color'),
      for (final metric in metrics)
        metric: _boundedNumber(
          shadow[metric],
          path: '$path.$metric',
          minimum: metric == 'blurRadius' ? 0 : -128,
          maximum: 128,
        ),
    };
  }

  _MpNode _parseScrollViewNode({
    required Map<String, dynamic> props,
    required List<_MpNode> children,
    required String path,
  }) {
    _validateObjectKeys(props, const <String>{'padding'}, path: '$path.props');
    _validateSingleChild(children, nodeType: 'scrollView', path: path);
    return _MpNode(
      type: 'scrollView',
      props: <String, dynamic>{
        if (props.containsKey('padding'))
          'padding': _parseSpacing(
            props['padding'],
            path: '$path.props.padding',
          ),
      },
      children: children,
    );
  }

  _MpNode _parseSafeAreaNode({
    required Map<String, dynamic> props,
    required List<_MpNode> children,
    required String path,
  }) {
    _validateObjectKeys(props, const <String>{
      'left',
      'top',
      'right',
      'bottom',
    }, path: '$path.props');
    _validateSingleChild(children, nodeType: 'safeArea', path: path);
    return _MpNode(
      type: 'safeArea',
      props: <String, dynamic>{
        'bottom':
            _optionalBool(props['bottom'], path: '$path.props.bottom') ?? true,
        'left': _optionalBool(props['left'], path: '$path.props.left') ?? true,
        'right':
            _optionalBool(props['right'], path: '$path.props.right') ?? true,
        'top': _optionalBool(props['top'], path: '$path.props.top') ?? true,
      },
      children: children,
    );
  }

  _MpNode _parseVisibilityNode({
    required Map<String, dynamic> props,
    required List<_MpNode> children,
    required String path,
  }) {
    _validateObjectKeys(props, const <String>{
      'visible',
      'maintainSize',
      'maintainState',
    }, path: '$path.props');
    _validateSingleChild(children, nodeType: 'visibility', path: path);
    return _MpNode(
      type: 'visibility',
      props: <String, dynamic>{
        'maintainSize':
            _optionalBool(
              props['maintainSize'],
              path: '$path.props.maintainSize',
            ) ??
            false,
        'maintainState':
            _optionalBool(
              props['maintainState'],
              path: '$path.props.maintainState',
            ) ??
            false,
        'visible':
            _optionalBool(props['visible'], path: '$path.props.visible') ??
            true,
      },
      children: children,
    );
  }

  _MpNode _parseOpacityNode({
    required Map<String, dynamic> props,
    required List<_MpNode> children,
    required String path,
  }) {
    _validateObjectKeys(props, const <String>{
      'opacity',
      'alwaysIncludeSemantics',
    }, path: '$path.props');
    _validateSingleChild(children, nodeType: 'opacity', path: path);
    return _MpNode(
      type: 'opacity',
      props: <String, dynamic>{
        'alwaysIncludeSemantics':
            _optionalBool(
              props['alwaysIncludeSemantics'],
              path: '$path.props.alwaysIncludeSemantics',
            ) ??
            false,
        'opacity':
            _optionalUnitIntervalNumberValue(
              props['opacity'],
              path: '$path.props.opacity',
            ) ??
            1,
      },
      children: children,
    );
  }

  _MpNode _parseAspectRatioNode({
    required Map<String, dynamic> props,
    required List<_MpNode> children,
    required String path,
  }) {
    _validateObjectKeys(props, const <String>{
      'aspectRatio',
    }, path: '$path.props');
    _validateSingleChild(children, nodeType: 'aspectRatio', path: path);
    if (!props.containsKey('aspectRatio')) {
      _fail(
        'Mp aspectRatio requires an aspectRatio prop.',
        path: '$path.props.aspectRatio',
      );
    }
    return _MpNode(
      type: 'aspectRatio',
      props: <String, dynamic>{
        'aspectRatio': _requiredPositiveNumber(
          props,
          'aspectRatio',
          path: '$path.props',
        ),
      },
      children: children,
    );
  }

  _MpNode _parseStackNode({
    required Map<String, dynamic> props,
    required List<_MpNode> children,
    required String path,
  }) {
    _validateObjectKeys(props, const <String>{
      'alignment',
      'clip',
    }, path: '$path.props');
    _validateNonEmptyChildren(children, nodeType: 'stack', path: path);
    return _MpNode(
      type: 'stack',
      props: <String, dynamic>{
        'alignment':
            _optionalAlignment(props, 'alignment', path: '$path.props') ??
            'topLeft',
        'clip': _optionalBool(props['clip'], path: '$path.props.clip') ?? true,
      },
      children: children,
    );
  }

  _MpNode _parsePositionedNode({
    required Map<String, dynamic> props,
    required List<_MpNode> children,
    required String path,
  }) {
    _validateObjectKeys(props, const <String>{
      'left',
      'top',
      'right',
      'bottom',
      'width',
      'height',
    }, path: '$path.props');
    _validateSingleChild(children, nodeType: 'positioned', path: path);
    return _MpNode(
      type: 'positioned',
      props: _parsePositionedConstraints(props, path: '$path.props'),
      children: children,
    );
  }
}
