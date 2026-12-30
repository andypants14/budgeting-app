import BudgetCore
import SwiftUI
import WidgetKit

struct LeftEntry: TimelineEntry {
    let date: Date
    let snapshot: Snapshot?
}

struct LeftProvider: TimelineProvider {
    private static let sample = Snapshot(limitCents: 200_000, spentCents: 75_000, monthEnd: .distantFuture)

    func placeholder(in context: Context) -> LeftEntry { LeftEntry(date: .now, snapshot: Self.sample) }

    func getSnapshot(in context: Context, completion: @escaping (LeftEntry) -> Void) {
        let saved = SnapshotStore.load()?.rolledOver(at: .now)
        completion(LeftEntry(date: .now, snapshot: saved ?? (context.isPreview ? Self.sample : nil)))
    }

    /// The app reloads the widget after every change. The only change that happens by itself is a new month.
    func getTimeline(in context: Context, completion: @escaping (Timeline<LeftEntry>) -> Void) {
        let now = Date.now
        let saved = SnapshotStore.load()
        var entries = [LeftEntry(date: now, snapshot: saved?.rolledOver(at: now))]
        if let saved, saved.monthEnd > now {
            entries.append(LeftEntry(date: saved.monthEnd, snapshot: saved.rolledOver(at: saved.monthEnd)))
        }
        completion(Timeline(entries: entries, policy: .never))
    }
}

struct LeftWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: LeftEntry

    var body: some View {
        content.containerBackground(.clear, for: .widget)
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .accessoryInline:
            if let left = entry.snapshot?.leftCents {
                Text(left < 0 ? "\(Money.string(-left)) over budget" : "\(Money.string(left)) left")
            } else {
                Text("Set your budget")
            }
        case .accessoryCircular:
            Gauge(value: entry.snapshot?.fractionLeft ?? 0) {
                Text("left")
            } currentValueLabel: {
                Text(entry.snapshot.map { Money.string($0.leftCents, wholeDollars: true) } ?? "--")
                    .minimumScaleFactor(0.4)
            }
            .gaugeStyle(.accessoryCircular)
        default:
            LeftRectangle(snapshot: entry.snapshot)
        }
    }
}

@main
struct BudgetWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MoneyLeft", provider: LeftProvider()) { LeftWidgetView(entry: $0) }
            .configurationDisplayName("Money left")
            .description("What you have left to spend this month.")
            .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}
