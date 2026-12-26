import 'package:mini_program_ui/mini_program_ui.dart';
import 'presentation/pages.dart';

final menuFeature = MpFeature('menu', [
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
]);
