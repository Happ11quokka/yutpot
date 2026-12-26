import MatchRecords
import Signals
import SwiftUI
import ThrowDetection

/// The top level: one tab for each way to play.
struct HomeTabs: View {
    enum Page: String { case match, toolbox, fortune, library }

    let records: MatchRecords
    let opening: MatchModel?
    @State private var page = initialPage
    @State private var asksAboutUsage = Self.isToAskAboutUsage
    private let input = ThrowInput.shared, notices = Notices.shared

    var body: some View {
        TabView(selection: $page) {
            Tab("윷놀이", systemImage: "circle.grid.cross", value: Page.match) { SetupScreen(records: records, opening: opening) }
            Tab(value: Page.toolbox) { ToolboxScreen() } label: { Label { Text(ToolboxText.title) } icon: { Image(systemName: "dice") } }
            Tab("윷점", systemImage: "sparkles", value: Page.fortune) { FortuneScreen() }
            Tab(value: Page.library) { LibraryScreen() } label: { Label { Text(LibraryText.title) } icon: { Image(systemName: "books.vertical") } }
        }
        // It is always night here.
        .preferredColorScheme(.dark)
        .tint(Color("AccentColor"))
        .sheet(isPresented: $asksAboutUsage) {
            UsageQuestion { isYes in
                Usage.shared.answer(isYes)
                // It began before anybody could be asked.
                if let opening { Usage.shared.log(.matchStart(opening.settings, .firstLaunch)) }
                asksAboutUsage = false
            }
        }
        .sheet(isPresented: Bindable(notices).isAsking) { NoticeQuestion(notices: notices) }
        .onChange(of: notices.target, initial: true) { _, target in
            guard let target else { return }
            page = Page(target)
            notices.target = nil
        }
        .onChange(of: input.kind, initial: true) { old, kind in
            Usage.shared.set("throw_input", to: UsageEvent.Means(kind).rawValue)
            if old != kind { Usage.shared.log(.throwInputSelect(.init(kind))) }
        }
        .onChange(of: input.kind == .airPods ? input.airPods.status.report : nil) { _, report in
            if let report { Usage.shared.log(report) }
        }
    }

    private static var isToAskAboutUsage: Bool {
        #if DEBUG
        // Tests and screenshots want the screen itself. Xcode's Run passes `-asks YES`.
        if !UserDefaults.standard.bool(forKey: "asks") { return false }
        #endif
        return Usage.shared.isAllowed == nil
    }

    private static var initialPage: Page {
        #if DEBUG
        // For tests: `-screen fortune`, `toolbox` or `library` opens that tab.
        if let page = UserDefaults.standard.string(forKey: "screen").flatMap(Page.init) { return page }
        #endif
        return .match
    }
}

private extension HomeTabs.Page {
    init(_ target: NoticeTarget) {
        self = switch target {
        case .match: .match
        case .toolbox: .toolbox
        case .fortune: .fortune
        case .library: .library
        }
    }
}

extension UsageEvent.Means {
    init(_ kind: ThrowInput.Kind) { self = kind == .shake ? .shake : .airPods }
}

private extension AirPodsLink.Status {
    /// What is worth telling: that they work, or why not.
    var report: UsageEvent? {
        switch self {
        case .streaming: .airPodsReady
        case .permissionDenied: .airPodsTrouble("permission_denied")
        case .fitnessTrackingOff: .airPodsTrouble("fitness_tracking_off")
        case .notConnected: .airPodsTrouble("not_connected")
        case .disconnected: .airPodsTrouble("disconnected")
        case .noData: .airPodsTrouble("no_data")
        case .unsupportedHeadphones: .airPodsTrouble("unsupported")
        case .takenByOtherDevice: .airPodsTrouble("taken_by_other_device")
        case .permissionNotAsked, .waiting: nil
        }
    }
}
