part of '../../../mp_screen_renderer.dart';

extension _MpBottomNavigationBarValidation on MpScreenValidator {
  _MpNode _parseBottomNavigationBarNode({
    required String type,
    required Map<String, dynamic> props,
    required List<_MpNode> children,
    required String path,
  }) {
    final tabs = type == 'tabBar';
    _validateObjectKeys(props, <String>{
      'items',
      'selectedIndex',
      if (!tabs) 'labelBehavior',
      'height',
      if (!tabs) 'elevation',
      'backgroundColor',
      'indicatorColor',
      'selectedItemColor',
      'unselectedItemColor',
    }, path: '$path.props');
    _validateNoChildren(children, path: '$path.children');
    final rawItems = props['items'];
    if (rawItems is! List ||
        rawItems.length < 2 ||
        rawItems.length > (tabs ? 8 : 5)) {
      _fail(
        tabs
            ? 'Mp tabBar requires two to eight items.'
            : 'Mp bottomNavigationBar requires two to five items.',
        path: '$path.props.items',
      );
    }
    final items = <Map<String, dynamic>>[];
    for (var index = 0; index < rawItems.length; index++) {
      final itemPath = '$path.props.items[$index]';
      final rawItem = rawItems[index];
      if (rawItem is! Map) {
        _fail('Mp navigation item must be an object.', path: itemPath);
      }
      final item = Map<String, dynamic>.from(rawItem);
      _validateObjectKeys(item, {
        'icon',
        if (!tabs) 'selectedIcon',
        'label',
        'action',
        'enabled',
      }, path: itemPath);
      final label = _requiredString(item, 'label', path: itemPath);
      if (label.length > 512) {
        _fail(
          'Mp navigation label cannot exceed 512 characters.',
          path: '$itemPath.label',
        );
      }
      items.add(<String, dynamic>{
        if (!tabs || item.containsKey('icon'))
          'icon': _requiredIconName(item, 'icon', path: itemPath),
        if (item.containsKey('selectedIcon'))
          'selectedIcon': _requiredIconName(
            item,
            'selectedIcon',
            path: itemPath,
          ),
        'label': label,
        'enabled': _requiredBoolValue(
          item['enabled'],
          path: '$itemPath.enabled',
        ),
        'action': _parseAction(item['action'], path: '$itemPath.action'),
      });
    }
    final selectedIndex = props['selectedIndex'];
    if (selectedIndex is String &&
        selectedIndex.length <= 512 &&
        _MpBindingResolver.isSingleBindingExpression(selectedIndex)) {
      // Binding safety is checked recursively before node parsing.
    } else {
      _boundedIntValue(
        selectedIndex,
        path: '$path.props.selectedIndex',
        minimum: 0,
        maximum: items.length - 1,
      );
    }
    final behavior = tabs
        ? 'alwaysShow'
        : _requiredStableString(props, 'labelBehavior', path: '$path.props');
    if (!const {
      'alwaysShow',
      'onlyShowSelected',
      'alwaysHide',
    }.contains(behavior)) {
      _fail(
        'Mp bottomNavigationBar labelBehavior is invalid.',
        path: '$path.props.labelBehavior',
      );
    }
    return _MpNode(
      type: type,
      props: <String, dynamic>{
        'items': items,
        'selectedIndex': selectedIndex,
        'labelBehavior': behavior,
        'height': _boundedNumber(
          props['height'],
          path: '$path.props.height',
          minimum: tabs ? 48 : 64,
          maximum: 128,
        ),
        if (!tabs)
          'elevation': _boundedNumber(
            props['elevation'],
            path: '$path.props.elevation',
            minimum: 0,
            maximum: 24,
          ),
        for (final color in [
          'backgroundColor',
          'indicatorColor',
          'selectedItemColor',
          'unselectedItemColor',
        ])
          if (props.containsKey(color))
            color: _themeTypographyColor(
              props[color],
              path: '$path.props.$color',
            ),
      },
      children: const <_MpNode>[],
    );
  }
}
