import '../../core/authoring_validation.dart';
import '../../core/mp_action.dart';

/// Email authentication action builders.
abstract final class MpAuth {
  /// Shows the SDK-owned email/password auth sheet.
  static MpAction showEmailAuth({String? mode}) => MpAction(
    'auth.showEmailAuth',
    props: <String, Object?>{
      if (mode != null) 'mode': requiredAuthoringString(mode, 'mode'),
    },
  );

  /// Signs out the current mini-program auth session.
  static MpAction signOut() => MpAction('auth.signOut');

  /// Restores the cached mini-program auth session.
  static MpAction restore() => MpAction('auth.restore');

  /// Refreshes the current mini-program auth session.
  static MpAction refresh() => MpAction('auth.refresh');
}
