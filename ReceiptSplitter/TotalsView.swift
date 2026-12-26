import SwiftUI
import UIKit

struct TotalsView: View {
    @EnvironmentObject private var store: ReceiptStore
    @State private var shareItems: [Any]? = nil
    @State private var showAbout = false
    @State private var copiedBanner: String? = nil

    private var breakdowns: [PersonBreakdown] {
        store.breakdowns
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    StepProgressBar(currentStep: 3)

                    heroSummaryCard

                    settlementHeader

                    VStack(spacing: 12) {
                        ForEach(breakdowns) { breakdown in
                            PersonTotalCard(
                                breakdown: breakdown,
                                isPayer: breakdown.person.id == store.payerID,
                                payerName: store.payer?.trimmedName,
                                onTogglePaid: {
                                    Haptics.medium()
                                    store.togglePaid(for: breakdown.person.id)
                                },
                                onCopyIndividual: {
                                    Haptics.success()
                                    UIPasteboard.general.string = store.individualSummaryText(for: breakdown)
                                    showToast("Copied \(breakdown.person.trimmedName)'s breakdown")
                                },
                                onShareIndividual: {
                                    Haptics.tap()
                                    shareItems = [store.individualSummaryText(for: breakdown)]
                                }
                            )
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }

            if let message = copiedBanner {
                VStack {
                    Spacer()
                    Text(message)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(Theme.onAccent)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Theme.accent))
                        .shadow(color: Color.black.opacity(0.35), radius: 12, x: 0, y: 6)
                        .padding(.bottom, 140)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .navigationTitle("Step 3 of 3")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.background, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    showAbout = true
                } label: {
                    Image(systemName: "info.circle")
                        .foregroundColor(Theme.muted)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                Menu {
                    Button {
                        Haptics.tap()
                        shareItems = [store.summaryText]
                    } label: {
                        Label("Share Text Summary", systemImage: "text.alignleft")
                    }

                    Button {
                        Haptics.tap()
                        if let image = ReceiptExporter.renderSummaryImage(store: store, breakdowns: breakdowns) {
                            shareItems = [image]
                        }
                    } label: {
                        Label("Share Visual Receipt Card (PNG)", systemImage: "photo")
                    }

                    Button {
                        Haptics.tap()
                        if let pdfURL = ReceiptExporter.generatePDFReport(store: store, breakdowns: breakdowns) {
                            shareItems = [pdfURL]
                        }
                    } label: {
                        Label("Export PDF Report", systemImage: "doc.richtext")
                    }

                    Divider()

                    Button {
                        Haptics.success()
                        UIPasteboard.general.string = store.summaryText
                        showToast("Summary copied to clipboard")
                    } label: {
                        Label("Copy Text Summary", systemImage: "doc.on.doc")
                    }
                } label: {
                    Label("Share & Export", systemImage: "square.and.arrow.up")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(Theme.onAccent)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [Theme.accent, Theme.accentDeep],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                        )
                        .shadow(color: Theme.accent.opacity(0.22), radius: 14, x: 0, y: 6)
                }

                Button {
                    Haptics.tap()
                    store.reset()
                } label: {
                    Text("Save & Done")
                }
                .buttonStyle(SecondaryButtonStyle())
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 12)
            .background(Theme.background)
        }
        .sheet(isPresented: Binding(
            get: { shareItems != nil },
            set: { if !$0 { shareItems = nil } }
        )) {
            if let shareItems {
                ShareSheet(items: shareItems)
            }
        }
        .sheet(isPresented: $showAbout) {
            AboutView()
        }
        .onAppear {
            store.saveCurrentToHistoryIfMeaningful()
        }
    }

    // MARK: - Subviews

    private var heroSummaryCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(store.displayTitle)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(Theme.heroText)
                    .lineLimit(1)
                Spacer()
                Text(store.currencyCode)
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundColor(Theme.heroText)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.white.opacity(0.1)))
            }

            Text(store.money(store.total))
                .font(.system(size: 48, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .foregroundColor(Theme.text)
                .minimumScaleFactor(0.6)
                .lineLimit(1)

            HStack(spacing: 14) {
                Text("Sub \(store.money(store.subtotal))")
                Text("Tax \(store.money(store.taxAmount))")
                Text("Tip \(store.money(store.tipAmount))")
            }
            .font(.system(size: 12, weight: .medium))
            .monospacedDigit()
            .foregroundColor(Theme.heroText)
            .minimumScaleFactor(0.75)
            .lineLimit(1)

            if store.discountAmount > 0 || store.serviceFeeAmount > 0 {
                HStack(spacing: 14) {
                    if store.discountAmount > 0 {
                        Text("Discount -\(store.money(store.discountAmount))")
                    }
                    if store.serviceFeeAmount > 0 {
                        Text("Fee \(store.money(store.serviceFeeAmount))")
                    }
                }
                .font(.system(size: 12, weight: .medium))
                .monospacedDigit()
                .foregroundColor(Theme.gold)
            }

            if let payer = store.payer {
                HStack(spacing: 6) {
                    Image(systemName: "creditcard.fill")
                        .font(.system(size: 11))
                    Text("Paid upfront by \(payer.trimmedName)")
                        .font(.system(size: 12, weight: .semibold))
                }
                .foregroundColor(Theme.gold)
                .padding(.top, 2)
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(LinearGradient(
                    colors: [Theme.heroTop, Theme.heroBottom],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Theme.heroLine, lineWidth: 1)
        )
    }

    private var settlementHeader: some View {
        HStack {
            Text("EACH PERSON OWES")
                .font(.system(size: 12, weight: .bold))
                .tracking(1.1)
                .foregroundColor(Theme.muted)
            Spacer()
            Text("\(store.settledCount)/\(max(store.namedPeople.count, 1)) settled")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(store.settledCount == store.namedPeople.count ? Theme.accent : Theme.gold)
        }
    }

    private func showToast(_ text: String) {
        withAnimation(.easeOut(duration: 0.2)) {
            copiedBanner = text
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation(.easeIn(duration: 0.2)) {
                copiedBanner = nil
            }
        }
    }
}

// MARK: - Expandable Person Total Card

private struct PersonTotalCard: View {
    @EnvironmentObject private var store: ReceiptStore
    let breakdown: PersonBreakdown
    let isPayer: Bool
    let payerName: String?
    let onTogglePaid: () -> Void
    let onCopyIndividual: () -> Void
    let onShareIndividual: () -> Void

    @State private var isExpanded = false

    private var fraction: CGFloat {
        guard store.total > 0 else { return 0 }
        return CGFloat(min(max(breakdown.roundedTotal / store.total, 0), 1))
    }

    var body: some View {
        let color = Theme.palette[breakdown.person.colorIndex % Theme.palette.count]
        VStack(alignment: .leading, spacing: 12) {
            Button {
                Haptics.tap()
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            } label: {
                VStack(spacing: 12) {
                    HStack(spacing: 12) {
                        Avatar(person: breakdown.person, size: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(breakdown.person.trimmedName)
                                    .font(.system(size: 17, weight: .bold))
                                    .foregroundColor(Theme.text)
                                    .lineLimit(1)
                                if isPayer {
                                    Text("PAYER")
                                        .font(.system(size: 9, weight: .heavy))
                                        .foregroundColor(Theme.onAccent)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Capsule().fill(Theme.gold))
                                } else if breakdown.person.isPaid {
                                    Image(systemName: "checkmark.seal.fill")
                                        .font(.system(size: 13))
                                        .foregroundColor(Theme.accent)
                                }
                            }
                            if !isPayer, let payerName {
                                Text(breakdown.person.isPaid ? "Reimbursed \(payerName)" : "Owes \(payerName)")
                                    .font(.system(size: 12))
                                    .foregroundColor(breakdown.person.isPaid ? Theme.accent : Theme.muted)
                            } else {
                                Text("\(breakdown.itemShares.count) item\(breakdown.itemShares.count == 1 ? "" : "s") · Tap for details")
                                    .font(.system(size: 12))
                                    .foregroundColor(Theme.muted)
                            }
                        }

                        Spacer()

                        Text(store.money(breakdown.roundedTotal))
                            .font(.system(size: 26, weight: .heavy, design: .rounded))
                            .monospacedDigit()
                            .foregroundColor(breakdown.person.isPaid && !isPayer ? Theme.muted : Theme.text)
                            .strikethrough(breakdown.person.isPaid && !isPayer, color: Theme.accent)
                            .minimumScaleFactor(0.65)
                            .lineLimit(1)
                    }

                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Theme.surface)
                            Capsule().fill(color).frame(width: geometry.size.width * fraction)
                        }
                    }
                    .frame(height: 6)
                }
            }
            .buttonStyle(.plain)

            if isExpanded {
                Divider().background(Theme.line)

                VStack(spacing: 6) {
                    ForEach(breakdown.itemShares) { share in
                        HStack {
                            Text(share.itemName)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(Theme.text)
                                .lineLimit(1)
                            if share.isShared {
                                Text(share.shareDescriptor)
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(Theme.muted)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(Theme.surface))
                            }
                            Spacer()
                            Text(store.money(share.shareAmount))
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundColor(Theme.text)
                        }
                    }

                    if breakdown.discountShare > 0 {
                        summaryMiniRow(label: "Discount", value: "-\(store.money(breakdown.discountShare))", accent: true)
                    }
                    if breakdown.feeShare > 0 {
                        summaryMiniRow(label: "Service fee", value: store.money(breakdown.feeShare), accent: false)
                    }
                    if breakdown.taxShare > 0 {
                        summaryMiniRow(label: "Tax", value: store.money(breakdown.taxShare), accent: false)
                    }
                    if breakdown.tipShare > 0 {
                        summaryMiniRow(label: "Tip", value: store.money(breakdown.tipShare), accent: false)
                    }
                }
                .padding(.top, 2)

                HStack(spacing: 8) {
                    if !isPayer {
                        Button(action: onTogglePaid) {
                            Label(
                                breakdown.person.isPaid ? "Paid" : "Mark paid",
                                systemImage: breakdown.person.isPaid ? "checkmark.circle.fill" : "circle"
                            )
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(breakdown.person.isPaid ? Theme.onAccent : Theme.text)
                            .frame(maxWidth: .infinity)
                            .frame(height: 36)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(breakdown.person.isPaid ? Theme.accent : Theme.surface)
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    Button(action: onCopyIndividual) {
                        Label("Copy", systemImage: "doc.on.doc")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Theme.text)
                            .frame(maxWidth: .infinity)
                            .frame(height: 36)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(Theme.surface)
                            )
                    }
                    .buttonStyle(.plain)

                    Button(action: onShareIndividual) {
                        Label("Send", systemImage: "paperplane.fill")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Theme.accent)
                            .frame(maxWidth: .infinity)
                            .frame(height: 36)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(Theme.accent.opacity(0.12))
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 4)
            }
        }
        .cardStyle(padding: 16, radius: 18)
    }

    private func summaryMiniRow(label: String, value: String, accent: Bool) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 12))
                .foregroundColor(Theme.muted)
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(accent ? Theme.accent : Theme.muted)
        }
    }
}
