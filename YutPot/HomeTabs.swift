import MatchRecords
import SwiftUI

/// The top level: one tab for each way to play.
struct HomeTabs: View {
    enum Page: String { case match, fortune }

    let records: MatchRecords
    @State private var page = initialPage

    var body: some View {
        TabView(selection: $page) {
            Tab("윷놀이", systemImage: "circle.grid.cross", value: Page.match) { SetupScreen(records: records) }
            Tab("윷점", systemImage: "sparkles", value: Page.fortune) {
                NavigationStack {
                    ScrollView { FortuneEntry().padding() }.navigationTitle("윷점")
                }
            }
        }
    }

    private static var initialPage: Page {
        #if DEBUG
        // For tests: `-screen fortune` opens that tab.
        if let page = UserDefaults.standard.string(forKey: "screen").flatMap(Page.init) { return page }
        #endif
        return .match
    }
}
