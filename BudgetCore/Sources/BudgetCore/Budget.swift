import Foundation

/// One purchase the user typed in.
public struct Purchase: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var cents: Int
    public var date: Date
    public var note: String

    public init(id: UUID = UUID(), cents: Int, date: Date, note: String) {
        self.id = id
        self.cents = cents
        self.date = date
        self.note = note
    }
}

public struct Budget: Codable, Equatable, Sendable {
    /// The most the user wants to spend each month. nil until they choose one.
    public var limitCents: Int?
    public private(set) var purchases: [Purchase] = []

    public init() {}

    /// This month's purchases, newest first.
    public func purchases(inMonthOf now: Date, calendar: Calendar = .current) -> [Purchase] {
        purchases
            .filter { calendar.isDate($0.date, equalTo: now, toGranularity: .month) }
            .sorted { $0.date > $1.date }
    }

    public func snapshot(at now: Date, calendar: Calendar = .current) -> Snapshot? {
        guard let limitCents, let month = calendar.dateInterval(of: .month, for: now) else { return nil }
        let spent = purchases(inMonthOf: now, calendar: calendar).reduce(0) { $0 + $1.cents }
        return Snapshot(limitCents: limitCents, spentCents: spent, monthEnd: month.end)
    }

    /// Adds a purchase, or replaces the one with the same id.
    public mutating func save(_ purchase: Purchase) {
        if let index = purchases.firstIndex(where: { $0.id == purchase.id }) {
            purchases[index] = purchase
        } else {
            purchases.append(purchase)
        }
    }

    public mutating func delete(id: UUID) {
        purchases.removeAll { $0.id == id }
    }
}

/// The only thing the widget is given: totals, not purchases.
public struct Snapshot: Codable, Equatable, Sendable {
    public var limitCents: Int
    public var spentCents: Int
    public var monthEnd: Date

    public init(limitCents: Int, spentCents: Int, monthEnd: Date) {
        self.limitCents = limitCents
        self.spentCents = spentCents
        self.monthEnd = monthEnd
    }

    public var leftCents: Int { limitCents - spentCents }

    public var fractionLeft: Double {
        guard limitCents > 0 else { return 0 }
        return min(1, max(0, Double(leftCents) / Double(limitCents)))
    }

    /// Once the month is over the full limit is available again, even if the app was not opened.
    public func rolledOver(at date: Date) -> Snapshot {
        guard date >= monthEnd else { return self }
        return Snapshot(limitCents: limitCents, spentCents: 0, monthEnd: .distantFuture)
    }
}
