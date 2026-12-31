# Android Pocket Store

[Download the test host](https://github.com/mehedi8603651/flutter-mini-program-platform/releases/tag/pocket-store-v0.1.0-test.1) · [Live store](https://mehedi8603651.github.io/flutter-mini-program-platform/) · [Catalog](https://mehedi8603651.github.io/flutter-mini-program-platform/catalog.json)

## Test on a phone

Use the arm64-v8a APK for most modern phones. Select armeabi-v7a for a 32-bit ARM device and x86_64 for a matching emulator. Compare the SHA-256 digest with the release checksums. These are test builds with test keys. A new signing key requires uninstalling the old test build and losing local app data.

1. Launch online. Try Pocket Market → Trail pack → Add to bag → View bag → Review order → Place demo order. Check that the receipt returns to an empty cart. Nothing is charged or sent.
2. Save a program and inspect Recent. In Settings enable Developer mode. Open a program and tap the speedometer for SDK launch and recent frame timings in milliseconds. These are diagnostic samples, not a benchmark or process memory measurement.
3. Test the Gallery controls, animations, forms, native actions and cache. Clipboard is write-only. Location is approximate and foreground only. Only the gallery has native grants. Deny permissions to test device-specific failure handling. Math Studio uses the optional KaTeX renderer. Performance Lab has 40 routes.
4. Reopen a previously loaded program without connectivity. The saved catalog survives restarts. Only previously fetched content permitted by its manifest and host cache policy can work offline. Network images may still require connectivity. Reload from network resets the live screen.

## Rebuild and publish

Use Flutter 3.47.1 with Android tooling and Java 17. The Android app has its own package ID, dev.miniprogram.pocket_store. The bundled mp_only_host and its AI fixtures are independent.

From the repository root run the following in PowerShell.

```powershell
Push-Location packages/mini_program_tooling
dart pub get
Pop-Location
dart --packages=packages/mini_program_tooling/.dart_tool/package_config.json packages/mini_program_tooling/tool/playground.dart .dart_tool/store
Push-Location hosts/pocket_store
flutter pub get
dart analyze
flutter test --dart-define=STORE_ROOT=../../.dart_tool/store
flutter build apk --release --split-per-abi
Pop-Location
```

The Pages workflow restores the pocket-artifacts branch before building. Change the program manifest version before changing published screen bytes. Keep app IDs stable. Include only public assets. The builder refuses a version conflict, checks the latest pointer and verifies the checksums. The SDK test validates every current screen and entry. The site contains only artifacts, artwork, catalog and the landing page.

To list another program, add its source under mini_programs and an entry in packages/mini_program_tooling/tool/playground.dart. Push to main. Pull down in Pocket Store after Pages succeeds. New versions use a new SDK cache scope. A catalog edit cannot enable a new native feature. New host providers or SDK changes require another APK.

Run the Android test pre-release workflow manually with a fresh tag such as pocket-store-v0.1.0-test.2. GitHub-hosted runners use ephemeral test keys. Keep any permanent release key outside the repository. The initial release was built locally.

For a dedicated test device with the APK installed, run `maestro --device <serial> test hosts/pocket_store/.maestro/market.yaml`. The flow depends on the live catalog. For forks update both site and release URLs before publishing.
