part of '../../mp_screen_renderer.dart';

class _MpMotion extends StatelessWidget {
  const _MpMotion({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    final child = _MpNodeView(node: node.children.single, bindings: bindings);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reducedMotion
        ? Duration.zero
        : Duration(milliseconds: _int(node, 'durationMs', fallback: 200));
    final bounds = MpMotionLimits.bounds[node.type];
    if (bounds != null) {
      final delay = reducedMotion ? 0 : _int(node, 'delayMs', fallback: 0);
      final total = duration + Duration(milliseconds: delay);
      final Curve base = switch (node.props['curve']) {
        'linear' => Curves.linear,
        'easeIn' => Curves.easeIn,
        'easeOut' => Curves.easeOut,
        'easeOutCubic' => Curves.easeOutCubic,
        _ => Curves.easeInOut,
      };
      final curve = delay == 0
          ? base
          : Interval(delay / total.inMilliseconds, 1, curve: base);
      double number(String key) {
        final v = bindings.resolveValue(node.props[key]);
        final limits = bounds[key]!;
        return v is num && v.isFinite
            ? v.clamp(limits.first, limits.last).toDouble()
            : 0;
      }

      switch (node.type) {
        case 'animatedSlide':
          return AnimatedSlide(
            offset: Offset(number('dx'), number('dy')),
            duration: total,
            curve: curve,
            child: child,
          );
        case 'animatedScale':
          return AnimatedScale(
            scale: number('scale'),
            duration: total,
            curve: curve,
            child: child,
          );
        case 'animatedRotation':
          return AnimatedRotation(
            turns: number('turns'),
            duration: total,
            curve: curve,
            child: child,
          );
        case 'animatedPadding':
          return AnimatedPadding(
            padding: EdgeInsets.all(number('padding')),
            duration: total,
            curve: curve,
            child: child,
          );
        case 'animatedPositioned':
          return AnimatedPositioned(
            left: number('left'),
            top: number('top'),
            duration: total,
            curve: curve,
            child: child,
          );
        case 'animatedAlign':
          return AnimatedAlign(
            alignment: Alignment(number('x'), number('y')),
            duration: total,
            curve: curve,
            child: child,
          );
        case 'animatedSwitcher':
          final key = bindings.resolveValue(node.props['value']);
          return AnimatedSwitcher(
            duration: total,
            switchInCurve: curve,
            switchOutCurve: curve,
            child: KeyedSubtree(key: ValueKey(key), child: child),
          );
        case 'animatedContainer':
          final color = bindings.resolveValue(node.props['color']);
          return AnimatedContainer(
            width: number('width'),
            height: number('height'),
            duration: total,
            curve: curve,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(number('borderRadius')),
              color: color is String
                  ? _mpThemeColor(
                      color,
                      bindings.theme,
                      fallback: Colors.transparent,
                    )
                  : Colors.transparent,
            ),
            child: child,
          );
      }
    }
    if (node.type == 'animatedSize') {
      return _MpAnimatedSize(duration: duration, child: child);
    }
    final value = bindings.resolveValue(node.props['opacity']);
    final target = value is num && value.isFinite
        ? value.clamp(0, 1).toDouble()
        : 0.0;
    final hidden = target == 0;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: target, end: target),
      duration: duration,
      curve: Curves.easeInOut,
      builder: (context, value, child) =>
          Opacity(opacity: reducedMotion ? target : value, child: child),
      child: ExcludeFocus(
        excluding: hidden,
        child: IgnorePointer(
          ignoring: hidden,
          child: ExcludeSemantics(excluding: hidden, child: child),
        ),
      ),
    );
  }
}

class _MpAnimatedSize extends StatefulWidget {
  const _MpAnimatedSize({required this.duration, required this.child});

  final Duration duration;
  final Widget child;

  @override
  State<_MpAnimatedSize> createState() => _MpAnimatedSizeState();
}

class _MpAnimatedSizeState extends State<_MpAnimatedSize> {
  final _childKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    // Preserve the child when bypassing the animation for reduced motion.
    final child = KeyedSubtree(key: _childKey, child: widget.child);
    if (widget.duration == Duration.zero) return child;
    return AnimatedSize(
      alignment: Alignment.topCenter,
      duration: widget.duration,
      curve: Curves.easeInOut,
      child: child,
    );
  }
}
