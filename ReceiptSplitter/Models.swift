import SwiftUI

// MARK: - Core Models

struct Person: Identifiable, Equatable, Codable, Hashable {
    let id: UUID
    var name: String
    let colorIndex: Int
    var isPaid: Bool

    init(id: UUID = UUID(), colorIndex: Int, name: String = "", isPaid: Bool = false) {
        self.id = id
        self.name = name
        self.colorIndex = colorIndex
        self.isPaid = isPaid
    }

    var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var initial: String {
        guard let first = trimmedName.first else { return "" }
        return String(first).uppercased()
    }
}

struct LineItem: Identifiable, Equatable, Codable {
    let id: UUID
    var name: String
    var price: String
    var quantity: Int
    /// Empty set means the item is shared by everyone.
    var assigned: Set<UUID>
    /// Optional per-person share weights (default 1 when omitted).
    var shares: [UUID: Int]

    init(
        id: UUID = UUID(),
        name: String = "",
        price: String = "",
        quantity: Int = 1,
        assigned: Set<UUID> = [],
        shares: [UUID: Int] = [:]
    ) {
        self.id = id
        self.name = name
        self.price = price
        self.quantity = max(1, quantity)
        self.assigned = assigned
        self.shares = shares
    }

    func weight(for personID: UUID) -> Int {
        max(1, shares[personID] ?? 1)
    }
}

enum TipChoice: Int, CaseIterable, Identifiable, Codable {
    case noTip, fifteen, eighteen, twenty, twentyFive, custom

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .noTip: return "0%"
        case .fifteen: return "15%"
        case .eighteen: return "18%"
        case .twenty: return "20%"
        case .twentyFive: return "25%"
        case .custom: return "Custom"
        }
    }

    var percent: Double {
        switch self {
        case .fifteen: return 15
        case .eighteen: return 18
        case .twenty: return 20
        case .twentyFive: return 25
        default: return 0
        }
    }
}

enum TipCalculationBase: String, CaseIterable, Identifiable, Codable {
    case preTax
    case postTax

    var id: String { rawValue }

    var label: String {
        switch self {
        case .preTax: return "Pre-tax"
        case .postTax: return "Post-tax"
        }
    }
}

enum SplitDistribution: String, CaseIterable, Identifiable, Codable {
    case proportional
    case equal

    var id: String { rawValue }

    var label: String {
        switch self {
        case .proportional: return "Proportional"
        case .equal: return "Equal"
        }
    }
}

enum TaxInputMode: String, CaseIterable, Identifiable, Codable {
    case amount
    case percent

    var id: String { rawValue }

    var label: String {
        switch self {
        case .amount: return "Amount"
        case .percent: return "Percent"
        }
    }
}

enum BillSplitMode: String, CaseIterable, Identifiable, Codable {
    case itemized
    case equal

    var id: String { rawValue }

    var label: String {
        switch self {
        case .itemized: return "By item"
        case .equal: return "Split evenly"
        }
    }
}

struct CurrencyOption: Identifiable, Hashable {
    let code: String
    let symbol: String
    let name: String

    var id: String { code }

    static let supported: [CurrencyOption] = [
        CurrencyOption(code: "USD", symbol: "$", name: "US Dollar"),
        CurrencyOption(code: "CAD", symbol: "CA$", name: "Canadian Dollar"),
        CurrencyOption(code: "EUR", symbol: "€", name: "Euro"),
        CurrencyOption(code: "GBP", symbol: "£", name: "British Pound"),
        CurrencyOption(code: "MXN", symbol: "MX$", name: "Mexican Peso"),
        CurrencyOption(code: "JPY", symbol: "¥", name: "Japanese Yen"),
        CurrencyOption(code: "CHF", symbol: "CHF", name: "Swiss Franc"),
        CurrencyOption(code: "AUD", symbol: "A$", name: "Australian Dollar"),
        CurrencyOption(code: "HTG", symbol: "G", name: "Haitian Gourde"),
        CurrencyOption(code: "DOP", symbol: "RD$", name: "Dominican Peso")
    ]

    static var defaultCode: String {
        let local = Locale.current.currency?.identifier ?? "USD"
        if supported.contains(where: { $0.code == local }) {
            return local
        }
        return "USD"
    }
}

struct PersonItemShare: Identifiable {
    let id: UUID
    let itemName: String
    let shareAmount: Double
    let isShared: Bool
    let shareDescriptor: String
}

struct PersonBreakdown: Identifiable {
    let person: Person
    let itemsSubtotal: Double
    let discountShare: Double
    let feeShare: Double
    let taxShare: Double
    let tipShare: Double
    let exactTotal: Double
    let roundedTotal: Double
    let itemShares: [PersonItemShare]

    var id: UUID { person.id }
}

struct ReceiptRecord: Identifiable, Codable, Equatable {
    let id: UUID
    var title: String
    var date: Date
    var currencyCode: String
    var splitMode: BillSplitMode
    var people: [Person]
    var payerID: UUID?
    var items: [LineItem]
    var taxMode: TaxInputMode
    var tax: String
    var taxPercent: String
    var taxDistribution: SplitDistribution
    var tip: TipChoice
    var customTip: String
    var tipBase: TipCalculationBase
    var tipDistribution: SplitDistribution
    var discount: String
    var serviceFee: String
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        title: String = "",
        date: Date = Date(),
        currencyCode: String = CurrencyOption.defaultCode,
        splitMode: BillSplitMode = .itemized,
        people: [Person] = [Person(colorIndex: 0), Person(colorIndex: 1)],
        payerID: UUID? = nil,
        items: [LineItem] = [LineItem()],
        taxMode: TaxInputMode = .amount,
        tax: String = "",
        taxPercent: String = "",
        taxDistribution: SplitDistribution = .proportional,
        tip: TipChoice = .noTip,
        customTip: String = "",
        tipBase: TipCalculationBase = .preTax,
        tipDistribution: SplitDistribution = .proportional,
        discount: String = "",
        serviceFee: String = "",
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.date = date
        self.currencyCode = currencyCode
        self.splitMode = splitMode
        self.people = people
        self.payerID = payerID
        self.items = items
        self.taxMode = taxMode
        self.tax = tax
        self.taxPercent = taxPercent
        self.taxDistribution = taxDistribution
        self.tip = tip
        self.customTip = customTip
        self.tipBase = tipBase
        self.tipDistribution = tipDistribution
        self.discount = discount
        self.serviceFee = serviceFee
        self.updatedAt = updatedAt
    }

    var displayTitle: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Untitled Receipt" : trimmed
    }

    var namedPeople: [Person] {
        people.filter { !$0.trimmedName.isEmpty }
    }

    var settledCount: Int {
        namedPeople.filter { $0.isPaid || $0.id == payerID }.count
    }

    var isFullySettled: Bool {
        !namedPeople.isEmpty && settledCount == namedPeople.count
    }
}

enum Route: Hashable {
    case people
    case items
    case totals
}

// MARK: - Store & Calculation Engine

final class ReceiptStore: ObservableObject {
    @Published var path: [Route] = []
    @Published var currentRecordID: UUID = UUID()
    @Published var title: String = ""
    @Published var receiptDate: Date = Date()
    @Published var currencyCode: String = CurrencyOption.defaultCode
    @Published var splitMode: BillSplitMode = .itemized
    @Published var people: [Person] = [Person(colorIndex: 0), Person(colorIndex: 1)]
    @Published var payerID: UUID? = nil
    @Published var items: [LineItem] = [LineItem()]
    @Published var taxMode: TaxInputMode = .amount
    @Published var tax: String = ""
    @Published var taxPercent: String = ""
    @Published var taxDistribution: SplitDistribution = .proportional
    @Published var tip: TipChoice = .noTip
    @Published var customTip: String = ""
    @Published var tipBase: TipCalculationBase = .preTax
    @Published var tipDistribution: SplitDistribution = .proportional
    @Published var discount: String = ""
    @Published var serviceFee: String = ""
    @Published var scannedImage: UIImage? = nil

    @Published private(set) var history: [ReceiptRecord] = []
    @Published private(set) var recentPeopleNames: [String] = []

    private let historyFileURL: URL
    private let recentPeopleKey = "SplitEase.RecentPeople.v2"

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let folder = appSupport.appendingPathComponent("SplitEaseReceipts", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        self.historyFileURL = folder.appendingPathComponent("receipt_history_v2.json")
        loadHistory()
        loadRecentPeople()
    }

    // MARK: - Parsing & Formatting

    static func number(_ text: String) -> Double {
        let cleaned = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
            .replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: "€", with: "")
            .replacingOccurrences(of: "£", with: "")
        return max(0, Double(cleaned) ?? 0)
    }

    func money(_ value: Double) -> String {
        value.formatted(.currency(code: currencyCode))
    }

    static func money(_ value: Double, currencyCode: String) -> String {
        value.formatted(.currency(code: currencyCode))
    }

    // MARK: - People

    var namedPeople: [Person] {
        people.filter { !$0.trimmedName.isEmpty }
    }

    var payer: Person? {
        guard let payerID else { return nil }
        return namedPeople.first(where: { $0.id == payerID })
    }

    func addPerson(name: String = "") {
        let next = (people.map { $0.colorIndex }.max() ?? -1) + 1
        people.append(Person(colorIndex: next, name: name))
    }

    func addRecentPerson(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        // Fill first empty slot if one exists, otherwise append.
        if let emptyIndex = people.firstIndex(where: { $0.trimmedName.isEmpty }) {
            people[emptyIndex].name = trimmed
        } else if !namedPeople.contains(where: { $0.trimmedName.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            addPerson(name: trimmed)
        }
    }

    func removePerson(_ person: Person) {
        if payerID == person.id { payerID = nil }
        people.removeAll { $0.id == person.id }
        for idx in items.indices {
            items[idx].assigned.remove(person.id)
            items[idx].shares.removeValue(forKey: person.id)
        }
    }

    func togglePaid(for personID: UUID) {
        guard let index = people.firstIndex(where: { $0.id == personID }) else { return }
        people[index].isPaid.toggle()
        saveCurrentToHistoryIfMeaningful()
    }

    // MARK: - Items

    func addItem() {
        items.append(LineItem())
    }

    func removeItem(_ item: LineItem) {
        items.removeAll { $0.id == item.id }
        if items.isEmpty { items = [LineItem()] }
    }

    // MARK: - Totals & Calculations

    var subtotal: Double {
        items.reduce(0) { $0 + ReceiptStore.number($1.price) }
    }

    var discountAmount: Double {
        min(subtotal, ReceiptStore.number(discount))
    }

    var discountedSubtotal: Double {
        max(0, subtotal - discountAmount)
    }

    var serviceFeeAmount: Double {
        ReceiptStore.number(serviceFee)
    }

    var taxAmount: Double {
        switch taxMode {
        case .amount:
            return ReceiptStore.number(tax)
        case .percent:
            return discountedSubtotal * ReceiptStore.number(taxPercent) / 100.0
        }
    }

    var tipAmount: Double {
        switch tip {
        case .noTip:
            return 0
        case .custom:
            return ReceiptStore.number(customTip)
        default:
            let base = (tipBase == .preTax) ? discountedSubtotal : (discountedSubtotal + taxAmount)
            return base * tip.percent / 100.0
        }
    }

    var total: Double {
        max(0, discountedSubtotal + serviceFeeAmount + taxAmount + tipAmount)
    }

    var settledCount: Int {
        namedPeople.filter { $0.isPaid || $0.id == payerID }.count
    }

    /// Penny-exact per-person breakdowns using largest-remainder rounding so shares always sum to exact `total`.
    var breakdowns: [PersonBreakdown] {
        let participants = namedPeople
        guard !participants.isEmpty else { return [] }
        let validIDs = Set(participants.map { $0.id })
        let countDouble = Double(participants.count)

        var rawBreakdowns: [(person: Person, itemsSub: Double, disc: Double, fee: Double, tax: Double, tip: Double, exact: Double, itemShares: [PersonItemShare])] = []

        for person in participants {
            var itemSum = 0.0
            var personItemShares: [PersonItemShare] = []

            if splitMode == .equal {
                itemSum = subtotal / countDouble
                for item in items {
                    let price = ReceiptStore.number(item.price)
                    guard price > 0 else { continue }
                    let label = item.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Item" : item.name
                    personItemShares.append(PersonItemShare(
                        id: item.id,
                        itemName: item.quantity > 1 ? "\(item.quantity)x \(label)" : label,
                        shareAmount: price / countDouble,
                        isShared: participants.count > 1,
                        shareDescriptor: "1/\(participants.count)"
                    ))
                }
            } else {
                for item in items {
                    let price = ReceiptStore.number(item.price)
                    guard price > 0 else { continue }
                    let who = item.assigned.intersection(validIDs)
                    let label = item.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Item" : item.name
                    let displayLabel = item.quantity > 1 ? "\(item.quantity)x \(label)" : label

                    if who.isEmpty {
                        let share = price / countDouble
                        itemSum += share
                        personItemShares.append(PersonItemShare(
                            id: item.id,
                            itemName: displayLabel,
                            shareAmount: share,
                            isShared: participants.count > 1,
                            shareDescriptor: participants.count > 1 ? "Shared (\(participants.count))" : "Full"
                        ))
                    } else if who.contains(person.id) {
                        let totalWeight = who.reduce(0) { $0 + item.weight(for: $1) }
                        let myWeight = item.weight(for: person.id)
                        let share = price * (Double(myWeight) / Double(max(totalWeight, 1)))
                        itemSum += share
                        let descriptor: String
                        if who.count == 1 {
                            descriptor = "Full"
                        } else if totalWeight == who.count {
                            descriptor = "1/\(who.count)"
                        } else {
                            descriptor = "\(myWeight)/\(totalWeight)"
                        }
                        personItemShares.append(PersonItemShare(
                            id: item.id,
                            itemName: displayLabel,
                            shareAmount: share,
                            isShared: who.count > 1,
                            shareDescriptor: descriptor
                        ))
                    }
                }
            }

            let proportionalFraction: Double = subtotal > 0 ? (itemSum / subtotal) : (1.0 / countDouble)
            let equalFraction: Double = 1.0 / countDouble

            let discShare = discountAmount * proportionalFraction
            let feeShare = serviceFeeAmount * (taxDistribution == .proportional ? proportionalFraction : equalFraction)
            let taxShare = taxAmount * (taxDistribution == .proportional ? proportionalFraction : equalFraction)
            let tipShare = tipAmount * (tipDistribution == .proportional ? proportionalFraction : equalFraction)
            let exact = max(0, itemSum - discShare + feeShare + taxShare + tipShare)

            rawBreakdowns.append((person, itemSum, discShare, feeShare, taxShare, tipShare, exact, personItemShares))
        }

        // Penny-exact largest-remainder reconciliation
        let targetCents = Int((total * 100.0).rounded())
        var floors = rawBreakdowns.map { Int(floor($0.exact * 100.0)) }
        let remainders = rawBreakdowns.enumerated().map { idx, entry in
            (idx: idx, rem: (entry.exact * 100.0) - floor(entry.exact * 100.0))
        }
        var diff = targetCents - floors.reduce(0, +)
        if diff > 0 {
            let sorted = remainders.sorted { $0.rem > $1.rem }
            for i in 0..<min(diff, sorted.count) {
                floors[sorted[i].idx] += 1
            }
        } else if diff < 0 {
            let sorted = remainders.sorted { $0.rem < $1.rem }
            for i in 0..<min(-diff, sorted.count) {
                if floors[sorted[i].idx] > 0 {
                    floors[sorted[i].idx] -= 1
                }
            }
        }

        return rawBreakdowns.enumerated().map { idx, entry in
            PersonBreakdown(
                person: entry.person,
                itemsSubtotal: entry.itemsSub,
                discountShare: entry.disc,
                feeShare: entry.fee,
                taxShare: entry.tax,
                tipShare: entry.tip,
                exactTotal: entry.exact,
                roundedTotal: Double(floors[idx]) / 100.0,
                itemShares: entry.itemShares
            )
        }
    }

    func owed(by person: Person) -> Double {
        breakdowns.first(where: { $0.person.id == person.id })?.roundedTotal ?? 0
    }

    // MARK: - Share Text

    var displayTitle: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "SplitEase Receipt" : trimmed
    }

    var summaryText: String {
        let dateString = receiptDate.formatted(date: .abbreviated, time: .omitted)
        var lines: [String] = ["\(displayTitle) · \(dateString)"]
        if let payer {
            lines.append("Paid by \(payer.trimmedName)")
        }
        lines.append("")
        lines.append("Subtotal: \(money(subtotal))")
        if discountAmount > 0 {
            lines.append("Discount: -\(money(discountAmount))")
        }
        if serviceFeeAmount > 0 {
            lines.append("Service Fee: \(money(serviceFeeAmount))")
        }
        lines.append("Tax: \(money(taxAmount))")
        lines.append("Tip: \(money(tipAmount))")
        lines.append("Total: \(money(total))")
        lines.append("")
        lines.append("Each person owes:")
        for entry in breakdowns {
            let status: String
            if entry.person.id == payerID {
                status = " (Paid bill)"
            } else if entry.person.isPaid {
                status = " ✓ Paid"
            } else if let payer {
                status = " → \(payer.trimmedName)"
            } else {
                status = ""
            }
            lines.append("• \(entry.person.trimmedName): \(money(entry.roundedTotal))\(status)")
        }
        lines.append("")
        lines.append("Split with SplitEase Receipts")
        return lines.joined(separator: "\n")
    }

    func individualSummaryText(for breakdown: PersonBreakdown) -> String {
        let dateString = receiptDate.formatted(date: .abbreviated, time: .omitted)
        var lines: [String] = ["\(displayTitle) (\(dateString))"]
        lines.append("\(breakdown.person.trimmedName)'s share: \(money(breakdown.roundedTotal))")
        if let payer, payer.id != breakdown.person.id {
            lines.append("Please send to \(payer.trimmedName)")
        }
        lines.append("")
        for share in breakdown.itemShares {
            let tag = share.isShared ? " (\(share.shareDescriptor))" : ""
            lines.append("• \(share.itemName)\(tag): \(money(share.shareAmount))")
        }
        if breakdown.discountShare > 0 {
            lines.append("• Discount: -\(money(breakdown.discountShare))")
        }
        if breakdown.feeShare > 0 {
            lines.append("• Fee: \(money(breakdown.feeShare))")
        }
        if breakdown.taxShare > 0 {
            lines.append("• Tax: \(money(breakdown.taxShare))")
        }
        if breakdown.tipShare > 0 {
            lines.append("• Tip: \(money(breakdown.tipShare))")
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - Persistence & History

    func snapshotRecord() -> ReceiptRecord {
        ReceiptRecord(
            id: currentRecordID,
            title: title,
            date: receiptDate,
            currencyCode: currencyCode,
            splitMode: splitMode,
            people: people,
            payerID: payerID,
            items: items,
            taxMode: taxMode,
            tax: tax,
            taxPercent: taxPercent,
            taxDistribution: taxDistribution,
            tip: tip,
            customTip: customTip,
            tipBase: tipBase,
            tipDistribution: tipDistribution,
            discount: discount,
            serviceFee: serviceFee,
            updatedAt: Date()
        )
    }

    func saveCurrentToHistoryIfMeaningful() {
        guard !namedPeople.isEmpty && subtotal > 0 else { return }
        let record = snapshotRecord()
        if let idx = history.firstIndex(where: { $0.id == record.id }) {
            history[idx] = record
        } else {
            history.insert(record, at: 0)
        }
        history.sort { $0.updatedAt > $1.updatedAt }
        persistHistory()
        recordRecentPeople(namedPeople.map { $0.trimmedName })
    }

    func loadRecord(_ record: ReceiptRecord, goTo route: Route = .totals) {
        currentRecordID = record.id
        title = record.title
        receiptDate = record.date
        currencyCode = record.currencyCode
        splitMode = record.splitMode
        people = record.people.isEmpty ? [Person(colorIndex: 0), Person(colorIndex: 1)] : record.people
        payerID = record.payerID
        items = record.items.isEmpty ? [LineItem()] : record.items
        taxMode = record.taxMode
        tax = record.tax
        taxPercent = record.taxPercent
        taxDistribution = record.taxDistribution
        tip = record.tip
        customTip = record.customTip
        tipBase = record.tipBase
        tipDistribution = record.tipDistribution
        discount = record.discount
        serviceFee = record.serviceFee
        scannedImage = nil
        path = route == .totals ? [.people, .items, .totals] : [route]
    }

    func duplicateRecord(_ record: ReceiptRecord) {
        var copy = record
        let resetPeople = record.people.map {
            Person(id: $0.id, colorIndex: $0.colorIndex, name: $0.name, isPaid: false)
        }
        copy = ReceiptRecord(
            id: UUID(),
            title: record.title.isEmpty ? "Copy of Receipt" : "\(record.title) (Copy)",
            date: Date(),
            currencyCode: record.currencyCode,
            splitMode: record.splitMode,
            people: resetPeople,
            payerID: record.payerID,
            items: record.items,
            taxMode: record.taxMode,
            tax: record.tax,
            taxPercent: record.taxPercent,
            taxDistribution: record.taxDistribution,
            tip: record.tip,
            customTip: record.customTip,
            tipBase: record.tipBase,
            tipDistribution: record.tipDistribution,
            discount: record.discount,
            serviceFee: record.serviceFee,
            updatedAt: Date()
        )
        loadRecord(copy, goTo: .people)
    }

    func deleteRecord(_ record: ReceiptRecord) {
        history.removeAll { $0.id == record.id }
        persistHistory()
    }

    static func total(for record: ReceiptRecord) -> Double {
        let sub = record.items.reduce(0.0) { $0 + number($1.price) }
        let disc = min(sub, number(record.discount))
        let netSub = max(0, sub - disc)
        let fee = number(record.serviceFee)
        let taxVal = record.taxMode == .amount
            ? number(record.tax)
            : netSub * number(record.taxPercent) / 100.0
        let tipVal: Double
        switch record.tip {
        case .noTip: tipVal = 0
        case .custom: tipVal = number(record.customTip)
        default:
            let base = record.tipBase == .preTax ? netSub : (netSub + taxVal)
            tipVal = base * record.tip.percent / 100.0
        }
        return max(0, netSub + fee + taxVal + tipVal)
    }

    private func loadHistory() {
        guard let data = try? Data(contentsOf: historyFileURL),
              let decoded = try? JSONDecoder().decode([ReceiptRecord].self, from: data) else {
            return
        }
        history = decoded.sorted { $0.updatedAt > $1.updatedAt }
    }

    private func persistHistory() {
        guard let data = try? JSONEncoder().encode(history) else { return }
        try? data.write(to: historyFileURL, options: [.atomic])
    }

    private func loadRecentPeople() {
        recentPeopleNames = UserDefaults.standard.stringArray(forKey: recentPeopleKey) ?? []
    }

    private func recordRecentPeople(_ names: [String]) {
        var updated = recentPeopleNames
        for name in names.reversed() {
            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            updated.removeAll { $0.caseInsensitiveCompare(trimmed) == .orderedSame }
            updated.insert(trimmed, at: 0)
        }
        recentPeopleNames = Array(updated.prefix(12))
        UserDefaults.standard.set(recentPeopleNames, forKey: recentPeopleKey)
    }

    // MARK: - Reset

    func startFresh(keepPath: Bool = false) {
        if !keepPath { path = [] }
        currentRecordID = UUID()
        title = ""
        receiptDate = Date()
        splitMode = .itemized
        people = [Person(colorIndex: 0), Person(colorIndex: 1)]
        payerID = nil
        items = [LineItem()]
        taxMode = .amount
        tax = ""
        taxPercent = ""
        taxDistribution = .proportional
        tip = .noTip
        customTip = ""
        tipBase = .preTax
        tipDistribution = .proportional
        discount = ""
        serviceFee = ""
        scannedImage = nil
    }

    func reset() {
        saveCurrentToHistoryIfMeaningful()
        startFresh()
    }
}
