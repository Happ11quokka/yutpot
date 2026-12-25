import MatchRecords
import SwiftUI

/// The top level: one tab for each way to play.
struct HomeTabs: View {
    enum Page: String { case match, toolbox, fortune, library }

    let records: MatchRecords
    let opening: MatchModel?
    @State private var page = initialPage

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
    }

    private static var initialPage: Page {
        #if DEBUG
        // For tests: `-screen fortune`, `toolbox` or `library` opens that tab.
        if let page = UserDefaults.standard.string(forKey: "screen").flatMap(Page.init) { return page }
        #endif
        return .match
    }
}
