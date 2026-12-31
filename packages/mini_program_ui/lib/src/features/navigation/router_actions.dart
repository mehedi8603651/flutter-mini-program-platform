import '../../core/authoring_validation.dart';
import '../../core/mp_action.dart';

/// Mini-program router action builders with route params/results.
abstract final class MpRouter {
  static MpAction go(
    String location, {
    Map<String, Object?> extra = const {},
    String? requestId,
  }) => MpAction(
    'router.go',
    props: {
      'location': requiredAuthoringString(location, 'location'),
      if (extra.isNotEmpty) 'extra': extra,
      if (requestId != null) 'requestId': requestId,
    },
  );
  static MpAction goBranch(String branch, {String? requestId}) => MpAction(
    'router.goBranch',
    props: {
      'branch': requiredAuthoringString(branch, 'branch'),
      if (requestId != null) 'requestId': requestId,
    },
  );
  static MpAction resume() => MpAction('router.resume');
  static MpAction goNamed(
    String name, {
    Map<String, Object?> pathParameters = const {},
    Map<String, Object?> queryParameters = const {},
    Map<String, Object?> extra = const {},
    String? requestId,
  }) => _named(
    'router.goNamed',
    name,
    pathParameters,
    queryParameters,
    extra,
    requestId,
  );
  static MpAction pushNamed(
    String name, {
    Map<String, Object?> pathParameters = const {},
    Map<String, Object?> queryParameters = const {},
    Map<String, Object?> extra = const {},
    String? requestId,
  }) => _named(
    'router.pushNamed',
    name,
    pathParameters,
    queryParameters,
    extra,
    requestId,
  );
  static MpAction replaceNamed(
    String name, {
    Map<String, Object?> pathParameters = const {},
    Map<String, Object?> queryParameters = const {},
    Map<String, Object?> extra = const {},
    String? requestId,
  }) => _named(
    'router.replaceNamed',
    name,
    pathParameters,
    queryParameters,
    extra,
    requestId,
  );

  static MpAction _named(
    String type,
    String name,
    Map<String, Object?> path,
    Map<String, Object?> query,
    Map<String, Object?> extra,
    String? requestId,
  ) => MpAction(
    type,
    props: {
      'name': requiredAuthoringString(name, 'name'),
      if (path.isNotEmpty) 'pathParameters': path,
      if (query.isNotEmpty) 'queryParameters': query,
      if (extra.isNotEmpty) 'extra': extra,
      if (requestId != null) 'requestId': requestId,
    },
  );

  /// Pushes [screenId] and exposes [params] under `{{route.*}}`.
  static MpAction push(
    String screenId, {
    Map<String, Object?> params = const <String, Object?>{},
    String? requestId,
  }) => _screenAction(
    'router.push',
    screenId,
    params: params,
    requestId: requestId,
  );

  /// Replaces the active screen.
  static MpAction replace(
    String screenId, {
    Map<String, Object?> params = const <String, Object?>{},
    String? requestId,
  }) => _screenAction(
    'router.replace',
    screenId,
    params: params,
    requestId: requestId,
  );

  /// Resets the stack to [screenId].
  static MpAction reset(
    String screenId, {
    Map<String, Object?> params = const <String, Object?>{},
    String? requestId,
  }) => _screenAction(
    'router.reset',
    screenId,
    params: params,
    requestId: requestId,
  );

  /// Pops the current screen and returns [result] to the revealed screen.
  static MpAction pop({
    Map<String, Object?> result = const <String, Object?>{},
    String? requestId,
  }) => _resultAction('router.pop', result: result, requestId: requestId);

  /// Pops to the root screen and returns [result].
  static MpAction popToRoot({
    Map<String, Object?> result = const <String, Object?>{},
    String? requestId,
  }) => _resultAction('router.popToRoot', result: result, requestId: requestId);

  /// Pops to [screenId] and returns [result].
  static MpAction popToScreen(
    String screenId, {
    Map<String, Object?> result = const <String, Object?>{},
    String? requestId,
  }) => MpAction(
    'router.popToScreen',
    props: <String, Object?>{
      'screenId': requiredAuthoringString(screenId, 'screenId'),
      if (result.isNotEmpty) 'result': result,
      if (requestId != null)
        'requestId': requiredAuthoringString(requestId, 'requestId'),
    },
  );

  static MpAction _screenAction(
    String type,
    String screenId, {
    required Map<String, Object?> params,
    String? requestId,
  }) => MpAction(
    type,
    props: <String, Object?>{
      'screenId': requiredAuthoringString(screenId, 'screenId'),
      if (params.isNotEmpty) 'params': params,
      if (requestId != null)
        'requestId': requiredAuthoringString(requestId, 'requestId'),
    },
  );

  static MpAction _resultAction(
    String type, {
    required Map<String, Object?> result,
    String? requestId,
  }) => MpAction(
    type,
    props: <String, Object?>{
      if (result.isNotEmpty) 'result': result,
      if (requestId != null)
        'requestId': requiredAuthoringString(requestId, 'requestId'),
    },
  );
}
