import SwiftUI

struct Person: Identifiable, Equatable {
    let id: UUID
    var name: String
    let colorIndex: Int

    init(colorIndex: Int, name: String = "") {
        self.id = UUID()
        self.name = name
        self.colorIndex = colorIndex
    }

    var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var initial: String {
        guard let first = trimmedName.first else { return "" }
        return String(first).uppercased()
    }
}

struct LineItem: Identifiable, Equatable {
    let id: UUID
    var name: String
    var price: String
    /// Empty set means the item is shared by everyone.
    var assigned: Set<UUID>

    init(name: String = "", price: String = "", assigned: Set<UUID> = []) {
        self.id = UUID()
        self.name = name
        self.price = price
        self.assigned = assigned
    }
}

enum TipChoice: Int, CaseIterable, Identifiable {
    case noTip, fifteen, eighteen, twenty, custom

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .noTip: return "None"
        case .fifteen: return "15%"
        case .eighteen: return "18%"
        case .twenty: return "20%"
        case .custom: return "Custom"
        }
    }

    var percent: Double {
        switch self {
        case .fifteen: return 15
        case .eighteen: return 18
        case .twenty: return 20
        default: return 0
        }
    }
}

enum Route: Hashable {
    case people
    case items
    case totals
}

final class ReceiptStore: ObservableObject {
    @Published var path: [Route] = []
    @Published var people: [Person] = [Person(colorIndex: 0), Person(colorIndex: 1)]
    @Published var items: [LineItem] = [LineItem()]
    @Published var tax: String = ""
    @Published var tip: TipChoice = .noTip
    @Published var customTip: String = ""

    // MARK: Parsing and formatting

    static func number(_ text: String) -> Double {
        let cleaned = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        return Double(cleaned) ?? 0
    }

    func money(_ value: Double) -> String {
        let code = Locale.current.currency?.identifier ?? "USD"
        return value.formatted(.currency(code: code))
    }

    // MARK: People

    var namedPeople: [Person] {
        people.filter { !$0.trimmedName.isEmpty }
    }

    func addPerson() {
        let next = (people.map { $0.colorIndex }.max() ?? -1) + 1
        people.append(Person(colorIndex: next))
    }

    func removePerson(_ person: Person) {
        people.removeAll { $0.id == person.id }
    }

    // MARK: Items

    func addItem() {
        items.append(LineItem())
    }

    func removeItem(_ item: LineItem) {
        items.removeAll { $0.id == item.id }
        if items.isEmpty { items = [LineItem()] }
    }

    // MARK: Amounts

    var subtotal: Double {
        items.reduce(0) { $0 + ReceiptStore.number($1.price) }
    }

    var taxAmount: Double {
        ReceiptStore.number(tax)
    }

    var tipAmount: Double {
        switch tip {
        case .noTip: return 0
        case .custom: return ReceiptStore.number(customTip)
        default: return subtotal * tip.percent / 100.0
        }
    }

    var total: Double {
        subtotal + taxAmount + tipAmount
    }

    private func itemsTotal(for person: Person) -> Double {
        let validIDs = Set(namedPeople.map { $0.id })
        var sum = 0.0
        for item in items {
            let price = ReceiptStore.number(item.price)
            if price == 0 { continue }
            let who = item.assigned.intersection(validIDs)
            if who.isEmpty {
                sum += price / Double(max(namedPeople.count, 1))
            } else if who.contains(person.id) {
                sum += price / Double(who.count)
            }
        }
        return sum
    }

    /// Tax and tip are shared in proportion to what each person ordered.
    func owed(by person: Person) -> Double {
        let base = itemsTotal(for: person)
        let extras = taxAmount + tipAmount
        let fraction: Double
        if subtotal > 0 {
            fraction = base / subtotal
        } else {
            fraction = 1.0 / Double(max(namedPeople.count, 1))
        }
        return base + extras * fraction
    }

    var summaryText: String {
        var lines: [String] = ["Receipt Splitter", ""]
        lines.append("Subtotal: \(money(subtotal))")
        lines.append("Tax: \(money(taxAmount))")
        lines.append("Tip: \(money(tipAmount))")
        lines.append("Total: \(money(total))")
        lines.append("")
        for person in namedPeople {
            lines.append("\(person.trimmedName): \(money(owed(by: person)))")
        }
        return lines.joined(separator: "\n")
    }

    // MARK: Reset

    func reset() {
        path = []
        people = [Person(colorIndex: 0), Person(colorIndex: 1)]
        items = [LineItem()]
        tax = ""
        tip = .noTip
        customTip = ""
    }
}
