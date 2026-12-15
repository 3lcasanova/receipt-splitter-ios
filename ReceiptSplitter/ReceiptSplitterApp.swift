import SwiftUI

struct ReceiptItem: Identifiable {
    let id = UUID()
    var name = ""
    var price = ""
    var assignedTo: String? = nil
}

@main
struct ReceiptSplitterApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}

struct ContentView: View {
    @State private var items = [ReceiptItem()]
    @State private var people = ["Person 1", "Person 2"]
    @State private var tax = "0"
    @State private var tip = "0"
    @State private var showShare = false

    private var subtotal: Double { items.reduce(0) { $0 + (Double($1.price) ?? 0) } }
    private var extras: Double { (Double(tax) ?? 0) + (Double(tip) ?? 0) }
    private var total: Double { subtotal + extras }
    private func money(_ value: Double) -> String { value.formatted(.currency(code: Locale.current.currency?.identifier ?? "USD")) }
    private func amount(for person: String) -> Double {
        let assigned = items.filter { $0.assignedTo == person }.reduce(0) { $0 + (Double($1.price) ?? 0) }
        let shared = items.filter { $0.assignedTo == nil }.reduce(0) { $0 + (Double($1.price) ?? 0) } / Double(max(people.count, 1))
        return assigned + shared + extras / Double(max(people.count, 1))
    }
    private var receiptText: String { (["Receipt Splitter", "", "Subtotal: \(money(subtotal))", "Tax + tip: \(money(extras))", "Total: \(money(total))", ""] + people.map { "\($0): \(money(amount(for: $0)))" }).joined(separator: "\n") }

    var body: some View {
        NavigationStack {
            Form {
                Section("Receipt items") {
                    ForEach($items) { $item in
                        VStack(spacing: 10) {
                            HStack {
                                TextField("Item name", text: $item.name)
                                TextField("Price", text: $item.price).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                                if items.count > 1 { Button(role: .destructive) { items.removeAll { $0.id == item.id } } label: { Image(systemName: "minus.circle.fill") }.buttonStyle(.borderless) }
                            }
                            Picker("Assigned to", selection: $item.assignedTo) {
                                Text("Everyone").tag(String?.none)
                                ForEach(people, id: \.self) { Text($0).tag(String?.some($0)) }
                            }
                        }.padding(.vertical, 4)
                    }
                    Button { items.append(ReceiptItem()) } label: { Label("Add item", systemImage: "plus.circle.fill") }
                }
                Section("Tax and tip") {
                    HStack { Text("Tax"); Spacer(); TextField("0.00", text: $tax).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
                    HStack { Text("Tip"); Spacer(); TextField("0.00", text: $tip).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
                }
                Section("People") {
                    ForEach(people.indices, id: \.self) { i in
                        HStack { TextField("Name", text: $people[i]); if people.count > 1 { Button(role: .destructive) { people.remove(at: i) } label: { Image(systemName: "minus.circle.fill") }.buttonStyle(.borderless) } }
                    }
                    Button { people.append("Person \(people.count + 1)") } label: { Label("Add person", systemImage: "person.badge.plus") }
                }
                Section("Totals") {
                    LabeledContent("Subtotal", value: money(subtotal))
                    LabeledContent("Tax + tip", value: money(extras))
                    ForEach(people, id: \.self) { person in LabeledContent(person, value: money(amount(for: person))) }
                    LabeledContent("Total", value: money(total)).font(.headline)
                }
                Section {
                    Button { showShare = true } label: { Label("Share / Save summary", systemImage: "square.and.arrow.up") }
                    Button(role: .destructive) { items = [ReceiptItem()]; people = ["Person 1", "Person 2"]; tax = "0"; tip = "0" } label: { Label("Reset receipt", systemImage: "arrow.counterclockwise") }
                }
            }
            .navigationTitle("Receipt Splitter")
            .sheet(isPresented: $showShare) { ShareSheet(items: [receiptText]) }
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: items, applicationActivities: nil) }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
