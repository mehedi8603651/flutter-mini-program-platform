part of '../../mp_screen_renderer.dart';

Widget? _slot(_MpNode node, _MpRenderBindings bindings, String key) {
  final child = (node.props['slots'] as Map?)?[key] as _MpNode?;
  return child == null ? null : _MpNodeView(node: child, bindings: bindings);
}

_MpNode _styledComponent(_MpNode node, _MpRenderBindings bindings) {
  final name = _componentName(node.type);
  if (name == null) return node;
  final defaults = bindings.theme?.components[name];
  final own = node.props['componentStyle'] as Map<String, dynamic>?;
  if (defaults == null && own == null && name != 'button') return node;
  final props = <String, dynamic>{...?defaults, ...?own, ...node.props};
  for (final key in _componentKeys[name]!) {
    final value = props[key];
    if (value is! String ||
        !_MpBindingResolver.isSingleBindingExpression(value)) {
      continue;
    }
    final resolved = bindings.resolveValue(value);
    if (key.endsWith('Color')
        ? resolved is String &&
              MpScreenValidator._hexColorPattern.hasMatch(resolved)
        : const {'floating', 'vertical', 'scrollable'}.contains(key)
        ? resolved is bool
        : resolved is num &&
              resolved.isFinite &&
              resolved >= 0 &&
              resolved <= 4096 &&
              (key != 'fontSize' || resolved > 0)) {
      props[key] = resolved;
    } else {
      props.remove(key);
      assert(() {
        debugPrint('Ignoring invalid Mp $name.$key binding');
        return true;
      }());
    }
  }
  return _MpNode(type: node.type, props: props, children: node.children);
}

Widget? _componentContent(
  BuildContext context,
  _MpNode node,
  _MpRenderBindings bindings,
) {
  if (node.props['slots'] == null) return null;
  Widget? slot(String key) => _slot(node, bindings, key);
  Widget text(String key) => Text(bindings.resolveString(_string(node, key)));
  Widget activate(Widget child) {
    final action = node.props['action'] as _MpAction?;
    if (action == null) return child;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => unawaited(
          _MpActionDispatcher.dispatch(
            context,
            action,
            bindings,
            const _MpActionCallContext(userGesture: true),
          ),
        ),
        child: child,
      ),
    );
  }

  switch (node.type) {
    case 'listTile':
      final leading =
          slot('leading') ??
          (node.props['leadingIcon'] == null
              ? null
              : Icon(_mpIconData(_string(node, 'leadingIcon'))));
      final trailing =
          slot('trailing') ??
          (node.props['trailingIcon'] == null
              ? null
              : Icon(_mpIconData(_string(node, 'trailingIcon'))));
      return activate(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              if (leading != null) ...[leading, const SizedBox(width: 12)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    slot('title') ?? text('title'),
                    if (slot('subtitle') != null ||
                        node.props['subtitle'] != null)
                      slot('subtitle') ?? text('subtitle'),
                  ],
                ),
              ),
              if (node.props['badge'] != null) text('badge'),
              if (trailing != null) trailing,
            ],
          ),
        ),
      );
    case 'avatar':
      final size = _double(node, 'size', fallback: 40);
      return ClipRRect(
        borderRadius: BorderRadius.circular(
          _double(node, 'customRadius', fallback: size / 2),
        ),
        child: SizedBox.square(dimension: size, child: slot('child')),
      );
    case 'badge':
      final badge = slot('child') ?? _MpBadge(node: node, bindings: bindings);
      final anchor = slot('anchor');
      if (anchor == null) return badge;
      return Stack(
        clipBehavior: Clip.none,
        alignment: switch (node.props['badgePosition']) {
          'bottomLeft' => Alignment.bottomLeft,
          'topLeft' => Alignment.topLeft,
          'bottomRight' => Alignment.bottomRight,
          _ => Alignment.topRight,
        },
        children: [anchor, badge],
      );
    case 'chip':
      final selected = bindings.resolveValue(node.props['selected']) == true;
      return activate(
        Semantics(
          selected: selected,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (slot('leading') case final leading?) leading,
              Flexible(
                child:
                    (selected ? slot('selectedChild') : null) ??
                    slot('child') ??
                    text('label'),
              ),
              if (slot('trailing') case final trailing?) trailing,
            ],
          ),
        ),
      );
    case 'alert':
    case 'emptyState':
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (slot('illustration') ?? slot('leading') case final icon?) icon,
          text('title'),
          if (slot('content') != null || node.props['message'] != null)
            slot('content') ?? text('message'),
          if (slot('actionChild') case final action?) action,
        ],
      );
  }
  return null;
}

class _FieldPresentation extends InheritedWidget {
  const _FieldPresentation({
    required this.node,
    required this.bindings,
    required super.child,
  });
  final _MpNode node;
  final _MpRenderBindings bindings;
  static _FieldPresentation? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_FieldPresentation>();
  Widget? slot(String name) => _slot(node, bindings, name);
  Color? color(String key) => node.props[key] == null
      ? null
      : _mpThemeColor(
          node.props[key] as String,
          bindings.theme,
          fallback: const Color(0xff333333),
        );
  @override
  bool updateShouldNotify(_FieldPresentation old) =>
      node != old.node || bindings != old.bindings;
}
