import Foundation

/// Amounts are whole cents everywhere, so sums never pick up floating-point error.
public enum Money {
    /// Parses a typed amount such as "12", "12.5" or "$1,204.99". Returns nil for anything else.
    public static func cents(from text: String, decimalSeparator: String = ".") -> Int? {
        let grouping = decimalSeparator == "," ? "." : ","
        let cleaned = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: grouping, with: "")
            .replacingOccurrences(of: "$", with: "")
            .replacingOccurrences(of: decimalSeparator, with: ".")
        guard cleaned.range(of: #"^([0-9]{1,9}(\.[0-9]{0,2})?|\.[0-9]{1,2})$"#, options: .regularExpression) != nil
        else { return nil }
        let parts = cleaned.split(separator: ".", omittingEmptySubsequences: false)
        let fraction = parts.count > 1 ? String(parts[1]) : ""
        let padded = fraction.padding(toLength: 2, withPad: "0", startingAt: 0)
        return (Int(parts[0]) ?? 0) * 100 + (Int(padded) ?? 0)
    }

    /// "$1,954.50", or "$1,954" when `wholeDollars` is set. Whole dollars round down,
    /// so a small widget never shows more money than is really left.
    public static func string(_ cents: Int, wholeDollars: Bool = false) -> String {
        let magnitude = abs(cents)
        let roundsAway = wholeDollars && cents < 0 && magnitude % 100 != 0
        var dollars = String(magnitude / 100 + (roundsAway ? 1 : 0))
        var index = dollars.count - 3
        while index > 0 {
            dollars.insert(",", at: dollars.index(dollars.startIndex, offsetBy: index))
            index -= 3
        }
        let sign = cents < 0 ? "-" : ""
        if wholeDollars { return "\(sign)$\(dollars)" }
        let rest = magnitude % 100
        return "\(sign)$\(dollars).\(rest < 10 ? "0" : "")\(rest)"
    }
}
