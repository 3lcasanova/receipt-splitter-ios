# Receipt Splitter for iOS

Native SwiftUI app for splitting receipts without accounts, extensions, APIs, or paid services.

## Build

Install XcodeGen, then run:

```bash
xcodegen generate
open ReceiptSplitter.xcodeproj
```

The app supports iOS 16+, item assignment, shared items, tax, tip, per-person totals, reset, and sharing the summary.

## Release (Codemagic)

Pushes to `main` run the `ios-release` workflow in `codemagic.yaml` on a macOS (`mac_mini_m2`) instance. It cleans the build folder, bumps the build number from TestFlight, signs with the `TransCasa ASC` integration, archives the IPA and uploads it to TestFlight. Set `APP_STORE_APPLE_ID` in `codemagic.yaml` to your app's numeric Apple ID first.
