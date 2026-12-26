import SwiftUI

struct PeopleView: View {
    @EnvironmentObject private var store: ReceiptStore

    private var availableRecents: [String] {
        let existing = Set(store.namedPeople.map { $0.trimmedName.lowercased() })
        return store.recentPeopleNames.filter { !existing.contains($0.lowercased()) }
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    StepProgressBar(currentStep: 1)

                    ScreenHeader(
                        title: "Who's splitting?",
                        subtitle: "Name the receipt, pick your currency, and add everyone at the table."
                    )

                    // Receipt details card
                    VStack(spacing: 14) {
                        HStack(spacing: 10) {
                            Image(systemName: "storefront.fill")
                                .font(.system(size: 15))
                                .foregroundColor(Theme.accent)
                            TextField("Merchant or occasion (optional)", text: $store.title)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(Theme.text)
                                .textInputAutocapitalization(.words)
                        }

                        Divider().background(Theme.line)

                        HStack {
                            Label("Currency", systemImage: "globe")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(Theme.muted)
                            Spacer()
                            Menu {
                                ForEach(CurrencyOption.supported) { option in
                                    Button {
                                        Haptics.tap()
                                        store.currencyCode = option.code
                                    } label: {
                                        HStack {
                                            Text("\(option.code) · \(option.name)")
                                            if option.code == store.currencyCode {
                                                Image(systemName: "checkmark")
                                            }
                                        }
                                    }
                                }
                            } label: {
                                HStack(spacing: 6) {
                                    Text(store.currencyCode)
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(Theme.accent)
                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundColor(Theme.muted)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(Theme.surface))
                                .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
                            }
                        }
                    }
                    .cardStyle()

                    // Quick-add recent people
                    if !availableRecents.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("QUICK ADD RECENT")
                                .font(.system(size: 11, weight: .bold))
                                .tracking(1.1)
                                .foregroundColor(Theme.muted)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(availableRecents, id: \.self) { name in
                                        Button {
                                            Haptics.tap()
                                            store.addRecentPerson(name)
                                        } label: {
                                            HStack(spacing: 6) {
                                                Image(systemName: "plus")
                                                    .font(.system(size: 11, weight: .bold))
                                                    .foregroundColor(Theme.accent)
                                                Text(name)
                                                    .font(.system(size: 13, weight: .semibold))
                                                    .foregroundColor(Theme.text)
                                            }
                                            .padding(.horizontal, 12)
                                            .frame(height: 34)
                                            .background(Capsule().fill(Theme.card))
                                            .overlay(Capsule().stroke(Theme.lineStrong, lineWidth: 1))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }

                    // People list
                    VStack(spacing: 10) {
                        ForEach($store.people) { $person in
                            PersonRow(
                                person: $person,
                                isPayer: store.payerID == person.id,
                                canDelete: store.people.count > 1,
                                onTogglePayer: {
                                    Haptics.tap()
                                    if store.payerID == person.id {
                                        store.payerID = nil
                                    } else if !person.trimmedName.isEmpty {
                                        store.payerID = person.id
                                    }
                                },
                                onDelete: {
                                    Haptics.tap()
                                    store.removePerson(person)
                                }
                            )
                        }

                        Button {
                            Haptics.tap()
                            store.addPerson()
                        } label: {
                            Label("Add person", systemImage: "plus")
                        }
                        .buttonStyle(DashedButtonStyle())
                    }

                    if !store.namedPeople.isEmpty {
                        HStack(spacing: 8) {
                            Image(systemName: "creditcard.fill")
                                .font(.system(size: 12))
                                .foregroundColor(Theme.gold)
                            Text("Tap the card icon next to a name to mark who paid the bill.")
                                .font(.system(size: 13))
                                .foregroundColor(Theme.muted)
                        }
                        .padding(.horizontal, 4)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .navigationTitle("Step 1 of 3")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.background, for: .navigationBar)
        .safeAreaInset(edge: .bottom) {
            Button {
                Haptics.medium()
                store.path.append(.items)
            } label: {
                Text("Continue to items")
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(store.namedPeople.isEmpty)
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 12)
            .background(Theme.background)
        }
        .keyboardDoneButton()
    }
}

private struct PersonRow: View {
    @Binding var person: Person
    let isPayer: Bool
    let canDelete: Bool
    let onTogglePayer: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Avatar(person: person, size: 40)

            TextField("Name", text: $person.name)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled(true)
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(Theme.text)

            if !person.trimmedName.isEmpty {
                Button(action: onTogglePayer) {
                    HStack(spacing: 4) {
                        Image(systemName: isPayer ? "creditcard.fill" : "creditcard")
                            .font(.system(size: 12, weight: .semibold))
                        if isPayer {
                            Text("Paid")
                                .font(.system(size: 11, weight: .bold))
                        }
                    }
                    .foregroundColor(isPayer ? Theme.onAccent : Theme.muted)
                    .padding(.horizontal, isPayer ? 10 : 8)
                    .frame(height: 30)
                    .background(Capsule().fill(isPayer ? Theme.gold : Theme.surface))
                    .overlay(Capsule().stroke(isPayer ? Theme.gold : Theme.line, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isPayer ? "Bill payer" : "Mark as bill payer")
            }

            if canDelete {
                Button(action: onDelete) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundColor(Theme.subtle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Remove person")
            }
        }
        .padding(.leading, 10)
        .padding(.trailing, 12)
        .frame(height: 62)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(isPayer ? Theme.gold.opacity(0.6) : Theme.line, lineWidth: 1)
        )
    }
}
