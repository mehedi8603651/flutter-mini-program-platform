import 'package:mini_program_ui/mini_program_ui.dart';

const requiresLogin = MpRouteGuard.authenticated(
  redirect: '/login',
  resumeAfterLogin: true,
);
