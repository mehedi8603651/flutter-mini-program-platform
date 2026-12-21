import 'package:mini_program_ui/mini_program_ui.dart';
import 'shared.dart';

MpNode login() => page('Sign in to continue', [
  Mp.text('Demo only. Use shopper@example.test and password demo1234.'),
  Mp.authBuilder(
    signedOut: button('Sign in', Mp.auth.showEmailAuth()),
    signedIn: button('Continue', Mp.router.resume()),
    loading: Mp.text('Checking session…'),
    error: button('Try again', Mp.auth.showEmailAuth()),
  ),
]);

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

MpNode profile() => page('My profile', [
  request('profile', 'profile', Mp.heading('{{backend.profile.data.name}}')),
  button('Edit profile', Mp.router.pushNamed('edit')),
  Mp.authBuilder(
    signedIn: button('Sign out', Mp.auth.signOut(), light: true),
    signedOut: Mp.text('Demo shopper'),
  ),
], back: false);

MpNode editProfile() => page('Edit profile', [
  Mp.stateTextField(
    stateKey: 'local.name',
    label: 'Display name',
    maxLength: 40,
    onChanged: Mp.state.set('local.dirty', true),
    decoration: MpInputDecoration(
      prefix: Mp.icon('person'),
      focusedBorderColor: '#176145',
    ),
  ),
  button(
    'Save',
    Mp.action.sequence([
      Mp.backend.query(
        requestId: 'saveProfile',
        endpoint: 'profile',
        method: 'POST',
        body: {'name': '{{state.local.name}}'},
        forceRefresh: true,
      ),
      Mp.state.set('local.dirty', false),
      Mp.router.pop(result: {'updated': true}),
    ]),
  ),
]);
