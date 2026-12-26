import SwiftUI

/// The forfeit that came up, with the old text it goes back to.
struct ForfeitCard: View {
    let face: JuryeongguModel.Face

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        Group {
            if textSize.isAccessibilitySize {
                // Where large words leave no room for all of it, the button below opens the rest.
                ViewThatFits(in: .vertical) {
                    card(.all)
                    card(.withOldText)
                    card(.forfeitOnly)
                }
            } else {
                // There is always room. `ViewThatFits` left out the old meaning of four faces all the same.
                card(.all)
            }
        }
        .announces("\(JuryeongguText.forfeit(face)). \(String(localized: JuryeongguText.oldMeaning)): \(JuryeongguText.meaning(face))")
    }

    private enum Amount { case all, withOldText, forfeitOnly }

    private func card(_ amount: Amount) -> some View {
        VStack(spacing: 6) {
            Text(JuryeongguText.forfeit(face))
                .font(.brush(.title2))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("status")
            VStack(spacing: 2) {
                if amount != .forfeitOnly { OldText(face: face) }
                if amount == .all {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(JuryeongguText.oldMeaning).foregroundStyle(Color.ink.opacity(0.7))
                        Text(JuryeongguText.meaning(face)).fixedSize(horizontal: false, vertical: true).accessibilityIdentifier("meaning")
                    }
                    if JuryeongguText.dispute(face) != nil {
                        Text(JuryeongguText.disputed).font(.footnote).foregroundStyle(Color.ink.opacity(0.7)).accessibilityIdentifier("disputed")
                    }
                }
            }
            .font(.subheadline)
        }
        .multilineTextAlignment(.center)
        .besideOthers()
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .onPaper()
        .padding(.horizontal, 24)
        .padding(.vertical, 8)
    }
}

/// 禁聲作舞 금성작무
private struct OldText: View {
    let face: JuryeongguModel.Face
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
        layout {
            Text(verbatim: face.hanja).tracking(2).accessibilityHidden(true)
            Text(JuryeongguText.reading(face)).accessibilityIdentifier("reading")
        }
        .font(.headline)
    }
}

/// All fourteen faces to look at. One is open: its forfeit in large words, the old text beside it.
/// The story of the thing itself is a book in the library.
struct JuryeongguGuide: View, Identifiable, Equatable {
    let id = UUID()
    @State private var open: JuryeongguModel.Face
    @Environment(\.dismiss) private var dismiss
    @ScaledMetric(relativeTo: .headline) private var tile: CGFloat = 74

    /// - Parameter face: the one to open. Nil opens the first.
    init(face: JuryeongguModel.Face?) { _open = State(initialValue: face ?? JuryeongguModel.faces[0]) }

    static func == (a: Self, b: Self) -> Bool { a.id == b.id }

    var body: some View {
        NavigationStack {
            ScrollViewReader { scroll in ScrollView {
                VStack(spacing: 20) {
                    OpenFace(face: open).id(open.face).transition(.opacity)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: tile, maximum: tile * 1.4), spacing: 10)], spacing: 10) {
                        ForEach(JuryeongguModel.faces) { face in
                            Button { withAnimation(.easeInOut(duration: 0.2)) {
                                open = face
                                // On a short iPhone the card is out of view by now.
                                scroll.scrollTo("top", anchor: .top)
                            } } label: { FaceTile(face: face, isOpen: face.face == open.face) }
                                .buttonStyle(PressableStyle())
                                .accessibilityLabel("\(JuryeongguText.reading(face)). \(JuryeongguText.forfeit(face))")
                                .accessibilityAddTraits(face.face == open.face ? .isSelected : [])
                                .accessibilityIdentifier("face-\(face.face)")
                        }
                    }
                    NavigationLink { BookPage(book: .juryeonggu) } label: {
                        Label { Text(JuryeongguText.story) } icon: { Image(systemName: "book.closed") }.frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .accessibilityIdentifier("story")
                    Text(JuryeongguText.changed).font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                .padding()
                .id("top")
            } }
            .background { NightPaper().ignoresSafeArea() }
            .navigationTitle(Text(JuryeongguText.name))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { Text(JuryeongguText.done) }.accessibilityIdentifier("done")
                }
            }
        }
    }
}

/// The characters as they stand on the die: in columns, from the right.
private struct CarvedText: View {
    let hanja: String
    let size: CGFloat

    var body: some View {
        let characters = hanja.map(String.init), rows = characters.count > 4 ? 3 : 2
        HStack(alignment: .top, spacing: size * 0.12) {
            ForEach(Array(stride(from: 0, to: characters.count, by: rows)).reversed(), id: \.self) { start in
                VStack(spacing: 0) {
                    ForEach(characters[start..<min(start + rows, characters.count)], id: \.self) { Text(verbatim: $0) }
                }
            }
        }
        .font(.system(size: characters.count > 4 ? size * 0.76 : size, weight: .semibold, design: .serif))
        .foregroundStyle(.ink)
        .accessibilityHidden(true)
    }
}

private struct FaceTile: View {
    let face: JuryeongguModel.Face
    let isOpen: Bool
    @ScaledMetric(relativeTo: .headline) private var size: CGFloat = 22

    var body: some View {
        VStack(spacing: 4) {
            CarvedText(hanja: face.hanja, size: size).frame(minHeight: size * 2.5)
            Text(JuryeongguText.reading(face)).font(.caption2).foregroundStyle(.primary).lineLimit(2, reservesSpace: true).minimumScaleFactor(0.7).multilineTextAlignment(.center)
        }
        .padding(8)
        .frame(maxWidth: .infinity)
        .background(isOpen ? Color.accentColor.opacity(0.28) : Color.dusk.opacity(0.88), in: .rect(cornerRadius: 14))
        .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Color.accentColor.opacity(isOpen ? 1 : 0.35), lineWidth: isOpen ? 2 : 1) }
    }
}

private struct OpenFace: View {
    let face: JuryeongguModel.Face
    @State private var showsMore = false
    @ScaledMetric(relativeTo: .title) private var size: CGFloat = 40

    private var more: [String] { [JuryeongguText.origin(face), JuryeongguText.dispute(face)].compactMap(\.self) }

    var body: some View {
        VStack(spacing: 14) {
            CarvedText(hanja: face.hanja, size: size)
            Text(JuryeongguText.forfeit(face)).font(.brush(.title)).foregroundStyle(.ink).accessibilityIdentifier("open forfeit")
            Text("\(Text(JuryeongguText.oldMeaning))  \(JuryeongguText.meaning(face))" as LocalizedStringKey).font(.subheadline).foregroundStyle(.secondary)
            if !more.isEmpty {
                Button { withAnimation { showsMore.toggle() } } label: {
                    Label { Text(JuryeongguText.more) } icon: { Image(systemName: showsMore ? "chevron.up" : "chevron.down") }.font(.footnote)
                }
                .touchArea()
                .accessibilityIdentifier("more")
                if showsMore {
                    ForEach(more, id: \.self) { Text($0).font(.footnote).foregroundStyle(.secondary) }
                }
            }
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .padding(20)
        .onPaper()
        .padding(.horizontal, 12)
        .padding(.top, 12)
        .accessibilityElement(children: .contain)
    }
}
