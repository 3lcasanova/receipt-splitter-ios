import SwiftUI

struct ItemsView: View {
    @EnvironmentObject private var store: ReceiptStore
    @State private var showScannedImage = false
    @State private var showExtras = false

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    StepProgressBar(currentStep: 2)

                    HStack(alignment: .top) {
                        ScreenHeader(
                            title: "What was ordered?",
                            subtitle: store.splitMode == .itemized
                                ? "Tap names to assign. Leave on Everyone to share."
                                : "Every item, tax, and tip will be split evenly."
                        )

                        if store.scannedImage != nil {
                            Button {
                                Haptics.tap()
                                showScannedImage = true
                            } label: {
                                VStack(spacing: 4) {
                                    Image(systemName: "doc.viewfinder")
                                        .font(.system(size: 16, weight: .semibold))
                                    Text("Receipt")
                                        .font(.system(size: 10, weight: .bold))
                                }
                                .foregroundColor(Theme.accent)
                                .frame(width: 56, height: 52)
                                .background(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(Theme.card)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(Theme.accent.opacity(0.35), lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Split Mode Toggle
                    HStack(spacing: 4) {
                        ForEach(BillSplitMode.allCases) { mode in
                            Button {
                                Haptics.tap()
                                store.splitMode = mode
                            } label: {
                                Text(mode.label)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(store.splitMode == mode ? Theme.onAccent : Theme.muted)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 38)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(store.splitMode == mode ? Theme.accent : Color.clear)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(4)
                    .background(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .fill(Theme.card)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .stroke(Theme.line, lineWidth: 1)
                    )

                    VStack(spacing: 12) {
                        ForEach($store.items) { $item in
                            ItemCard(
                                item: $item,
                                people: store.namedPeople,
                                isEqualMode: store.splitMode == .equal,
                                onDelete: {
                                    Haptics.tap()
                                    store.removeItem(item)
                                }
                            )
                        }

                        Button {
                            Haptics.tap()
                            store.addItem()
                        } label: {
                            Label("Add item", systemImage: "plus")
                        }
                        .buttonStyle(DashedButtonStyle())

                        TaxCard()
                        TipCard()
                        AdjustmentsCard(isExpanded: $showExtras)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .navigationTitle("Step 2 of 3")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.background, for: .navigationBar)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Estimated total")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(Theme.muted)
                        Text("Subtotal \(store.money(store.subtotal))")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.subtle)
                            .monospacedDigit()
                    }
                    Spacer()
                    Text(store.money(store.total))
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(Theme.text)
                }
                Button {
                    Haptics.medium()
                    store.saveCurrentToHistoryIfMeaningful()
                    store.path.append(.totals)
                } label: {
                    Text("See who owes what")
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(store.subtotal <= 0)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 12)
            .background(Theme.background)
        }
        .sheet(isPresented: $showScannedImage) {
            if let image = store.scannedImage {
                ScannedReceiptSheet(image: image)
            }
        }
        .keyboardDoneButton()
    }
}

// MARK: - Item Card

private struct ItemCard: View {
    @Binding var item: LineItem
    let people: [Person]
    let isEqualMode: Bool
    let onDelete: () -> Void

    @State private var showWeights = false

    private var effectiveAssigned: Set<UUID> {
        item.assigned.intersection(Set(people.map { $0.id }))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                // Quantity pill
                Menu {
                    ForEach(1...12, id: \.self) { qty in
                        Button("\(qty)x") {
                            Haptics.tap()
                            item.quantity = qty
                        }
                    }
                } label: {
                    Text("\(item.quantity)x")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(item.quantity > 1 ? Theme.onAccent : Theme.muted)
                        .padding(.horizontal, 8)
                        .frame(height: 28)
                        .background(Capsule().fill(item.quantity > 1 ? Theme.gold : Theme.surface))
                        .overlay(Capsule().stroke(item.quantity > 1 ? Theme.gold : Theme.line, lineWidth: 1))
                }

                TextField("Item name", text: $item.name)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(Theme.text)

                TextField("0.00", text: $item.price)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(Theme.accent)
                    .frame(width: 82)

                Button(action: onDelete) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 19))
                        .foregroundColor(Theme.subtle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Remove item")
            }

            if !isEqualMode {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        AssignChip(
                            title: "Everyone",
                            color: Theme.accent,
                            selected: effectiveAssigned.isEmpty
                        ) {
                            Haptics.tap()
                            item.assigned = []
                            item.shares = [:]
                            showWeights = false
                        }
                        ForEach(people) { person in
                            let selected = effectiveAssigned.contains(person.id)
                            let weight = item.weight(for: person.id)
                            let chipTitle = (selected && weight > 1)
                                ? "\(person.trimmedName) ×\(weight)"
                                : person.trimmedName
                            AssignChip(
                                title: chipTitle,
                                color: Theme.palette[person.colorIndex % Theme.palette.count],
                                selected: selected
                            ) {
                                Haptics.tap()
                                toggle(person)
                            }
                        }
                    }
                }

                if effectiveAssigned.count > 1 {
                    Button {
                        Haptics.tap()
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showWeights.toggle()
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "slider.horizontal.3")
                                .font(.system(size: 11, weight: .semibold))
                            Text(showWeights ? "Hide custom shares" : "Custom share ratio")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundColor(Theme.muted)
                    }
                    .buttonStyle(.plain)

                    if showWeights {
                        VStack(spacing: 8) {
                            ForEach(people.filter { effectiveAssigned.contains($0.id) }) { person in
                                HStack {
                                    Text(person.trimmedName)
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(Theme.text)
                                    Spacer()
                                    HStack(spacing: 12) {
                                        Button {
                                            let current = item.weight(for: person.id)
                                            if current > 1 {
                                                item.shares[person.id] = current - 1
                                            }
                                        } label: {
                                            Image(systemName: "minus.circle.fill")
                                                .foregroundColor(Theme.muted)
                                        }
                                        .buttonStyle(.plain)

                                        Text("\(item.weight(for: person.id))")
                                            .font(.system(size: 14, weight: .bold, design: .rounded))
                                            .monospacedDigit()
                                            .foregroundColor(Theme.accent)
                                            .frame(minWidth: 18)

                                        Button {
                                            let current = item.weight(for: person.id)
                                            if current < 10 {
                                                item.shares[person.id] = current + 1
                                            }
                                        } label: {
                                            Image(systemName: "plus.circle.fill")
                                                .foregroundColor(Theme.accent)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(Theme.surface)
                                )
                            }
                        }
                    }
                }
            }
        }
        .cardStyle(padding: 14, radius: 16)
    }

    private func toggle(_ person: Person) {
        var current = effectiveAssigned
        if current.contains(person.id) {
            current.remove(person.id)
            item.shares.removeValue(forKey: person.id)
        } else {
            current.insert(person.id)
        }
        item.assigned = current
    }
}

private struct AssignChip: View {
    let title: String
    let color: Color
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(selected ? Theme.onAccent : Theme.text)
                .padding(.horizontal, 13)
                .frame(height: 34)
                .background(Capsule().fill(selected ? color : Theme.surface))
                .overlay(Capsule().stroke(selected ? color : Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

// MARK: - Tax Card

private struct TaxCard: View {
    @EnvironmentObject private var store: ReceiptStore
    private let quickRates = ["5", "8.875", "13", "14.975"]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Tax")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(Theme.text)
                Spacer()
                Text(store.money(store.taxAmount))
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(Theme.accent)
            }

            HStack(spacing: 8) {
                // Amount vs Percent toggle
                HStack(spacing: 2) {
                    ForEach(TaxInputMode.allCases) { mode in
                        Button {
                            Haptics.tap()
                            store.taxMode = mode
                        } label: {
                            Text(mode.label)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(store.taxMode == mode ? Theme.text : Theme.muted)
                                .padding(.horizontal, 10)
                                .frame(height: 32)
                                .background(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .fill(store.taxMode == mode ? Theme.cardElevated : Color.clear)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(3)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.surface))

                Spacer()

                if store.taxMode == .amount {
                    TextField("0.00", text: $store.tax)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(Theme.text)
                        .frame(width: 100)
                } else {
                    HStack(spacing: 4) {
                        TextField("0", text: $store.taxPercent)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundColor(Theme.text)
                            .frame(width: 72)
                        Text("%")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(Theme.muted)
                    }
                }
            }

            if store.taxMode == .percent {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(quickRates, id: \.self) { rate in
                            Button {
                                Haptics.tap()
                                store.taxPercent = rate
                            } label: {
                                Text("\(rate)%")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(store.taxPercent == rate ? Theme.onAccent : Theme.muted)
                                    .padding(.horizontal, 10)
                                    .frame(height: 28)
                                    .background(Capsule().fill(store.taxPercent == rate ? Theme.accent : Theme.surface))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            HStack {
                Text("Split tax")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Theme.muted)
                Spacer()
                Picker("Split tax", selection: $store.taxDistribution) {
                    ForEach(SplitDistribution.allCases) { dist in
                        Text(dist.label).tag(dist)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 190)
            }
        }
        .cardStyle()
    }
}

// MARK: - Tip Card

private struct TipCard: View {
    @EnvironmentObject private var store: ReceiptStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Tip")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(Theme.text)
                Spacer()
                Text(store.money(store.tipAmount))
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(Theme.accent)
            }

            HStack(spacing: 4) {
                ForEach(TipChoice.allCases) { choice in
                    Button {
                        Haptics.tap()
                        store.tip = choice
                    } label: {
                        Text(choice.label)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(store.tip == choice ? Theme.onAccent : Theme.muted)
                            .frame(maxWidth: .infinity)
                            .frame(height: 36)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(store.tip == choice ? Theme.accent : Color.clear)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(store.tip == choice ? .isSelected : [])
                }
            }
            .padding(4)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous).fill(Theme.surface)
            )

            if store.tip == .custom {
                HStack {
                    Text("Custom tip amount")
                        .font(.system(size: 14))
                        .foregroundColor(Theme.muted)
                    Spacer()
                    TextField("0.00", text: $store.customTip)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(Theme.text)
                        .frame(width: 110)
                }
            } else if store.tip != .noTip {
                HStack {
                    Text("Calculate tip on")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Theme.muted)
                    Spacer()
                    Picker("Tip base", selection: $store.tipBase) {
                        ForEach(TipCalculationBase.allCases) { base in
                            Text(base.label).tag(base)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 190)
                }
            }

            HStack {
                Text("Split tip")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Theme.muted)
                Spacer()
                Picker("Split tip", selection: $store.tipDistribution) {
                    ForEach(SplitDistribution.allCases) { dist in
                        Text(dist.label).tag(dist)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 190)
            }
        }
        .cardStyle()
    }
}

// MARK: - Discount & Service Fee Card

private struct AdjustmentsCard: View {
    @EnvironmentObject private var store: ReceiptStore
    @Binding var isExpanded: Bool

    private var hasValues: Bool {
        store.discountAmount > 0 || store.serviceFeeAmount > 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                Haptics.tap()
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack {
                    Label("Discounts & Service Fees", systemImage: "tag.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Theme.text)
                    Spacer()
                    if hasValues {
                        Circle()
                            .fill(Theme.gold)
                            .frame(width: 7, height: 7)
                    }
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(Theme.muted)
                }
            }
            .buttonStyle(.plain)

            if isExpanded || hasValues {
                Divider().background(Theme.line)

                HStack {
                    Text("Discount / Coupon")
                        .font(.system(size: 14))
                        .foregroundColor(Theme.muted)
                    Spacer()
                    Text("-")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(Theme.accent)
                    TextField("0.00", text: $store.discount)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(Theme.accent)
                        .frame(width: 96)
                }

                HStack {
                    Text("Service / Delivery Fee")
                        .font(.system(size: 14))
                        .foregroundColor(Theme.muted)
                    Spacer()
                    TextField("0.00", text: $store.serviceFee)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(Theme.text)
                        .frame(width: 96)
                }
            }
        }
        .cardStyle()
    }
}

// MARK: - Scanned Receipt Preview Sheet

private struct ScannedReceiptSheet: View {
    let image: UIImage
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()
                ScrollView([.vertical, .horizontal]) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .padding(16)
                }
            }
            .navigationTitle("Scanned Receipt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
