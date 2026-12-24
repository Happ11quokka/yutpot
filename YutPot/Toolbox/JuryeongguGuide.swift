import SwiftUI

/// The forfeit that came up, with the old text it goes back to.
struct ForfeitCard: View {
    let face: JuryeongguModel.Face

    var body: some View {
        VStack(spacing: 6) {
            Text(JuryeongguText.forfeit(face))
                .font(.title2.bold())
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("status")
            VStack(spacing: 2) {
                OldText(face: face)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(JuryeongguText.oldMeaning).foregroundStyle(Color.ink.opacity(0.7))
                    Text(JuryeongguText.meaning(face)).accessibilityIdentifier("meaning")
                }
                if JuryeongguText.dispute(face) != nil {
                    Text(JuryeongguText.disputed).font(.footnote).foregroundStyle(Color.ink.opacity(0.7)).accessibilityIdentifier("disputed")
                }
            }
            .font(.subheadline)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .onPaper()
        .padding(.horizontal, 24)
        .padding(.vertical, 8)
        .announces("\(JuryeongguText.forfeit(face)). \(String(localized: JuryeongguText.oldMeaning)): \(JuryeongguText.meaning(face))")
    }
}

/// 禁聲作舞 금성작무
private struct OldText: View {
    let face: JuryeongguModel.Face

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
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
                    Section {
                        ForEach(JuryeongguModel.faces) { face in
                            FaceRow(face: face)
                                .listRowBackground(face.face == self.face?.face ? AnyView(Color.accentColor.opacity(0.18).background(Color(.secondarySystemGroupedBackground))) : nil)
                                .id(face.face)
                        }
                    } header: {
                        Text(JuryeongguText.allFaces)
                    }
                }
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

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            OldText(face: face)
            Grid(alignment: .topLeading, horizontalSpacing: 12, verticalSpacing: 4) {
                line(JuryeongguText.oldMeaning, JuryeongguText.meaning(face))
                line(JuryeongguText.forfeitLabel, JuryeongguText.forfeit(face))
            }
            .font(.subheadline)
            if let origin = JuryeongguText.origin(face) {
                Text(origin).font(.footnote).foregroundStyle(.secondary)
            }
            if let dispute = JuryeongguText.dispute(face) {
                (Text(JuryeongguText.disputed).bold() + Text(verbatim: " ") + Text(dispute)).font(.footnote).foregroundStyle(.secondary)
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
