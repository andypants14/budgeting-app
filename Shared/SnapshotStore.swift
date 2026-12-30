import BudgetCore
import Foundation

/// Hands the totals from the app to the widget through a folder both can open.
enum SnapshotStore {
    private static let baseGroup = "group.com.budgetleft.app"

    /// Tools that install the app with a personal Apple ID rename the shared folder, usually by adding
    /// a team id. The real name is in the signing profile (and AltStore also puts it in Info.plist).
    private static let folder: URL? = {
        let renamed = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] ?? []
        let candidates = (renamed + groupsInSigningProfile()).filter { $0.contains(baseGroup) }.sorted() + [baseGroup]
        return candidates.lazy
            .compactMap { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) }
            .first
    }()

    private static func groupsInSigningProfile() -> [String] {
        guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let data = try? Data(contentsOf: url),
              let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex),
              let plist = try? PropertyListSerialization.propertyList(
                from: data.subdata(in: start.lowerBound..<end.upperBound), format: nil) as? [String: Any],
              let entitlements = plist["Entitlements"] as? [String: Any]
        else { return [] }
        return entitlements["com.apple.security.application-groups"] as? [String] ?? []
    }

    private static var file: URL? { folder?.appendingPathComponent("snapshot.json") }

    static func load() -> Snapshot? {
        guard let file, let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(Snapshot.self, from: data)
    }

    /// Returns false when the widget cannot be reached.
    static func save(_ snapshot: Snapshot?) -> Bool {
        guard let file else { return false }
        guard let snapshot else {
            try? FileManager.default.removeItem(at: file)
            return true
        }
        do {
            // Readable while the phone is locked, which a lock screen widget needs.
            try JSONEncoder().encode(snapshot)
                .write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            return true
        } catch {
            return false
        }
    }
}
