import Foundation

/// What is said about the records of use and the notifications.
enum SignalText {
    typealias Text = LocalizedStringResource

    static let privacyPolicy = URL(string: "https://happ11quokka.github.io/yutpot/privacy.html")!

    static let usageQuestion = Text("놀이를 더 좋게 만들게 도와주시겠어요?", table: "Signals")
    static let usageWhat = Text("어떤 놀이를 하고 어디서 막히는지, 사용 기록을 Google Firebase로 보내 앱을 고치는 데만 써요.", table: "Signals")
    static let usageNever = Text("이름, 연락처, 움직임, 윷점 결과는 보내지 않아요. 설정에서 언제든 바꿀 수 있어요.", table: "Signals")
    static let send = Text("보내기", table: "Signals")
    static let doNotSend = Text("보내지 않기", table: "Signals")
    static let policy = Text("개인정보 처리방침", table: "Signals")
    static let usage = Text("사용 기록 보내기", table: "Signals")
    static let usageFooter = Text("앱을 고치는 데만 써요. 끄면 더 보내지 않고, 이 iPhone의 분석 ID를 지워요.", table: "Signals")

    static let noticeQuestion = Text("다음에도 불러 드릴까요?", table: "Signals")
    static let noticeWhat = Text("명절과 새 책 소식, 끝내지 않은 판을 알려 드려요. 종류는 설정에서 고를 수 있어요.", table: "Signals")
    static let getNotices = Text("알림 받기", table: "Signals")
    static let later = Text("나중에", table: "Signals")

    static let notices = Text("알림", table: "Signals")
    static let news = Text("명절과 새 소식", table: "Signals")
    static let match = Text("하던 판", table: "Signals")
    static let fortune = Text("오늘의 윷점", table: "Signals")
    static let time = Text("알림 시각", table: "Signals")
    static let noticeFooter = Text("하던 판은 다음 날 저녁에 한 번만, 윷점은 매일 고른 시각에 알려요.", table: "Signals")
    static let areOff = Text("iPhone 설정에서 이 앱의 알림이 꺼져 있어요.", table: "Signals")
    static let openSettings = Text("설정 열기", table: "Signals")

    static let matchTitle = Text("하던 판이 기다려요", table: "Signals")
    static let matchBody = Text("달이 떴어요. 말을 마저 움직여 볼까요?", table: "Signals")
    static let fortuneBody = Text("윷을 세 번 던져 하늘에 물어보세요.", table: "Signals")
}
