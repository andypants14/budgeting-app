import XCTest
@testable import BudgetCore

final class BudgetTests: XCTestCase {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        return calendar
    }()

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    func testMoneyParsing() {
        XCTAssertEqual(Money.cents(from: "12"), 1200)
        XCTAssertEqual(Money.cents(from: "12.5"), 1250)
        XCTAssertEqual(Money.cents(from: "1,204.99"), 120_499)
        XCTAssertEqual(Money.cents(from: " $0.29 "), 29)
        XCTAssertEqual(Money.cents(from: "1.234,56", decimalSeparator: ","), 123_456)
        for bad in ["", ".", "abc", "1.2.3", "1e5", "-4", "1.005"] { XCTAssertNil(Money.cents(from: bad), bad) }
    }

    func testMoneyFormatting() {
        XCTAssertEqual(Money.string(195_450), "$1,954.50")
        XCTAssertEqual(Money.string(123_456_789), "$1,234,567.89")
        XCTAssertEqual(Money.string(-5), "-$0.05")
        XCTAssertEqual(Money.string(195_499, wholeDollars: true), "$1,954")
        XCTAssertEqual(Money.string(-50, wholeDollars: true), "-$1", "over budget must not read as $0")
    }

    func testOnlyThisMonthCounts() {
        var budget = Budget()
        XCTAssertNil(budget.snapshot(at: date(2027, 1, 5), calendar: calendar))
        budget.limitCents = 100_000
        budget.save(Purchase(cents: 4_550, date: date(2027, 1, 3), note: "Food"))
        budget.save(Purchase(cents: 9_900, date: date(2026, 12, 31, 23), note: "Last month"))
        let snapshot = budget.snapshot(at: date(2027, 1, 5), calendar: calendar)
        XCTAssertEqual(snapshot?.leftCents, 95_450)
        XCTAssertEqual(snapshot?.monthEnd, date(2027, 2, 1, 0))
    }

    func testEditAndDelete() {
        var budget = Budget()
        budget.limitCents = 10_000
        var purchase = Purchase(cents: 500, date: date(2027, 1, 3), note: "Coffee")
        budget.save(purchase)
        purchase.cents = 700
        budget.save(purchase)
        XCTAssertEqual(budget.snapshot(at: date(2027, 1, 5), calendar: calendar)?.leftCents, 9_300)
        budget.delete(id: purchase.id)
        XCTAssertEqual(budget.snapshot(at: date(2027, 1, 5), calendar: calendar)?.leftCents, 10_000)
    }

    func testSnapshotResetsWhenMonthEnds() {
        let snapshot = Snapshot(limitCents: 1000, spentCents: 1500, monthEnd: date(2027, 2, 1, 0))
        XCTAssertEqual(snapshot.rolledOver(at: date(2027, 1, 31, 23)).leftCents, -500)
        XCTAssertEqual(snapshot.fractionLeft, 0)
        XCTAssertEqual(snapshot.rolledOver(at: date(2027, 2, 1, 0)).leftCents, 1000)
    }
}
