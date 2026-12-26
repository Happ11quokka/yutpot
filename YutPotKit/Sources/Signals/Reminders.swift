import Foundation

/// When to remind of a match that was left unfinished: the next evening, and only once for each match.
public struct MatchReminder: Codable, Equatable, Sendable {
    public let match: UUID
    public let date: Date

    /// - Parameter last: the reminder set before this one, whether it came or not.
    /// - Returns: nil if this match was already reminded of.
    public init?(for match: UUID, now: Date, last: MatchReminder?, calendar: Calendar = .current) {
        if let last, last.match == match, last.date <= now { return nil }
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: now),
              let evening = calendar.date(bySettingHour: 19, minute: 0, second: 0, of: tomorrow) else { return nil }
        self.match = match
        date = evening
    }
}

/// The FCM topic the news come from. Each language has its own, because a push is written in one.
public enum NewsTopic {
    /// - Parameter language: as the app is shown in, such as "ko" or "zh-Hans".
    public static func name(language: String, isTest: Bool) -> String { "\(isTest ? "test" : "news")_\(language)" }
}

/// A place that a tapped notification leads to. The raw value is what a push has under `screen`.
public enum NoticeTarget: String, CaseIterable, Sendable { case match, toolbox, fortune, library }
