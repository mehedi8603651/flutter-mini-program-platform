part of '../../mp_screen_renderer.dart';

class _MpBottomNavigationBar extends StatefulWidget {
  const _MpBottomNavigationBar({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  State<_MpBottomNavigationBar> createState() => _MpBottomNavigationBarState();
}

class _MpBottomNavigationBarState extends State<_MpBottomNavigationBar> {
  bool _running = false;

  Future<void> _select(int index) async {
    final items = widget.node.props['items'] as List;
    final item = items[index] as Map<String, dynamic>;
    if (_running || item['enabled'] != true) return;
    setState(() => _running = true);
    try {
      await _MpActionDispatcher.dispatch(
        context,
        item['action'] as _MpAction,
        widget.bindings.copyWith(scope: MiniProgramSdkScope.maybeOf(context)),
        const _MpActionCallContext(userGesture: true),
      );
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.node.props['items'] as List;
    final state = MiniProgramSdkScope.maybeOf(context)?.stateManager;
    final paths = <String>{
      ..._stateBindingPaths(widget.node.props['selectedIndex']),
      for (final item in items) ..._stateBindingPaths((item as Map)['label']),
    };
    if (state == null || paths.isEmpty) return _buildBar(context);
    return AnimatedBuilder(
      animation: Listenable.merge(
        paths.map(state.watch).toList(growable: false),
      ),
      builder: (context, _) => _buildBar(context),
    );
  }

  Widget _buildBar(BuildContext context) {
    final node = widget.node;
    final items = node.props['items'] as List;
    final bindings = widget.bindings.copyWith(
      scope: MiniProgramSdkScope.maybeOf(context),
    );
    final selection = bindings.resolveValue(node.props['selectedIndex']);
    final selected =
        selection is int && selection >= 0 && selection < items.length
        ? selection
        : 0;
    final theme = bindings.theme ?? const _MpThemeData();
    Color color(String key, String role, Color fallback) => _mpThemeColor(
      (node.props[key] as String?) ?? role,
      theme,
      fallback: fallback,
    );
    final primary = _mpThemeToken(
      theme,
      'primary',
      fallback: const Color(0xFF0B7A75),
    );
    final background = color(
      'backgroundColor',
      'navigationSurface',
      const Color(0xFFFFFFFF),
    );
    final selectedColor = color(
      'selectedItemColor',
      'navigationSelected',
      primary,
    );
    final unselectedColor = color(
      'unselectedItemColor',
      'navigationText',
      const Color(0xFF475569),
    );
    final disabledColor = _mpThemeToken(
      theme,
      'textMuted',
      fallback: const Color(0xFF64748B),
    );
    final indicator = color(
      'indicatorColor',
      'navigationIndicator',
      Color.alphaBlend(primary.withValues(alpha: 0.14), background),
    );
    final vertical = node.props['vertical'] == true;
    final tabs = node.type == 'tabBar';
    final height = _double(node, 'height', fallback: tabs ? 48 : 80);
    final center = _slot(node, bindings, 'centerAction');
    final count = items.length + (center == null ? 0 : 1);
    final behavior = node.props['labelBehavior'] ?? 'alwaysShow';
    Widget destination(int i) {
      final item = items[i] as Map;
      final active = i == selected;
      final enabled = item['enabled'] == true && !_running;
      final fg = enabled
          ? (active ? selectedColor : unselectedColor)
          : disabledColor;
      final icon = active ? item['selectedIcon'] ?? item['icon'] : item['icon'];
      final label = bindings.resolveString(item['label'] as String);
      final custom =
          (active ? _slot(node, bindings, 'selected$i') : null) ??
          _slot(node, bindings, 'item$i');
      final onTap = enabled ? () => unawaited(_select(i)) : null;
      return Semantics(
        key: ValueKey('mp.destination.$i'),
        selected: active,
        button: true,
        label: label,
        enabled: enabled,
        excludeSemantics: true,
        onTap: onTap,
        child: FocusableActionDetector(
          enabled: enabled,
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                onTap?.call();
                return null;
              },
            ),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              key: ValueKey('mp.indicator.$i'),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: active ? indicator : Colors.transparent,
                borderRadius: BorderRadius.circular(
                  _double(
                    node,
                    'indicatorRadius',
                    fallback: theme.radius('navigation', 10),
                  ),
                ),
              ),
              child: custom != null
                  ? IgnorePointer(child: custom)
                  : Flex(
                      direction: tabs ? Axis.horizontal : Axis.vertical,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (icon != null)
                          Icon(
                            _mpIconData(icon as String),
                            size: tabs ? 18 : 22,
                            color: fg,
                          ),
                        if (behavior == 'alwaysShow' ||
                            (active && behavior == 'onlyShowSelected'))
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _mpThemeTextStyle(
                                context,
                                bindings,
                                'navigationLabel',
                                defaultColor: fg,
                                defaultSize: 13,
                                defaultWeight: active ? 'semibold' : 'medium',
                              ).copyWith(color: fg),
                            ),
                          ),
                      ],
                    ),
            ),
          ),
        ),
      );
    }

    final elevation = _double(node, 'elevation', fallback: 0);
    return Container(
      key: const ValueKey('mp.nav.surface'),
      height: vertical ? height * count : height,
      margin: node.props['floating'] == true ? const EdgeInsets.all(8) : null,
      padding: _mpInsets(node.props['padding'] as Map<String, dynamic>?),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(
          _double(node, 'borderRadius', fallback: 0),
        ),
        boxShadow: elevation > 0
            ? [BoxShadow(color: const Color(0x33000000), blurRadius: elevation)]
            : null,
      ),
      child: LayoutBuilder(
        builder: (_, constraints) {
          final axis = vertical ? Axis.vertical : Axis.horizontal;
          final minimum = vertical
              ? height
              : tabs
              ? 80.0
              : 64.0;
          final extent = vertical
              ? constraints.maxHeight
              : constraints.maxWidth;
          final scroll =
              node.props['scrollable'] == true ||
              !extent.isFinite ||
              extent < count * minimum;
          Widget cell(Widget child) => scroll
              ? SizedBox(
                  width: vertical ? null : minimum,
                  height: vertical ? height : null,
                  child: child,
                )
              : Expanded(child: child);
          final body = Flex(
            direction: axis,
            mainAxisSize: scroll ? MainAxisSize.min : MainAxisSize.max,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (center != null && i == items.length ~/ 2) cell(center),
                cell(destination(i)),
              ],
            ],
          );
          return scroll
              ? SingleChildScrollView(
                  primary: false,
                  scrollDirection: axis,
                  child: body,
                )
              : body;
        },
      ),
    );
  }
}
