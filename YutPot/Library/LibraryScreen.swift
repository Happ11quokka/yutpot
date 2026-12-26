import SwiftUI

/// A shelf of books, each about something that is in the app.
struct LibraryScreen: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var open: [Book] = Self.initiallyOpen

    var body: some View {
        NavigationStack(path: $open) {
            GeometryReader { geometry in
                let columns = textSize.isAccessibilitySize ? 2 : 3, width = geometry.size.width - 24
                ScrollView {
                    VStack(spacing: 14) {
                        ForEach(Array(stride(from: 0, to: Book.all.count, by: columns)), id: \.self) { start in
                            ShelfRow(books: Array(Book.all[start..<min(start + columns, Book.all.count)]), columns: columns, width: width)
                        }
                    }
                    .padding(12)
                }
            }
            .background { NightPaper().ignoresSafeArea() }
            .logsScreen(.library)
            .navigationTitle(Text(LibraryText.title))
            .navigationDestination(for: Book.self) { BookPage(book: $0) }
        }
    }

    private static var initiallyOpen: [Book] {
        #if DEBUG
        // For screenshots: `-screen library -book stars -scene 2` opens there.
        if let id = UserDefaults.standard.string(forKey: "book") { return Book.all.filter { $0.id == id } }
        #endif
        return []
    }
}

/// One compartment of the shelf, with the titles under it.
private struct ShelfRow: View {
    let books: [Book]
    let columns: Int
    let width: CGFloat

    var body: some View {
        let height = width / CGFloat(columns) * 1.36, cell = width * 0.94 / CGFloat(columns)
        HStack(alignment: .top, spacing: 0) {
            ForEach(books) { book in
                NavigationLink(value: book) {
                    VStack(spacing: 0) {
                        Cover(book: book)
                            .frame(width: height * 0.80 * 297 / 418, height: height * 0.80)
                            .shadow(color: .black.opacity(0.6), radius: 5, x: 3, y: 1)
                            .frame(width: cell, height: height * 0.945, alignment: .bottom)
                            .padding(.bottom, height * 0.055)
                        Text(book.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.ink)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 4)
                            .padding(.top, 8)
                    }
                    .frame(width: cell)
                    .contentShape(.rect)
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel(Text(book.title))
                .accessibilityIdentifier("book-\(book.id)")
            }
        }
        .padding(.horizontal, width * 0.03)
        .frame(width: width, alignment: .leading)
        .background(alignment: .top) { Image(file: "shelf.jpg").resizable().frame(width: width, height: height).accessibilityHidden(true) }
    }
}

/// The cover: a puppet, and the title down the paper strip where the language is written that way.
private struct Cover: View {
    let book: Book

    var body: some View {
        Image(file: "book-\(book.cover.rawValue).png").resizable().overlay {
            GeometryReader { geometry in
                let size = geometry.size
                Image(file: "puppet-\(book.emblem).heic").resizable().scaledToFit()
                    .frame(width: size.width * 0.60)
                    .shadow(color: .black.opacity(0.4), radius: 2, x: 1, y: 2)
                    .position(x: size.width * 0.57, y: size.height * 0.70)
                let letters = LibraryText.isWrittenDown ? String(localized: book.title).filter(\.isLetter).map(String.init) : []
                let strip = CGSize(width: size.width * 0.175, height: size.height * 0.62)
                let letter = min(strip.width * 0.95, strip.height / CGFloat(max(letters.count, 1)))
                VStack(spacing: 0) {
                    ForEach(letters.indices, id: \.self) { Text(verbatim: letters[$0]).frame(height: letter) }
                }
                .font(.custom(BrushFont.name, fixedSize: letter))
                .foregroundStyle(Color.night)
                .frame(width: strip.width * 1.4, height: strip.height)
                .position(x: size.width * 0.163, y: size.height * 0.382)
            }
        }
    }
}

/// A book, open: scene after scene to leaf through, and on the last page where it is known from.
struct BookPage: View {
    let book: Book
    @State private var page: Int? = Self.initialPage
    /// Stands for this page where the sound asks who turned it on.
    @State private var soundOwner = SoundOwner()
    @State private var isOpen = false
    /// From 0, for the records of use.
    @State private var furthest = Self.initialPage
    @Environment(\.scenePhase) private var scenePhase
    private var last: Int { book.scenes.count }

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(0...last, id: \.self) { i in
                    Group { if i == last { sources } else { scene(i) } }.containerRelativeFrame([.horizontal, .vertical]).clipped()
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $page)
        .scrollIndicators(.hidden)
        .ignoresSafeArea()
        .background { Color.night.ignoresSafeArea() }
        .overlay(alignment: .bottom) { turner }
        .navigationTitle(Text(book.title))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .principal) { Text(book.title).font(.brush(.headline)).foregroundStyle(.ink) } }
        .clearTopEdge()
        .toolbarVisibility(.hidden, for: .tabBar)
        .toolbarBackground(.hidden, for: .navigationBar)
        .onAppear {
            isOpen = true
            Usage.shared.log(.screen(.book))
            Usage.shared.log(.bookOpen(book.id))
            GameFeedback.shared.isMusicMuted = true
            startSound()
        }
        .onDisappear {
            isOpen = false
            Usage.shared.log(.bookClose(book.id, furthest: min(furthest + 1, last), scenes: last, sawSources: furthest == last))
            GameFeedback.shared.isMusicMuted = false
            Announcer.shared.sayInstead("")
            GameFeedback.shared.stop(for: soundOwner)
        }
        .onChange(of: page) { furthest = max(furthest, page ?? 0) }
        .onChange(of: scenePhase) { _, phase in
            guard isOpen else { return }
            switch phase {
            case .active: startSound()
            case .background: GameFeedback.shared.stop(for: soundOwner)
            default: break
            }
        }
    }

    private final class SoundOwner {}

    /// Unless a game under this already has it on.
    private func startSound() {
        if !GameFeedback.shared.isActive { GameFeedback.shared.start(holdingAirPods: false, for: soundOwner) }
    }

    private static var initialPage: Int {
        #if DEBUG
        return UserDefaults.standard.integer(forKey: "scene")
        #else
        return 0
        #endif
    }

    private func scene(_ i: Int) -> some View {
        ShadowStage(scene: book.scenes[i])
            .overlay(alignment: .bottom) {
                Text(LibraryText.caption(i + 1, of: book))
                    .font(.brush(.title3))
                    .lineSpacing(BrushFont.scale < 1 ? 0 : 3)
                    .foregroundStyle(.ink)
                    .multilineTextAlignment(.center)
                    // Larger, and it would cover the play.
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .minimumScaleFactor(0.7)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity)
                    .onPaper()
                    .padding(.horizontal, 28)
                    .padding(.bottom, 108)
                    .accessibilityIdentifier("caption-\(i + 1)")
                    .announces(page == i ? String(localized: LibraryText.caption(i + 1, of: book)) : nil, replacing: true)
            }
    }

    private var sources: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text(LibraryText.sources).font(.brush(.title)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                ForEach(book.sources.indices, id: \.self) { i in
                    Link(destination: URL(string: book.sources[i])!) {
                        Text(LibraryText.source(i + 1, of: book)).multilineTextAlignment(.leading).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    }
                    .simultaneousGesture(TapGesture().onEnded { Usage.shared.log(.bookSourceOpen(book.id)) })
                }
            }
            .padding(24)
            .padding(.top, 110)
            .padding(.bottom, 100)
        }
        .background { NightPaper() }
    }

    /// Pages can also be turned without swiping.
    private var turner: some View {
        HStack(spacing: 24) {
            turn("chevron.left", by: -1, LibraryText.previous, "previous")
            HStack(spacing: 7) {
                ForEach(0...last, id: \.self) { i in Circle().fill(Color.accentColor.opacity(i == page ? 1 : 0.35)).frame(width: 7, height: 7) }
            }
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: "\((page ?? 0) + 1) / \(last + 1)"))
            turn("chevron.right", by: 1, LibraryText.next, "next page")
        }
        .padding(.bottom, 8)
    }

    private func turn(_ symbol: String, by step: Int, _ name: LocalizedStringResource, _ id: String) -> some View {
        let target = (page ?? 0) + step
        return Button { withAnimation { page = target } } label: { Image(systemName: symbol).touchArea() }
            .disabled(!(0...last).contains(target))
            .accessibilityLabel(Text(name))
            .accessibilityIdentifier(id)
    }
}

private extension View {
    /// iOS 26 blurs what scrolls under the bar. The clouds of the stage are meant to be seen there.
    @ViewBuilder func clearTopEdge() -> some View {
        if #available(iOS 26, *) { scrollEdgeEffectHidden(true, for: .top) } else { self }
    }
}

enum LibraryText {
    static let title = LocalizedStringResource("서가", table: "Library")
    static let sources = LocalizedStringResource("출처", table: "Library")
    static let next = LocalizedStringResource("다음 장면", table: "Library")
    static let previous = LocalizedStringResource("앞 장면", table: "Library")

    static func caption(_ number: Int, of book: Book) -> LocalizedStringResource { text("\(book.id).\(number)") }
    static func source(_ number: Int, of book: Book) -> LocalizedStringResource { text("\(book.id).source.\(number)") }
    fileprivate static func text(_ key: String) -> LocalizedStringResource { LocalizedStringResource(String.LocalizationValue(key), table: "Library") }

    /// Korean, Japanese and Chinese can run down the strip of a cover.
    static var isWrittenDown: Bool { ["ko", "ja", "zh"].contains { Bundle.main.preferredLocalizations.first?.hasPrefix($0) == true } }
}

extension Book {
    var title: LocalizedStringResource { LibraryText.text("\(id).title") }
}
