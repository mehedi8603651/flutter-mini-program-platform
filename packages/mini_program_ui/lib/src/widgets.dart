import 'core/mp_action.dart';
import 'core/mp_node.dart';
import 'features/state/application.dart';
import 'features/content/image_models.dart';
import 'features/navigation/routes.dart';
import 'mp.dart';

/// A literal label or a selector evaluated by the host.
final class MpText extends MpStatelessWidget {
  const MpText(
    this.data, {
    this.style,
    this.fontSize,
    this.maxLines,
    this.selectable = false,
    this.semanticLabel,
  });
  MpText.bind(
    MpSelector<Object?> selector, {
    MpTextStyle? style,
    double? fontSize,
    int? maxLines,
  }) : this(
         selector.bind(),
         style: style,
         fontSize: fontSize,
         maxLines: maxLines,
       );
  final String data;
  final MpTextStyle? style;
  final double? fontSize;
  final int? maxLines;
  final bool selectable;
  final String? semanticLabel;
  @override
  MpNode build(MpContext context) => Mp.text(
    data,
    style: style,
    size: fontSize,
    maxLines: maxLines,
    selectable: selectable,
    semanticLabel: semanticLabel,
  );
}

/// Lay out children vertically in declaration order.
final class MpColumn extends MpStatelessWidget {
  const MpColumn({
    required this.children,
    this.spacing,
    this.mainAxisAlignment,
    this.crossAxisAlignment,
    this.mainAxisSize,
  });
  final List<MpWidget> children;
  final double? spacing;
  final MpMainAxisAlignment? mainAxisAlignment;
  final MpCrossAxisAlignment? crossAxisAlignment;
  final MpMainAxisSize? mainAxisSize;
  @override
  MpNode build(MpContext context) => Mp.column(
    children: children.map((child) => child.toNode(context)).toList(),
    spacing: spacing,
    mainAxisAlignment: mainAxisAlignment,
    crossAxisAlignment: crossAxisAlignment,
    mainAxisSize: mainAxisSize,
  );
}

/// Lay out children horizontally.
final class MpRow extends MpStatelessWidget {
  const MpRow({
    required this.children,
    this.spacing,
    this.mainAxisAlignment,
    this.crossAxisAlignment,
    this.mainAxisSize,
  });
  final List<MpWidget> children;
  final double? spacing;
  final MpMainAxisAlignment? mainAxisAlignment;
  final MpCrossAxisAlignment? crossAxisAlignment;
  final MpMainAxisSize? mainAxisSize;
  @override
  MpNode build(MpContext context) => Mp.row(
    children: children.map((child) => child.toNode(context)).toList(),
    spacing: spacing,
    mainAxisAlignment: mainAxisAlignment,
    crossAxisAlignment: crossAxisAlignment,
    mainAxisSize: mainAxisSize,
  );
}

/// A screen root with optional responsive breakpoints.
final class MpPage extends MpStatelessWidget {
  const MpPage({
    required this.child,
    this.backgroundColor,
    this.safeArea = true,
    this.breakpoints,
  });
  final MpWidget child;
  final String? backgroundColor;
  final bool safeArea;
  final MpResponsiveBreakpoints? breakpoints;
  @override
  MpNode build(MpContext context) => Mp.page(
    child: child.toNode(context),
    backgroundColor: backgroundColor,
    safeArea: safeArea,
    breakpoints: breakpoints,
  );
}

/// Decorate and constrain a child.
final class MpContainer extends MpStatelessWidget {
  const MpContainer({
    required this.child,
    this.padding,
    this.margin,
    this.decoration,
    this.constraints,
    this.width,
    this.height,
    this.backgroundColor,
    this.borderRadius,
  });
  final MpWidget child;
  final MpInsets? padding;
  final MpInsets? margin;
  final MpDecoration? decoration;
  final MpConstraints? constraints;
  final num? width;
  final num? height;
  final String? backgroundColor;
  final double? borderRadius;
  @override
  MpNode build(MpContext context) => Mp.container(
    child: child.toNode(context),
    padding: padding,
    margin: margin,
    decoration: decoration,
    constraints: constraints,
    width: width,
    height: height,
    backgroundColor: backgroundColor,
    borderRadius: borderRadius,
  );
}

/// Group related content with optional header and footer.
final class MpCard extends MpStatelessWidget {
  const MpCard({required this.child, this.header, this.footer, this.style});
  final MpWidget child;
  final MpWidget? header;
  final MpWidget? footer;
  final MpCardStyle? style;
  @override
  MpNode build(MpContext context) => Mp.card(
    child: child.toNode(context),
    header: header?.toNode(context),
    footer: footer?.toNode(context),
    style: style,
  );
}

/// Reserve space in a layout.
final class MpSizedBox extends MpStatelessWidget {
  const MpSizedBox({this.width, this.height});
  final num? width;
  final num? height;
  @override
  MpNode build(MpContext context) => Mp.sizedBox(width: width, height: height);
}

/// Run actions before displaying the subtree.
final class MpInitialize extends MpStatelessWidget {
  const MpInitialize({
    required this.child,
    required this.actions,
    this.loading,
    this.error,
  });
  final MpWidget child;
  final List<MpAction> actions;
  final MpWidget? loading;
  final MpWidget? error;
  @override
  MpNode build(MpContext context) => Mp.initialize(
    child: child.toNode(context),
    actions: actions,
    loading: loading?.toNode(context),
    error: error?.toNode(context),
  );
}

/// Own a subtree of state keys.
final class MpStateScope extends MpStatelessWidget {
  const MpStateScope({
    required this.child,
    required this.prefix,
    this.clearOnDispose = true,
  });
  final MpWidget child;
  final String prefix;
  final bool clearOnDispose;
  @override
  MpNode build(MpContext context) => Mp.stateScope(
    child: child.toNode(context),
    prefix: prefix,
    clearOnDispose: clearOnDispose,
  );
}

/// Edit a string field. Initialize its value before rendering.
final class MpTextField extends MpStatelessWidget {
  const MpTextField({
    required this.field,
    this.label,
    this.hint,
    this.maxLength = 4096,
    this.onChanged,
    this.onSubmitted,
  });
  final MpStateField<String> field;
  final String? label;
  final String? hint;
  final int maxLength;
  final MpAction? onChanged;
  final MpAction? onSubmitted;
  @override
  MpNode build(MpContext context) => Mp.stateTextField(
    stateKey: field.key,
    initialValue: field.initialValue,
    label: label,
    hint: hint,
    maxLength: maxLength,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
  );
}

/// A button dispatches a serialized action, never a Dart callback.
final class MpButton extends MpStatelessWidget {
  const MpButton({
    required this.label,
    required this.onPressed,
    this.style,
    this.height = 56,
    bool enabled = true,
    this.enabledWhen,
  }) : _enabled = enabled;
  final String label;
  final MpAction onPressed;
  final MpButtonStyle? style;
  final num height;
  final bool _enabled;
  final MpSelector<bool>? enabledWhen;
  @override
  MpNode build(MpContext context) => Mp.button(
    label: label,
    action: onPressed,
    style: style,
    height: height,
    enabled: _enabled ? enabledWhen?.bind() ?? true : false,
  );
}

/// Render an image under host policy. Network sources should use HTTPS.
final class MpImage extends MpStatelessWidget {
  const MpImage.network(
    this.src, {
    this.width,
    this.height,
    this.fit = MpImageFit.cover,
    this.placeholder,
    this.error,
    this.semanticLabel,
  }) : source = MpImageSource.network;
  const MpImage.asset(
    this.src, {
    this.width,
    this.height,
    this.fit = MpImageFit.cover,
    this.placeholder,
    this.error,
    this.semanticLabel,
  }) : source = MpImageSource.asset;
  final String src;
  final MpImageSource source;
  final double? width, height;
  final MpImageFit fit;
  final MpWidget? placeholder, error;
  final String? semanticLabel;
  @override
  MpNode build(MpContext context) => Mp.image(
    src: src,
    source: source,
    width: width,
    height: height,
    fit: fit,
    placeholder: placeholder?.toNode(context),
    error: error?.toNode(context),
    semanticLabel: semanticLabel,
  );
}

/// Register [route] once. Calls use a typed argument (including Dart records).
final class MpRouteTarget<T> {
  const MpRouteTarget({
    required this.route,
    this.pathParameters,
    this.queryParameters,
  });
  final MpRoute route;
  final Map<String, Object?> Function(T)? pathParameters, queryParameters;
  MpAction push(T args, {String? requestId}) => Mp.router.pushNamed(
    route.name,
    pathParameters: pathParameters?.call(args) ?? const {},
    queryParameters: queryParameters?.call(args) ?? const {},
    requestId: requestId,
  );
  MpAction go(T args, {String? requestId}) => Mp.router.goNamed(
    route.name,
    pathParameters: pathParameters?.call(args) ?? const {},
    queryParameters: queryParameters?.call(args) ?? const {},
    requestId: requestId,
  );
  MpAction replace(T args, {String? requestId}) => Mp.router.replaceNamed(
    route.name,
    pathParameters: pathParameters?.call(args) ?? const {},
    queryParameters: queryParameters?.call(args) ?? const {},
    requestId: requestId,
  );
}
