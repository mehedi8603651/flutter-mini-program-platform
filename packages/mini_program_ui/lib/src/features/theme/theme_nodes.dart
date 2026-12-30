import 'package:mini_program_contracts/mini_program_contracts.dart';
import '../../core/mp_node.dart';
import '../shared/design_models.dart';
import '../shared/presentation_validation.dart';

MpNode buildThemeNode({
  required MpNode child,
  MpThemeData? data,
  Map<String, String>? colors,
  Map<String, Map<String, Object?>>? typography,
  Map<String, num>? spacing,
  Map<String, num>? radii,
}) {
  final normalizedColors = _themeColors(colors);
  final normalizedTypography = _themeTypography(typography);
  return MpNode(
    'theme',
    props: <String, Object?>{
      ...?data?.toJson(),
      if (normalizedColors.isNotEmpty) 'colors': normalizedColors,
      if (normalizedTypography.isNotEmpty) 'typography': normalizedTypography,
      if (spacing != null && spacing.isNotEmpty)
        'spacing': _themeMetrics(spacing, 'spacing'),
      if (radii != null && radii.isNotEmpty)
        'radii': _themeMetrics(radii, 'radii'),
    },
    children: <MpNode>[child],
  );
}

Map<String, num> _themeMetrics(Map<String, num> metrics, String name) {
  if (metrics.length > 64) {
    throw ArgumentError.value(metrics.length, name, 'Use at most 64 tokens.');
  }
  return {
    for (final entry in metrics.entries)
      themeTokenName(entry.key, '$name.key'): widgetDesignMetric(
        entry.value,
        '$name.${entry.key}',
      ),
  };
}

Map<String, Object?> _themeColors(Map<String, String>? colors) {
  if (colors == null) {
    return const <String, Object?>{};
  }
  return <String, Object?>{
    for (final entry in colors.entries)
      themeTokenName(entry.key, 'colors.key'): widgetColor(
        entry.value,
        'colors.${entry.key}',
      ),
  };
}

Map<String, Object?> _themeTypography(
  Map<String, Map<String, Object?>>? typography,
) {
  if (typography == null) {
    return const <String, Object?>{};
  }
  try {
    MpDesignValidation.theme({'typography': typography});
  } on FormatException catch (e) {
    throw ArgumentError(e.message);
  }
  return typography;
}
