import SwiftUI

/// Whether records of use may be sent. Both answers look alike, and nothing is sent before one is given.
struct UsageQuestion: View {
    let answer: (Bool) -> Void

    var body: some View {
        QuestionPage(symbol: "sparkle.magnifyingglass", title: SignalText.usageQuestion, lines: [SignalText.usageWhat, SignalText.usageNever], link: true) {
            Button { answer(false) } label: { Text(SignalText.doNotSend).frame(maxWidth: .infinity) }
                .buttonStyle(.bordered).accessibilityIdentifier("do not send")
            Button { answer(true) } label: { Text(SignalText.send).frame(maxWidth: .infinity) }
                .buttonStyle(.bordered).accessibilityIdentifier("send")
        }
        .interactiveDismissDisabled()
    }
}

/// Before the system's question, which can be asked only once and says nothing about what comes.
struct NoticeQuestion: View {
    let notices: Notices

    var body: some View {
        QuestionPage(symbol: "bell", title: SignalText.noticeQuestion, lines: [SignalText.noticeWhat], link: false) {
            Button { answer(false) } label: { Text(SignalText.later).frame(maxWidth: .infinity) }
                .buttonStyle(.bordered).accessibilityIdentifier("later")
            Button { answer(true) } label: { Text(SignalText.getNotices).frame(maxWidth: .infinity) }
                .prominentStyle().accessibilityIdentifier("get notices")
        }
        .interactiveDismissDisabled()
    }

    private func answer(_ isYes: Bool) { Task { await notices.answer(isYes) } }
}

private struct QuestionPage<Buttons: View>: View {
    let symbol: String
    let title: LocalizedStringResource
    let lines: [LocalizedStringResource]
    let link: Bool
    @ViewBuilder let buttons: Buttons
    @State private var height: CGFloat = 380

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Image(systemName: symbol).font(.system(size: 34)).foregroundStyle(Color("AccentColor")).accessibilityHidden(true)
                Text(title).font(.brush(.title)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                ForEach(lines.indices, id: \.self) { Text(lines[$0]) }
                if link { Link(destination: SignalText.privacyPolicy) { Text(SignalText.policy).underline().frame(minHeight: 44) } }
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 24)
            .padding(.top, 32)
            .padding(.bottom, 12)
            .frame(maxWidth: .infinity)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 + 96 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            ButtonRow { buttons }
                .controlSize(.extraLarge)
                .besideOthers()
                .padding(.horizontal)
                .padding(.vertical, 12)
        }
        .background { NightPaper().ignoresSafeArea() }
        // A sheet does not get the one of the tabs.
        .tint(Color("AccentColor"))
        .presentationDetents([.height(height), .large])
    }
}

/// The part of the settings about records of use and notifications.
struct SignalSettings: View {
    private let usage = Usage.shared, notices = Notices.shared
    @Environment(\.openURL) private var openURL

    var body: some View {
        Section {
            toggle(.news, SignalText.news)
            toggle(.match, SignalText.match)
            toggle(.fortune, SignalText.fortune)
            if notices.isOn(.fortune) {
                DatePicker(selection: fortuneTime, displayedComponents: .hourAndMinute) { Text(SignalText.time) }.accessibilityIdentifier("notice time")
            }
            if notices.isAllowed == false, !notices.wanted.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text(SignalText.areOff).font(.footnote).foregroundStyle(.secondary)
                    Button { if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) } } label: { Text(SignalText.openSettings) }
                        .accessibilityIdentifier("open settings")
                }
            }
        } header: {
            Text(SignalText.notices)
        } footer: {
            Text(SignalText.noticeFooter)
        }
        Section {
            Toggle(isOn: Binding { usage.isAllowed == true } set: { usage.answer($0) }) { Text(SignalText.usage) }.accessibilityIdentifier("usage")
            Link(destination: SignalText.privacyPolicy) { Text(SignalText.policy) }
        } footer: {
            Text(SignalText.usageFooter)
        }
    }

    private func toggle(_ notice: Notices.Kind, _ name: LocalizedStringResource) -> some View {
        Toggle(isOn: Binding { notices.wanted.contains(notice) } set: { isOn in Task { await notices.set(notice, isOn: isOn) } }) { Text(name) }
            .accessibilityIdentifier("notice-\(notice.rawValue)")
    }

    private var fortuneTime: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: notices.fortuneTime / 60, minute: notices.fortuneTime % 60, second: 0, of: .now) ?? .now
        } set: { date in
            let time = Calendar.current.dateComponents([.hour, .minute], from: date)
            notices.setFortuneTime((time.hour ?? 9) * 60 + (time.minute ?? 0))
        }
    }
}
