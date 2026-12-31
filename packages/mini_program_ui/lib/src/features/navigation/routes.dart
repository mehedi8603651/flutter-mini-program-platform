import '../../core/mp_action.dart';
import '../../core/mp_node.dart';
import '../layout/motion_nodes.dart';

/// Build-time screen registration. Builders never cross the artifact boundary.
final class MpRoute {
  const MpRoute({
    required this.name,
    required this.path,
    required this.screen,
    this.screenId,
    this.branch,
    this.parent,
    this.guard,
    this.onExit,
    this.transition,
    this.parameters = const {},
    this.results,
    this.restorable = false,
    this.onEnter,
    this.onLeave,
    this.onPause,
    this.onResume,
    this.onResult,
    this.onDispose,
  });
  final String name, path;
  final String? screenId, branch, parent;
  final MpWidget Function() screen;
  final MpRouteGuard? guard;
  final MpExitGuard? onExit;
  final MpRouteTransition? transition;
  final Map<String, MpRouteParam> parameters;
  final Map<String, MpRouteParam>? results;
  final bool restorable;
  final MpAction? onEnter, onLeave, onPause, onResume, onResult, onDispose;
  Map<String, Object?> toJson() => {
    'name': name,
    'path': path,
    'screenId': screenId ?? name,
    if (branch != null) 'branch': branch,
    if (parent != null) 'parent': parent,
    if (parameters.isNotEmpty)
      'parameters': parameters.map(
        (key, value) => MapEntry(key, value.toJson()),
      ),
    if (results != null)
      'results': results!.map((key, value) => MapEntry(key, value.toJson())),
    if (restorable) 'restorable': true,
    if (transition != null) 'transition': transition!.toJson(),
    if (guard != null) 'guard': guard!.toJson(),
    if (onExit != null) 'onExit': onExit!.toJson(),
    if (onEnter != null) 'onEnter': onEnter!.toJson(),
    if (onLeave != null) 'onLeave': onLeave!.toJson(),
    if (onPause != null) 'onPause': onPause!.toJson(),
    if (onResume != null) 'onResume': onResume!.toJson(),
    if (onResult != null) 'onResult': onResult!.toJson(),
    if (onDispose != null) 'onDispose': onDispose!.toJson(),
  };
}

final class MpRouteParam {
  const MpRouteParam.integer({
    this.required = false,
    this.defaultValue,
    this.safe = false,
  }) : type = 'integer',
       values = null;
  const MpRouteParam.string({
    this.required = false,
    this.defaultValue,
    this.safe = false,
  }) : type = 'string',
       values = null;
  const MpRouteParam.double({
    this.required = false,
    this.defaultValue,
    this.safe = false,
  }) : type = 'double',
       values = null;
  const MpRouteParam.boolean({
    this.required = false,
    this.defaultValue,
    this.safe = false,
  }) : type = 'boolean',
       values = null;
  const MpRouteParam.enumeration({
    this.required = false,
    this.defaultValue,
    this.safe = false,
    required this.values,
  }) : type = 'enum';
  final String type;
  final bool required, safe;
  final Object? defaultValue;
  final List<String>? values;
  Map<String, Object?> toJson() => {
    'type': type,
    if (required) 'required': true,
    if (defaultValue != null) 'default': defaultValue,
    if (values != null) 'values': values,
    if (safe) 'safe': true,
  };
}

final class MpBranch {
  const MpBranch({
    required this.name,
    required this.initialRoute,
    this.preserveOnReselect = false,
  });
  final String name, initialRoute;
  final bool preserveOnReselect;
  Map<String, Object?> toJson() => {
    'name': name,
    'initialRoute': initialRoute,
    if (preserveOnReselect) 'preserveOnReselect': true,
  };
}

final class MpShellRoute {
  const MpShellRoute({required this.branches});
  final List<MpBranch> branches;
}

final class MpRouteGuard {
  const MpRouteGuard.authenticated({
    required this.redirect,
    this.resumeAfterLogin = false,
  }) : kind = 'authenticated',
       key = null;
  const MpRouteGuard.guest({required this.redirect})
    : kind = 'guest',
      key = null,
      resumeAfterLogin = false;
  const MpRouteGuard.state({required this.key, required this.redirect})
    : kind = 'state',
      resumeAfterLogin = false;
  const MpRouteGuard.capability({required this.key, required this.redirect})
    : kind = 'capability',
      resumeAfterLogin = false;
  const MpRouteGuard.featureFlag({required this.key, required this.redirect})
    : kind = 'featureFlag',
      resumeAfterLogin = false;
  const MpRouteGuard.onboarding({required this.key, required this.redirect})
    : kind = 'onboarding',
      resumeAfterLogin = false;
  final String kind, redirect;
  final String? key;
  final bool resumeAfterLogin;
  Map<String, Object?> toJson() => {
    'kind': kind,
    'redirect': redirect,
    if (key != null) 'key': key,
    if (resumeAfterLogin) 'resumeAfterLogin': true,
  };
}

final class MpExitGuard {
  const MpExitGuard.confirmIf({
    required this.condition,
    required this.title,
    required this.message,
  });
  final String condition, title, message;
  Map<String, Object?> toJson() => {
    'condition': condition,
    'title': title,
    'message': message,
  };
}

final class MpRouteTransition {
  const MpRouteTransition.none({
    this.durationMs = 260,
    this.curve = MpCurve.easeInOut,
  }) : type = 'none';
  const MpRouteTransition.fade({
    this.durationMs = 260,
    this.curve = MpCurve.easeInOut,
  }) : type = 'fade';
  const MpRouteTransition.slideLeft({
    this.durationMs = 260,
    this.curve = MpCurve.easeInOut,
  }) : type = 'slideLeft';
  const MpRouteTransition.slideRight({
    this.durationMs = 260,
    this.curve = MpCurve.easeInOut,
  }) : type = 'slideRight';
  const MpRouteTransition.slideUp({
    this.durationMs = 260,
    this.curve = MpCurve.easeInOut,
  }) : type = 'slideUp';
  const MpRouteTransition.slideDown({
    this.durationMs = 260,
    this.curve = MpCurve.easeInOut,
  }) : type = 'slideDown';
  const MpRouteTransition.scale({
    this.durationMs = 260,
    this.curve = MpCurve.easeInOut,
  }) : type = 'scale';
  const MpRouteTransition.fadeScale({
    this.durationMs = 260,
    this.curve = MpCurve.easeInOut,
  }) : type = 'fadeScale';
  final String type;
  final int durationMs;
  final MpCurve curve;
  Map<String, Object?> toJson() => {
    'type': type,
    'durationMs': durationMs,
    'curve': curve.name,
  };
}
