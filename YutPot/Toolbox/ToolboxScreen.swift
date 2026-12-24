import SwiftUI
import YutnoriRules

/// Things to throw without a match, for playing on a real board.
struct ToolboxScreen: View {
    enum Tool: String, CaseIterable { case yut, dice, juryeonggu }

    /// Made when first shown, and kept so that a tool still lies as it was left.
    private final class Models {
        lazy var yut = YutThrowModel()
        lazy var dice = DiceModel()
        lazy var juryeonggu = JuryeongguModel()
    }

    /// The one used last comes back.
    @State private var tool = UserDefaults.standard.string(forKey: "tool").flatMap(Tool.init) ?? .yut
    @State private var models = Models()
    @State private var recentYut: [YutResult] = []
    @State private var guide: JuryeongguGuide?
    @State private var panelHeight: CGFloat = 0
    @State private var width: CGFloat = 0

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                screen(lift: lift(in: geometry))
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        panel.onGeometryChange(for: CGFloat.self) { $0.size.height } action: { panelHeight = $0 }
                    }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .navigationTitle(Text(ToolboxText.title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) { toolPicker }
                ToolbarItem(placement: .topBarTrailing) { SettingsButton() }
            }
            .sheet(item: $guide) { $0 }
        }
        // Nothing rolls behind the sheet, where it would change the face that is being read about.
        .onChange(of: guide == nil) { _, isClosed in models.juryeonggu.acceptsThrows = isClosed }
        .onChange(of: tool) { UserDefaults.standard.set(tool.rawValue, forKey: "tool") }
        .onChange(of: models.yut.toss.result) { _, result in
            if let result { recentYut = Array(([result] + recentYut).prefix(DiceModel.recentCount)) }
        }
    }

    private var toolPicker: some View {
        Picker(selection: $tool) {
            ForEach(Tool.allCases, id: \.self) { Text(ToolboxText.name($0)).tag($0) }
        } label: {
            Text(ToolboxText.title)
        }
        .pickerStyle(.segmented)
        // What the buttons on both sides leave.
        .frame(width: max(0, width - 148))
        .accessibilityIdentifier("tool")
    }

    // MARK: Table

    @ViewBuilder private func screen(lift: CGFloat) -> some View {
        switch tool {
        case .yut:
            ThrowScreen(model: models.yut, lift: lift, hasCompactInput: true)
        case .dice:
            ThrowScreen(model: models.dice, caption: ThrowCaption(isShown: !showsDice), lift: lift, hasCompactInput: true)
                .overlay(alignment: .top) { if showsDice { DiceResult(values: models.dice.values, title: models.dice.title) } }
        case .juryeonggu:
            ThrowScreen(model: models.juryeonggu, caption: ThrowCaption(isShown: !showsForfeit), lift: lift, hasCompactInput: true)
                .overlay(alignment: .top) {
                    // Above the button.
                    if showsForfeit, let face = models.juryeonggu.face { ForfeitCard(face: face).padding(.bottom, 100) }
                }
        }
    }

    private var showsForfeit: Bool { models.juryeonggu.phase == .ready && !models.juryeonggu.missedThrow && models.juryeonggu.face != nil }

    private var showsDice: Bool { models.dice.phase == .ready && !models.dice.missedThrow && !models.dice.values.isEmpty }

    /// On a short iPhone the button would cover the near edge of the mat, while there is room above it.
    private func lift(in geometry: GeometryProxy) -> CGFloat {
        let size = geometry.size, safe = geometry.safeAreaInsets
        let height = size.height + safe.top + safe.bottom
        let matBottom = height / 2 + 0.8 * size.width / 2
        let buttonTop = height - safe.bottom - panelHeight - 82
        return max(0, matBottom - buttonTop)
    }

    // MARK: Below the table

    private var panel: some View {
        VStack(alignment: .leading, spacing: 8) {
            Group {
                switch tool {
                case .yut: Text(ToolboxText.steps).font(.subheadline)
                case .dice: countPicker
                case .juryeonggu:
                    Button { guide = JuryeongguGuide(face: models.juryeonggu.face) } label: {
                        Label { Text(JuryeongguText.learnMore) } icon: { Image(systemName: "info.circle") }.frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .accessibilityIdentifier("learn more")
                }
            }
            // The same for every tool, so that the throw button stays where it is.
            .frame(maxWidth: .infinity, minHeight: 52)
            switch tool {
            case .yut: RecentStrip(items: recentYut) { Text($0.name).font(.headline) }
            case .dice: RecentStrip(items: models.dice.recent) { DiceRow(values: $0) }
            case .juryeonggu:
                RecentStrip(items: models.juryeonggu.recent) { face in
                    Button { guide = JuryeongguGuide(face: face) } label: { Text(JuryeongguText.reading(face)).font(.subheadline.bold()) }
                        .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .onPaper(bleeding: [.horizontal, .bottom])
    }

    private var countPicker: some View {
        Picker(selection: Bindable(models.dice).count) {
            ForEach(DiceModel.counts, id: \.self) { Text(ToolboxText.dice($0)).tag($0) }
        } label: {
            Text(ToolboxText.diceCount)
        }
        .pickerStyle(.segmented)
        .controlSize(.large)
        .disabled(models.dice.phase == .rolling)
        .accessibilityIdentifier("diceCount")
    }
}

/// The last few results on one line, newest first.
private struct RecentStrip<Item, Label: View>: View {
    let items: [Item]
    @ViewBuilder let label: (Item) -> Label

    var body: some View {
        HStack(spacing: 12) {
            if items.isEmpty {
                Text(ToolboxText.nothingYet).font(.subheadline).foregroundStyle(Color.ink.opacity(0.7)).frame(maxWidth: .infinity)
            } else {
                Text(ToolboxText.recent).font(.subheadline).foregroundStyle(Color.ink.opacity(0.7))
                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                            label(item)
                                .padding(.horizontal, 10)
                                .frame(minHeight: 32)
                                .background(.quaternary, in: .capsule)
                                .accessibilityElement(children: .combine)
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .accessibilityIdentifier("recent")
            }
        }
        .frame(minHeight: 32)
    }
}

/// The sum and the dice that make it.
private struct DiceResult: View {
    let values: [Int]
    let title: LocalizedStringResource

    var body: some View {
        VStack(spacing: 4) {
            Text(title).font(.title.bold()).monospacedDigit().accessibilityIdentifier("status")
            if values.count > 1 {
                HStack(spacing: 6) {
                    ForEach(values.indices, id: \.self) { DieSymbol(value: values[$0]) }
                }
                .font(.title2)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("values")
            }
        }
        .besideOthers()
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .onPaper()
        .padding(.horizontal)
        .padding(.vertical, 8)
        .announces(spoken)
    }

    private var spoken: String {
        let title = String(localized: title)
        return values.count > 1 ? "\(title). \(values.map { $0.formatted() }.joined(separator: ", "))" : title
    }
}

/// One throw in the list of recent ones.
private struct DiceRow: View {
    let values: [Int]

    var body: some View {
        HStack(spacing: 6) {
            if values.count > 1 { Text(values.reduce(0, +), format: .number).font(.headline).monospacedDigit() }
            HStack(spacing: 2) {
                ForEach(values.indices, id: \.self) { DieSymbol(value: values[$0]) }
            }
            .font(.subheadline)
        }
    }
}

private struct DieSymbol: View {
    let value: Int

    var body: some View { Image(systemName: "die.face.\(value)").accessibilityLabel(Text(value, format: .number)) }
}
