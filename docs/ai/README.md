# Writing a mini-program with the local API

Read the project's route registry, state fields and nearest feature before editing. Look up public names in the [generated indexes](../milestone-16.md#development-checks). Import only the UI barrel. Keep publisher requests relative and keep credentials out of sources and screen documents.

```dart
import 'package:mini_program_ui/mini_program_ui.dart';

final quantity = MpStateField<int>('cart.quantity', initialValue: 0);

class Cart extends MpStatelessWidget {
  const Cart();

  @override
  MpWidget build(MpContext context) => MpPage(
    child: MpInitialize(
      actions: [quantity.initialize()],
      child: quantity.watch(MpColumn(children: [
        MpText.bind(quantity, fontSize: 18),
        MpButton(label: 'Add', onPressed: quantity.increment()),
        MpButton(label: 'Reset', onPressed: quantity.reset()),
      ])),
    ),
  );
}

final cartRoute = MpRoute(name: 'cart', path: '/cart', screen: () => const Cart());
```

Register the route once. Open it with `MpRouter.pushNamed('cart')`. Keep per-feature controllers and repositories beside the pages that use them. A state field describes runtime data. Use `field.assign(field.value + 1)` for one arithmetic operation or `field.setFrom(source)` for a typed copy. A build method should only compose descriptors.

For an image use `MpImage.asset('assets/logo.png')` or `MpImage.network(url, semanticLabel: 'Shop logo')`. Check host image policy. For native actions check [capabilities](../api/capabilities.json), declare the required IDs and provide a fallback when optional access is unavailable. Never trigger a gesture-gated operation during initialization.

Use the [Food Order feature tree](../../mini_programs/food_order/mp/features) for a larger implementation. Run the [development checks](../milestone-16.md#development-checks) after changes.
