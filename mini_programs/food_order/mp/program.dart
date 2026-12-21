import 'package:mini_program_ui/mini_program_ui.dart';
import 'screens/food_order_cart.dart';
import 'screens/food_order_home.dart';
import 'screens/account.dart';

const _login = MpRouteGuard.authenticated(
  redirect: '/login',
  resumeAfterLogin: true,
);
final miniProgram = MpProgram(
  initialRoute: '/home',
  theme: const MpThemeData(
    colors: {
      'primary': '#176145',
      'navigationSelected': '#164535',
      'navigationIndicator': '#E3F5E5',
    },
    radii: {'control': 14, 'card': 18, 'navigation': 16},
    components: {
      'button': MpButtonStyle(
        pressedColor: '#0F5135',
        disabledColor: '#CDD8D1',
      ),
    },
  ),
  shell: const MpShellRoute(
    branches: [
      MpBranch(name: 'home', initialRoute: '/home'),
      MpBranch(name: 'search', initialRoute: '/search'),
      MpBranch(name: 'cart', initialRoute: '/cart'),
      MpBranch(name: 'orders', initialRoute: '/orders'),
      MpBranch(name: 'profile', initialRoute: '/profile'),
    ],
  ),
  routes: [
    MpRoute(
      name: 'home',
      screenId: 'food_order_home',
      path: '/home',
      branch: 'home',
      screen: buildFoodOrderHome,
      restorable: true,
    ),
    MpRoute(
      name: 'search',
      path: '/search',
      branch: 'search',
      screen: searchPage,
      restorable: true,
    ),
    MpRoute(
      name: 'meals',
      path: '/meals',
      screen: () => menuPage('meals', 'Meals'),
    ),
    MpRoute(
      name: 'drinks',
      path: '/drinks',
      screen: () => menuPage('drinks', 'Drinks'),
    ),
    MpRoute(
      name: 'details',
      path: '/product/:id',
      screen: details,
      parameters: const {'id': MpRouteParam.string(required: true)},
      transition: const MpRouteTransition.slideLeft(),
    ),
    MpRoute(
      name: 'cart',
      screenId: 'food_order_cart',
      path: '/cart',
      branch: 'cart',
      screen: buildFoodOrderCart,
    ),
    MpRoute(name: 'login', path: '/login', screen: login),
    MpRoute(
      name: 'checkout',
      path: '/checkout',
      screen: checkout,
      guard: _login,
      transition: const MpRouteTransition.slideUp(),
    ),
    MpRoute(name: 'receipt', path: '/receipt', screen: receipt),
    MpRoute(name: 'status', path: '/status', screen: status),
    MpRoute(name: 'orders', path: '/orders', branch: 'orders', screen: orders),
    MpRoute(
      name: 'order',
      path: '/orders/:id',
      screen: orderDetails,
      parameters: const {'id': MpRouteParam.integer(required: true)},
    ),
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
      guard: _login,
      onExit: const MpExitGuard.confirmIf(
        condition: '{{state.local.dirty}}',
        title: 'Discard changes?',
        message: 'Your edits will be lost.',
      ),
    ),
  ],
);
