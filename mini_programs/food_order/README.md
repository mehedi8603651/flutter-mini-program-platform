# Food Order

This pure-Dart Mp example uses a local Publisher API for a bilingual pickup
menu. Search in English or বাংলা, browse Meals and Drinks, load another page,
open a dish, and adjust quantities in the cart. Checkout creates a draft.
Only **Place order** requests an order. No payment or personal data is needed.

## Run locally

From `mini_programs/food_order`, in PowerShell, run the single-shopper mock.

```powershell
dart pub get
dart run tool/mock_api.dart --fail-first-order
```

The optional flag returns HTTP 503 **after** committing the first order.
Leave the process running. Its cart, open draft and confirmed orders survive
a client restart, and restarting the server resets all demo data. Every
client of this process shares one cart. Use one test device at a time.

In a second terminal, build the bundle and forward the device loopback port.
Replace the example serial with the intended device from `adb devices`.

```powershell
dart run ..\..\packages\mini_program_tooling\bin\miniprogram.dart build --mini-program-root .
adb -s emulator-5554 reverse tcp:9090 tcp:9090
```

Open this project in the Android preview host with Publisher API permission
enabled for `food_order`. The contract points at `http://127.0.0.1:9090` for
local testing only. Do not publish this contract or expose the mock publicly.

For the force-stop test, run the following from the repository root with the
mock running. Use the same emulator serial throughout.

```powershell
dart packages/mini_program_tooling/bin/miniprogram.dart preview -d emulator-5554 food_order --repo-root .
adb -s emulator-5554 reverse --list
```

In another terminal note the device port forwarded for preview, excluding
9090. Stop the CLI with Ctrl+C after the first launch. The debug app stays
installed. Start a standalone loopback preview so a force-stop does not
terminate the server along with Flutter.

```powershell
dart packages/mini_program_tooling/tool/serve_food_preview.dart
```

In the test terminal replace 61556 with the device port recorded earlier.

```powershell
adb -s emulator-5554 reverse tcp:61556 tcp:61600
Set-Location mini_programs/food_order
```

After testing, stop both servers with Ctrl+C and remove the two demo reverse
rules with `adb -s emulator-5554 reverse --remove tcp:61556` and the same
command for port 9090.

## Check the journey

```powershell
dart test
dart analyze
maestro --device emulator-5554 test maestro/food_order.yaml
```

Run Maestro from a fresh mock with the failure flag and the preview host
configured to open Food Order on launch. It checks category browsing, paging,
search, cart restoration after force-stop, quantity changes, removal, demo sign-in, delivery address,
checkout, retry and status. Repeat with larger system text on a small Android screen.
Check the Bengali names, scroll to the actions and use Back from a dish and
cart to verify menu navigation. From `packages/mini_program_sdk` run
`flutter test test/food_order_test.dart` for the narrow layout check.

For a real transport failure, remove only the demo reverse mapping after
opening Review order (`adb -s emulator-5554 reverse --remove tcp:9090`).
Press Place order, restore the forwarding rule above, then Retry. With
the failure flag, retry again after the deliberate lost confirmation.
Check `orders=1` in the mock log and use Track order after reopening.

## API behavior

- `GET /menu` accepts category, limit and cursor. `GET /menu/search?q=...`
  matches either language. Item IDs keep rows stable across list changes.
- `GET /cart` restores the current cart. `POST /cart` takes an item ID
  (`id`) and an `op` of add, subtract or remove. A line holds up to 20 units.
- `POST /orders/draft` returns the current nonempty cart and a draft ID.
  Cart edits invalidate the draft. The mock calculates totals in integer
  poisha from its own menu, including fractional taka prices.
- `POST /orders` accepts the draft ID as `draftId`. A repeated submission
  returns the same receipt, including after a lost response. The mock
  rejects stale drafts. `GET /orders/1` checks a specific order and
  `GET /orders/latest` supports the status screen after reopen.
