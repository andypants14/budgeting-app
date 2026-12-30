import BudgetCore
import SwiftUI

/// The wide lock screen widget. The app also shows it as a preview.
struct LeftRectangle: View {
    let snapshot: Snapshot?

    var body: some View {
        if let snapshot {
            VStack(alignment: .leading, spacing: 2) {
                Text(snapshot.leftCents < 0 ? "Over budget by" : "Left this month")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(Money.string(abs(snapshot.leftCents)))
                    .font(.title2.bold().monospacedDigit())
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                ProgressView(value: snapshot.fractionLeft)
                    .tint(.primary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Text("Open Budget to set your monthly limit")
                .font(.caption)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
