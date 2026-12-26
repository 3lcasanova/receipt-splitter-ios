import PhotosUI
import SwiftUI
import VisionKit

struct StartView: View {
    @EnvironmentObject private var store: ReceiptStore
    @State private var showScanner = false
    @State private var showAbout = false
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var isReading = false
    @State private var alertMessage: String?
    @State private var searchText = ""

    private var filteredHistory: [ReceiptRecord] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return store.history }
        return store.history.filter { record in
            if record.displayTitle.lowercased().contains(query) { return true }
            return record.namedPeople.contains { $0.trimmedName.lowercased().contains(query) }
        }
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    headerBar

                    heroSection

                    actionDeck

                    historySection

                    privacyFooter
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
            .scrollDismissesKeyboard(.interactively)

            if isReading {
                ZStack {
                    Color.black.opacity(0.65).ignoresSafeArea()
                    VStack(spacing: 14) {
                        ProgressView()
                            .scaleEffect(1.15)
                            .tint(Theme.accent)
                        Text("Reading receipt on device…")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(Theme.text)
                    }
                    .padding(.horizontal, 28)
                    .padding(.vertical, 24)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Theme.cardElevated)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(Theme.lineStrong, lineWidth: 1)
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
        .sheet(isPresented: $showAbout) {
            AboutView()
        }
        .onChange(of: selectedPhotoItem) { newItem in
            guard let newItem else { return }
            isReading = true
            Task {
                defer {
                    Task { @MainActor in
                        selectedPhotoItem = nil
                    }
                }
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    await MainActor.run {
                        handle(images: [image])
                    }
                } else {
                    await MainActor.run {
                        isReading = false
                        alertMessage = "Couldn't load that photo. Try another receipt image or enter items manually."
                    }
                }
            }
        }
        .alert(
            "SplitEase Receipts",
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

    // MARK: - Subviews

    private var headerBar: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Theme.accent, Theme.accentDeep],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Image(systemName: "doc.text.viewfinder")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(Theme.onAccent)
            }
            .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 1) {
                Text("SplitEase")
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundColor(Theme.text)
                Text("RECEIPTS · 2.0")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.3)
                    .foregroundColor(Theme.accent)
            }

            Spacer()

            Button {
                Haptics.tap()
                showAbout = true
            } label: {
                Image(systemName: "info.circle")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(Theme.muted)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Theme.card))
                    .overlay(Circle().stroke(Theme.line, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("About SplitEase Receipts")
        }
    }

    private var heroSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Split every\nbill, fairly.")
                .font(.system(size: 40, weight: .heavy, design: .rounded))
                .foregroundColor(Theme.text)
                .lineSpacing(1)

            Text("Scan a receipt, import a photo, or enter items manually. Penny-exact math, zero cloud uploads.")
                .font(.system(size: 15))
                .foregroundColor(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 4)
    }

    private var actionDeck: some View {
        VStack(spacing: 12) {
            Button {
                Haptics.medium()
                startScan()
            } label: {
                Label("Scan a receipt", systemImage: "camera.viewfinder")
            }
            .buttonStyle(PrimaryButtonStyle())

            HStack(spacing: 10) {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    HStack(spacing: 8) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(Theme.accent)
                        Text("Import photo")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(Theme.text)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Theme.card)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Theme.lineStrong, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)

                Button {
                    Haptics.tap()
                    store.startFresh(keepPath: true)
                    store.path.append(.people)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(Theme.gold)
                        Text("Manual split")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(Theme.text)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Theme.card)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Theme.lineStrong, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("RECENT RECEIPTS")
                    .font(.system(size: 12, weight: .bold))
                    .tracking(1.1)
                    .foregroundColor(Theme.muted)
                Spacer()
                if !store.history.isEmpty {
                    Text("\(store.history.count) saved")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Theme.subtle)
                }
            }

            if store.history.count > 2 {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 14))
                        .foregroundColor(Theme.muted)
                    TextField("Search merchant or person", text: $searchText)
                        .font(.system(size: 15))
                        .foregroundColor(Theme.text)
                        .autocorrectionDisabled(true)
                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(Theme.muted)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .frame(height: 44)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Theme.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Theme.line, lineWidth: 1)
                )
            }

            if store.history.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "tray")
                        .font(.system(size: 24, weight: .medium))
                        .foregroundColor(Theme.subtle)
                    Text("No saved receipts yet")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Theme.text)
                    Text("Completed splits save automatically on your device so you can revisit breakdowns or track who paid.")
                        .font(.system(size: 13))
                        .foregroundColor(Theme.muted)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
                .padding(.horizontal, 16)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Theme.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Theme.line, lineWidth: 1)
                )
            } else if filteredHistory.isEmpty {
                Text("No receipts match \"\(searchText)\".")
                    .font(.system(size: 14))
                    .foregroundColor(Theme.muted)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 18)
            } else {
                VStack(spacing: 10) {
                    ForEach(filteredHistory) { record in
                        HistoryReceiptRow(record: record) {
                            Haptics.tap()
                            store.loadRecord(record, goTo: .totals)
                        } onEdit: {
                            Haptics.tap()
                            store.loadRecord(record, goTo: .items)
                        } onDuplicate: {
                            Haptics.tap()
                            store.duplicateRecord(record)
                        } onDelete: {
                            Haptics.medium()
                            store.deleteRecord(record)
                        }
                    }
                }
            }
        }
        .padding(.top, 4)
    }

    private var privacyFooter: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 11))
                    .foregroundColor(Theme.accent)
                Text("100% On-Device · No account · Nothing leaves your phone")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Theme.muted)
            }
            Text("Created by CasΔηoשα · TransCasa")
                .font(.system(size: 12))
                .foregroundColor(Theme.subtle)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
    }

    // MARK: - Actions

    private func startScan() {
        if VNDocumentCameraViewController.isSupported {
            showScanner = true
        } else {
            alertMessage = "Document scanning isn't available on this device. You can import a receipt photo or enter items manually."
        }
    }

    private func handle(images: [UIImage]) {
        isReading = true
        ReceiptReader.read(images: images) { parsed in
            isReading = false
            if parsed.items.isEmpty {
                alertMessage = "Couldn't detect line items on that receipt. Try better lighting, or enter items manually."
                return
            }
            Haptics.success()
            store.startFresh(keepPath: true)
            store.title = parsed.merchantName
            store.items = parsed.items
            store.taxMode = .amount
            store.tax = parsed.tax
            store.discount = parsed.discount
            store.serviceFee = parsed.serviceFee
            store.scannedImage = images.first
            store.path.append(.people)
        }
    }
}

private struct HistoryReceiptRow: View {
    let record: ReceiptRecord
    let onOpen: () -> Void
    let onEdit: () -> Void
    let onDuplicate: () -> Void
    let onDelete: () -> Void

    private var recordTotal: Double {
        ReceiptStore.total(for: record)
    }

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(record.displayTitle)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(Theme.text)
                            .lineLimit(1)
                        Text("\(record.date.formatted(date: .abbreviated, time: .omitted)) · \(record.namedPeople.count) people · \(record.items.count) items")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.muted)
                            .lineLimit(1)
                    }

                    Spacer()

                    Text(ReceiptStore.money(recordTotal, currencyCode: record.currencyCode))
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(Theme.text)
                }

                HStack(spacing: 8) {
                    // Compact avatar stack
                    HStack(spacing: -6) {
                        ForEach(record.namedPeople.prefix(5)) { person in
                            Avatar(person: person, size: 22)
                                .overlay(Circle().stroke(Theme.card, lineWidth: 1.5))
                        }
                    }

                    Spacer()

                    if record.isFullySettled {
                        Label("Settled", systemImage: "checkmark.circle.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Theme.accent)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Theme.accent.opacity(0.14)))
                    } else if record.settledCount > 0 {
                        Text("\(record.settledCount)/\(record.namedPeople.count) paid")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Theme.gold)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Theme.gold.opacity(0.14)))
                    } else {
                        Text("Open")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(Theme.muted)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Theme.surface))
                    }
                }
            }
            .cardStyle(padding: 14, radius: 16)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(action: onOpen) {
                Label("View totals", systemImage: "chart.bar.doc.horizontal")
            }
            Button(action: onEdit) {
                Label("Edit items", systemImage: "pencil")
            }
            Button(action: onDuplicate) {
                Label("Duplicate split", systemImage: "doc.on.doc")
            }
            Divider()
            Button(role: .destructive, action: onDelete) {
                Label("Delete receipt", systemImage: "trash")
            }
        }
    }
}
