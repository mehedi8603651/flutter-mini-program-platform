# Pocket Store for Android

Install one APK from the [test release](https://github.com/mehedi8603651/flutter-mini-program-platform/releases/tag/pocket-store-v0.2.0-test.2). Use arm64-v8a on most phones. First launch requires the internet. This test package is separate from the bundled reference host. It uses a test signing key. CI rebuilds may use different keys, requiring uninstall before installing again.

Pull down to refresh the catalog. Settings → Developer mode shows versions and adds a performance button to the mini-program title bar. Reload from network remounts the program and resets its live state. SDK cache policies control offline availability. Saved bookmarks and recent IDs are local. No payment or fulfillment is performed.

Only Widget Gallery can request camera capture, QR scanning, foreground approximate location, clipboard write and haptic feedback. Permission denial and unavailable hardware are valid outcomes. Gallery and Math Studio include the optional LaTeX renderer.

See [the delivery guide](../../docs/milestone-17.md) for setup, build and test commands.

