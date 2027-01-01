import 'dart:convert';
import 'dart:io';

import 'package:mini_program_ui/mini_program_ui.dart';

const green = '#17483B';
const goods = [
  (
    'pack',
    'Trail pack',
    1850,
    'Waxed canvas • 18 L',
    'A lightweight day bag with a padded sleeve and two side pockets.',
  ),
  (
    'mug',
    'Camp mug',
    450,
    'Enamel • 350 ml',
    'A speckled enamel mug with a rolled rim and an easy-grip handle.',
  ),
  (
    'bottle',
    'Day flask',
    890,
    'Steel • 500 ml',
    'An insulated bottle with a carry loop for long walks.',
  ),
  (
    'cap',
    'Field cap',
    650,
    'Cotton • Adjustable',
    'Soft brushed cotton with an adjustable strap.',
  ),
];
typedef Product = (String, String, int, String, String);
final empty = {
  'total': 0,
  'count': 0,
  'ready': false,
  for (final g in goods) g.$1: 0,
};
final program = MpProgram(
  initialRoute: '/',
  routes: [
    MpRoute(name: 'home', path: '/', screen: home),
    for (final g in goods)
      MpRoute(name: g.$1, path: '/${g.$1}', screen: () => detail(g)),
    MpRoute(name: 'bag', path: '/bag', screen: bag),
    MpRoute(name: 'review', path: '/review', screen: review),
    MpRoute(name: 'receipt', path: '/receipt', screen: receipt),
  ],
);

MpNode page(List<MpWidget> items, {bool back = true}) => MpPage(
  backgroundColor: '#F8F8F3',
  child: MpInitialize(
    actions: [
      for (final e in empty.entries) MpState.setDefault(e.key, e.value),
    ],
    child: MpScrollView(
      paddingAll: 18,
      child: MpColumn(
        spacing: 14,
        children: [
          if (back) MpChip(label: 'Back', action: MpRouter.pop()),
          ...items,
        ],
      ),
    ),
  ),
);
MpNode title(String text) => MpHeading(text, fontSize: 28, color: green);
MpNode button(String label, MpAction action) => MpButton(
  label: label,
  onPressed: action,
  backgroundColor: green,
  foregroundColor: '#FFFFFF',
  borderRadius: 16,
  height: 50,
);
MpNode picture(Product g, double height) => MpImage(
  source: MpImageSource.base64,
  src: base64Encode(
    File('../../tools/playground/images/${g.$1}.png').readAsBytesSync(),
  ),
  fadeInDuration: Duration.zero,
  height: height,
  fit: MpImageFit.contain,
  semanticLabel: g.$2,
  borderRadius: 18,
  error: MpText(g.$4),
);
MpNode cart() => MpStateBuilder(
  keys: ['count', 'total'],
  child: button(
    'View bag  ·  {{state.count}} items  ·  ৳{{state.total}}',
    MpRouter.pushNamed('bag'),
  ),
);
MpNode home() => page([
  MpText(
    'POCKET MARKET     /     DHAKA',
    weight: MpFontWeight.bold,
    color: '#69786A',
    fontSize: 12,
  ),
  title('Weekend essentials'),
  MpText(
    'Small goods for the outdoors. Tap a piece to see details.',
    color: '#52675E',
  ),
  cart(),
  for (final g in goods)
    MpTap(
      semanticLabel: 'Shop ${g.$2}',
      action: MpRouter.pushNamed(g.$1),
      child: MpCard(
        paddingAll: 12,
        child: MpRow(
          spacing: 14,
          children: [
            MpSizedBox(width: 2),
            MpContainer(width: 100, child: picture(g, 104)),
            MpExpanded(
              child: MpColumn(
                spacing: 6,
                children: [
                  MpHeading(g.$2, fontSize: 19),
                  MpText(g.$4, color: '#61736B', fontSize: 13),
                  MpText('৳${g.$3}', weight: MpFontWeight.bold, color: green),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
], back: false);
MpAction add(Product g) => MpAction.sequence([
  MpState.increment(g.$1),
  MpState.increment('count'),
  MpState.increment('total', by: g.$3),
  MpState.set('ready', true),
  MpAction.toast(message: 'Added to bag'),
]);
MpNode detail(Product g) => page([
  picture(g, 250),
  title(g.$2),
  MpText('৳${g.$3}   /   ${g.$4}', weight: MpFontWeight.bold),
  MpText(g.$5),
  MpDivider(),
  MpText(
    'Ready for local pickup in Dhanmondi. Packed with care and available for demo checkout.',
    color: '#52675E',
  ),
  MpRow(
    spacing: 10,
    children: [
      MpChip(label: '1–2 day pickup'),
      MpChip(label: 'Demo stock'),
    ],
  ),
  button('Add to bag', add(g)),
  cart(),
]);
MpNode summary() => MpStateBuilder(
  keys: empty.keys.toList(),
  child: MpColumn(
    spacing: 12,
    children: [
      for (final g in goods)
        MpText('${g.$2}   ·   ৳${g.$3}  ×  {{state.${g.$1}}}'),
      MpDivider(),
      MpHeading('Total   ৳{{state.total}}', fontSize: 22, color: green),
    ],
  ),
);
MpNode bag() => page([
  title('Your bag'),
  summary(),
  MpStateBuilder(
    keys: ['ready'],
    child: MpCondition(
      condition: '{{state.ready}}',
      whenTrue: button('Review order', MpRouter.pushNamed('review')),
      whenFalse: MpText('Your bag is empty. Choose an item to begin.'),
    ),
  ),
  MpSecondaryButton(label: 'Clear bag', onPressed: MpState.patch(empty)),
]);
MpNode review() => page([
  title('Review order'),
  MpText(
    'Check the items below before placing this simulated order.',
    color: '#52675E',
  ),
  summary(),
  MpCard(
    child: MpText(
      'Pickup · Dhanmondi, Dhaka\nDemo only. No payment or real order.',
    ),
  ),
  button(
    'Place demo order',
    MpAction.sequence([MpState.patch(empty), MpRouter.goNamed('receipt')]),
  ),
]);
MpNode receipt() => page([
  MpSizedBox(height: 40),
  title('Demo order placed'),
  MpText('Thanks for trying Pocket Market. No real order was sent.'),
  button('Continue shopping', MpRouter.goNamed('home')),
], back: false);
