import Foundation

enum Formatters {
    /// "2024-05-17" -> "2024". Returns nil for missing/empty/malformed input.
    static func year(from date: String?) -> String? {
        guard let date, date.count >= 4 else { return nil }
        let year = String(date.prefix(4))
        return year.allSatisfy(\.isNumber) ? year : nil
    }

    /// 135 -> "2h 15m". Returns nil for missing or non-positive values.
    static func runtime(minutes: Int?) -> String? {
        guard let minutes, minutes > 0 else { return nil }
        let hours = minutes / 60
        let rest = minutes % 60
        switch (hours, rest) {
        case (0, _): return "\(rest)m"
        case (_, 0): return "\(hours)h"
        default: return "\(hours)h \(rest)m"
        }
    }

    /// 7.456 -> "7.5"
    static func rating(_ value: Double) -> String {
        String(format: "%.1f", value)
    }

    /// ISO-8601 timestamp from TMDB -> medium date, falls back to the raw prefix.
    static func reviewDate(_ iso: String) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let plain = ISO8601DateFormatter()
        guard let date = formatter.date(from: iso) ?? plain.date(from: iso) else {
            return String(iso.prefix(10))
        }
        return date.formatted(date: .abbreviated, time: .omitted)
    }
}
