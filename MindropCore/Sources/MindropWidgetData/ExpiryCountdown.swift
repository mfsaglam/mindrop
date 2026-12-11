import Foundation

/// When a temporary memory counts down: in its last day, in the widgets and the Live
/// Activity alike. Further away a timer would read "61319:59:59", so they show the date.
public enum ExpiryCountdown {
    /// How long before its expiry a memory starts counting down.
    public static let window: TimeInterval = 24 * 60 * 60

    /// What to count down at `date`: to the expiry, in its last day; nil before that and
    /// once it has expired. The system draws the timer (`Text(timerInterval:)`).
    public static func interval(until expiresAt: Date, at date: Date) -> ClosedRange<Date>? {
        guard expiresAt > date, expiresAt.timeIntervalSince(date) <= window else { return nil }
        return date...expiresAt
    }

    /// When the countdown starts.
    public static func start(for expiresAt: Date) -> Date {
        expiresAt.addingTimeInterval(-window)
    }
}
