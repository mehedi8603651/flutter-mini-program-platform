import 'package:mini_program_ui/mini_program_ui.dart';
import '../../../shared/components.dart';
import '../../cart/presentation/order_lines.dart';

MpNode orders() => page('Order history', [
  request(
    'history',
    'orders',
    MpRepeat(
      source: '{{backend.history.data.items}}',
      itemKeyPath: 'orderId',
      empty: MpText('No orders yet'),
      itemTemplate: MpCard(
        child: stack([
          MpHeading('Order #{{item.orderId}}'),
          MpText('{{item.total}} · {{item.status}}'),
          button(
            'View order',
            MpRouter.pushNamed(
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
      MpHeading('Order #{{backend.orderInfo.data.orderId}}'),
      MpText('{{backend.orderInfo.data.status}}'),
      MpText('{{backend.orderInfo.data.total}}'),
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
      MpHeading('Order #{{backend.receipt.data.orderId}}', fontSize: 22),
      MpText('{{backend.receipt.data.status}}'),
      track(),
      orderLines('receipt'),
    ]),
    method: 'POST',
    body: {'draftId': '{{route.extra.draftId}}'},
  ),
  button('Menu', MpRouter.go('/home'), light: true),
], back: false);

MpNode status() => page('Latest order', [
  request(
    'status',
    'orders/latest',
    stack([
      MpHeading('Order #{{backend.status.data.orderId}}', fontSize: 22),
      MpText('{{backend.status.data.status}}'),
      orderLines('status'),
      button(
        'Refresh',
        MpBackend.query(
          requestId: 'status',
          endpoint: 'orders/latest',
          forceRefresh: true,
        ),
      ),
    ]),
  ),
]);
