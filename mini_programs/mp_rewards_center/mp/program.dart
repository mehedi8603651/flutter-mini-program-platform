import 'package:mini_program_ui/mini_program_ui.dart';

import 'screens/mp_rewards_center_home.dart';

final miniProgram = MpProgram(
  initialRoute: '/home',
  routes: [
    MpRoute(
      name: 'home',
      path: '/home',
      screenId: 'mp_rewards_center_home',
      screen: buildMpRewardsCenterHome,
      onEnter: Mp.state.set('rewards.accent', '#176849'),
    ),
  ],
);
