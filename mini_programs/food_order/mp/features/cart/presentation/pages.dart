import 'package:mini_program_ui/mini_program_ui.dart';
import '../../../shared/components.dart';
import 'order_lines.dart';
import '../application/cart.dart';

MpNode buildFoodOrderCart() => page('Your cart', [
  request(
    'cart',
    'cart',
    Mp.condition(
      condition: cartRepository.resource.field<bool>('hasItems').bind(),
      whenTrue: stack([
        orderLines('cart', editable: true),
        button('Checkout', Mp.router.pushNamed('checkout')),
      ]),
      whenFalse: Mp.text('Your cart is empty.'),
    ),
  ),
  button('Menu', Mp.router.go('/home'), light: true),
]);

MpNode checkout() => page('Review order', [
  request(
    'draft',
    'orders/draft',
    stack([
      orderLines('draft'),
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
            onSuccess: checkoutCubit.addressSaved(),
          ),
        ],
      ),
      Mp.condition(
        condition: checkoutCubit.ready.bind(),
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
], controller: checkoutCubit);
