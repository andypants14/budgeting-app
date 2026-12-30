import SwiftUI
import WidgetKit

struct LeftEntry: TimelineEntry {
    let date: Date
    let text: WidgetText?
}

struct LeftProvider: TimelineProvider {
    private static let sample = WidgetText(
        title: "Left to spend", amount: "$1,250.00", short: "$1,250", inline: "$1,250.00 left", fraction: 0.625)

    func placeholder(in context: Context) -> LeftEntry { LeftEntry(date: .now, text: Self.sample) }

    func getSnapshot(in context: Context, completion: @escaping (LeftEntry) -> Void) {
        completion(LeftEntry(date: .now, text: WidgetStore.load() ?? (context.isPreview ? Self.sample : nil)))
    }

    /// Nothing changes by itself. The app reloads the widget after every edit.
    func getTimeline(in context: Context, completion: @escaping (Timeline<LeftEntry>) -> Void) {
        completion(Timeline(entries: [LeftEntry(date: .now, text: WidgetStore.load())], policy: .never))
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
            Text(entry.text?.inline ?? "Set your budget")
        case .accessoryCircular:
            Gauge(value: min(1, max(0, entry.text?.fraction ?? 0))) {
                Text("left")
            } currentValueLabel: {
                Text(entry.text?.short ?? "--").minimumScaleFactor(0.4)
            }
            .gaugeStyle(.accessoryCircular)
        default:
            rectangle.frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder private var rectangle: some View {
        if let text = entry.text {
            VStack(alignment: .leading, spacing: 2) {
                Text(text.title).font(.caption).foregroundStyle(.secondary)
                Text(text.amount)
                    .font(.title2.bold().monospacedDigit())
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                ProgressView(value: min(1, max(0, text.fraction))).tint(.primary)
            }
        } else {
            Text("Open Budget to set your monthly limit").font(.caption)
        }
    }
}

@main
struct BudgetWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MoneyLeft", provider: LeftProvider()) { LeftWidgetView(entry: $0) }
            .configurationDisplayName("Money left")
            .description("What you have left to spend.")
            .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}
