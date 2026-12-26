import MatchRecords
import Signals
import SwiftUI

@main
struct YutPotApp: App {
    @UIApplicationDelegateAdaptor private var delegate: AppDelegate
    @State private var records: MatchRecords
    private let opening: MatchModel?
    @Environment(\.scenePhase) private var scenePhase

    init() {
        BrushFont.install()
        let records = MatchRecords(folder: RecordsFolder.url)
        _records = State(initialValue: records)
        opening = Self.opening(records)
    }

    var body: some Scene {
        WindowGroup {
            HomeTabs(records: records, opening: opening)
                .task { ThrowScenery.preload() }
                .task { await Notices.shared.refresh() }
                .onChange(of: scenePhase) {
                    switch scenePhase {
                    case .active:
                        records.readAgain()
                        Task { await Notices.shared.refresh() }
                    case .background: Notices.shared.leave(unfinished: records.current?.id)
                    default: break
                    }
                }
                #if DEBUG
                .modifier(TestAids())
                #endif
        }
    }

    /// Whoever opens the app for the first time can shake right away, against the computer. Nil at every later start.
    private static func opening(_ records: MatchRecords) -> MatchModel? {
        #if DEBUG
        if let staged = SavedMatch.staged { return MatchModel(staged, records: records) }
        if RecordsFolder.isForgetting { return nil }
        #endif
        return records.isNew ? MatchModel(records.begin(.forNewcomers), records: records) : nil
    }
}

/// Where everything that is kept lies: matches, settings and fortunes.
enum RecordsFolder {
    static let url: URL = {
        let folder = URL.applicationSupportDirectory.appending(path: "Records")
        #if DEBUG
        if isForgetting || UserDefaults.standard.bool(forKey: "firstLaunch") {
            try? FileManager.default.removeItem(at: folder)
            UserDefaults.standard.removeObject(forKey: SetupScreen.modeKey)
            if !isForgetting { ["sendsUsage", "notices", "askedAboutNotices"].forEach(UserDefaults.standard.removeObject) }
        }
        #endif
        return folder
    }()

    #if DEBUG
    /// For tests: `-forgetRecords YES` starts with nothing saved but on the setup, as if the app had
    /// been opened before; `-firstLaunch YES` starts like a fresh install.
    static let isForgetting = UserDefaults.standard.bool(forKey: "forgetRecords")
    #endif
}
