# Milestone 12 — Building larger mini-programs

The same Dart entry point supports a single screen and a feature-first project. Use the minimal layout for small apps. In a larger project start with the following commands from a checkout or CLI that includes Milestone 12. Use matching local UI and SDK packages during development.

```sh
miniprogram create shop --template scalable
cd shop
miniprogram generate feature cart
miniprogram generate cubit quantity --feature cart
miniprogram generate bloc selection --feature cart
miniprogram generate component price_tag
```

VS Code offers the template during creation and a Generate command in an existing mini-program. The other generator kinds are page, route, controller and repository. Use lower_snake_case names. A route creates its page too. Generation refuses existing files. Review and import the new routes in mp/app/router.dart, then add CartRoutes.feature to MpFeature.compose. Registration stays explicit so the CLI never rewrites a custom router.

## Responsibilities

| Location | Owns |
| --- | --- |
| mp/program.dart | Exports miniProgram for tool/build_mp.dart |
| mp/app | Entry route, shell, theme, composition of feature routes |
| mp/core | App-wide policies and shared infrastructure |
| mp/shared | Reusable visual components without business dependencies |
| mp/features/cart/domain | Business vocabulary, such as CartOperation |
| mp/features/cart/data | Request IDs, endpoints and request bodies |
| mp/features/cart/application | Controllers, selectors, Cubits or event handlers |
| mp/features/cart/presentation | Pages and feature-specific components |

Create only the layers a feature needs. See [Food Order](../mini_programs/food_order/mp/app/router.dart) for menu, cart, orders and account routes. The cart exposes operations to the menu. The app assembles the routes once and retains the existing screen IDs.

## State and actions

```dart
import 'package:mini_program_ui/mini_program_ui.dart';

class Quantity extends MpCubit {
  Quantity() : super(namespace: 'local.quantity');
  late final count = field<int>('count', initialValue: 1);
  MpAction increment() => emit(count, count.value + 1);
}

MpNode quantityPage() {
  final quantity = Quantity();
  return Mp.page(
    child: quantity.mount(Mp.column(children: [
      quantity.count.watch(Mp.text(quantity.count.bind())),
      Mp.button(label: 'Add', action: quantity.increment()),
    ])),
  );
}
```

Keep Mp.page at the screen root. Mount a controller around its content so registered defaults apply once without overwriting existing values. A late field registers when the authoring code first reads it. Access each required field while constructing the child. Build a new controller per definition for deterministic registration. Watch only fields used by that subtree.

MpStateField supports set, reset, remove and assign. Use assign with a selector's value to copy a scalar at execution time. Arithmetic accepts one finite literal operand per assignment. Comparisons use equals, > or < and target Boolean fields. Split multi-step computations into separate actions. Binding strings are resolved at runtime. A generic annotation on a backend selector cannot guarantee the server's response type. Validate data on the publisher server. The runtime rejects invalid computed assignments before changing the store.

MpController works without events. MpCubit adds emit. MpBloc registers typed MpEvent handlers in configure and expands add(event(payload)) during authoring. The artifact contains bounded JSON actions. No Dart stream, user callback, arbitrary expression evaluator or dependency on Flutter BLoC is shipped.

## Lifetime and data

| Namespace | Lifetime |
| --- | --- |
| MpNamespace.app() | Shared until the mini-program store is cleared or disposed |
| MpNamespace.feature('cart') | Shared across routes until release() or controller.dispose() is dispatched |
| MpNamespace.branch('home') | Retained across tab switches and cleared on a reselect that unwinds the branch to its root |
| MpNamespace.route('edit') | local.edit, isolated per route instance in the route-aware host and released on pop |
| MpNamespace.component('row1') | Route-local instance prefix. Wrap the component in own(child) for cleanup on unmount |

Give each mounted component its own stable instance name. Use onDispose with a namespace release action only when that route owns the namespace. A surviving feature must keep its state while another page is popped. Namespaces share the host quota and do not grant permissions. No state in this table implies persistent restoration after application exit.

MpResource binds a request ID to a relative Publisher API endpoint. Use field<T>('count').bind() for a data field, loading.bind() for progress, fetch(refresh: true) to reload and post(body) to mutate. Implement MpRepository to group operations. Choose distinct request IDs for independent responses. Only the accepted publisher server handles credentials, authorization and business rules. Avoid storing secrets in state.

## Verification

Attach MiniProgramHost.onStateDiagnostics or MpStore.onDiagnostics to inspect committed revisions, changed path counts, recursive entry counts and encoded bytes. The observer receives no keys or values. An aborted batch emits nothing. The batch regression test checks that 1,000 writes to a field notify its listener once and leave an unrelated listener idle.

Run dart test in mini_program_ui and mini_program_tooling, flutter test in mini_program_sdk, and npm test in mini_program_vscode. Test Food Order with its loopback preview and mock API using --fail-first-order for the retry scenario. Start the mock with an empty cart for each full Maestro run.
