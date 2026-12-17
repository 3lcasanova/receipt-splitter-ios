import SwiftUI

struct PeopleView: View {
    @EnvironmentObject private var store: ReceiptStore

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    ScreenHeader(
                        title: "Who's splitting?",
                        subtitle: "Add everyone at the table by name."
                    )

                    VStack(spacing: 12) {
                        ForEach($store.people) { $person in
                            PersonRow(
                                person: $person,
                                canDelete: store.people.count > 1,
                                onDelete: { store.removePerson(person) }
                            )
                        }

                        Button {
                            store.addPerson()
                        } label: {
                            Label("Add person", systemImage: "plus")
                        }
                        .buttonStyle(DashedButtonStyle())
                    }
                }
                .padding(.horizontal, 24)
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
                store.path.append(.items)
            } label: {
                Text("Continue")
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(store.namedPeople.isEmpty)
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 12)
            .background(Theme.background)
        }
        .keyboardDoneButton()
    }
}

private struct PersonRow: View {
    @Binding var person: Person
    let canDelete: Bool
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            Avatar(person: person)

            TextField("Name", text: $person.name)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled(true)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(Theme.text)

            if canDelete {
                Button(action: onDelete) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(Theme.muted)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Remove person")
            }
        }
        .padding(.leading, 10)
        .padding(.trailing, 14)
        .frame(height: 64)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.line, lineWidth: 1)
        )
    }
}
