import BudgetCore
import Foundation
import Observation
import WidgetKit

@MainActor @Observable
final class AppModel {
    private(set) var budget = Budget()
    private(set) var now = Date.now
    private(set) var widgetIsReachable = true
    var problem: String?

    /// False while the saved file exists but can't be read, so it is never overwritten with an empty budget.
    private var canSave = false
    private let file = URL.applicationSupportDirectory.appending(path: "budget.json")

    init() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-reset") { try? FileManager.default.removeItem(at: file) }
        #endif
        load()
        updateWidget()
    }

    var snapshot: Snapshot? { budget.snapshot(at: now) }
    var purchases: [Purchase] { budget.purchases(inMonthOf: now) }

    /// Picks up a new day or month, and retries a load that failed.
    func refresh() {
        now = .now
        if !canSave { load() }
        updateWidget()
    }

    func setLimit(_ cents: Int) { change { $0.limitCents = cents } }
    func save(_ purchase: Purchase) { change { $0.save(purchase) } }
    func delete(_ purchase: Purchase) { change { $0.delete(id: purchase.id) } }

    private func change(_ edit: (inout Budget) -> Void) {
        guard canSave else {
            problem = "Your saved budget couldn't be opened, so nothing was changed. Close the app and try again."
            return
        }
        var edited = budget
        edit(&edited)
        do {
            try FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
            try JSONEncoder().encode(edited).write(to: file, options: [.atomic, .completeFileProtection])
            budget = edited
            now = .now
            updateWidget()
        } catch {
            problem = "That couldn't be saved. Check that your iPhone has free storage and try again."
        }
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: file.path) else {
            canSave = true
            return
        }
        do {
            budget = try JSONDecoder().decode(Budget.self, from: Data(contentsOf: file))
            canSave = true
        } catch {
            problem = "Your saved budget couldn't be opened. Close the app and try again."
        }
    }

    private func updateWidget() {
        guard canSave else { return }
        widgetIsReachable = SnapshotStore.save(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
