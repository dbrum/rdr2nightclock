import Foundation

/// Community free-roam clock: Unix time × 30, interpreted as UTC.
/// Reference: https://github.com/jeanropke/RDOMap/blob/master/assets/js/scripts.js
struct GameClock {
    static let rate = 30.0
    static let day = 86_400.0
    var offset: TimeInterval = 0 // Game seconds, not real seconds.

    static func wrap(_ value: Double, by modulus: Double = day) -> Double {
        let remainder = value.truncatingRemainder(dividingBy: modulus)
        return remainder < 0 ? remainder + modulus : remainder
    }

    func seconds(at date: Date) -> Double {
        Self.wrap(date.timeIntervalSince1970 * Self.rate + offset)
    }

    func hour(at date: Date) -> Int { Int(seconds(at: date)) / 3600 }
    func minute(at date: Date) -> Int { Int(seconds(at: date)) / 60 % 60 }

    func digits(at date: Date, use24Hour: Bool) -> String {
        let h = hour(at: date)
        return String(format: use24Hour ? "%02d:%02d" : "%d:%02d",
                      use24Hour ? h : (h % 12 == 0 ? 12 : h % 12), minute(at: date))
    }

    func meridiem(at date: Date) -> String { hour(at: date) < 12 ? "AM" : "PM" }
    // These are RDO Map's day/night indicator boundaries, not a weather forecast.
    func isNight(at date: Date) -> Bool { hour(at: date) >= 22 || hour(at: date) < 5 }

    func nextBoundary(at date: Date) -> (label: String, seconds: Int) {
        let target = isNight(at: date) ? 5.0 * 3600 : 22.0 * 3600
        let remaining = Self.wrap(target - seconds(at: date)) / Self.rate
        return (isNight(at: date) ? "05:00" : "22:00", Int(ceil(remaining)))
    }

    static func calibrationOffset(hour: Int, minute: Int, at date: Date) -> TimeInterval {
        let target = Double(hour * 3600 + minute * 60)
        let delta = wrap(target - GameClock().seconds(at: date))
        return delta > day / 2 ? delta - day : delta
    }

    static func parseTime(_ input: String) -> (hour: Int, minute: Int)? {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = text.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2, (1...2).contains(parts[0].count), parts[1].count == 2,
              parts.allSatisfy({ $0.allSatisfy { $0.isASCII && $0.isNumber } }),
              let hour = Int(parts[0]), let minute = Int(parts[1]),
              (0...23).contains(hour), (0...59).contains(minute) else { return nil }
        return (hour, minute)
    }
}
