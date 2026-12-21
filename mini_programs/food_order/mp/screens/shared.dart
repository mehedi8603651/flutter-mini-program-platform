import 'package:mini_program_ui/mini_program_ui.dart';

MpNode stack(List<MpNode> nodes) => Mp.column(spacing: 12, children: nodes);

MpNode page(String title, List<MpNode> nodes, {bool back = true}) => Mp.page(
  child: Mp.column(
    children: [
      Mp.expanded(
        child: Mp.scrollView(
          paddingAll: 16,
          child: stack([
            if (back) Mp.chip(label: 'Back', action: Mp.router.pop()),
            Mp.heading(title, size: 26, color: '#164535'),
            ...nodes,
          ]),
        ),
      ),
      Mp.bottomNavigationBar(
        selectedIndex: '{{route.branchIndex}}',
        style: const MpNavigationStyle(floating: true, borderRadius: 18),
        items: [
          for (final (name, icon, label) in [
            ('home', 'home', 'Home'),
            ('search', 'search', 'Search'),
            ('cart', 'menu', 'Cart'),
            ('orders', 'history', 'Orders'),
            ('profile', 'person', 'Profile'),
          ])
            MpBottomNavigationItem(
              icon: icon,
              label: label,
              action: Mp.router.goBranch(name),
            ),
        ],
      ),
    ],
  ),
);

MpNode button(
  String title,
  MpAction action, {
  Object enabled = true,
  bool light = false,
}) => Mp.button(
  label: title,
  action: action,
  enabled: enabled,
  height: 54,
  fontSize: 16,
  backgroundColor: light ? '#EAF4EA' : '#176145',
  foregroundColor: light ? '#164535' : '#FFFFFF',
  borderRadius: 14,
);

MpNode retry(MpAction action) => stack([
  Mp.text('Could not confirm. Check your connection and try again.'),
  button('Retry', action),
]);

MpNode request(
  String key,
  String endpoint,
  MpNode child, {
  String method = 'GET',
  Map<String, Object?> body = const {},
}) => Mp.backendBuilder(
  requestId: key,
  endpoint: endpoint,
  method: method,
  body: body,
  forceRefresh: true,
  loading: Mp.text('Loading…'),
  error: retry(
    Mp.backend.query(
      requestId: key,
      endpoint: endpoint,
      method: method,
      body: body,
      forceRefresh: true,
    ),
  ),
  child: Mp.condition(
    condition: '{{backend.$key.loading}}',
    whenTrue: Mp.text('Updating…'),
    whenFalse: child,
  ),
);

MpAction change(String id, String op) => Mp.backend.query(
  requestId: 'cart',
  endpoint: 'cart',
  method: 'POST',
  forceRefresh: true,
  body: {'id': id, 'op': op},
);

MpNode cartLink() =>
    button('Cart ({{backend.cart.data.count}})', Mp.router.goBranch('cart'));
MpNode track() =>
    button('Track order', Mp.router.pushNamed('status'), light: true);
