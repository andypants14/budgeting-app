import BudgetCore
import SwiftUI

private struct AmountField: View {
    @Binding var text: String
    @FocusState private var isFocused: Bool

    static func cents(_ text: String) -> Int? {
        Money.cents(from: text, decimalSeparator: Locale.current.decimalSeparator ?? ".").flatMap { $0 > 0 ? $0 : nil }
    }

    /// Text the field can read back in the phone's own number format.
    static func text(_ cents: Int) -> String {
        let plain = Money.string(cents).filter { $0.isNumber || $0 == "." }
        return plain.replacingOccurrences(of: ".", with: Locale.current.decimalSeparator ?? ".")
    }

    var body: some View {
        HStack {
            Text("$").foregroundStyle(.secondary)
            TextField("0", text: $text)
                .keyboardType(.decimalPad)
                .focused($isFocused)
                .accessibilityIdentifier("amount")
        }
        .font(.largeTitle.bold().monospacedDigit())
        .onAppear { isFocused = true }
    }
}

struct LimitSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var amount = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    AmountField(text: $amount)
                } footer: {
                    Text("The most you want to spend each month. It starts fresh on the 1st.")
                }
            }
            .navigationTitle("Monthly limit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let cents = AmountField.cents(amount) { model.setLimit(cents) }
                        dismiss()
                    }
                    .disabled(AmountField.cents(amount) == nil)
                }
            }
        }
        .onAppear { if let limit = model.budget.limitCents { amount = AmountField.text(limit) } }
    }
}

struct PurchaseSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let purchase: Purchase?
    @State private var amount: String
    @State private var note: String
    @State private var date: Date

    init(purchase: Purchase?) {
        self.purchase = purchase
        _amount = State(initialValue: purchase.map { AmountField.text($0.cents) } ?? "")
        _note = State(initialValue: purchase?.note ?? "")
        _date = State(initialValue: purchase?.date ?? .now)
    }

    var body: some View {
        NavigationStack {
            Form {
                AmountField(text: $amount)
                TextField("What was it? (optional)", text: $note)
                DatePicker("Date", selection: $date, in: ...Date.now, displayedComponents: .date)
            }
            .navigationTitle(purchase == nil ? "Add purchase" : "Edit purchase")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }.disabled(AmountField.cents(amount) == nil)
                }
            }
        }
    }

    private func save() {
        if let cents = AmountField.cents(amount) {
            let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
            model.save(Purchase(id: purchase?.id ?? UUID(), cents: cents, date: date, note: trimmed))
        }
        dismiss()
    }
}

struct WidgetHelpSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Preview") {
                    // Read back from the shared folder, so this shows what the widget will get.
                    LeftRectangle(snapshot: SnapshotStore.load())
                        .frame(width: 172, height: 72)
                        .padding(12)
                        .background(.quaternary, in: .rect(cornerRadius: 16))
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("widgetPreview")
                }
                Section("Add it to your lock screen") {
                    Text("1. Lock your iPhone, then wake it and touch and hold the lock screen.")
                    Text("2. Tap Customize, then Lock Screen.")
                    Text("3. Tap the widget area below the clock.")
                    Text("4. Pick Budget and tap the size you like. Then tap Done.")
                }
                if !model.widgetIsReachable {
                    Section {
                        Label("The widget can't see your budget. The app needs to be installed again with app groups allowed.",
                              systemImage: "exclamationmark.triangle")
                    }
                }
            }
            .navigationTitle("Lock screen widget")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}
