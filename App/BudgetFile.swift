import Foundation

/// The budget, saved on the phone as JSON that only the screens interpret.
struct BudgetFile {
    let folder: URL
    private var file: URL { folder.appending(path: "budget.json") }

    /// nil when nothing has been saved yet. Throws when there is a file that can't be read,
    /// so it is never mistaken for an empty budget and overwritten.
    func load() throws -> String? {
        guard FileManager.default.fileExists(atPath: file.path) else { return nil }
        return try String(contentsOf: file, encoding: .utf8)
    }

    func save(_ json: String) throws {
        guard try JSONSerialization.jsonObject(with: Data(json.utf8)) is [String: Any] else {
            throw CocoaError(.propertyListWriteInvalid)
        }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(json.utf8).write(to: file, options: [.atomic, .completeFileProtection])
    }

    /// Keeps a copy from before each new version of the screens, in case one damages the budget.
    func backUp(before version: Int) {
        let copy = folder.appending(path: "budget-before-\(version).json")
        guard !FileManager.default.fileExists(atPath: copy.path) else { return }
        try? FileManager.default.copyItem(at: file, to: copy)
        let copies = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil))?
            .filter { $0.lastPathComponent.hasPrefix("budget-before-") }
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending } ?? []
        for old in copies.dropLast(5) { try? FileManager.default.removeItem(at: old) }
    }
}
