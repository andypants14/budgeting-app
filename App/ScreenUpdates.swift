import Foundation

/// One published version of the app's screens. Made by scripts/pack-screens.sh.
struct ScreenPackage: Codable, Equatable {
    /// When it was made, so a larger number is newer.
    var version: Int
    /// The oldest `ScreenHost.bridgeVersion` these screens work with.
    var needs: Int
    var html: String
}

/// Keeps the screens that came with the app, the last downloaded version that worked,
/// and a newer download that has not been tried yet.
struct ScreenLibrary {
    private let folder: URL
    private let bundled: ScreenPackage
    private let defaults: UserDefaults

    init(folder: URL, bundled: ScreenPackage, defaults: UserDefaults = .standard) {
        self.folder = folder
        self.bundled = bundled
        self.defaults = defaults
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    private var workingFile: URL { folder.appending(path: "working.json") }
    private var untriedFile: URL { folder.appending(path: "untried.json") }

    private var badVersion: Int {
        get { defaults.integer(forKey: "badScreenVersion") }
        nonmutating set { defaults.set(newValue, forKey: "badScreenVersion") }
    }

    private func read(_ file: URL) -> ScreenPackage? {
        guard let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(ScreenPackage.self, from: data)
    }

    /// The newest version not known to be broken.
    func best() -> ScreenPackage {
        [read(untriedFile), read(workingFile), bundled].compactMap { $0 }
            .filter { $0 == bundled || ($0.version != badVersion && $0.needs <= ScreenHost.bridgeVersion) }
            .max { $0.version < $1.version } ?? bundled
    }

    func isWanted(_ package: ScreenPackage) -> Bool {
        package.version > best().version && package.version != badVersion
    }

    func add(_ package: ScreenPackage) throws {
        try JSONEncoder().encode(package).write(to: untriedFile, options: .atomic)
    }

    func markWorking(_ package: ScreenPackage) {
        guard package == read(untriedFile) else { return }
        try? FileManager.default.removeItem(at: workingFile)
        try? FileManager.default.moveItem(at: untriedFile, to: workingFile)
    }

    /// Returns false for the bundled version, which has nothing to fall back to.
    func markBroken(_ package: ScreenPackage) -> Bool {
        guard package != bundled else { return false }
        badVersion = package.version
        for file in [untriedFile, workingFile] where read(file) == package {
            try? FileManager.default.removeItem(at: file)
        }
        return true
    }
}

/// Fetches published screens. This is the only network request in the app, and it sends nothing about the user.
enum ScreenDownload {
    static let address = URL(string: "https://github.com/andypants14/budgeting-app/releases/download/screens/screens.json")!

    static func latest() async throws -> ScreenPackage {
        let session = URLSession(configuration: .ephemeral)
        defer { session.finishTasksAndInvalidate() }
        var request = URLRequest(url: address, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.setValue("Budget", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await session.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200, data.count < 5_000_000 else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(ScreenPackage.self, from: data)
    }
}
