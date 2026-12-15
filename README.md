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

Pushes to `main` run the `ios-release` workflow in `codemagic.yaml` on a macOS (`mac_mini_m2`) instance. It cleans the build folder, bumps the build number from TestFlight, signs with the `TransCasa ASC` integration, archives the IPA and uploads it to TestFlight.

## App flow

Start → (Scan receipt with the document camera, read on-device with Apple Vision) → Who's splitting → Items, tax and tip (15% / 18% / 20% / custom) → Each person's total → Share. Tax and tip are split in proportion to what each person ordered. No accounts, no network.
