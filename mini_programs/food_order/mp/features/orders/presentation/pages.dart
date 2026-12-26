import 'package:mini_program_ui/mini_program_ui.dart';
import '../../../shared/components.dart';
import '../../cart/presentation/order_lines.dart';

MpNode orders() => page('Order history', [
  request(
    'history',
    'orders',
    Mp.repeat(
      source: '{{backend.history.data.items}}',
      itemKeyPath: 'orderId',
      empty: Mp.text('No orders yet'),
      itemTemplate: Mp.card(
        child: stack([
          Mp.heading('Order #{{item.orderId}}'),
          Mp.text('{{item.total}} · {{item.status}}'),
          button(
            'View order',
            Mp.router.pushNamed(
              'order',
              pathParameters: {'id': '{{item.orderId}}'},
            ),
          ),
        ]),
      ),
    ),
  ),
], back: false);

MpNode orderDetails() => page('Order details', [
  request(
    'orderInfo',
    'order',
    stack([
      Mp.heading('Order #{{backend.orderInfo.data.orderId}}'),
      Mp.text('{{backend.orderInfo.data.status}}'),
      Mp.text('{{backend.orderInfo.data.total}}'),
    ]),
    method: 'POST',
    body: {'id': '{{route.path.id}}'},
  ),
]);

MpNode receipt() => page('Order receipt', [
  request(
    'receipt',
    'orders',
    stack([
      Mp.heading('Order #{{backend.receipt.data.orderId}}', size: 22),
      Mp.text('{{backend.receipt.data.status}}'),
      track(),
      orderLines('receipt'),
    ]),
    method: 'POST',
    body: {'draftId': '{{route.extra.draftId}}'},
  ),
  button('Menu', Mp.router.go('/home'), light: true),
], back: false);

MpNode status() => page('Latest order', [
  request(
    'status',
    'orders/latest',
    stack([
      Mp.heading('Order #{{backend.status.data.orderId}}', size: 22),
      Mp.text('{{backend.status.data.status}}'),
      orderLines('status'),
      button(
        'Refresh',
        Mp.backend.query(
          requestId: 'status',
          endpoint: 'orders/latest',
          forceRefresh: true,
        ),
      ),
    ]),
  ),
]);
