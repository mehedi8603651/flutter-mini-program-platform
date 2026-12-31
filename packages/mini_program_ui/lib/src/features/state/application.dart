import '../../core/authoring_validation.dart';
import '../../core/mp_action.dart';
import '../../core/mp_node.dart';
import '../backend/backend_actions.dart';
import '../lifecycle/lifecycle_nodes.dart';
import '../navigation/routes.dart';
import 'state_actions.dart';

/// An authoring reference. The value is read by the SDK at action time.
abstract class MpSelector<T> {
  const MpSelector();
  String bind();
  MpExpression<T> get value => MpExpression<T>._('read', bind(), null);
  MpExpression<bool> equals(T other) =>
      MpExpression<bool>._('eq', bind(), other);
}

String _type<T>() {
  if (T == int || T == double || T == num || T == String || T == bool) {
    if (T == String) return 'string';
    if (T == bool) return 'bool';
    if (T == int) return 'int';
    return T == double ? 'double' : 'num';
  }
  throw ArgumentError('Expressions require scalar fields.');
}

/// Bounded, single-operation expressions. No script or callback crosses the wire.
final class MpExpression<T> {
  const MpExpression._(this.op, this.left, this.right);
  final String op;
  final Object? left, right;
  MpAction write(MpStateField<T> target) => MpAction(
    'state.compute',
    props: {
      'key': target.key,
      'kind': _type<T>(),
      'op': op,
      'left': left,
      if (op != 'read') 'right': right,
    },
  );
}

extension MpArithmetic<T extends num> on MpExpression<T> {
  MpExpression<R> _binary<R>(String operatorName, T operand) {
    if (op != 'read' || !operand.isFinite) {
      throw ArgumentError('Use one finite operation per assignment.');
    }
    return MpExpression<R>._(operatorName, left, operand);
  }

  MpExpression<T> operator +(T operand) => _binary<T>('add', operand);
  MpExpression<T> operator -(T operand) => _binary<T>('sub', operand);
  MpExpression<T> operator *(T operand) => _binary<T>('mul', operand);
  MpExpression<bool> operator >(T operand) => _binary<bool>('gt', operand);
  MpExpression<bool> operator <(T operand) => _binary<bool>('lt', operand);
}

final class MpStateField<T> extends MpSelector<T> {
  MpStateField(String key, {required this.initialValue})
    : key = requiredStateKey(key, 'key');
  final String key;
  final T initialValue;
  @override
  String bind() => '{{state.$key}}';
  MpAction initialize() => MpState.setDefault(key, initialValue);
  MpAction set(T next) => MpState.set(key, next);
  MpAction assign(MpExpression<T> expression) => expression.write(this);

  /// Copy the current value of a selector with the same Dart type.
  MpAction setFrom(MpSelector<T> source) => MpState.set(key, source.bind());
  MpAction reset() => set(initialValue);
  MpAction remove() => MpState.remove(key);
  MpNode watch(MpWidget child) =>
      buildStateBuilderNode(keys: [key], child: MpContext.resolve(child));
}

extension MpNumericField<T extends num> on MpStateField<T> {
  MpAction increment({T? by}) =>
      MpState.increment(key, by: by ?? 1, defaultValue: initialValue);
  MpAction decrement({T? by}) =>
      MpState.decrement(key, by: by ?? 1, defaultValue: initialValue);
}

final class MpNamespace {
  MpNamespace(String name) : prefix = requiredStateKey(name, 'namespace');
  MpNamespace.app() : this('app');
  MpNamespace.feature(String name)
    : this('feature.${requiredFieldName(name, "feature")}');
  MpNamespace.branch(String name)
    : this('branch.${requiredFieldName(name, "branch")}');
  MpNamespace.route(String name)
    : this('local.${requiredFieldName(name, "route")}');
  MpNamespace.component(String instance)
    : this('local.component.${requiredFieldName(instance, "instance")}');
  final String prefix;
  MpStateField<T> field<T>(String name, {required T initialValue}) =>
      MpStateField<T>(
        '$prefix.${requiredFieldName(name, "name")}',
        initialValue: initialValue,
      );
  MpNode own(MpWidget child) => buildStateScopeNode(
    prefix: prefix,
    child: MpContext.resolve(child),
    clearOnDispose: true,
  );
  MpAction release() => MpState.remove(prefix);
}

class MpController {
  MpController({required String namespace}) : scope = MpNamespace(namespace);
  final MpNamespace scope;
  final _fields = <String, MpAction>{};
  MpStateField<T> field<T>(String name, {required T initialValue}) {
    final field = scope.field<T>(name, initialValue: initialValue);
    if (_fields.containsKey(field.key)) {
      throw ArgumentError('Duplicate field ${field.key}');
    }
    _fields[field.key] = field.initialize();
    return field;
  }

  /// Build the child first so its lazy fields are registered.
  MpNode mount(MpWidget child) => _fields.isEmpty
      ? MpContext.resolve(child)
      : buildInitializeNode(
          actions: _fields.values.toList(),
          child: MpContext.resolve(child),
        );
  MpAction dispose() => scope.release();
}

abstract class MpCubit extends MpController {
  MpCubit({required super.namespace});
  MpAction emit<T>(MpStateField<T> target, Object? next) {
    if (next is MpExpression<T>) return target.assign(next);
    if (next is T) return target.set(next);
    throw ArgumentError('Unexpected field type for ${target.key}');
  }
}

final class MpEvent<T> {
  const MpEvent(this.name);
  final String name;
  MpEventData<T> call(T value) => MpEventData._(this, value);
}

final class MpEventData<T> {
  const MpEventData._(this.event, this.value);
  final MpEvent<T> event;
  final T value;
}

/// Expands typed events into ordinary actions while building the artifact.
abstract class MpBloc extends MpCubit {
  MpBloc({required super.namespace});
  final _handlers = <String, MpAction Function(MpEventData<Object?>)>{};
  bool _configured = false;
  void configure();
  void on<T>(MpEvent<T> event, MpAction Function(MpEventData<T>) handler) {
    final key = requiredActionName(event.name, 'event');
    if (_handlers.containsKey(key)) throw ArgumentError('Duplicate event $key');
    _handlers[key] = (data) {
      if (data is! MpEventData<T> || data.event != event) {
        throw ArgumentError('Invalid event $key');
      }
      return handler(data);
    };
  }

  MpAction add(MpEventData<Object?> data) {
    if (!_configured) {
      _handlers.clear();
      configure();
      _configured = true;
    }
    final handle = _handlers[data.event.name];
    if (handle == null) throw ArgumentError('Unknown event ${data.event.name}');
    return handle(data);
  }
}

final class MpBackendField<T> extends MpSelector<T> {
  const MpBackendField({required this.requestId, required this.path});
  final String requestId, path;
  @override
  String bind() {
    requiredActionName(requestId, 'requestId');
    if (!RegExp(
      r'^[a-zA-Z][a-zA-Z0-9_]*(\.[a-zA-Z][a-zA-Z0-9_]*)*$',
    ).hasMatch(path)) {
      throw ArgumentError.value(path);
    }
    return '{{backend.$requestId.$path}}';
  }
}

final class MpResource {
  const MpResource(this.requestId, this.endpoint);
  final String requestId, endpoint;
  MpBackendField<T> field<T>(String path) =>
      MpBackendField<T>(requestId: requestId, path: 'data.$path');
  MpBackendField<bool> get loading =>
      MpBackendField<bool>(requestId: requestId, path: 'loading');
  MpAction fetch({bool refresh = false}) => MpBackend.query(
    requestId: requestId,
    endpoint: endpoint,
    forceRefresh: refresh,
  );
  MpAction post(Map<String, Object?> body) => MpBackend.query(
    requestId: requestId,
    endpoint: endpoint,
    method: 'POST',
    body: body,
    forceRefresh: true,
  );
}

abstract interface class MpRepository {
  MpResource get resource;
}

final class MpFeature {
  MpFeature(String name, Iterable<MpRoute> routes)
    : scope = MpNamespace.feature(name),
      routes = List.unmodifiable(routes);
  final MpNamespace scope;
  final List<MpRoute> routes;
  static List<MpRoute> compose(Iterable<MpFeature> features) {
    final names = <String>{};
    final result = <MpRoute>[];
    for (final feature in features) {
      if (!names.add(feature.scope.prefix)) {
        throw ArgumentError('Duplicate feature ${feature.scope.prefix}');
      }
      result.addAll(feature.routes);
    }
    return List.unmodifiable(result);
  }
}
