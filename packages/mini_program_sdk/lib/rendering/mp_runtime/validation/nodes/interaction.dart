part of '../../../mp_screen_renderer.dart';

extension _MpInteractionNodeValidation on MpScreenValidator {
  _MpNode _parseGestureNode(
    Map<String, dynamic> props,
    List<_MpNode> children,
    String path,
  ) {
    const labels = {
      'longPressHint': 'onLongPress',
      'swipeLeftLabel': 'onSwipeLeft',
      'swipeRightLabel': 'onSwipeRight',
    };
    const actions = {'onTap','onDoubleTap','onDragStart','onDragUpdate','onSwipeUp','onSwipeDown','onScaleStart','onScaleUpdate','onScaleEnd','onPanStart','onPanUpdate','onPanEnd','onLongPress', 'onSwipeLeft', 'onSwipeRight', 'onDragEnd'};
    final propsPath = '$path.props';
    _validateObjectKeys(props, {
      'dragAxis',
      'swipeThreshold',
      'semanticLabel',
      ...labels.keys,
      ...actions,
    }, path: propsPath);
    _validateSingleChild(children, nodeType: 'gesture', path: path);
    final parsedActions = {
      for (final key in actions)
        if (props.containsKey(key))
          key: _parseAction(props[key], path: '$propsPath.$key'),
    };
    if (parsedActions.isEmpty) {
      _fail('Mp gesture requires an action.', path: propsPath);
    }
    final hasSwipe =
        parsedActions.containsKey('onSwipeLeft') ||
        parsedActions.containsKey('onSwipeRight');
    final axis =
        _optionalStableString(props, 'dragAxis', path: propsPath) ??
        'horizontal';
    if (axis != 'horizontal' && (axis != 'vertical' || hasSwipe)) {
      _fail('Mp swipes require horizontal drag.', path: '$propsPath.dragAxis');
    }
    if((parsedActions.containsKey('onSwipeUp')||parsedActions.containsKey('onSwipeDown'))&&axis!='vertical')_fail('Expected vertical drag.',path:propsPath);
if(parsedActions.keys.any((k)=>k.startsWith('onPan')||k.startsWith('onScale'))&&parsedActions.keys.any((k)=>k.startsWith('onSwipe')||k.startsWith('onDrag')))_fail('Incompatible gesture modes.',path:propsPath);
for(final e in parsedActions.entries){
 if(e.key.endsWith('Update')&&!const {'state.set','state.put','state.patch'}.contains(e.value.type))_fail('Continuous gestures may only update state.',path:propsPath);
}
for (final entry in labels.entries) {
      if (props.containsKey(entry.key) &&
          !parsedActions.containsKey(entry.value)) {
        _fail(
          'Mp gesture label requires its matching action.',
          path: '$propsPath.${entry.key}',
        );
      }
    }
    return _MpNode(
      type: 'gesture',
      props: {
        ...parsedActions,
        'dragAxis': axis,
        'swipeThreshold': _boundedNumber(
          props['swipeThreshold'] ?? 64,
          path: '$propsPath.swipeThreshold',
          minimum: 24,
          maximum: 512,
        ),
        for (final key in ['semanticLabel', ...labels.keys])
          if (props.containsKey(key))
            key: _requiredStableString(props, key, path: propsPath),
      },
      children: children,
    );
  }

  _MpNode _parseTransformNode(
    Map<String, dynamic> props,
    List<_MpNode> children,
    String path,
  ) {
    final propsPath = '$path.props';
    _validateObjectKeys(props, {
      'translateX',
      'translateY',
      'scale',
      'rotationDegrees',
      'alignment',
    }, path: propsPath);
    _validateSingleChild(children, nodeType: 'transform', path: path);
    Object metric(String name, num fallback, num min, num max) {
      final value = props.containsKey(name) ? props[name] : fallback;
      if (value is String &&
          _MpBindingResolver.isSingleBindingExpression(value)) {
        return value;
      }
      return _boundedNumber(
        value,
        path: '$propsPath.$name',
        minimum: min,
        maximum: max,
      );
    }

    return _MpNode(
      type: 'transform',
      props: {
        'translateX': metric('translateX', 0, -4096, 4096),
        'translateY': metric('translateY', 0, -4096, 4096),
        'scale': metric('scale', 1, 0.05, 8),
        'rotationDegrees': metric('rotationDegrees', 0, -360, 360),
        'alignment':
            _optionalAlignment(props, 'alignment', path: propsPath) ?? 'center',
      },
      children: children,
    );
  }
}
