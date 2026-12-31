# Milestone 15 • Developer experience and static analysis

## Plan and ownership

1. Compose Flutter-style constructors, stateless widgets and typed properties in the pure Dart UI package.
2. Reuse selectors, fields, serialized actions and named routes. Compare the migrated Profile Details output with the original.
3. Parse source once per changed file in tooling. Give CLI and editor clients the same findings.
4. Add live editor diagnostics, quick fixes, completions, hover and definition lookup.
5. Refresh preview on shared Dart edits and verify the authoring examples, CLI and preview paths.

## Start here

Use the local UI and tooling checkout together until these APIs are released. Run `dart run example/main.dart` in `packages/mini_program_ui` to see the [counter](../packages/mini_program_ui/example/main.dart) compiled to schema 2. For an existing app, follow the [Profile Details migration](../mini_programs/mp_profile_center/mp/screens/mp_profile_center_details.dart).

```dart
import 'package:mini_program_ui/mini_program_ui.dart';

class SaveCard extends MpStatelessWidget {
  const SaveCard({required this.name, required this.save});

  final MpStateField<String> name;
  final MpAction save;

  @override
  MpWidget build(MpContext context) => MpCard(
    child: MpColumn(
      children: [
        MpText.bind(name, fontSize: 18),
        MpButton(label: 'Save', onPressed: save),
      ],
    ),
  );
}
```

- Register a screen with `MpRoute(screen: () => MyPage(), ...)`. The build context carries the screen ID. Use `MpPage` once at the root.
- `MpNode` implements `MpWidget`, so any existing `Mp.*` builder fits inside a constructor tree. Use `child.toNode(context)` to pass a widget to a legacy builder. Code that calls a screen builder directly and needs an MpNode should also use `.toNode()`.
- Use `MpInitialize(actions: [field.initialize()], child: ...)` or a mounted controller for default values. Bind with `MpText.bind(field)`, conditionally enable a button with `enabledWhen`, and copy with `target.setFrom(source)`. A controller owns fields and actions. A widget receives them as arguments.
- Register `target.route` in the program and pass `target.push(42)` to a button. The argument has a Dart type. Parameter names and route schemas still undergo artifact validation.

```dart
final target = MpRouteTarget<int>(
  route: MpRoute(
    name: 'product',
    path: '/product/:id',
    parameters: const {'id': MpRouteParam.integer(required: true)},
    screen: () => const MpPage(child: MpText('Product')),
  ),
  pathParameters: (id) => {'id': id},
);
```

## Workflow for developers and coding agents

Run from a mini-program root with the matching CLI. For a local checkout substitute `dart run <repo>/packages/mini_program_tooling/bin/miniprogram.dart` for `miniprogram`.

```sh
miniprogram generate widget cart_button --feature cart
dart analyze
miniprogram analyze --json
miniprogram build
miniprogram validate --skip-pub-get
miniprogram preview -d chrome
```

1. Inspect `mp/program.dart` and adjacent feature files. Reuse route targets, controllers and existing theme tokens. Import only the UI package barrel for platform APIs. Check real constructor signatures in [widgets.dart](../packages/mini_program_ui/lib/src/widgets.dart) or the [Mp facade](../packages/mini_program_ui/lib/src/mp.dart).
2. Edit Dart sources. Keep build methods deterministic. A button receives an MpAction. Network operations and permission checks happen at runtime under host policy. Never put credentials in artifacts or state.
3. Read `issues` in the schemaVersion 1 report. Each finding has a stable code, severity, relative file, one-based line and column, zero-based UTF-16 offset and length, and an optional replacement. Use the current revision only. `symbols` and `references` locate literal declarations and uses. Fix the source, rerun checks and compare the JSON output. Exit 1 indicates errors, warnings alone exit 0.
4. Dart handles type errors. The mini-program parser checks literal sizes, opacity, network image schemes, state keys, empty sequences, nested pages and duplicate route declarations in mp/ and lib/. Unknown named routes, screen IDs, paths and state bindings are advisory. Capability hints cover LaTeX, camera capture, current location and QR scan. Aliases, computed values, optional capabilities and separate registries can affect accuracy. The parser does not resolve imports. Keep build, validate and host checks.
5. In a trusted workspace open a project containing mp/program.dart. Use the local VS Code extension and point miniProgram.cliPath at a matching CLI executable. The extension sends unsaved edits to a local analyzer after 250 ms. Use Quick Fix for negative sizes or insecure image literals, type mpwidget for the component snippet, and use completion or Go to Definition inside named route and state strings. Use the Dart extension for constructor docs and type checking.
6. Save to rebuild the preview bundle. The existing preview host remounts the page when the build version changes. Page-local state may reset. Shared lib/**/*.dart files also trigger refresh. Generated mp/.build files are ignored. The editor checks run independently of the preview.
