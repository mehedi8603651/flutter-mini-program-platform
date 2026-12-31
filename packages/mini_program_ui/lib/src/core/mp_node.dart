import 'dart:async';

import 'mp_json.dart';

/// Build-time metadata. No Flutter state or host services are available here.
final class MpContext {
  const MpContext({this.screenId});
  final String? screenId;

  static MpContext get current =>
      Zone.current[MpContext] as MpContext? ?? const MpContext();
  static MpNode resolve(MpWidget widget) => widget.toNode(current);
  MpNode build(MpWidget Function() create) =>
      runZoned(() => create().toNode(this), zoneValues: {MpContext: this});
}

/// A description that compiles into a schema node. Existing nodes also fit.
abstract interface class MpWidget {
  MpNode toNode([MpContext context = const MpContext()]);
}

/// Compose a reusable subtree. Keep build deterministic and free of IO.
abstract class MpStatelessWidget implements MpWidget {
  const MpStatelessWidget();
  MpWidget build(MpContext context);

  @override
  MpNode toNode([MpContext context = const MpContext()]) =>
      identical(context, MpContext.current)
      ? build(context).toNode(context)
      : context.build(() => build(context));
}

/// Serializable Mp widget node.
base class MpNode implements MpJsonEncodable, MpWidget {
  @override
  MpNode toNode([MpContext context = const MpContext()]) => this;

  /// Reuses the validated immutable data of a feature builder.
  MpNode.from(MpNode source)
    : type = source.type,
      props = source.props,
      children = source.children;

  /// Creates a serializable Mp widget node.
  MpNode(
    String type, {
    Map<String, Object?> props = const <String, Object?>{},
    List<MpNode> children = const <MpNode>[],
  }) : type = _normalizeType(type),
       props = Map<String, Object?>.unmodifiable(encodeMpMap(props)),
       children = List<MpNode>.unmodifiable(children);

  /// Stable node type, for example `column` or `primaryButton`.
  final String type;

  /// Serializable node properties.
  final Map<String, Object?> props;

  /// Child nodes rendered below this node.
  final List<MpNode> children;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    'type': type,
    'props': props,
    'children': children.map((child) => child.toJson()).toList(growable: false),
  };

  static String _normalizeType(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(value, 'type', 'Node type cannot be empty.');
    }
    return normalized;
  }
}
