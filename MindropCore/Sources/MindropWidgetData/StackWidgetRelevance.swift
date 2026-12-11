import Foundation

/// How strongly a Smart Stack (the iPhone's widget stack, the watch's) should bring a
/// Mindrop widget to the top: only while a memory it shows is about to expire. The score
/// is relative to the widget's own other moments; one showing nothing urgent stays at 0.
public enum StackWidgetRelevance {
    /// The last stretch before an expiry, when the reminder has fired and the score peaks.
    public static let finalWindow: TimeInterval = 60 * 60

    /// 0 with nothing counting down; 50 while a shown memory is in its last day
    /// (`ExpiryCountdown`); 100 in its last hour.
    public static func score(for records: [StackWidgetSnapshot.Record], at date: Date) -> Float {
        let remaining = records.compactMap { record -> TimeInterval? in
            guard let expiresAt = record.expiresAt,
                  ExpiryCountdown.interval(until: expiresAt, at: date) != nil else { return nil }
            return expiresAt.timeIntervalSince(date)
        }
        guard let soonest = remaining.min() else { return 0 }
        return soonest <= finalWindow ? 100 : 50
    }

    /// When the score for a record changes besides its expiry and countdown start.
    static func finalStart(for expiresAt: Date) -> Date {
        expiresAt.addingTimeInterval(-finalWindow)
    }
}
