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
  bool _queued = false;
  int _revision = 0;
  Map<String, dynamic> _motion = {};
  void _emit(String name, {bool continuous = false}) {
    final action = widget.node.props[name] as _MpAction?;
    if (action == null ||
        !mounted ||
        widget.bindings.scope?.isForeground != true) {
      return;
    }
    unawaited(
      _MpActionDispatcher.dispatch(
        context,
        action,
        _gestureBindings(_delta),
        _MpActionCallContext(userGesture: !continuous),
      ),
    );
  }

  void _frame() {
    if (_queued) return;
    _queued = true;
    final revision = _revision;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || revision != _revision) return;
      _flush();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  void _flush() {
    if (!_queued) return;
    _revision++;
    _queued = false;
    for (final key in ['onDragUpdate', 'onPanUpdate', 'onScaleUpdate']) {
      _emit(key, continuous: true);
    }
  }

  void _begin(DragStartDetails _) => _emit('onDragStart');
  void _scaleStart(ScaleStartDetails d) {
    _motion = {'dx': 0.0, 'dy': 0.0, 'scale': 1.0, 'rotation': 0.0};
    _emit('onScaleStart');
    _emit('onPanStart');
  }

  void _scaleUpdate(ScaleUpdateDetails d) {
    _motion = {
      'dx': ((_motion['dx'] as double? ?? 0) + d.focalPointDelta.dx).clamp(
        -4096.0,
        4096.0,
      ),
      'dy': ((_motion['dy'] as double? ?? 0) + d.focalPointDelta.dy).clamp(
        -4096.0,
        4096.0,
      ),
      'scale': d.scale.clamp(0.0, 20.0),
      'rotation': d.rotation.clamp(-2 * math.pi, 2 * math.pi),
    };
    _frame();
  }

  void _scaleEnd(ScaleEndDetails d) {
    _flush();
    _emit('onPanEnd');
    _emit('onScaleEnd');
    _motion = {};
  }

  bool get _horizontal => _string(widget.node, 'dragAxis') == 'horizontal';

  @override
  void didUpdateWidget(covariant _MpGesture oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.bindings.scope?.isForeground != true ||
        _string(oldWidget.node, 'dragAxis') !=
            _string(widget.node, 'dragAxis')) {
      _delta = 0;
      _queued = false;
      _revision++;
      _motion = {};
    }
  }

  _MpRenderBindings _gestureBindings(double delta, {String? direction}) =>
      widget.bindings.copyWith(
        gesture: {
          ..._motion,
          'delta': delta,
          'direction': direction ?? _direction(delta),
        },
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
    _frame();
  }

  void _reset() {
    if (_delta != 0) setState(() => _delta = 0);
  }

  @override
  Widget build(BuildContext context) {
    final props = widget.node.props;
    final foreground = widget.bindings.scope?.isForeground == true;
    final longPress = props['onLongPress'] as _MpAction?;
    final swipeLeft =
        props[_horizontal ? 'onSwipeLeft' : 'onSwipeUp'] as _MpAction?;
    final swipeRight =
        props[_horizontal ? 'onSwipeRight' : 'onSwipeDown'] as _MpAction?;
    final dragEnd = props['onDragEnd'] as _MpAction?;
    final free =
        foreground &&
        props.keys.any(
          (key) => key.startsWith('onPan') || key.startsWith('onScale'),
        );
    final drag =
        foreground &&
        (swipeLeft != null ||
            swipeRight != null ||
            dragEnd != null ||
            props.containsKey('onDragUpdate') ||
            props.containsKey('onDragStart'));
    final hold = foreground && longPress != null
        ? () => _dispatch(longPress)
        : null;

    void finish(DragEndDetails _) {
      _flush();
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
      onTap: foreground && props['onTap'] != null ? () => _emit('onTap') : null,
      onLongPressHint: props['longPressHint'] as String?,
      onLongPress: hold,
      customSemanticsActions: {
        if (foreground && props['onDoubleTap'] != null)
          const CustomSemanticsAction(label: 'Double tap'): () =>
              _emit('onDoubleTap'),
        if (foreground && swipeLeft != null)
          CustomSemanticsAction(
            label:
                props['swipeLeftLabel'] as String? ??
                (_horizontal ? 'Swipe left' : 'Swipe up'),
          ): () =>
              _dispatch(swipeLeft, direction: _horizontal ? 'left' : 'up'),
        if (foreground && swipeRight != null)
          CustomSemanticsAction(
            label:
                props['swipeRightLabel'] as String? ??
                (_horizontal ? 'Swipe right' : 'Swipe down'),
          ): () =>
              _dispatch(swipeRight, direction: _horizontal ? 'right' : 'down'),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onLongPress: hold,
        onTap: foreground && props['onTap'] != null
            ? () => _emit('onTap')
            : null,
        onDoubleTap: foreground && props['onDoubleTap'] != null
            ? () => _emit('onDoubleTap')
            : null,
        onScaleStart: free ? _scaleStart : null,
        onScaleUpdate: free ? _scaleUpdate : null,
        onScaleEnd: free ? _scaleEnd : null,
        onHorizontalDragStart: drag && _horizontal ? _begin : null,
        onVerticalDragStart: drag && !_horizontal ? _begin : null,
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
