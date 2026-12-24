import MatchRecords
import SwiftUI

@main
struct YutPotApp: App {
    @State private var records = MatchRecords(folder: recordsFolder)

    var body: some Scene {
        WindowGroup {
            HomeTabs(records: records)
                .task { ThrowScenery.preload() }
                #if DEBUG
                .modifier(TestAids())
                #endif
        }
    }

    private static var recordsFolder: URL {
        let folder = URL.applicationSupportDirectory.appending(path: "Records")
        #if DEBUG
        // For tests: `-forgetRecords YES` starts like a fresh install.
        if UserDefaults.standard.bool(forKey: "forgetRecords") { try? FileManager.default.removeItem(at: folder) }
        #endif
        return folder
    }
}
