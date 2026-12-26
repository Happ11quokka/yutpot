import Foundation
import Testing
@testable import Signals

struct ReminderTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul")!
        return calendar
    }()

    private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2027, month: 2, day: day, hour: hour, minute: minute))!
    }

    @Test(arguments: [0, 9, 19, 23]) func itComesTheNextEvening(_ hour: Int) throws {
        let reminder = try #require(MatchReminder(for: UUID(), now: date(6, hour, 30), last: nil, calendar: calendar))
        #expect(reminder.date == date(7, 19))
    }

    @Test func aMatchIsRemindedOfOnlyOnce() throws {
        let match = UUID()
        let first = try #require(MatchReminder(for: match, now: date(6, 12), last: nil, calendar: calendar))
        // Played on before it came: later.
        #expect(MatchReminder(for: match, now: date(7, 12), last: first, calendar: calendar)?.date == date(8, 19))
        // It came.
        #expect(MatchReminder(for: match, now: date(7, 20), last: first, calendar: calendar) == nil)
        #expect(MatchReminder(for: UUID(), now: date(7, 20), last: first, calendar: calendar)?.date == date(8, 19))
    }

    /// Firebase allows only these characters in the name of a topic.
    @Test(arguments: ["ko", "zh-Hans", "es-419"]) func everyLanguageHasATopic(_ language: String) {
        for isTest in [true, false] {
            #expect(NewsTopic.name(language: language, isTest: isTest).wholeMatch(of: /[a-zA-Z0-9\-_.~%]+/) != nil)
        }
        #expect(NewsTopic.name(language: "ko", isTest: false) == "news_ko")
    }
}
