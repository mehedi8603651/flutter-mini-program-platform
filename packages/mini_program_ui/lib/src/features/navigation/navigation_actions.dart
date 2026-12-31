import '../../core/authoring_validation.dart';
import '../../core/mp_action.dart';

/// Mini-program navigation action builders.
abstract final class MpNavigation {
  /// Opens another mini-program screen.
  static MpAction openScreen(String screenId, {String? requestId}) =>
      _screenAction('navigation.openScreen', screenId, requestId: requestId);

  /// Replaces the current mini-program screen.
  static MpAction replaceScreen(String screenId, {String? requestId}) =>
      _screenAction('navigation.replaceScreen', screenId, requestId: requestId);

  /// Resets the mini-program stack to [screenId].
  static MpAction resetStack(String screenId, {String? requestId}) =>
      _screenAction('navigation.resetStack', screenId, requestId: requestId);

  /// Pops one mini-program screen.
  static MpAction popScreen({String? requestId}) =>
      _emptyAction('navigation.popScreen', requestId: requestId);

  /// Pops to the mini-program root screen.
  static MpAction popToRoot({String? requestId}) =>
      _emptyAction('navigation.popToRoot', requestId: requestId);

  /// Pops to a specific mini-program screen.
  static MpAction popToScreen(String screenId, {String? requestId}) =>
      _screenAction('navigation.popToScreen', screenId, requestId: requestId);

  static MpAction _screenAction(
    String type,
    String screenId, {
    String? requestId,
  }) => MpAction(
    type,
    props: <String, Object?>{
      'screenId': requiredAuthoringString(screenId, 'screenId'),
      if (requestId != null)
        'requestId': requiredAuthoringString(requestId, 'requestId'),
    },
  );

  static MpAction _emptyAction(String type, {String? requestId}) => MpAction(
    type,
    props: <String, Object?>{
      if (requestId != null)
        'requestId': requiredAuthoringString(requestId, 'requestId'),
    },
  );
}
