import 'dart:convert';
import 'dart:io';

import 'package:mini_program_ui/mini_program_ui.dart';

/// A normal pure-Dart mini-program fixture with no AI action descriptions.
Future<void> main() async {
  final program = MpProgram(
    initialRoute: '/home',
    routes: [
      MpRoute(
        name: 'home',
        path: '/home',
        screen: () => MpColumn(
          children: [
            MpHeading('Green Kitchen'),
            MpText('Fresh food prepared to order'),
            MpPrimaryButton(
              label: 'Browse menu',
              onPressed: MpRouter.pushNamed('menu'),
            ),
          ],
        ),
      ),
      MpRoute(
        name: 'menu',
        path: '/menu',
        screen: () => MpColumn(
          children: [
            MpHeading('Menu'),
            MpText('Vegetarian noodles — 180 BDT per portion'),
            MpPrimaryButton(
              label: 'Add noodles',
              onPressed: MpState.increment('cart.quantity'),
            ),
            MpStateBuilder(
              keys: ['cart.quantity'],
              child: MpText('Cart quantity: {{state.cart.quantity}}'),
            ),
            MpPrimaryButton(
              label: 'View cart',
              onPressed: MpRouter.pushNamed('cart'),
            ),
          ],
        ),
      ),
      MpRoute(
        name: 'cart',
        path: '/cart',
        screen: () => MpColumn(
          children: [
            MpHeading('Your cart'),
            MpStateBuilder(
              keys: ['cart.quantity'],
              child: MpText(
                'Vegetarian noodles: {{state.cart.quantity}} portions',
              ),
            ),
            MpStateTextField(
              stateKey: 'delivery.note',
              label: 'Delivery note',
              maxLength: 200,
            ),
            MpPrimaryButton(
              label: 'Review order',
              onPressed: MpDialog.custom(
                child: MpColumn(
                  children: [
                    MpHeading('Order review'),
                    MpStateBuilder(
                      keys: ['cart.quantity', 'delivery.note'],
                      child: MpText(
                        'Vegetarian noodles: {{state.cart.quantity}} portions. Note: {{state.delivery.note}}',
                      ),
                    ),
                    MpText(
                      'Demo only. No order or payment has been submitted.',
                    ),
                    MpPrimaryButton(
                      label: 'Close review',
                      onPressed: MpDialog.close(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
  final root = Directory('assets/mini_programs/mp_ai_food_demo');
  await Directory('${root.path}/screens').create(recursive: true);
  const encoder = JsonEncoder.withIndent('  ');
  for (final entry in program.buildScreensJson().entries) {
    await File(
      '${root.path}/screens/${entry.key}.json',
    ).writeAsString('${encoder.convert(entry.value)}\n');
  }
  await File('${root.path}/manifest.json').writeAsString(
    '${encoder.convert({'id': 'mp_ai_food_demo', 'version': '2.0.0', 'entry': 'home', 'contractVersion': '1.0.0', 'sdkVersionRange': '>=2.0.0 <3.0.0', 'requiredCapabilities': <String>[], 'screenFormat': 'mp', 'screenSchemaVersion': 2})}\n',
  );
}
