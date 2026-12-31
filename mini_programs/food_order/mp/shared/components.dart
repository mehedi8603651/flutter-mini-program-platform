import 'package:mini_program_ui/mini_program_ui.dart';

MpNode stack(List<MpNode> nodes) => MpColumn(spacing: 12, children: nodes);

MpNode page(
  String title,
  List<MpNode> nodes, {
  bool back = true,
  MpController? controller,
}) => MpPage(
  child: MpColumn(
    children: [
      MpExpanded(
        child: MpScrollView(
          paddingAll: 16,
          child: stack([
            if (back) MpChip(label: 'Back', action: MpRouter.pop()),
            MpHeading(title, fontSize: 26, color: '#164535'),
            if (controller == null)
              ...nodes
            else
              controller.mount(stack(nodes)),
          ]),
        ),
      ),
      MpBottomNavigationBar(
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
              action: MpRouter.goBranch(name),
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
}) => MpButton(
  label: title,
  onPressed: action,
  enabled: enabled,
  height: 54,
  fontSize: 16,
  backgroundColor: light ? '#EAF4EA' : '#176145',
  foregroundColor: light ? '#164535' : '#FFFFFF',
  borderRadius: 14,
);

MpNode retry(MpAction action) => stack([
  MpText('Could not confirm. Check your connection and try again.'),
  button('Retry', action),
]);

MpNode request(
  String key,
  String endpoint,
  MpNode child, {
  String method = 'GET',
  Map<String, Object?> body = const {},
}) => MpBackendBuilder(
  requestId: key,
  endpoint: endpoint,
  method: method,
  body: body,
  forceRefresh: true,
  loading: MpText('Loading…'),
  error: retry(
    MpBackend.query(
      requestId: key,
      endpoint: endpoint,
      method: method,
      body: body,
      forceRefresh: true,
    ),
  ),
  child: MpCondition(
    condition: MpResource(key, endpoint).loading.bind(),
    whenTrue: MpText('Updating…'),
    whenFalse: child,
  ),
);

MpNode cartLink() =>
    button('Cart ({{backend.cart.data.count}})', MpRouter.goBranch('cart'));
MpNode track() =>
    button('Track order', MpRouter.pushNamed('status'), light: true);
