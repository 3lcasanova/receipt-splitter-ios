import SwiftUI
import VisionKit

struct StartView: View {
    @EnvironmentObject private var store: ReceiptStore
    @State private var showScanner = false
    @State private var isReading = false
    @State private var alertMessage: String?

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                Spacer(minLength: 24)

                ZStack {
                    RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.accent)
                    Image(systemName: "doc.text.fill")
                        .font(.system(size: 30, weight: .semibold))
                        .foregroundColor(Theme.onAccent)
                }
                .frame(width: 64, height: 64)
                .accessibilityHidden(true)

                Text("Split every\nbill, fairly.")
                    .font(.system(size: 44, weight: .heavy))
                    .foregroundColor(Theme.text)
                    .padding(.top, 28)

                Text("Scan a receipt, pick who had what, and see exactly what each person owes.")
                    .font(.system(size: 17))
                    .foregroundColor(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 16)

                Spacer()

                VStack(spacing: 12) {
                    Button {
                        startScan()
                    } label: {
                        Label("Scan a receipt", systemImage: "camera.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle())

                    Button {
                        store.path.append(.people)
                    } label: {
                        Text("Enter items manually")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }

                Text("No account. Nothing leaves your phone.")
                    .font(.system(size: 13))
                    .foregroundColor(Theme.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 22)

                Text("Created by 𝐂𝓪sΔηⓞשα")
                    .font(.system(size: 12))
                    .foregroundColor(Color(hex: 0x7D8591))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 6)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 20)

            if isReading {
                ZStack {
                    Color.black.opacity(0.6).ignoresSafeArea()
                    VStack(spacing: 14) {
                        ProgressView().tint(Theme.accent)
                        Text("Reading receipt…")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(Theme.text)
                    }
                    .padding(28)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.card)
                    )
                }
            }
        }
        .navigationBarHidden(true)
        .fullScreenCover(isPresented: $showScanner) {
            DocumentScanner(
                onScan: { images in
                    showScanner = false
                    handle(images: images)
                },
                onCancel: {
                    showScanner = false
                }
            )
            .ignoresSafeArea()
        }
        .alert(
            "Receipt Splitter",
            isPresented: Binding(
                get: { alertMessage != nil },
                set: { if !$0 { alertMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(alertMessage ?? "")
        }
    }

    private func startScan() {
        if VNDocumentCameraViewController.isSupported {
            showScanner = true
        } else {
            alertMessage = "Scanning isn't available on this device. You can enter the items manually."
        }
    }

    private func handle(images: [UIImage]) {
        isReading = true
        ReceiptReader.read(images: images) { parsed in
            isReading = false
            if parsed.items.isEmpty {
                alertMessage = "I couldn't find any items on that receipt. Try again in better light, or enter the items manually."
                return
            }
            store.items = parsed.items
            store.tax = parsed.tax
            store.path.append(.people)
        }
    }
}
