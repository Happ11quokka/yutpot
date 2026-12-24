import MatchRecords
import SwiftUI
import YutnoriRules

/// Who won how often, and every finished match, newest first.
struct HistoryScreen: View {
    let records: MatchRecords
    @State private var isAskingToRemoveAll = false

    var body: some View {
        List {
            if !records.finished.isEmpty {
                Section("이긴 횟수") {
                    ForEach(wins, id: \.animal) { animal, count in
                        LabeledContent {
                            Text("\(count)번").monospacedDigit()
                        } label: {
                            HStack(spacing: 12) {
                                AnimalBadge(animal: animal).frame(width: 28, height: 28)
                                Text("\(animal.name) 편")
                            }
                        }
                        .accessibilityIdentifier("wins-\(animal.rawValue)")
                    }
                }
                Section("끝난 판") {
                    ForEach(records.finished) { FinishedMatchRow(finished: $0) }
                        .onDelete { rows in records.removeFinished(Set(rows.map { records.finished[$0].id })) }
                }
            }
        }
        .overlay {
            if records.finished.isEmpty {
                ContentUnavailableView("아직 끝난 판이 없어요", systemImage: "flag.checkered", description: Text("한 판을 끝내면 여기에 남아요."))
            }
        }
        .navigationTitle("전적")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !records.finished.isEmpty {
                Button("모두 지우기", role: .destructive) { isAskingToRemoveAll = true }
                    .accessibilityIdentifier("removeAll")
                    .confirmationDialog("전적을 모두 지울까요?", isPresented: $isAskingToRemoveAll, titleVisibility: .visible) {
                        Button("모두 지우기", role: .destructive) { withAnimation { records.removeAllFinished() } }
                    }
            }
        }
    }

    /// Most wins first. Animals that never won are left out.
    private var wins: [(animal: Animal, count: Int)] {
        Animal.allCases
            .map { animal in (animal, records.finished.count { $0.winningAnimal == animal }) }
            .filter { $0.1 > 0 }
            .sorted { $0.1 > $1.1 }
    }
}

private struct FinishedMatchRow: View {
    let finished: FinishedMatch

    var body: some View {
        HStack(spacing: 12) {
            AnimalBadge(animal: finished.winningAnimal).frame(width: 36, height: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(finished.winningAnimal.name) 편 승리").font(.headline)
                Text(details).font(.subheadline).foregroundStyle(.secondary)
                Text(finished.date, format: .dateTime.year().month().day().hour().minute()).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("finished")
    }

    private var details: String {
        var parts = [finished.settings.sides.map(\.animal.name).joined(separator: ", "), String(localized: "말 \(finished.settings.piecesPerSide)개")]
        if !finished.settings.usesBackDo { parts.append(String(localized: "빽도 없음")) }
        return parts.joined(separator: " · ")
    }
}
