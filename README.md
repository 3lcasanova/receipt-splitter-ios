# SplitEase Receipts 2.0.0 (iOS)

Native SwiftUI receipt splitting app by **CasΔηoשα · TransCasa** — 100% on-device, zero accounts, zero cloud uploads.

## What's New in 2.0.0

- **Home Hub & Saved Receipt History**: Automatically saves completed splits on-device with search by merchant or person, settlement status badges, duplicate, edit, and delete.
- **Import Receipt Photos (`PhotosPicker`)**: Scan with Apple VisionKit's document camera or import any receipt screenshot/photo from your photo library.
- **Vision OCR Engine 2.0**: Detects merchant names, multi-tax lines (GST + QST, TPS + TVQ, HST, VAT, Sales Tax), quantities (`2x`, `3x`), discounts, and service fees — plus a **View Receipt** preview sheet during editing.
- **Multi-Currency & Payer Tracking**: Switch currencies (`USD`, `CAD`, `EUR`, `GBP`, `MXN`, `JPY`, `CHF`, `AUD`, `HTG`, `DOP`), quick-add recent friends, and mark who paid the bill upfront.
- **Precision Splitting**: Toggle **By Item** or **Split Evenly**, set custom share ratios per person, choose tax by `$` or `%` with quick presets, choose pre-tax or post-tax tip calculation (`0%`–`25%` + custom), and split tax/tip proportionally or equally with penny-exact largest-remainder rounding.
- **Interactive Settlement & Multi-Format Export**: Expand any person's card for their itemized breakdown, mark people as paid, copy/send individual shares, or export as **Formatted Text**, a **Visual Receipt Card (PNG)**, or a **Printable PDF Report**.
- **About SplitEase Receipts**: Dedicated About sheet crediting `CasΔηoשα · TransCasa` with support links and Apple framework attributions.

## Build

Install [XcodeGen](https://github.com/yonaskolb/XcodeGen), then run:

```bash
xcodegen generate
open ReceiptSplitter.xcodeproj
```

## Release (Codemagic)

Pushes to `main` run the `ios-release` workflow in `codemagic.yaml` on `mac_mini_m2`. It regenerates `ReceiptSplitter.xcodeproj` via XcodeGen, bumps the build number from TestFlight (`6847392453`), signs with `TransCasa ASC` (`com.casanova.receiptsplitter`), archives, and uploads to TestFlight.
