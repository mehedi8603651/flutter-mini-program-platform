import 'package:mini_program_contracts/mini_program_contracts.dart';

import '../core/mp_node.dart';
import '../features/navigation/routes.dart';
import '../features/shared/design_models.dart';
import '../features/theme/theme_nodes.dart';
import 'mp_schema.dart';

export '../features/navigation/routes.dart';

/// Builds a root Mp node for a screen.
typedef MpScreenBuilder = MpWidget Function();

/// Explicit screen registry for a mini-program.
final class MpProgram {
  /// Creates an Mp program from a deterministic screen registry.
  MpProgram({
    Map<String, MpScreenBuilder>? screens,
    List<MpRoute>? routes,
    String? initialRoute,
    MpShellRoute? shell,
    this.theme,
  }) : screens = Map<String, MpScreenBuilder>.unmodifiable(
         _normalizeScreens(
           screens ??
               {
                 for (final route in routes ?? const <MpRoute>[])
                   route.screenId ?? route.name: route.screen,
               },
         ),
       ),
       _metadata = routes == null
           ? null
           : {
               'initialRoute':
                   initialRoute ?? (routes.isEmpty ? '/' : routes.first.path),
               'entries': [for (final route in routes) route.toJson()],
               if (shell != null)
                 'branches': [
                   for (final branch in shell.branches) branch.toJson(),
                 ],
             } {
    if ((routes != null && screens != null) ||
        (routes == null && (shell != null || initialRoute != null))) {
      throw ArgumentError('Choose a screen registry or declarative routes.');
    }
  }
  final Map<String, dynamic>? _metadata;
  final MpThemeData? theme;

  /// Registered screen builders keyed by screen ID.
  final Map<String, MpScreenBuilder> screens;

  /// Builds deterministic JSON documents for all registered screens.
  Map<String, Map<String, Object?>> buildScreensJson() {
    final metadata = _metadata;
    final registry = metadata == null
        ? null
        : MpRouteRegistry.fromJson(metadata);
    MpNode buildRoot(MapEntry<String, MpScreenBuilder> entry) {
      final node = entry.value().toNode(MpContext(screenId: entry.key));
      return theme == null ? node : buildThemeNode(child: node, data: theme);
    }

    final output = <String, Map<String, Object?>>{
      for (final entry in screens.entries)
        entry.key: MpScreenDocument(
          screenId: entry.key,
          root: buildRoot(entry),
        ).toJson(),
    };
    if (registry != null) {
      final id = registry.entry['screenId'] as String;
      output[id]!['routes'] = metadata;
      MpScreenLimits.validate(output[id], screenId: id);
      registry.validateScreens(output);
    }
    return output;
  }

  static Map<String, MpScreenBuilder> _normalizeScreens(
    Map<String, MpScreenBuilder> screens,
  ) {
    if (screens.isEmpty) {
      throw ArgumentError.value(
        screens,
        'screens',
        'MpProgram must register at least one screen.',
      );
    }

    for (final screenId in screens.keys) {
      MpSchema.validateScreenId(screenId);
    }

    return screens;
  }
}

/// Versioned Mp screen document.
final class MpScreenDocument {
  /// Creates a versioned Mp screen document.
  MpScreenDocument({required this.screenId, required this.root}) {
    MpSchema.validateScreenId(screenId);
  }

  /// Stable schema version for this screen document.
  final int schemaVersion = MpSchema.schemaVersion;

  /// Screen ID matching the manifest entry or navigation target.
  final String screenId;

  /// Root widget node.
  final MpNode root;

  /// Serializes this screen document.
  Map<String, Object?> toJson() {
    final json = <String, Object?>{
      'schemaVersion': schemaVersion,
      'screenId': screenId,
      'root': root.toJson(),
    };
    MpScreenLimits.validate(json, screenId: screenId);
    return json;
  }
}
