import Foundation

@main
enum GameClockTests {
    static func main() {
        let clock = GameClock()
        func date(_ seconds: Double) -> Date { Date(timeIntervalSince1970: seconds) }
        func equal<T: Equatable>(_ actual: T, _ expected: T, _ message: String) {
            precondition(actual == expected, "\(message): got \(actual), expected \(expected)")
        }
        equal(clock.digits(at: date(0), use24Hour: true), "00:00", "Unix epoch")
        equal(clock.digits(at: date(0), use24Hour: false), "12:00", "12-hour midnight")
        equal(clock.meridiem(at: date(0)), "AM", "Midnight suffix")
        equal(clock.minute(at: date(1.999)), 0, "Before minute boundary")
        equal(clock.minute(at: date(2)), 1, "Two real seconds per game minute")
        equal(clock.digits(at: date(1440), use24Hour: false), "12:00", "Noon")
        equal(clock.meridiem(at: date(1440)), "PM", "Noon suffix")
        equal(clock.digits(at: date(2879.99), use24Hour: true), "23:59", "End of game day")
        equal(clock.seconds(at: date(2880)), 0, "48-minute rollover")
        equal(clock.digits(at: date(-2), use24Hour: true), "23:59", "Negative epoch")
        equal(GameClock(offset: -60).digits(at: date(0), use24Hour: true), "23:59", "Negative offset wrap")
        equal(GameClock(offset: 60).digits(at: date(2878), use24Hour: true), "00:00", "Positive offset wrap")
        equal(clock.isNight(at: date(599.99)), true, "Before 05:00")
        equal(clock.isNight(at: date(600)), false, "At 05:00")
        equal(clock.isNight(at: date(2639.99)), false, "Before 22:00")
        equal(clock.isNight(at: date(2640)), true, "At 22:00")
        equal(clock.nextBoundary(at: date(2640)).seconds, 840, "Night crosses midnight")
        equal(clock.nextBoundary(at: date(600)).seconds, 2040, "Day duration")
        equal(clock.nextBoundary(at: date(599.99)).seconds, 1, "Countdown rounds up")
        for target in [(0, 0), (23, 59), (5, 17)] {
            let now = date(1_799_999_999.25)
            let offset = GameClock.calibrationOffset(hour: target.0, minute: target.1, at: now)
            let calibrated = GameClock(offset: offset)
            equal(calibrated.hour(at: now), target.0, "Calibration hour")
            equal(calibrated.minute(at: now), target.1, "Calibration minute")
            equal(calibrated.minute(at: now.addingTimeInterval(2)), (target.1 + 1) % 60, "Calibrated clock advances")
        }
        for invalid in ["", "24:00", "12:60", "-1:00", "12:3", "12:00 PM", "12::00", "ab:cd", "１２:００"] {
            precondition(GameClock.parseTime(invalid) == nil, "Accepted invalid input: \(invalid)")
        }
        equal(GameClock.parseTime(" 9:05 ")?.hour, 9, "Parse hour")
        equal(GameClock.parseTime("23:59")?.minute, 59, "Parse minute")
        // A fixed contemporary timestamp also matches the JavaScript Date(Unix ms × 30) reference.
        equal(clock.digits(at: date(1_700_000_000), use24Hour: true), "18:40", "Reference timestamp")
        print("All clock tests passed (rollover, rate, calibration, parsing, day/night, reference timestamp).")
    }
}
