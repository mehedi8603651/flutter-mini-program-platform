import 'package:mini_program_ui/mini_program_ui.dart';

import 'screens/mp_profile_center_details.dart';
import 'screens/mp_profile_center_home.dart';

final miniProgram = MpProgram(
  initialRoute: '/home',
  routes: [
    MpRoute(
      name: 'home',
      path: '/home',
      screenId: 'mp_profile_center_home',
      screen: buildMpProfileCenterHome,
    ),
    MpRoute(
      name: 'details',
      path: '/details',
      screenId: 'mp_profile_center_details',
      screen: buildMpProfileCenterDetails,
      onExit: const MpExitGuard.confirmIf(
        condition: '{{state.profile_draft.dirty}}',
        title: 'Discard changes?',
        message: 'Your new display name has not been saved.',
      ),
    ),
  ],
);
