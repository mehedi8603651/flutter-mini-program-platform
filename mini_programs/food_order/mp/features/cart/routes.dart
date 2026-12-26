import 'package:mini_program_ui/mini_program_ui.dart';
import 'presentation/pages.dart';
import '../../core/access.dart';

final cartFeature = MpFeature('cart', [
  MpRoute(
    name: 'cart',
    screenId: 'food_order_cart',
    path: '/cart',
    branch: 'cart',
    screen: buildFoodOrderCart,
  ),
  MpRoute(
    name: 'checkout',
    path: '/checkout',
    screen: checkout,
    guard: requiresLogin,
    transition: const MpRouteTransition.slideUp(),
  ),
]);
