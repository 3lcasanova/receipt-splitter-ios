import SwiftUI
import UIKit

enum ReceiptExporter {
    /// Renders an ultra-premium dark emerald summary card image (PNG) ready for group chats.
    @MainActor
    static func renderSummaryImage(store: ReceiptStore, breakdowns: [PersonBreakdown]) -> UIImage? {
        let cardView = ShareableReceiptCard(
            title: store.displayTitle,
            dateText: store.receiptDate.formatted(date: .abbreviated, time: .omitted),
            currencyCode: store.currencyCode,
            subtotalText: store.money(store.subtotal),
            taxText: store.money(store.taxAmount),
            tipText: store.money(store.tipAmount),
            discountText: store.discountAmount > 0 ? "-\(store.money(store.discountAmount))" : nil,
            feeText: store.serviceFeeAmount > 0 ? store.money(store.serviceFeeAmount) : nil,
            totalText: store.money(store.total),
            payerName: store.payer?.trimmedName,
            rows: breakdowns.map { entry in
                ShareableReceiptCard.Row(
                    id: entry.person.id,
                    name: entry.person.trimmedName,
                    initial: entry.person.initial,
                    color: Theme.palette[entry.person.colorIndex % Theme.palette.count],
                    amountText: store.money(entry.roundedTotal),
                    isPayer: entry.person.id == store.payerID,
                    isPaid: entry.person.isPaid
                )
            }
        )
        let renderer = ImageRenderer(content: cardView)
        renderer.scale = 3.0
        return renderer.uiImage
    }

    /// Generates a clean printable PDF report on-device and returns its temporary file URL.
    static func generatePDFReport(store: ReceiptStore, breakdowns: [PersonBreakdown]) -> URL? {
        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792) // US Letter
        let margin: CGFloat = 44
        let contentWidth = pageRect.width - margin * 2

        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        let data = renderer.pdfData { ctx in
            ctx.beginPage()
            var y: CGFloat = margin

            let titleFont = UIFont.systemFont(ofSize: 24, weight: .heavy)
            let subtitleFont = UIFont.systemFont(ofSize: 11, weight: .medium)
            let sectionFont = UIFont.systemFont(ofSize: 11, weight: .bold)
            let bodyFont = UIFont.systemFont(ofSize: 12, weight: .regular)
            let bodyBoldFont = UIFont.systemFont(ofSize: 12, weight: .bold)
            let monoBoldFont = UIFont.monospacedDigitSystemFont(ofSize: 12, weight: .bold)
            let monoBodyFont = UIFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)

            let darkColor = UIColor(red: 0.08, green: 0.10, blue: 0.12, alpha: 1)
            let mutedColor = UIColor(red: 0.40, green: 0.44, blue: 0.49, alpha: 1)
            let accentColor = UIColor(red: 0.10, green: 0.56, blue: 0.40, alpha: 1)
            let lineColor = UIColor(red: 0.86, green: 0.88, blue: 0.90, alpha: 1)

            func ensureSpace(_ needed: CGFloat) {
                if y + needed > pageRect.height - margin - 24 {
                    drawFooter()
                    ctx.beginPage()
                    y = margin
                }
            }

            func drawFooter() {
                let footer = "SplitEase Receipts 2.0.0 · Created by CasΔηoשα · TransCasa · Generated on-device"
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 9, weight: .medium),
                    .foregroundColor: mutedColor
                ]
                footer.draw(in: CGRect(x: margin, y: pageRect.height - 30, width: contentWidth, height: 14), withAttributes: attrs)
            }

            func drawRow(left: String, right: String, font: UIFont = bodyFont, rightFont: UIFont = monoBodyFont, color: UIColor = darkColor) {
                ensureSpace(20)
                let leftAttrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
                let rightParagraph = NSMutableParagraphStyle()
                rightParagraph.alignment = .right
                let rightAttrs: [NSAttributedString.Key: Any] = [
                    .font: rightFont,
                    .foregroundColor: color,
                    .paragraphStyle: rightParagraph
                ]
                left.draw(in: CGRect(x: margin, y: y, width: contentWidth * 0.68, height: 18), withAttributes: leftAttrs)
                right.draw(in: CGRect(x: margin + contentWidth * 0.68, y: y, width: contentWidth * 0.32, height: 18), withAttributes: rightAttrs)
                y += 18
            }

            func drawDivider() {
                let path = UIBezierPath()
                path.move(to: CGPoint(x: margin, y: y))
                path.addLine(to: CGPoint(x: margin + contentWidth, y: y))
                lineColor.setStroke()
                path.lineWidth = 0.75
                path.stroke()
                y += 12
            }

            // Header
            let brandAttrs: [NSAttributedString.Key: Any] = [.font: sectionFont, .foregroundColor: accentColor]
            "SPLITEASE RECEIPTS · SPLIT REPORT".draw(in: CGRect(x: margin, y: y, width: contentWidth, height: 15), withAttributes: brandAttrs)
            y += 18

            let titleAttrs: [NSAttributedString.Key: Any] = [.font: titleFont, .foregroundColor: darkColor]
            store.displayTitle.draw(in: CGRect(x: margin, y: y, width: contentWidth, height: 30), withAttributes: titleAttrs)
            y += 32

            var meta = "\(store.receiptDate.formatted(date: .long, time: .omitted)) · Currency: \(store.currencyCode)"
            if let payer = store.payer {
                meta += " · Paid by \(payer.trimmedName)"
            }
            let metaAttrs: [NSAttributedString.Key: Any] = [.font: subtitleFont, .foregroundColor: mutedColor]
            meta.draw(in: CGRect(x: margin, y: y, width: contentWidth, height: 16), withAttributes: metaAttrs)
            y += 24
            drawDivider()

            // Bill Totals
            "BILL SUMMARY".draw(in: CGRect(x: margin, y: y, width: contentWidth, height: 15), withAttributes: [.font: sectionFont, .foregroundColor: mutedColor])
            y += 20
            drawRow(left: "Subtotal", right: store.money(store.subtotal))
            if store.discountAmount > 0 {
                drawRow(left: "Discount", right: "-\(store.money(store.discountAmount))", color: accentColor)
            }
            if store.serviceFeeAmount > 0 {
                drawRow(left: "Service Fee", right: store.money(store.serviceFeeAmount))
            }
            drawRow(left: "Tax", right: store.money(store.taxAmount))
            drawRow(left: "Tip", right: store.money(store.tipAmount))
            y += 4
            drawRow(left: "Total", right: store.money(store.total), font: bodyBoldFont, rightFont: monoBoldFont, color: accentColor)
            y += 10
            drawDivider()

            // Per-person breakdown
            "PER-PERSON SETTLEMENT".draw(in: CGRect(x: margin, y: y, width: contentWidth, height: 15), withAttributes: [.font: sectionFont, .foregroundColor: mutedColor])
            y += 22

            for entry in breakdowns {
                ensureSpace(64)
                let status: String
                if entry.person.id == store.payerID {
                    status = " (Paid bill)"
                } else if entry.person.isPaid {
                    status = " [Paid]"
                } else {
                    status = ""
                }
                drawRow(
                    left: "\(entry.person.trimmedName)\(status)",
                    right: store.money(entry.roundedTotal),
                    font: bodyBoldFont,
                    rightFont: monoBoldFont,
                    color: darkColor
                )

                for share in entry.itemShares {
                    let tag = share.isShared ? " (\(share.shareDescriptor))" : ""
                    drawRow(
                        left: "   • \(share.itemName)\(tag)",
                        right: store.money(share.shareAmount),
                        font: UIFont.systemFont(ofSize: 10.5, weight: .regular),
                        rightFont: UIFont.monospacedDigitSystemFont(ofSize: 10.5, weight: .regular),
                        color: mutedColor
                    )
                }

                var extrasParts: [String] = []
                if entry.taxShare > 0 { extrasParts.append("Tax \(store.money(entry.taxShare))") }
                if entry.tipShare > 0 { extrasParts.append("Tip \(store.money(entry.tipShare))") }
                if entry.discountShare > 0 { extrasParts.append("Discount -\(store.money(entry.discountShare))") }
                if entry.feeShare > 0 { extrasParts.append("Fee \(store.money(entry.feeShare))") }

                if !extrasParts.isEmpty {
                    drawRow(
                        left: "   \(extrasParts.joined(separator: " · "))",
                        right: "",
                        font: UIFont.systemFont(ofSize: 10, weight: .medium),
                        color: mutedColor
                    )
                }
                y += 8
            }

            drawFooter()
        }

        let safeName = store.displayTitle
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .prefix(4)
            .joined(separator: "-")
        let filename = safeName.isEmpty ? "SplitEase-Receipt.pdf" : "SplitEase-\(safeName).pdf"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        do {
            try data.write(to: url, options: [.atomic])
            return url
        } catch {
            return nil
        }
    }
}

private struct ShareableReceiptCard: View {
    struct Row: Identifiable {
        let id: UUID
        let name: String
        let initial: String
        let color: Color
        let amountText: String
        let isPayer: Bool
        let isPaid: Bool
    }

    let title: String
    let dateText: String
    let currencyCode: String
    let subtotalText: String
    let taxText: String
    let tipText: String
    let discountText: String?
    let feeText: String?
    let totalText: String
    let payerName: String?
    let rows: [Row]

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("SPLITEASE RECEIPTS")
                        .font(.system(size: 10, weight: .heavy))
                        .tracking(1.4)
                        .foregroundColor(Theme.accent)
                    Text(title)
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundColor(Theme.text)
                    Text(dateText)
                        .font(.system(size: 12))
                        .foregroundColor(Theme.muted)
                }
                Spacer()
                Text(currencyCode)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Theme.heroText)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Theme.heroTop))
            }

            // Total banner
            VStack(alignment: .leading, spacing: 6) {
                Text("BILL TOTAL")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.0)
                    .foregroundColor(Theme.heroText)
                Text(totalText)
                    .font(.system(size: 38, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(Theme.text)
                HStack(spacing: 12) {
                    Text("Sub \(subtotalText)")
                    Text("Tax \(taxText)")
                    Text("Tip \(tipText)")
                }
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(Theme.heroText)
                if let payerName {
                    Text("Paid by \(payerName)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Theme.gold)
                        .padding(.top, 2)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(LinearGradient(colors: [Theme.heroTop, Theme.heroBottom], startPoint: .topLeading, endPoint: .bottomTrailing))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Theme.heroLine, lineWidth: 1)
            )

            // People
            VStack(spacing: 10) {
                ForEach(rows) { row in
                    HStack(spacing: 10) {
                        ZStack {
                            Circle().fill(row.color)
                            Text(row.initial)
                                .font(.system(size: 13, weight: .heavy, design: .rounded))
                                .foregroundColor(Theme.onAccent)
                        }
                        .frame(width: 30, height: 30)

                        Text(row.name)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(Theme.text)

                        if row.isPayer {
                            Text("PAYER")
                                .font(.system(size: 9, weight: .heavy))
                                .foregroundColor(Theme.onAccent)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(Theme.gold))
                        } else if row.isPaid {
                            Text("PAID")
                                .font(.system(size: 9, weight: .heavy))
                                .foregroundColor(Theme.onAccent)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(Theme.accent))
                        }

                        Spacer()

                        Text(row.amountText)
                            .font(.system(size: 17, weight: .heavy, design: .rounded))
                            .monospacedDigit()
                            .foregroundColor(Theme.text)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Theme.card)
                    )
                }
            }

            HStack {
                Text("SplitEase Receipts 2.0")
                Spacer()
                Text("CasΔηoשα · TransCasa")
            }
            .font(.system(size: 10, weight: .medium))
            .foregroundColor(Theme.subtle)
        }
        .padding(24)
        .frame(width: 390)
        .background(Theme.background)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
