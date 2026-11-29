import '../../core/mp_json.dart';
import '../shared/presentation_validation.dart';

/// Direction of a linear surface fill in logical screen coordinates.
enum MpGradientDirection { horizontal, vertical, diagonal }

/// A linear gradient using literal colors or theme color names.
final class MpLinearGradient implements MpJsonEncodable {
  const MpLinearGradient({
    required this.colors,
    this.direction = MpGradientDirection.vertical,
  });

  final List<String> colors;
  final MpGradientDirection direction;

  @override
  Map<String, Object?> toJson() {
    if (colors.length < 2 || colors.length > 8) {
      throw ArgumentError.value(
        colors.length,
        'colors',
        'Use two to eight colors.',
      );
    }
    return {
      'colors': colors.map(themeTypographyColor).toList(growable: false),
      'direction': direction.name,
    };
  }
}

/// A shadow painted behind a mini-program surface.
final class MpBoxShadow implements MpJsonEncodable {
  const MpBoxShadow({
    this.color = '#22000000',
    this.blurRadius = 10,
    this.spreadRadius = 0,
    this.offsetX = 0,
    this.offsetY = 4,
  });

  final String color;
  final num blurRadius;
  final num spreadRadius;
  final num offsetX;
  final num offsetY;

  @override
  Map<String, Object?> toJson() => {
    'color': themeTypographyColor(color),
    'blurRadius': widgetDesignMetric(blurRadius, 'blurRadius'),
    'spreadRadius': _signedMetric(spreadRadius, 'spreadRadius'),
    'offsetX': _signedMetric(offsetX, 'offsetX'),
    'offsetY': _signedMetric(offsetY, 'offsetY'),
  };

  static num _signedMetric(num value, String name) {
    widgetDesignMetric(value.abs(), name);
    return value;
  }
}
