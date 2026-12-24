import MatchRecords
import SwiftUI
import YutnoriRules

/// The one way in: put it anywhere, it needs nothing.
struct FortuneEntry: View {
    @State private var isOpen = false

    var body: some View {
        Button { isOpen = true } label: {
            HStack(spacing: 12) {
                magpie
                VStack(alignment: .leading, spacing: 2) {
                    Text(FortuneText.title).font(.headline)
                    Text(FortuneText.forFun).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundStyle(.secondary).accessibilityHidden(true)
            }
            .padding(12)
            .background(.regularMaterial, in: .rect(cornerRadius: 20))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("fortune")
        .fullScreenCover(isPresented: $isOpen) { FortuneScreen() }
    }

    /// The bird out of the finished picture.
    private var magpie: some View {
        Image("fortune").resizable()
            .frame(width: 126, height: 224)
            .offset(x: -30, y: -12)
            .frame(width: 60, height: 60, alignment: .topLeading)
            .clipShape(.rect(cornerRadius: 12))
            .accessibilityHidden(true)
    }
}

/// Three tosses of all four sticks, then the fortune they make.
private struct FortuneScreen: View {
    @State private var history = FortuneHistory(folder: RecordsFolder.url)
    @State private var throwing = YutThrowModel(throwsAllAtOnce: true)
    @State private var tosses: [YutResult] = []
    @State private var shown: YutFortune?
    @State private var showsHistory = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if let shown {
                    FortuneResult(fortune: shown, again: startOver)
                } else {
                    ThrowScreen(model: throwing, caption: caption)
                        .safeAreaInset(edge: .bottom, spacing: 0) { slots }
                        .onDisappear { throwing.stop() }
                }
            }
            .navigationTitle(Text(FortuneText.title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel(Text(FortuneText.close))
                        .accessibilityIdentifier("close")
                }
                ToolbarItem(placement: .primaryAction) {
                    Button { showsHistory = true } label: { Image(systemName: "clock.arrow.circlepath") }
                        .accessibilityLabel(Text(FortuneText.past))
                        .accessibilityIdentifier("past")
                }
            }
        }
        .sheet(isPresented: $showsHistory) { PastFortunes(history: history) }
        .onChange(of: throwing.toss.result) { _, result in
            if let result { finishToss(result) }
        }
        // Nothing is thrown after the third toss.
        .onChange(of: tosses.count == 3) { _, isDone in throwing.acceptsThrows = !isDone }
        // Long enough to see how the last sticks lie.
        .task(id: tosses.count) {
            guard let fortune = YutFortune(tosses) else { return }
            try? await Task.sleep(for: .seconds(1.6))
            // The table goes away and would take the guide along.
            while throwing.isCovered(), !Task.isCancelled { try? await Task.sleep(for: .seconds(0.2)) }
            guard (try? await Announcer.shared.finish()) != nil, !Task.isCancelled else { return }
            withAnimation { shown = fortune }
        }
    }

    private func finishToss(_ result: YutResult) {
        tosses.append(result)
        if let fortune = YutFortune(tosses) { history.add(fortune) }
    }

    private func startOver() {
        throwing = YutThrowModel(throwsAllAtOnce: true)
        tosses = []
        withAnimation { shown = nil }
    }

    private var caption: ThrowCaption {
        guard let last = tosses.last else { return ThrowCaption(title: FortuneText.throwThreeTimes) }
        let detail = tosses.count == 3 ? FortuneText.opening : last == .backDo ? FortuneText.backDoIsDo : nil
        return ThrowCaption(title: last.fortuneName, detail: detail)
    }

    private var slots: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { i in
                    VStack(spacing: 2) {
                        Text(FortuneText.order[i]).font(.caption).foregroundStyle(.ink.opacity(0.75))
                        Group {
                            if tosses.indices.contains(i) {
                                Text(tosses[i].fortuneName)
                            } else {
                                Text(verbatim: "–").foregroundStyle(.ink.opacity(0.75)).accessibilityLabel(Text(FortuneText.notYet))
                            }
                        }
                        .font(.title2.bold())
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(.quaternary, in: .rect(cornerRadius: 12))
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("toss-\(i + 1)")
                }
            }
            Text(FortuneText.forFun).font(.footnote).foregroundStyle(.ink.opacity(0.75))
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .frame(maxWidth: .infinity)
        .onPaper(bleeding: [.horizontal, .bottom])
    }
}

/// The past fortunes: read again, share, delete.
private struct PastFortunes: View {
    let history: FortuneHistory
    @State private var isAsking = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if !history.records.isEmpty {
                    Section {
                        ForEach(history.records) { record in
                            NavigationLink(value: record) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(FortuneText.line(record.fortune)).font(.headline)
                                    HStack {
                                        FortuneText.tosses(record.fortune)
                                        Spacer()
                                        Text(record.date, format: .dateTime.month().day().hour().minute())
                                    }
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                }
                            }
                            .accessibilityIdentifier("record")
                        }
                        .onDelete(perform: history.remove)
                    } footer: {
                        Text(FortuneText.onlyHere)
                    }
                }
                if history.hasUnreadableFile {
                    Text(FortuneText.unreadable).font(.footnote).foregroundStyle(.secondary).accessibilityIdentifier("unreadable")
                }
            }
            .onAppear(perform: history.readAgain)
            .overlay {
                if history.records.isEmpty {
                    ContentUnavailableView {
                        Text(FortuneText.nothingYet)
                    } description: {
                        Text(FortuneText.howToFill)
                    }
                }
            }
            .navigationDestination(for: FortuneHistory.Record.self) {
                FortuneResult(fortune: $0.fortune).navigationBarTitleDisplayMode(.inline)
            }
            .navigationTitle(Text(FortuneText.past))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if !history.records.isEmpty {
                        Button(role: .destructive) { isAsking = true } label: { Text(FortuneText.deleteAll) }
                            .accessibilityIdentifier("delete all")
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { Text(FortuneText.done) }.accessibilityIdentifier("done")
                }
            }
            .alert(Text(FortuneText.askDeleteAll), isPresented: $isAsking) {
                Button(role: .destructive) { history.removeAll() } label: { Text(FortuneText.deleteAll) }
                Button(role: .cancel) {} label: { Text(FortuneText.cancel) }
            } message: {
                Text(FortuneText.cannotUndo)
            }
        }
    }
}
