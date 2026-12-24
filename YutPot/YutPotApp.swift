import SwiftUI

@main
struct YutPotApp: App {
    var body: some Scene {
        WindowGroup { NavigationStack { MatchScreen() }.tint(.beamGreen) }
    }
}
