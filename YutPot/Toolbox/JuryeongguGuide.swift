import SwiftUI

/// The forfeit that came up, with the old text it goes back to.
struct ForfeitCard: View {
    let face: JuryeongguModel.Face

    var body: some View {
        // Where large words leave no room for all of it, the button below opens the rest.
        ViewThatFits(in: .vertical) {
            card(.all)
            card(.withOldText)
            card(.forfeitOnly)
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

/// What a juryeonggu is, and all fourteen faces.
struct JuryeongguGuide: View, Identifiable, Equatable {
    /// The one to open at. Nil opens at the beginning.
    let face: JuryeongguModel.Face?
    let id = UUID()
    @Environment(\.dismiss) private var dismiss

    static func == (a: Self, b: Self) -> Bool { a.id == b.id }

    var body: some View {
        NavigationStack {
            ScrollViewReader { list in
                List {
                    Section {
                        ForEach(JuryeongguText.about, id: \.key) { Text($0) }
                    } footer: {
                        Text(JuryeongguText.changed)
                    }
                    .nightRow()
                    Section {
                        ForEach(JuryeongguModel.faces) { face in
                            FaceRow(face: face)
                                .listRowBackground(face.face == self.face?.face ? Color.accentColor.opacity(0.28) : Color.dusk.opacity(0.88))
                                .id(face.face)
                        }
                    } header: {
                        Text(JuryeongguText.allFaces)
                    }
                }
                .onNight()
                .onAppear { if let face { list.scrollTo(face.face, anchor: .center) } }
            }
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

private struct FaceRow: View {
    let face: JuryeongguModel.Face
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            OldText(face: face)
            Group {
                if textSize.isAccessibilitySize {
                    ForEach([(JuryeongguText.oldMeaning, JuryeongguText.meaning(face)), (JuryeongguText.forfeitLabel, JuryeongguText.forfeit(face))], id: \.1) { label, text in
                        Text(label).foregroundStyle(.secondary)
                        Text(text).fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    Grid(alignment: .topLeading, horizontalSpacing: 12, verticalSpacing: 4) {
                        line(JuryeongguText.oldMeaning, JuryeongguText.meaning(face))
                        line(JuryeongguText.forfeitLabel, JuryeongguText.forfeit(face))
                    }
                }
            }
            .font(.subheadline)
            if let origin = JuryeongguText.origin(face) {
                Text(origin).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            if let dispute = JuryeongguText.dispute(face) {
                (Text(JuryeongguText.disputed).bold() + Text(verbatim: " ") + Text(dispute)).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("face-\(face.face)")
    }

    private func line(_ label: LocalizedStringResource, _ text: String) -> some View {
        GridRow {
            Text(label).foregroundStyle(.secondary)
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
    }
}
