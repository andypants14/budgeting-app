import BudgetCore
import SwiftUI

struct HomeView: View {
    private enum Sheet: Identifiable {
        case limit, widget, add, edit(Purchase)

        var id: String {
            switch self {
            case .limit: "limit"
            case .widget: "widget"
            case .add: "add"
            case .edit(let purchase): purchase.id.uuidString
            }
        }
    }

    @Environment(AppModel.self) private var model
    @State private var sheet: Sheet?

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            Group {
                if let snapshot = model.snapshot { budget(snapshot) } else { welcome }
            }
            .navigationTitle(model.now.formatted(.dateTime.month(.wide)))
            .toolbar {
                if model.snapshot != nil {
                    Menu("Options", systemImage: "ellipsis.circle") {
                        Button("Change monthly limit", systemImage: "dollarsign.circle") { sheet = .limit }
                        Button("Lock screen widget", systemImage: "lock.iphone") { sheet = .widget }
                    }
                }
            }
        }
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .limit: LimitSheet()
            case .widget: WidgetHelpSheet()
            case .add: PurchaseSheet(purchase: nil)
            case .edit(let purchase): PurchaseSheet(purchase: purchase)
            }
        }
        .alert("Something went wrong", isPresented: Binding(get: { model.problem != nil }, set: { if !$0 { model.problem = nil } })) {
            Button("OK") {}
        } message: {
            Text(model.problem ?? "")
        }
    }

    private var welcome: some View {
        ContentUnavailableView {
            Label("Set your monthly limit", systemImage: "dollarsign.circle")
        } description: {
            Text("Choose the most you want to spend each month. Purchases you add are taken off it.")
        } actions: {
            Button("Set limit") { sheet = .limit }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
        }
    }

    private func budget(_ snapshot: Snapshot) -> some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(snapshot.leftCents < 0 ? "Over budget by" : "Left to spend")
                        .foregroundStyle(.secondary)
                    Text(Money.string(abs(snapshot.leftCents)))
                        .font(.system(size: 52, weight: .bold, design: .rounded).monospacedDigit())
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                        .foregroundStyle(snapshot.leftCents < 0 ? Color.red : .primary)
                        .accessibilityIdentifier("amountLeft")
                    ProgressView(value: snapshot.fractionLeft)
                        .tint(snapshot.fractionLeft < 0.15 ? .red : .accentColor)
                        .accessibilityHidden(true)
                    Text("\(Money.string(snapshot.spentCents)) spent of \(Money.string(snapshot.limitCents))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 8)
            }
            Section("Purchases") {
                if model.purchases.isEmpty {
                    Text("Nothing yet this month.").foregroundStyle(.secondary)
                }
                ForEach(model.purchases) { purchase in
                    Button { sheet = .edit(purchase) } label: { row(purchase) }
                        .tint(.primary)
                }
                .onDelete { offsets in
                    let shown = model.purchases
                    for index in offsets { model.delete(shown[index]) }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button { sheet = .add } label: {
                Label("Add purchase", systemImage: "plus")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding()
        }
    }

    private func row(_ purchase: Purchase) -> some View {
        HStack {
            VStack(alignment: .leading) {
                Text(purchase.note.isEmpty ? "Purchase" : purchase.note)
                Text(purchase.date.formatted(.dateTime.weekday().month().day()))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(Money.string(purchase.cents)).monospacedDigit()
        }
    }
}
