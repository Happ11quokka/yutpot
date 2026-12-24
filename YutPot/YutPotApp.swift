import SwiftUI

@main
struct YutPotApp: App {
    var body: some Scene {
        WindowGroup {
            #if DEBUG
            // Until the home screen has it: `-screen fortune` opens the entry to the fortune.
            if UserDefaults.standard.string(forKey: "screen") == "fortune" { FortuneEntry().padding() } else { MatchScreen() }
            #else
            MatchScreen()
            #endif
        }
    }
}
