import SwiftUI
import UIKit

struct TotalsView: View {
    @EnvironmentObject private var store: ReceiptStore
    @State private var showShare = false

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Bill total")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(Theme.heroText)
                        Text(store.money(store.total))
                            .font(.system(size: 52, weight: .heavy))
                            .foregroundColor(Theme.text)
                            .minimumScaleFactor(0.6)
                            .lineLimit(1)
                        HStack(spacing: 16) {
                            Text("Subtotal \(store.money(store.subtotal))")
                            Text("Tax \(store.money(store.taxAmount))")
                            Text("Tip \(store.money(store.tipAmount))")
                        }
                        .font(.system(size: 13))
                        .foregroundColor(Theme.heroText)
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .fill(LinearGradient(
                                colors: [Theme.heroTop, Theme.heroBottom],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .stroke(Theme.heroLine, lineWidth: 1)
                    )

                    Text("EACH PERSON OWES")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Theme.muted)
                        .padding(.top, 26)
                        .padding(.bottom, 12)

                    VStack(spacing: 12) {
                        ForEach(store.namedPeople) { person in
                            PersonTotalCard(person: person)
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("Step 3 of 3")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.background, for: .navigationBar)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 12) {
                Button {
                    showShare = true
                } label: {
                    Label("Share summary", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(PrimaryButtonStyle())

                Button {
                    store.reset()
                } label: {
                    Text("Start a new receipt")
                }
                .buttonStyle(SecondaryButtonStyle())
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 12)
            .background(Theme.background)
        }
        .sheet(isPresented: $showShare) {
            ShareSheet(items: [store.summaryText])
        }
    }
}

private struct PersonTotalCard: View {
    @EnvironmentObject private var store: ReceiptStore
    let person: Person

    private var amount: Double { store.owed(by: person) }

    private var fraction: CGFloat {
        guard store.total > 0 else { return 0 }
        return CGFloat(min(max(amount / store.total, 0), 1))
    }

    var body: some View {
        let color = Theme.palette[person.colorIndex % Theme.palette.count]
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                Avatar(person: person, size: 40)
                Text(person.trimmedName)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(Theme.text)
                    .lineLimit(1)
                Spacer()
                Text(store.money(amount))
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundColor(Theme.text)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(hex: 0x0D0F12))
                    Capsule().fill(color).frame(width: geometry.size.width * fraction)
                }
            }
            .frame(height: 6)
        }
        .cardStyle()
        .accessibilityElement(children: .combine)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
