import 'package:mini_program_ui/mini_program_ui.dart';
import 'theme.dart';
import '../features/menu/routes.dart';
import '../features/cart/routes.dart';
import '../features/orders/routes.dart';
import '../features/account/routes.dart';

final miniProgram = MpProgram(
  initialRoute: '/home',
  theme: foodTheme,
  shell: const MpShellRoute(
    branches: [
      MpBranch(name: 'home', initialRoute: '/home'),
      MpBranch(name: 'search', initialRoute: '/search'),
      MpBranch(name: 'cart', initialRoute: '/cart'),
      MpBranch(name: 'orders', initialRoute: '/orders'),
      MpBranch(name: 'profile', initialRoute: '/profile'),
    ],
  ),
  routes: MpFeature.compose([
    menuFeature,
    cartFeature,
    ordersFeature,
    accountFeature,
  ]),
);
