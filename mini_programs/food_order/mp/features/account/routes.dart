import 'package:mini_program_ui/mini_program_ui.dart';
import 'presentation/pages.dart';
import '../../core/access.dart';
import 'application/profile.dart';

final accountFeature = MpFeature('account', [
  MpRoute(name: 'login', path: '/login', screen: login),
  MpRoute(
    name: 'profile',
    path: '/profile',
    branch: 'profile',
    screen: profile,
  ),
  MpRoute(
    name: 'edit',
    path: '/profile/edit',
    branch: 'profile',
    screen: editProfile,
    guard: requiresLogin,
    onExit: MpExitGuard.confirmIf(
      condition: profileEditor.dirty.bind(),
      title: 'Discard changes?',
      message: 'Your edits will be lost.',
    ),
  ),
]);
