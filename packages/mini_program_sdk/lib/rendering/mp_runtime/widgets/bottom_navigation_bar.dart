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
    final focus = _mpThemeToken(theme, 'focus', fallback: primary);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(theme.radius('navigation', 10)),
    );
    TextStyle labelStyle(Color color, bool selected) => _mpThemeTextStyle(
      theme,
      'navigationLabel',
      defaultColor: color,
      defaultSize: 13,
      defaultWeight: selected ? 'semibold' : 'medium',
    ).copyWith(color: color);
    Color itemColor(Set<WidgetState> states) {
      if (states.contains(WidgetState.disabled)) return disabledColor;
      return states.contains(WidgetState.selected)
          ? selectedColor
          : unselectedColor;
    }

    Color? overlay(Set<WidgetState> states) {
      if (states.contains(WidgetState.disabled)) return null;
      if (states.contains(WidgetState.focused)) {
        return focus.withValues(alpha: 0.20);
      }
      if (states.contains(WidgetState.pressed)) {
        return focus.withValues(alpha: 0.14);
      }
      if (states.contains(WidgetState.hovered)) {
        return focus.withValues(alpha: 0.08);
      }
      return null;
    }

    if (node.type == 'tabBar') {
      return ColoredBox(
        color: background,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          primary: false,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) SizedBox(width: theme.space('tabGap', 6)),
                Semantics(
                  selected: i == selected,
                  child: TextButton(
                    onPressed: (items[i] as Map)['enabled'] == true && !_running
                        ? () => unawaited(_select(i))
                        : null,
                    style: ButtonStyle(
                      minimumSize: WidgetStatePropertyAll(
                        Size(48, _double(node, 'height', fallback: 48)),
                      ),
                      padding: WidgetStatePropertyAll(
                        EdgeInsets.symmetric(
                          horizontal: theme.space('controlHorizontal', 16),
                        ),
                      ),
                      textStyle: WidgetStatePropertyAll(
                        labelStyle(
                          i == selected ? selectedColor : unselectedColor,
                          i == selected,
                        ),
                      ),
                      backgroundColor: WidgetStatePropertyAll(
                        i == selected ? indicator : Colors.transparent,
                      ),
                      foregroundColor: WidgetStateProperty.resolveWith(
                        (states) => states.contains(WidgetState.disabled)
                            ? disabledColor
                            : i == selected
                            ? selectedColor
                            : unselectedColor,
                      ),
                      overlayColor: WidgetStateProperty.resolveWith(overlay),
                      side: WidgetStateProperty.resolveWith(
                        (states) => states.contains(WidgetState.focused)
                            ? BorderSide(color: focus, width: 2)
                            : BorderSide.none,
                      ),
                      shape: WidgetStatePropertyAll(shape),
                      visualDensity: VisualDensity.standard,
                      splashFactory: NoSplash.splashFactory,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if ((items[i] as Map)['icon']
                            case final String icon) ...[
                          Icon(_mpIconData(icon), size: 18),
                          const SizedBox(width: 6),
                        ],
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 240),
                          child: Text(
                            bindings.resolveString(
                              (items[i] as Map)['label'] as String,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return NavigationBarTheme(
      data: NavigationBarThemeData(
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(color: itemColor(states), size: 24),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => labelStyle(
            itemColor(states),
            states.contains(WidgetState.selected),
          ),
        ),
      ),
      // The surrounding Mp.page/safeArea owns display insets, as for Mp.appBar.
      child: MediaQuery.removePadding(
        context: context,
        removeTop: true,
        removeBottom: true,
        removeLeft: true,
        removeRight: true,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : MediaQuery.sizeOf(context).width;
            final contentWidth = math.max(width, items.length * 64.0);
            final bar = SizedBox(
              width: contentWidth,
              child: NavigationBar(
                selectedIndex: selected,
                onDestinationSelected: (index) => unawaited(_select(index)),
                height: _double(node, 'height', fallback: 80),
                elevation: _double(node, 'elevation', fallback: 0),
                backgroundColor: background,
                indicatorColor: indicator,
                indicatorShape: shape,
                shadowColor: _mpThemeToken(
                  theme,
                  'navigationShadow',
                  fallback: Colors.transparent,
                ),
                overlayColor: WidgetStateProperty.resolveWith(overlay),
                surfaceTintColor: Colors.transparent,
                labelBehavior: switch (_string(node, 'labelBehavior')) {
                  'onlyShowSelected' =>
                    NavigationDestinationLabelBehavior.onlyShowSelected,
                  'alwaysHide' => NavigationDestinationLabelBehavior.alwaysHide,
                  _ => NavigationDestinationLabelBehavior.alwaysShow,
                },
                destinations: <Widget>[
                  for (final raw in items)
                    DefaultTextStyle.merge(
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      child: NavigationDestination(
                        icon: Icon(_mpIconData((raw as Map)['icon'] as String)),
                        selectedIcon: raw['selectedIcon'] == null
                            ? null
                            : Icon(_mpIconData(raw['selectedIcon'] as String)),
                        label: bindings.resolveString(raw['label'] as String),
                        enabled: raw['enabled'] == true && !_running,
                      ),
                    ),
                ],
              ),
            );
            return contentWidth <= width
                ? bar
                : SizedBox(
                    width: width,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      primary: false,
                      child: bar,
                    ),
                  );
          },
        ),
      ),
    );
  }
}
