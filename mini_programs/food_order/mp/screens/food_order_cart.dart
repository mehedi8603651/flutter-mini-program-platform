import 'package:mini_program_ui/mini_program_ui.dart';
import 'shared.dart';

MpNode buildFoodOrderCart() => page('Your cart', [
  request(
    'cart',
    'cart',
    Mp.condition(
      condition: '{{backend.cart.data.hasItems}}',
      whenTrue: stack([
        _lines('cart', editable: true),
        button('Checkout', Mp.router.pushNamed('checkout')),
      ]),
      whenFalse: Mp.text('Your cart is empty.'),
    ),
  ),
  button('Menu', Mp.router.go('/home'), light: true),
]);

MpNode _lines(String key, {bool editable = false}) => stack([
  Mp.repeat(
    source: '{{backend.$key.data.items}}',
    itemKeyPath: 'id',
    itemTemplate: Mp.card(
      paddingAll: 12,
      child: stack([
        Mp.heading('{{item.name}}', size: 19),
        Mp.text('{{item.bn}}'),
        Mp.text('{{item.quantity}} × {{item.price}} = {{item.line}}'),
        if (editable) ...[
          Mp.row(
            children: [
              Mp.expanded(
                child: button(
                  '−',
                  change('{{item.id}}', 'subtract'),
                  light: true,
                ),
              ),
              Mp.sizedBox(width: 12),
              Mp.expanded(child: button('+', change('{{item.id}}', 'add'))),
            ],
          ),
          button('Remove', change('{{item.id}}', 'remove'), light: true),
        ],
      ]),
    ),
  ),
  Mp.heading('Total {{backend.$key.data.total}}', size: 22),
]);

MpNode checkout() => page('Review order', [
  request(
    'draft',
    'orders/draft',
    stack([
      _lines('draft'),
      Mp.text('Delivery demo • no payment'),
      Mp.form(
        id: 'delivery',
        children: [
          Mp.textInput(
            name: 'address',
            label: 'Delivery address',
            hint: 'Demo address only',
            required: true,
            maxLength: 120,
            decoration: MpInputDecoration(
              prefix: Mp.icon('location'),
              focusedBorderColor: '#176145',
            ),
          ),
          Mp.formSubmit(
            label: 'Save address',
            endpoint: 'delivery',
            requestId: 'saveAddress',
            onSuccess: Mp.state.set('local.ready', true),
          ),
        ],
      ),
      Mp.condition(
        condition: '{{state.local.ready}}',
        whenFalse: Mp.text('Save a demo address to continue.'),
        whenTrue: button(
          'Place order',
          Mp.router.replaceNamed(
            'receipt',
            extra: {'draftId': '{{backend.draft.data.draftId}}'},
          ),
        ),
      ),
    ]),
    method: 'POST',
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
      _lines('receipt'),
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
      _lines('status'),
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
