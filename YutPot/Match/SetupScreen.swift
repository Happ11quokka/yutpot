import MatchRecords
import SwiftUI
import YutnoriRules

/// The first screen: go on with the match under way, or start one. The settings are ready to
/// play, so one tap leads to the first throw.
struct SetupScreen: View {
    let records: MatchRecords
    @State private var settings: MatchSettings
    /// Alone, the computer plays all others. Together, each side can be given to it.
    @State private var isAlone: Bool
    /// What was picked last, because people who give every other seat to the computer still play together.
    @AppStorage(SetupScreen.modeKey) private var picksAlone = true
    static let modeKey = "playsAlone"
    /// Kept after leaving, so the screen does not empty while it slides away.
    @State private var model: MatchModel?
    @State private var isPlaying: Bool
    @State private var isAskingToReplace = false
    @State private var skyHeight: CGFloat = 180

    /// - Parameter opening: a match to be in at once. Going back from it leads to the setup.
    init(records: MatchRecords, opening: MatchModel?) {
        self.records = records
        _settings = State(initialValue: records.settings)
        _isAlone = State(initialValue: Self.isAlone(records.settings))
        _model = State(initialValue: opening)
        _isPlaying = State(initialValue: opening != nil)
    }

    var body: some View {
        NavigationStack {
            Form {
                // Lets the mountains and the tiger be seen above the lists.
                Section { Color.clear.frame(height: skyHeight).listRowBackground(Color.clear).accessibilityHidden(true) }
                Group {
                if let current = records.current {
                    Section("하던 판") { MatchSummary(saved: current) }
                }
                sideSection
                Section("말") {
                    Picker("말", selection: $settings.piecesPerSide) {
                        ForEach(MatchSettings.pieceCounts, id: \.self) { count in
                            Text(count == 2 ? "2개 · 빠른 판" : "\(count)개").tag(count)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("piecesPerSide")
                }
                Section {
                    Toggle("빽도", isOn: $settings.usesBackDo).accessibilityIdentifier("backDo")
                } footer: {
                    Text(settings.usesBackDo ? "빽도가 나오면 한 칸 뒤로 가요." : "빽도가 나와도 도처럼 한 칸 앞으로 가요.")
                }
                if records.hasUnreadableFile {
                    Text("저장된 기록 일부를 읽지 못했어요. 새 판은 그대로 할 수 있어요.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("unreadable")
                }
                }
                .nightRow()
            }
            .listSectionSpacing(.compact)
            .scrollContentBackground(.hidden)
            .background { NightSky() }
            .logsScreen(.matchSetup)
            .onGeometryChange(for: CGSize.self) { $0.size } action: { size in
                // Less of it on a short iPhone, so that the sides are still in view.
                skyHeight = min(size.width * 0.50, max(0, size.height - 430))
            }
            // They may have been locked away when the app started.
            .onChange(of: records.settings) {
                guard records.settings != settings else { return }
                (settings, isAlone) = (records.settings, Self.isAlone(records.settings))
            }
            .safeAreaInset(edge: .bottom) { startButtons }
            .navigationTitle("윷놀이")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink { HowToPlay() } label: { Label("노는 법", systemImage: "questionmark.circle") }.accessibilityIdentifier("how to play")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink("지난 판") { HistoryScreen(records: records) }.accessibilityIdentifier("history")
                }
            }
            .navigationDestination(isPresented: $isPlaying) {
                if let model { MatchScreen(model: model).toolbarVisibility(.hidden, for: .tabBar) }
            }
        }
    }

    private static func isAlone(_ settings: MatchSettings) -> Bool {
        settings.isAlone && UserDefaults.standard.object(forKey: modeKey) as? Bool ?? true
    }

    // MARK: Sides

    private var sideSection: some View {
        Section {
            Picker("놀이 방식", selection: Binding { isAlone } set: { alone in
                withAnimation {
                    isAlone = alone
                    settings.seat(alone: alone)
                }
            }) {
                Text("홀로 겨루기").tag(true)
                Text("둘러앉아 놀기").tag(false)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("mode")
            Picker("편 수", selection: sideCount) {
                ForEach(Match.sideCounts, id: \.self) { Text("\($0)편").tag($0) }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("sideCount")
            ForEach(settings.sides.indices, id: \.self) { SideRow(settings: $settings, side: $0, isAlone: isAlone) }
        } footer: {
            Text(isAlone ? "도깨비는 컴퓨터가 맡는 상대예요. 위에서부터 차례로 던져요." : "iPhone 한 대로 돌아가며 던져요. 빈자리는 도깨비(컴퓨터)에게 맡겨도 돼요.")
        }
    }

    private var sideCount: Binding<Int> {
        Binding { settings.sideCount } set: { count in
            withAnimation {
                settings.sideCount = count
                if isAlone { settings.seat(alone: true) }
            }
        }
    }

    // MARK: Starting

    private var startButtons: some View {
        VStack(spacing: 8) {
            if let current = records.current {
                Button { resume(current) } label: { Text("하던 판 잇기").frame(maxWidth: .infinity) }
                    .prominentStyle()
                    .accessibilityIdentifier("resume")
                Button { isAskingToReplace = true } label: { Text("새 판 벌이기").frame(maxWidth: .infinity) }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("start")
                    .confirmationDialog("하던 판은 사라져요. 새 판을 벌일까요?", isPresented: $isAskingToReplace, titleVisibility: .visible) {
                        Button("지우고 새 판 벌이기", role: .destructive, action: start)
                    }
            } else {
                Button(action: start) { Text("판 벌이기").frame(maxWidth: .infinity) }
                    .prominentStyle()
                    .accessibilityIdentifier("start")
            }
        }
        .controlSize(.extraLarge)
        .padding(.horizontal)
        .padding(.vertical, 12)
        .background { LinearGradient(colors: [.night.opacity(0), .night, .night], startPoint: .top, endPoint: .bottom).ignoresSafeArea() }
    }

    private func start() {
        // Together with the settings, so that the two agree.
        picksAlone = isAlone
        if let current = records.current { Usage.shared.log(.matchGiveUp(current.settings, piecesHome: current.match.piecesHome)) }
        Usage.shared.log(.matchStart(settings, .setup))
        play(records.begin(settings))
    }

    private func resume(_ saved: SavedMatch) {
        Usage.shared.log(.matchResume(saved.settings))
        play(saved, isResumed: true)
    }

    private func play(_ saved: SavedMatch, isResumed: Bool = false) {
        model = MatchModel(saved, records: records, isResumed: isResumed)
        isPlaying = true
    }
}

/// One side of the next match. Other choices about a side go into this row.
private struct SideRow: View {
    @Binding var settings: MatchSettings
    let side: Int
    let isAlone: Bool
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        // While a side is being removed its row is still asked for once.
        if settings.sides.indices.contains(side) {
            let animal = settings.sides[side].animal, isComputer = settings.sides[side].isComputer
            // Large words need lines of their own.
            let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 12))
            layout {
                AnimalBadge(animal: animal).frame(width: 36, height: 36)
                Picker(selection: Binding(get: { animal }, set: { settings.setAnimal($0, ofSide: side) })) {
                    ForEach(Animal.allCases, id: \.self) { Text($0.name).tag($0) }
                } label: {
                    // On the words, not on the picker, where it would take the place of the animal too.
                    Text(LocalizedStringResource("side.number", defaultValue: "\(side + 1)번"))
                        .accessibilityLabel(Text(LocalizedStringResource("side.number.spoken", defaultValue: "\(side + 1)번")))
                }
                .accessibilityIdentifier("animal-\(side)")
                if isAlone {
                    HStack(spacing: 6) {
                        if isComputer { Image(systemName: ComputerMark.symbol) }
                        Text(isComputer ? "도깨비" : "나").lineLimit(1).minimumScaleFactor(0.6)
                    }
                    .foregroundStyle(.ink)
                    .frame(minWidth: 76)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("player-\(side)")
                } else {
                    ComputerOption(side: side, isOn: Binding(get: { isComputer }, set: { settings.setComputer($0, ofSide: side) }))
                }
            }
        }
    }
}

/// Whose turn it is and how far everybody got.
private struct MatchSummary: View {
    let saved: SavedMatch
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("\(saved.settings.sides[saved.match.side].animal.name) 편 차례").font(.headline)
            let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(spacing: 16))
            layout {
                ForEach(saved.match.sides, id: \.self) { side in
                    HStack(spacing: 6) {
                        AnimalBadge(animal: saved.settings.sides[side].animal).frame(width: 28, height: 28)
                        Text(verbatim: "\(saved.match.finishedCount(of: side))/\(saved.match.piecesPerSide)").monospacedDigit().lineLimit(1)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(saved.settings.sides[side].animal.name) 편 나기 \(saved.match.finishedCount(of: side))")
                }
            }
        }
        .accessibilityIdentifier("summary")
    }
}
