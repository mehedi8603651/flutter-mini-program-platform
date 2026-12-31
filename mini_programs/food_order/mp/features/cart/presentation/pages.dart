import 'package:mini_program_ui/mini_program_ui.dart';
import '../../../shared/components.dart';
import 'order_lines.dart';
import '../application/cart.dart';

MpNode buildFoodOrderCart() => page('Your cart', [
  request(
    'cart',
    'cart',
    MpCondition(
      condition: cartRepository.resource.field<bool>('hasItems').bind(),
      whenTrue: stack([
        orderLines('cart', editable: true),
        button('Checkout', MpRouter.pushNamed('checkout')),
      ]),
      whenFalse: MpText('Your cart is empty.'),
    ),
  ),
  button('Menu', MpRouter.go('/home'), light: true),
]);

MpNode checkout() => page('Review order', [
  request(
    'draft',
    'orders/draft',
    stack([
      orderLines('draft'),
      MpText('Delivery demo • no payment'),
      MpForm(
        id: 'delivery',
        children: [
          MpTextInput(
            name: 'address',
            label: 'Delivery address',
            hint: 'Demo address only',
            required: true,
            maxLength: 120,
            decoration: MpInputDecoration(
              prefix: MpIcon('location'),
              focusedBorderColor: '#176145',
            ),
          ),
          MpFormSubmit(
            label: 'Save address',
            endpoint: 'delivery',
            requestId: 'saveAddress',
            onSuccess: checkoutCubit.addressSaved(),
          ),
        ],
      ),
      MpCondition(
        condition: checkoutCubit.ready.bind(),
        whenFalse: MpText('Save a demo address to continue.'),
        whenTrue: button(
          'Place order',
          MpRouter.replaceNamed(
            'receipt',
            extra: {'draftId': '{{backend.draft.data.draftId}}'},
          ),
        ),
      ),
    ]),
    method: 'POST',
  ),
], controller: checkoutCubit);
