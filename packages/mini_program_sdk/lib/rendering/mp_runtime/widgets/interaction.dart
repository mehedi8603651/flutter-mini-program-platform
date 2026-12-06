part of '../../mp_screen_renderer.dart';

class _MpGesture extends StatefulWidget {
  const _MpGesture({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  State<_MpGesture> createState() => _MpGestureState();
}

class _MpGestureState extends State<_MpGesture> {
  double _delta = 0;

  bool get _horizontal => _string(widget.node, 'dragAxis') == 'horizontal';

  @override
  void didUpdateWidget(covariant _MpGesture oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.bindings.scope?.isForeground != true ||
        _string(oldWidget.node, 'dragAxis') !=
            _string(widget.node, 'dragAxis')) {
      _delta = 0;
    }
  }

  _MpRenderBindings _gestureBindings(double delta, {String? direction}) =>
      widget.bindings.copyWith(
        gesture: {'delta': delta, 'direction': direction ?? _direction(delta)},
      );

  String _direction(double delta) => switch ((_horizontal, delta)) {
    (_, 0) => '',
    (true, < 0) => 'left',
    (true, _) => 'right',
    (false, < 0) => 'up',
    (false, _) => 'down',
  };

  void _dispatch(_MpAction action, {double delta = 0, String? direction}) {
    if (!mounted ||
        MiniProgramSdkScope.maybeOf(context)?.isForeground != true) {
      return;
    }
    MiniProgramInteractionSurface.userInput(context);
    unawaited(
      _MpActionDispatcher.dispatch(
        context,
        action,
        _gestureBindings(delta, direction: direction),
        const _MpActionCallContext(userGesture: true),
      ),
    );
  }

  void _update(DragUpdateDetails details) {
    final delta = details.primaryDelta;
    if (delta == null || !delta.isFinite || delta == 0) return;
    setState(() => _delta = (_delta + delta).clamp(-4096.0, 4096.0));
  }

  void _reset() {
    if (_delta != 0) setState(() => _delta = 0);
  }

  @override
  Widget build(BuildContext context) {
    final props = widget.node.props;
    final foreground = widget.bindings.scope?.isForeground == true;
    final longPress = props['onLongPress'] as _MpAction?;
    final swipeLeft = props['onSwipeLeft'] as _MpAction?;
    final swipeRight = props['onSwipeRight'] as _MpAction?;
    final dragEnd = props['onDragEnd'] as _MpAction?;
    final drag =
        foreground &&
        (swipeLeft != null || swipeRight != null || dragEnd != null);
    final hold = foreground && longPress != null
        ? () => _dispatch(longPress)
        : null;

    void finish(DragEndDetails _) {
      final delta = _delta;
      _reset();
      final threshold = _double(widget.node, 'swipeThreshold', fallback: 64);
      final swipe = delta <= -threshold
          ? swipeLeft
          : delta >= threshold
          ? swipeRight
          : null;
      final action = swipe ?? dragEnd;
      if (action != null) _dispatch(action, delta: delta);
    }

    return Semantics(
      label: props['semanticLabel'] as String?,
      onLongPressHint: props['longPressHint'] as String?,
      onLongPress: hold,
      customSemanticsActions: {
        if (foreground && swipeLeft != null)
          CustomSemanticsAction(
            label: props['swipeLeftLabel'] as String? ?? 'Swipe left',
          ): () =>
              _dispatch(swipeLeft, direction: 'left'),
        if (foreground && swipeRight != null)
          CustomSemanticsAction(
            label: props['swipeRightLabel'] as String? ?? 'Swipe right',
          ): () =>
              _dispatch(swipeRight, direction: 'right'),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onLongPress: hold,
        onHorizontalDragUpdate: drag && _horizontal ? _update : null,
        onHorizontalDragEnd: drag && _horizontal ? finish : null,
        onHorizontalDragCancel: drag && _horizontal ? _reset : null,
        onVerticalDragUpdate: drag && !_horizontal ? _update : null,
        onVerticalDragEnd: drag && !_horizontal ? finish : null,
        onVerticalDragCancel: drag && !_horizontal ? _reset : null,
        child: _MpNodeView(
          node: widget.node.children.single,
          bindings: _gestureBindings(drag ? _delta : 0),
        ),
      ),
    );
  }
}

class _MpTransform extends StatelessWidget {
  const _MpTransform({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    double metric(String name, double fallback, double min, double max) {
      final value = bindings.resolveValue(node.props[name]);
      return value is num && value.isFinite
          ? value.toDouble().clamp(min, max)
          : fallback;
    }

    final scale = metric('scale', 1, 0.05, 8);
    final radians = metric('rotationDegrees', 0, -360, 360) * math.pi / 180;
    return Transform(
      transform:
          Matrix4.translationValues(
              metric('translateX', 0, -4096, 4096),
              metric('translateY', 0, -4096, 4096),
              0,
            )
            ..rotateZ(radians)
            ..multiply(Matrix4.diagonal3Values(scale, scale, 1)),
      alignment: _mpAlignment(_string(node, 'alignment')),
      child: _MpNodeView(node: node.children.single, bindings: bindings),
    );
  }
}
