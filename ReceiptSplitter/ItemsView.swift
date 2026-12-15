import SwiftUI

struct ItemsView: View {
    @EnvironmentObject private var store: ReceiptStore

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    ScreenHeader(
                        title: "What was ordered?",
                        subtitle: "Tap a name to assign. Leave it on Everyone to share."
                    )

                    VStack(spacing: 12) {
                        ForEach($store.items) { $item in
                            ItemCard(
                                item: $item,
                                people: store.namedPeople,
                                onDelete: { store.removeItem(item) }
                            )
                        }

                        Button {
                            store.addItem()
                        } label: {
                            Label("Add item", systemImage: "plus")
                        }
                        .buttonStyle(DashedButtonStyle())

                        TaxCard()
                        TipCard()
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .navigationTitle("Step 2 of 3")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.background, for: .navigationBar)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 12) {
                HStack {
                    Text("Subtotal")
                        .font(.system(size: 15))
                        .foregroundColor(Theme.muted)
                    Spacer()
                    Text(store.money(store.subtotal))
                        .font(.system(size: 22, weight: .heavy))
                        .foregroundColor(Theme.text)
                }
                Button {
                    store.path.append(.totals)
                } label: {
                    Text("See who owes what")
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(store.subtotal <= 0)
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 12)
            .background(Theme.background)
        }
        .keyboardDoneButton()
    }
}

private struct ItemCard: View {
    @Binding var item: LineItem
    let people: [Person]
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                TextField("Item name", text: $item.name)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(Theme.text)

                TextField("0.00", text: $item.price)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(Theme.accent)
                    .frame(width: 88)

                Button(action: onDelete) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundColor(Theme.muted)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Remove item")
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    AssignChip(
                        title: "Everyone",
                        color: Theme.accent,
                        selected: effectiveAssigned.isEmpty
                    ) {
                        item.assigned = []
                    }
                    ForEach(people) { person in
                        AssignChip(
                            title: person.trimmedName,
                            color: Theme.palette[person.colorIndex % Theme.palette.count],
                            selected: effectiveAssigned.contains(person.id)
                        ) {
                            toggle(person)
                        }
                    }
                }
            }
        }
        .cardStyle()
    }

    /// Only people who still exist count as assigned.
    private var effectiveAssigned: Set<UUID> {
        item.assigned.intersection(Set(people.map { $0.id }))
    }

    private func toggle(_ person: Person) {
        var current = effectiveAssigned
        if current.contains(person.id) {
            current.remove(person.id)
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
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(selected ? Theme.onAccent : Theme.text)
                .padding(.horizontal, 14)
                .frame(height: 36)
                .background(Capsule().fill(selected ? color : Color(hex: 0x0D0F12)))
                .overlay(Capsule().stroke(selected ? color : Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

private struct TaxCard: View {
    @EnvironmentObject private var store: ReceiptStore

    var body: some View {
        HStack {
            Text("Tax")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(Theme.text)
            Spacer()
            TextField("0.00", text: $store.tax)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(Theme.text)
                .frame(width: 120)
        }
        .cardStyle()
    }
}

private struct TipCard: View {
    @EnvironmentObject private var store: ReceiptStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Tip")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(Theme.text)
                Spacer()
                Text(store.money(store.tipAmount))
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(Theme.muted)
            }

            HStack(spacing: 4) {
                ForEach(TipChoice.allCases) { choice in
                    Button {
                        store.tip = choice
                    } label: {
                        Text(choice.label)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(store.tip == choice ? Theme.text : Theme.muted)
                            .frame(maxWidth: .infinity)
                            .frame(height: 38)
                            .background(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(store.tip == choice ? Color(hex: 0x2A3039) : Color.clear)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(store.tip == choice ? .isSelected : [])
                }
            }
            .padding(4)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color(hex: 0x0D0F12))
            )

            if store.tip == .custom {
                HStack {
                    Text("Tip amount")
                        .font(.system(size: 15))
                        .foregroundColor(Theme.muted)
                    Spacer()
                    TextField("0.00", text: $store.customTip)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(Theme.text)
                        .frame(width: 120)
                }
            }
        }
        .cardStyle()
    }
}
