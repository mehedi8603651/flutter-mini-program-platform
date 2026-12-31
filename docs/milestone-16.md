# Milestone 16 — Unified authoring API

The public import remains `package:mini_program_ui/mini_program_ui.dart`. Use the matching local UI, SDK and CLI while this change is unreleased. The CLI uses a sibling UI checkout when available. Its hosted scaffold targets the next compatible UI line, 0.5.0. Publish that line before releasing the matching CLI.

## Migration

| Earlier Dart | Current Dart |
| --- | --- |
| `Mp.column(children: ...)` | `MpColumn(children: ...)` |
| `Mp.text('Hi', size: 16, weight: 'bold')` | `MpText('Hi', fontSize: 16, weight: MpFontWeight.bold)` |
| `Mp.button(label: 'Add', action: add)` | `MpButton(label: 'Add', onPressed: add)` |
| `Mp.image(src: url)` | `MpImage.network(url)` for a network image, or `MpImage(src: url)` for automatic detection |
| `Mp.state.increment('count')` | `MpState.increment('count')` or `count.increment()` on a numeric state field |
| `Mp.action.sequence(steps)` | `MpAction.sequence(steps)` |
| `Mp.toast(message: 'OK')` | `MpAction.toast(message: 'OK')` |
| `Mp.dialog(message: 'OK')` | `MpDialog.show(message: 'OK')` |
| `Mp.router.pushNamed('cart')` | `MpRouter.pushNamed('cart')` |
| `Mp.camera.capturePhoto(...)` | `MpCamera.capturePhoto(...)` |
| SDK `MpRouter(...)` | SDK `MpRuntimeRouter(...)` |

Use `onPressed` on primary, secondary, icon and floating action buttons too. List tiles, navigation items and taps retain their own action parameters. Use `fontSize` for text, heading, formula and math text. Text style objects retain `size`. Use `MpTextAlign`, `MpTextOverflow`, `MpFontWeight` and `MpTextDirection` where declared.

Built-in nodes validate immediately. Remove `const` from node constructors and enclosing constant collections. For reusable components replace `MpComponent.build()` with `MpStatelessWidget.build(MpContext context)`. Custom component constructors can still be const. Construct context-dependent subtrees inside a screen factory or build method. `MpProgram` scopes the screen ID to that synchronous build. Use `widget.toNode(context)` only at a node boundary.

Use `MpRouteTarget<T>` for typed parameters, `MpRouter.go` for locations and `MpRouter.push` for screen IDs. The runtime still validates destinations and host-approved restoration. Static services emit action descriptors. They do not execute IO during compilation. The transport schema and host permissions are unchanged.

## Development checks

1. See [authoring examples](ai/README.md) and [editor setup](milestone-15.md). Generate a reusable component with `miniprogram generate widget cart_button`.
2. Run `dart analyze` and `miniprogram analyze --json` in the mini-program. The source checker only understands syntax. It can suggest literal and parameter fixes and report undeclared capabilities. The SDK still validates artifacts and accepted host policy.
3. Build the project with `miniprogram build` and validate its output before delivery. Never overwrite a published version.
4. From `packages/mini_program_tooling`, run `dart run tool/api_reference.dart` after public API changes. Use `dart run tool/api_reference.dart --check` to detect drift.

The generated indexes list [widget constructors and builders](api/widgets.json), [static actions](api/actions.json), [model constructors and other static members](api/models.json), and [capability IDs](api/capabilities.json). Keys are public Dart names. Values are Dart parameter lists or getter markers. Capability entries list direct calls recognized by the source checker. An empty list indicates no mapped call. Instance methods, extensions, dynamic bindings and policy decisions require the Dart source and host checks.
