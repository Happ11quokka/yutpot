import MatchRecords
import SwiftUI
import YutnoriRules

/// Who won how often, and every finished match, newest first.
struct HistoryScreen: View {
    let records: MatchRecords
    @State private var isAskingToRemoveAll = false

    var body: some View {
        List {
            Group {
            if !records.finished.isEmpty {
                Section("이긴 판") {
                    ForEach(wins, id: \.side) { side, count in
                        LabeledContent {
                            Text("\(count)번").monospacedDigit()
                        } label: {
                            HStack(spacing: 12) {
                                AnimalBadge(animal: side.animal).frame(width: 28, height: 28)
                                Text("\(side.animal.name) 편")
                                if side.isComputer { ComputerMark() }
                            }
                        }
                        .accessibilityIdentifier("wins-\(side.animal.rawValue)" + (side.isComputer ? "-computer" : ""))
                    }
                }
                Section("겨룬 판") {
                    ForEach(records.finished) { FinishedMatchRow(finished: $0) }
                        .onDelete { rows in records.removeFinished(Set(rows.map { records.finished[$0].id })) }
                }
            }
            }
            .nightRow()
        }
        .onNight()
        .overlay {
            if records.finished.isEmpty {
                ContentUnavailableView("아직 끝난 판이 없어요", systemImage: "flag.checkered", description: Text("한 판을 끝내면 여기에 남아요."))
            }
        }
        .navigationTitle("지난 판")
        .logsScreen(.matchHistory)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !records.finished.isEmpty {
                Button("모두 지우기", role: .destructive) { isAskingToRemoveAll = true }
                    .accessibilityIdentifier("removeAll")
                    .confirmationDialog("지난 판과 이긴 횟수를 모두 지울까요? 되돌릴 수 없어요.", isPresented: $isAskingToRemoveAll, titleVisibility: .visible) {
                        Button("모두 지우기", role: .destructive) { withAnimation { records.removeAllFinished() } }
                    }
            }
        }
    }

    /// Most wins first, and people before the computer. An animal the computer played has a count of its own.
    private var wins: [(side: MatchSettings.Side, count: Int)] {
        let winners = Dictionary(grouping: records.finished.map(\.winningSide)) { $0 }
        return [false, true].flatMap { isComputer in
            Animal.allCases.compactMap { animal in winners.first { $0.key.animal == animal && $0.key.isComputer == isComputer } }
        }
        .map { ($0.key, $0.value.count) }
        .sorted { $0.1 > $1.1 }
    }
}

private struct FinishedMatchRow: View {
    let finished: FinishedMatch

    var body: some View {
        HStack(spacing: 12) {
            AnimalBadge(animal: finished.winningSide.animal).frame(width: 36, height: 36)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text("\(finished.winningSide.animal.name) 편 승리")
                    if finished.winningSide.isComputer { ComputerMark() }
                }
                .font(.headline)
                Text(details).font(.subheadline).foregroundStyle(.secondary)
                Text(finished.date, format: .dateTime.year().month().day().hour().minute()).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("finished")
    }

    private var details: String {
        let sides = finished.settings.sides.map { $0.isComputer ? String(localized: "\($0.animal.name) (도깨비)") : $0.animal.name }
        var parts = [sides.joined(separator: ", "), String(localized: "말 \(finished.settings.piecesPerSide)개")]
        if !finished.settings.usesBackDo { parts.append(String(localized: "빽도 없음")) }
        return parts.joined(separator: " · ")
    }
}
