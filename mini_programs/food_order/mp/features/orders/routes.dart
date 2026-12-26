import 'package:mini_program_ui/mini_program_ui.dart';
import 'presentation/pages.dart';

final ordersFeature = MpFeature('orders', [
  MpRoute(name: 'receipt', path: '/receipt', screen: receipt),
  MpRoute(name: 'status', path: '/status', screen: status),
  MpRoute(name: 'orders', path: '/orders', branch: 'orders', screen: orders),
  MpRoute(
    name: 'order',
    path: '/orders/:id',
    screen: orderDetails,
    parameters: const {'id': MpRouteParam.integer(required: true)},
  ),
]);
