part of '../../mp_screen_renderer.dart';

class _MpCanvas extends StatelessWidget {
  const _MpCanvas({required this.node, required this.bindings});

  final _MpNode node;
  final _MpRenderBindings bindings;

  @override
  Widget build(BuildContext context) {
    final viewSize = Size(
      _double(node, 'viewWidth', fallback: 100),
      _double(node, 'viewHeight', fallback: 100),
    );
    final commands = node.props['commands'] as List<Map<String, dynamic>>;
    final drawings = [
      for (final command in commands)
        if (_resolveDrawing(command, bindings) case final drawing?) drawing,
    ];
    final label = node.props['semanticLabel'] as String?;
    final value = node.props['semanticValue'] as String?;
    final preferredWidth = _optionalDouble(node, 'width');
    final picture = LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : viewSize.width;
        final width = math.min(
          4096.0,
          math.min(preferredWidth ?? availableWidth, availableWidth),
        );
        return CustomPaint(
          size: Size(
            width,
            math.min(4096.0, width * viewSize.height / viewSize.width),
          ),
          painter: _MpCanvasPainter(viewSize: viewSize, drawings: drawings),
        );
      },
    );
    return label == null
        ? picture
        : Semantics(
            container: true,
            image: true,
            label: bindings.resolveString(label),
            value: value == null ? null : bindings.resolveString(value),
            child: picture,
          );
  }
}

typedef _MpDrawingStyle = ({
  String type,
  Color? fill,
  Color? stroke,
  double strokeWidth,
  bool closed,
});

typedef _MpDrawing = ({
  _MpDrawingStyle style,
  Map<String, double> geometry,
  List<Offset> points,
});

_MpDrawing? _resolveDrawing(
  Map<String, dynamic> command,
  _MpRenderBindings bindings,
) {
  double? read(Object? raw, (double, double) range) {
    final value = bindings.resolveValue(raw);
    return value is num &&
            value.isFinite &&
            value >= range.$1 &&
            value <= range.$2
        ? value.toDouble()
        : null;
  }

  Color? color(String key) {
    final value = bindings.resolveValue(command[key]);
    return value is String
        ? _mpThemeColor(value, bindings.theme, fallback: Colors.transparent)
        : null;
  }

  final type = command['type'] as String;
  final geometry = <String, double>{};
  for (final field in _canvasGeometry[type]!.entries) {
    final value = read(command[field.key], field.value);
    if (value == null) return null;
    geometry[field.key] = value;
  }
  final points = <Offset>[];
  for (final point
      in command['points'] as List<Map<String, Object>>? ?? const []) {
    final x = read(point['x'], _canvasPosition['x']!);
    final y = read(point['y'], _canvasPosition['y']!);
    if (x == null || y == null) return null;
    points.add(Offset(x, y));
  }
  final width = read(command['strokeWidth'] ?? 1, _canvasStrokeWidth);
  if (width == null) return null;
  return (
    style: (
      type: type,
      fill: color('fill'),
      stroke: color('stroke'),
      strokeWidth: width,
      closed: command['closed'] == true,
    ),
    geometry: geometry,
    points: points,
  );
}

class _MpCanvasPainter extends CustomPainter {
  const _MpCanvasPainter({required this.viewSize, required this.drawings});

  final Size viewSize;
  final List<_MpDrawing> drawings;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final scale = math.min(
      size.width / viewSize.width,
      size.height / viewSize.height,
    );
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(
      (size.width - viewSize.width * scale) / 2,
      (size.height - viewSize.height * scale) / 2,
    );
    canvas.scale(scale);
    canvas.clipRect(Offset.zero & viewSize);
    for (final drawing in drawings) {
      _paintDrawing(canvas, drawing);
    }
    canvas.restore();
  }

  void _paintDrawing(Canvas canvas, _MpDrawing drawing) {
    final style = drawing.style;
    final values = drawing.geometry;
    final origin = Offset(values['x'] ?? 0, values['y'] ?? 0);
    final Path? path;
    if (style.type == 'path') {
      path = Path()..addPolygon(drawing.points, style.closed);
    } else {
      path = null;
    }

    void draw(Paint paint) {
      switch (style.type) {
        case 'line':
          canvas.drawLine(drawing.points.first, drawing.points.last, paint);
        case 'rect':
          canvas.drawRect(
            origin & Size(values['width']!, values['height']!),
            paint,
          );
        case 'circle':
          canvas.drawCircle(origin, values['radius']!, paint);
        case 'arc':
          final sweep = values['sweepDegrees']!;
          if (sweep == 0) return;
          canvas.drawArc(
            Rect.fromCircle(center: origin, radius: values['radius']!),
            values['startDegrees']! * math.pi / 180,
            sweep * math.pi / 180,
            false,
            paint,
          );
        case 'path':
          canvas.drawPath(path!, paint);
      }
    }

    if (style.fill case final fill?) draw(Paint()..color = fill);
    if (style.stroke case final stroke?) {
      draw(
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = style.strokeWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_MpCanvasPainter oldDelegate) {
    if (viewSize != oldDelegate.viewSize ||
        drawings.length != oldDelegate.drawings.length) {
      return true;
    }
    for (var i = 0; i < drawings.length; i++) {
      final drawing = drawings[i];
      final old = oldDelegate.drawings[i];
      if (drawing.style != old.style ||
          !mapEquals(drawing.geometry, old.geometry) ||
          !listEquals(drawing.points, old.points)) {
        return true;
      }
    }
    return false;
  }
}
