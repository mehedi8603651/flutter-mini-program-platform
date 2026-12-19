import 'dart:convert';

/// Structural budgets shared by Mp authoring, artifact verification and rendering.
abstract final class MpScreenLimits {
  static const maxPayloadBytes = 1024 * 1024;
  static const maxNodes = 2000;
  static const maxDepth = 64;
  static const maxDirectChildren = 500;

  /// Visit the complete wire tree, including templates and nodes in actions.
  static void validate(
    Object? payload, {
    required String screenId,
    String path = r'$',
  }) {
    var nodes = 0, actions = 0, members = 0;
    void check(
      String path,
      String limitName,
      int actual,
      int limit,
      String message,
    ) {
      if (actual > limit) {
        throw MpScreenLimitException(
          screenId,
          path,
          limitName,
          actual,
          limit,
          message,
        );
      }
    }

    void visit(Object? value, String path, int depth, int nodeDepth) {
      check(
        path,
        'maxMembers',
        ++members,
        200000,
        'Mp payload exceeds the structural complexity limit.',
      );
      check(
        path,
        'maxJsonDepth',
        depth,
        256,
        'Mp payload exceeds the structural complexity limit.',
      );
      if (value is Map) {
        final type = value['type'];
        if (type is String &&
            (value.containsKey('props') ||
                value.containsKey('children') ||
                value.length == 1)) {
          if (!type.contains('.') && type != 'sequence') {
            check(
              path,
              'maxDepth',
              ++nodeDepth,
              maxDepth,
              'Mp screen exceeds the maximum node depth.',
            );
            check(
              path,
              'maxNodes',
              ++nodes,
              maxNodes,
              'Mp screen exceeds the maximum node count.',
            );
            final children = value['children'];
            if (children is List) {
              check(
                '$path.children',
                'maxDirectChildren',
                children.length,
                maxDirectChildren,
                'Mp node exceeds the maximum direct child count.',
              );
            }
          } else {
            check(
              path,
              'maxActions',
              ++actions,
              4000,
              'Mp payload exceeds the maximum action count.',
            );
          }
        }
        for (final entry in value.entries) {
          if (entry.key is! String) {
            throw const FormatException('Mp JSON object keys must be strings.');
          }
          visit(entry.value, '$path.${entry.key}', depth + 1, nodeDepth);
        }
      } else if (value is List) {
        for (var i = 0; i < value.length; i++) {
          visit(value[i], '$path[$i]', depth + 1, nodeDepth);
        }
      }
    }

    visit(payload, path, 0, 0);
    late final int size;
    try {
      size = utf8.encode(jsonEncode(payload)).length;
    } catch (_) {
      throw const FormatException('Mp payload must be JSON-safe.');
    }
    check(
      path,
      'maxPayloadBytes',
      size,
      maxPayloadBytes,
      'Mp payload exceeds the $maxPayloadBytes byte limit.',
    );
  }
}

final class MpScreenLimitException extends FormatException {
  MpScreenLimitException(
    this.screenId,
    this.path,
    this.limitName,
    this.actual,
    this.limit,
    this.reason,
  ) : super(
        'Screen "$screenId" at $path: $reason Found $actual, limit $limit.',
      );
  final String screenId, path, limitName, reason;
  final int actual, limit;
}
