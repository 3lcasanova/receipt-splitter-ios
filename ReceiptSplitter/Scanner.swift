import SwiftUI
import UIKit
import Vision
import VisionKit

/// Wraps Apple's document camera so the user can scan single or multi-page receipts.
struct DocumentScanner: UIViewControllerRepresentable {
    let onScan: ([UIImage]) -> Void
    let onCancel: () -> Void

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let controller = VNDocumentCameraViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: VNDocumentCameraViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onScan: onScan, onCancel: onCancel)
    }

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let onScan: ([UIImage]) -> Void
        let onCancel: () -> Void

        init(onScan: @escaping ([UIImage]) -> Void, onCancel: @escaping () -> Void) {
            self.onScan = onScan
            self.onCancel = onCancel
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController,
                                          didFinishWith scan: VNDocumentCameraScan) {
            var images: [UIImage] = []
            for index in 0..<scan.pageCount {
                images.append(scan.imageOfPage(at: index))
            }
            onScan(images)
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            onCancel()
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController,
                                          didFailWithError error: Error) {
            onCancel()
        }
    }
}

struct ParsedReceipt {
    var merchantName: String
    var items: [LineItem]
    var tax: String
    var discount: String
    var serviceFee: String
}

/// Reads receipt text on the device with Apple's Vision framework. Zero network calls.
enum ReceiptReader {
    private struct Fragment {
        let text: String
        let midY: CGFloat
        let minX: CGFloat
        let height: CGFloat
    }

    static func read(images: [UIImage], completion: @escaping (ParsedReceipt) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            var lines: [String] = []
            for image in images {
                lines.append(contentsOf: recognizeLines(in: image))
            }
            let parsed = parse(lines: lines)
            DispatchQueue.main.async {
                completion(parsed)
            }
        }
    }

    private static func recognizeLines(in image: UIImage) -> [String] {
        guard let cgImage = normalizedCGImage(from: image) else { return [] }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        do {
            try handler.perform([request])
        } catch {
            return []
        }
        let observations = request.results ?? []
        var fragments: [Fragment] = []
        for observation in observations {
            guard let candidate = observation.topCandidates(1).first else { continue }
            let box = observation.boundingBox
            fragments.append(Fragment(text: candidate.string, midY: box.midY, minX: box.minX, height: box.height))
        }
        // Top of receipt first (Vision's origin is bottom-left).
        fragments.sort { $0.midY > $1.midY }
        var rows: [[Fragment]] = []
        for fragment in fragments {
            if let reference = rows.last?.first,
               abs(reference.midY - fragment.midY) < max(reference.height, fragment.height) * 0.65 {
                rows[rows.count - 1].append(fragment)
            } else {
                rows.append([fragment])
            }
        }
        return rows.map { row in
            row.sorted { $0.minX < $1.minX }.map { $0.text }.joined(separator: " ")
        }
    }

    private static func normalizedCGImage(from image: UIImage) -> CGImage? {
        if image.imageOrientation == .up, let cg = image.cgImage {
            return cg
        }
        let renderer = UIGraphicsImageRenderer(size: image.size)
        let rendered = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
        return rendered.cgImage
    }

    private static let taxKeywords: [String] = [
        "tax", "gst", "qst", "hst", "pst", "tps", "tvq", "vat", "tva", "sales tax", "state tax", "taxe"
    ]

    private static let discountKeywords: [String] = [
        "discount", "coupon", "promo", "rebate", "savings", "rabais", "off"
    ]

    private static let feeKeywords: [String] = [
        "service fee", "service charge", "delivery fee", "surcharge", "auto gratuity", "auto-gratuity", "frais"
    ]

    private static let skipWords: [String] = [
        "subtotal", "sub total", "sub-total", "sous-total", "sous total",
        "total", "balance", "amount due", "change", "cash", "tender",
        "visa", "mastercard", "amex", "debit", "credit", "card", "interac",
        "tip", "gratuity", "pourboire", "auth", "approval", "approved",
        "paid", "payment", "montant"
    ]

    private static func containsWord(_ word: String, in text: String) -> Bool {
        let pattern = "\\b" + NSRegularExpression.escapedPattern(for: word) + "\\b"
        return text.range(of: pattern, options: .regularExpression) != nil
    }

    private static func detectMerchantName(from lines: [String]) -> String {
        for line in lines.prefix(6) {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.count < 3 || trimmed.count > 44 { continue }
            let lower = trimmed.lowercased()
            if lower.contains("receipt") || lower.contains("invoice") || lower.contains("tel") || lower.contains("phone") || lower.contains("www.") {
                continue
            }
            // Skip lines that are mostly numbers (addresses, phone numbers, dates)
            let letters = trimmed.unicodeScalars.filter { CharacterSet.letters.contains($0) }.count
            let digits = trimmed.unicodeScalars.filter { CharacterSet.decimalDigits.contains($0) }.count
            if letters >= 3 && letters > digits * 2 {
                return trimmed
            }
        }
        return ""
    }

    static func parse(lines: [String]) -> ParsedReceipt {
        let pattern = #"^(.*?)[\s.]*([$€£]?\s*-?\d{1,5}[.,]\d{2})\s*[A-Za-z*]?$"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else {
            return ParsedReceipt(merchantName: "", items: [], tax: "", discount: "", serviceFee: "")
        }

        let merchant = detectMerchantName(from: lines)
        var items: [LineItem] = []
        var totalTax = 0.0
        var totalDiscount = 0.0
        var totalFee = 0.0

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            let ns = trimmed as NSString
            let range = NSRange(location: 0, length: ns.length)
            guard let match = regex.firstMatch(in: trimmed, options: [], range: range),
                  match.numberOfRanges >= 3 else { continue }

            var name = ns.substring(with: match.range(at: 1)).trimmingCharacters(in: .whitespacesAndNewlines)
            let rawPrice = ns.substring(with: match.range(at: 2))
                .replacingOccurrences(of: "$", with: "")
                .replacingOccurrences(of: "€", with: "")
                .replacingOccurrences(of: "£", with: "")
                .replacingOccurrences(of: " ", with: "")
                .replacingOccurrences(of: ",", with: ".")

            guard let numericValue = Double(rawPrice) else { continue }
            let lower = trimmed.lowercased()

            // Negative values or discount lines
            if numericValue < 0 || discountKeywords.contains(where: { containsWord($0, in: lower) }) {
                if !containsWord("total", in: lower) {
                    totalDiscount += abs(numericValue)
                }
                continue
            }

            // Multi-tax summing (GST + QST, TPS + TVQ, Sales Tax, VAT, HST)
            if taxKeywords.contains(where: { containsWord($0, in: lower) })
                && !containsWord("total", in: lower)
                && !containsWord("subtotal", in: lower)
                && !containsWord("sous-total", in: lower) {
                totalTax += numericValue
                continue
            }

            // Service / delivery fees
            if feeKeywords.contains(where: { lower.contains($0) }) {
                totalFee += numericValue
                continue
            }

            if skipWords.contains(where: { containsWord($0, in: lower) }) { continue }
            if numericValue <= 0 { continue }

            // Extract leading quantity such as "2x Burger" or "3 Tacos"
            var quantity = 1
            if let qtyRange = name.range(of: #"^(\d{1,2})\s*[xX@]?\s+"#, options: .regularExpression) {
                let qtyPrefix = String(name[qtyRange])
                let digits = qtyPrefix.filter { $0.isNumber }
                if let parsedQty = Int(digits), parsedQty >= 1, parsedQty <= 99 {
                    quantity = parsedQty
                    name.removeSubrange(qtyRange)
                    name = name.trimmingCharacters(in: .whitespacesAndNewlines)
                }
            }

            // Clean trailing dots or hyphens left by receipt formatting
            name = name.trimmingCharacters(in: CharacterSet(charactersIn: ".-·•: "))
            if name.rangeOfCharacter(from: .letters) == nil { name = "Item" }

            items.append(LineItem(
                name: name,
                price: String(format: "%.2f", numericValue),
                quantity: quantity
            ))
        }

        return ParsedReceipt(
            merchantName: merchant,
            items: items,
            tax: totalTax > 0 ? String(format: "%.2f", totalTax) : "",
            discount: totalDiscount > 0 ? String(format: "%.2f", totalDiscount) : "",
            serviceFee: totalFee > 0 ? String(format: "%.2f", totalFee) : ""
        )
    }
}
