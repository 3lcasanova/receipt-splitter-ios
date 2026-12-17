import SwiftUI
import UIKit
import Vision
import VisionKit

/// Wraps Apple's document camera so the user can scan a receipt.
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
    var items: [LineItem]
    var tax: String
}

/// Reads receipt text on the device with Apple's Vision framework. No network is used.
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
        guard let cgImage = image.cgImage else { return [] }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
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
        // Top of the receipt first (Vision's origin is bottom-left).
        fragments.sort { $0.midY > $1.midY }
        var rows: [[Fragment]] = []
        for fragment in fragments {
            if let reference = rows.last?.first,
               abs(reference.midY - fragment.midY) < max(reference.height, fragment.height) * 0.6 {
                rows[rows.count - 1].append(fragment)
            } else {
                rows.append([fragment])
            }
        }
        return rows.map { row in
            row.sorted { $0.minX < $1.minX }.map { $0.text }.joined(separator: " ")
        }
    }

    private static let skipWords: [String] = [
        "subtotal", "sub total", "total", "balance", "amount due", "change", "cash",
        "visa", "mastercard", "amex", "debit", "credit", "card", "tip", "gratuity"
    ]

    private static func containsWord(_ word: String, in text: String) -> Bool {
        let pattern = "\\b" + NSRegularExpression.escapedPattern(for: word) + "\\b"
        return text.range(of: pattern, options: .regularExpression) != nil
    }

    static func parse(lines: [String]) -> ParsedReceipt {
        let pattern = #"^(.*?)[\s.]*[$€£]?\s*(-?\d{1,5}[.,]\d{2})\s*[A-Za-z]?$"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else {
            return ParsedReceipt(items: [], tax: "")
        }
        var items: [LineItem] = []
        var tax = ""
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            let ns = trimmed as NSString
            let range = NSRange(location: 0, length: ns.length)
            guard let match = regex.firstMatch(in: trimmed, options: [], range: range),
                  match.numberOfRanges >= 3 else { continue }
            var name = ns.substring(with: match.range(at: 1)).trimmingCharacters(in: .whitespacesAndNewlines)
            let price = ns.substring(with: match.range(at: 2)).replacingOccurrences(of: ",", with: ".")
            if price.hasPrefix("-") { continue }
            let lower = trimmed.lowercased()
            if containsWord("tax", in: lower) && !containsWord("total", in: lower) && !containsWord("subtotal", in: lower) {
                tax = price
                continue
            }
            if skipWords.contains(where: { containsWord($0, in: lower) }) { continue }
            name = name.replacingOccurrences(of: #"^\d+\s*[xX]?\s+"#, with: "", options: .regularExpression)
            if name.rangeOfCharacter(from: .letters) == nil { name = "Item" }
            items.append(LineItem(name: name, price: price))
        }
        return ParsedReceipt(items: items, tax: tax)
    }
}
