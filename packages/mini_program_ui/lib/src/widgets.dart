import 'core/mp_action.dart';
import 'core/mp_node.dart';
import 'features/state/application.dart';
import 'features/navigation/routes.dart';
import 'mp.dart';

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
  MpNode build(MpContext context) => MpStateTextField(
    stateKey: field.key,
    initialValue: field.initialValue,
    label: label,
    hint: hint,
    maxLength: maxLength,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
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
  MpAction push(T args, {String? requestId}) => MpRouter.pushNamed(
    route.name,
    pathParameters: pathParameters?.call(args) ?? const {},
    queryParameters: queryParameters?.call(args) ?? const {},
    requestId: requestId,
  );
  MpAction go(T args, {String? requestId}) => MpRouter.goNamed(
    route.name,
    pathParameters: pathParameters?.call(args) ?? const {},
    queryParameters: queryParameters?.call(args) ?? const {},
    requestId: requestId,
  );
  MpAction replace(T args, {String? requestId}) => MpRouter.replaceNamed(
    route.name,
    pathParameters: pathParameters?.call(args) ?? const {},
    queryParameters: queryParameters?.call(args) ?? const {},
    requestId: requestId,
  );
}
