import Foundation

/// Everything the widget shows, already worded by the app's screens.
struct WidgetText: Codable, Equatable {
    var title: String
    var amount: String
    var short: String
    var inline: String
    var fraction: Double
}

/// Hands the widget its text through a folder both the app and the widget can open.
enum WidgetStore {
    private static let baseGroup = "group.com.budgetleft.app"

    /// Tools that install the app with a personal Apple ID rename the shared folder, usually by adding
    /// a team id. The real name is in the signing profile (AltStore and SideStore also put it in Info.plist).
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

    private static var file: URL? { folder?.appendingPathComponent("widget.json") }

    static var isReachable: Bool { folder != nil }

    static func load() -> WidgetText? {
        guard let file, let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(WidgetText.self, from: data)
    }

    /// Returns false when the widget cannot be reached.
    static func save(_ text: WidgetText?) -> Bool {
        guard let file else { return false }
        guard let text else {
            try? FileManager.default.removeItem(at: file)
            return true
        }
        do {
            // Readable while the phone is locked, which a lock screen widget needs.
            try JSONEncoder().encode(text)
                .write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            return true
        } catch {
            return false
        }
    }
}
