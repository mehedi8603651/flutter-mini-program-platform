import 'package:mini_program_ui/mini_program_ui.dart';

import 'screens/recharge_confirm.dart';
import 'screens/recharge_home.dart';

final miniProgram = MpProgram(
  initialRoute: '/home',
  routes: [
    MpRoute(
      name: 'home',
      path: '/home',
      screenId: 'recharge_home',
      screen: buildRechargeHome,
    ),
    MpRoute(
      name: 'confirm',
      path: '/confirm',
      screenId: 'recharge_confirm',
      screen: buildRechargeConfirm,
    ),
  ],
);
