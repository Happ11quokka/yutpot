import SwiftUI
import YutnoriRules

/// A whole match on one iPhone: the throwing scene with the board below it. The board grows
/// when a piece has to be moved.
struct MatchScreen: View {
    let model: MatchModel

    @AccessibilityFocusState private var focus: GameFocus?
    /// Of the words above the board.
    @State private var statusHeight: CGFloat = 0

    var body: some View {
        GeometryReader { geometry in
            ThrowScreen(model: model.throwing, caption: caption, statusHeight: $statusHeight, focus: $focus)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    // What the words leave. The torn edge of the paper reaches a little further up.
                    AtMost(height: geometry.size.height - statusHeight - 12) { panel }
                }
        }
        .overlay {
            if case .over(let winner) = model.match.phase {
                VictoryScreen(winner: model.animal(of: winner), restart: model.restart)
                    // Late enough to see the last piece go home.
                    .transition(.opacity.animation(.easeIn(duration: 0.5).delay(0.4)))
            }
        }
        .settingsButton(isShown: !isOver)
        // It would cover the magpie of the victory painting, which has its own way back.
        .navigationBarBackButtonHidden(isOver)
        .onChange(of: model.throwing.toss) { _, toss in model.update(with: toss) }
        .task(id: model.step) { await model.takeComputerStep() }
        .task(id: focusTrigger) {
            // After the board has grown or shrunk.
            guard (try? await Task.sleep(for: .seconds(0.5))) != nil, let target = focusTarget else { return }
            focus = target
        }
        .logsScreen(.match)
        .onDisappear {
            model.throwing.stop()
            model.leave()
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
    }

    private var isOver: Bool { if case .over = model.match.phase { true } else { false } }

    // MARK: VoiceOver

    /// Whenever the turn goes on, but not while people look around or change their minds.
    private var focusTrigger: [Int] { [model.step, model.isBoardOpen ? 1 : 0] }

    /// What to do next, or while there is nothing to do, the words that tell what happens.
    private var focusTarget: GameFocus? {
        if isOver { return nil }
        if model.isComputerTurn || model.isMoving { return .status }
        if model.match.phase == .throwing { return model.isBoardOpen ? .status : .throwButton }
        return !model.isBoardOpen ? .status : model.choice == nil ? .piece : .confirm
    }

    // MARK: Words

    private var caption: ThrowCaption {
        if model.isComputerTurn { return computerCaption }
        let side = model.animal(of: model.match.side).name
        switch model.match.phase {
        case .over:
            return ThrowCaption(isShown: false)
        case .moving:
            let detail: LocalizedStringResource = model.isMoving ? "별길을 걷는 중" : model.choice == nil ? "어느 말을 놓을까요?" : "말 놓기를 누르면 정해져요"
            let spoken = [model.result.map { String(localized: $0.titleInMatch) + "." }, model.choice.map(model.words), String(localized: detail)]
            return ThrowCaption(title: model.result?.titleInMatch, detail: detail, spoken: model.isMoving ? "" : spoken.compactMap(\.self).joined(separator: " "))
        case .throwing:
            switch model.news {
            case .captured: return ThrowCaption(title: "잡았다!", detail: "\(side) 편이 한 번 더 던지세요")
            case .passed: return ThrowCaption(title: YutResult.backDo.titleInMatch, detail: "움직일 말이 없어요. \(side) 편이 던지세요")
            case nil where model.match.unused.isEmpty: return ThrowCaption(title: "\(side) 편 차례")
            // The rules' own result: with back-do off it can differ from what the sticks say.
            case nil: return ThrowCaption(title: model.match.unused.last?.titleInMatch, detail: "\(side) 편이 한 번 더 던지세요")
            }
        }
    }

    private var computerCaption: ThrowCaption {
        let side = model.animal(of: model.match.side).name
        guard model.match.phase == .throwing else {
            // Said once, when it is clear what it does.
            let spoken = model.choice.map { "\(String(localized: "\(side) 편")). \(String(localized: $0.result.titleInMatch)). \(model.words(for: $0))" }
            let detail: LocalizedStringResource = model.isMoving ? "도깨비가 별길을 걷는 중" : "도깨비가 궁리하는 중"
            return ThrowCaption(title: model.result?.titleInMatch, detail: detail, spoken: spoken ?? "")
        }
        let again: LocalizedStringResource = "도깨비가 한 번 더 던져요"
        var caption = switch model.news {
        case .captured: ThrowCaption(title: "잡았다!", detail: again)
        case .passed: ThrowCaption(title: YutResult.backDo.titleInMatch, detail: "움직일 말이 없어요. 도깨비가 던져요")
        case nil where model.match.unused.isEmpty: ThrowCaption(title: "\(side) 편 차례", detail: "도깨비가 던져요")
        case nil: ThrowCaption(title: model.match.unused.last?.titleInMatch, detail: again)
        }
        caption.secondPair = again
        if model.throwing.isHalfDone { caption.spoken = "" }
        return caption
    }

    // MARK: Board and sides

    private var panel: some View {
        let isOpen = model.isBoardOpen
        let trays = TrayLayout(columns: isOpen ? 2 : 1, spacing: isOpen ? 6 : 2, minHeight: isOpen ? 0 : Self.smallBoard)
        let layout = isOpen ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
        return VStack(spacing: 12) {
            if isOpen, unusedResults.count > 1 { resultPicker }
            layout {
                // Takes whatever height the rest leaves.
                BoardView(model: model, focus: $focus)
                    .aspectRatio(1, contentMode: .fit)
                    .frame(width: isOpen ? nil : Self.smallBoard, height: isOpen ? nil : Self.smallBoard)
                trays {
                    ForEach(model.match.sides, id: \.self) { SideTray(model: model, side: $0) }
                }
            }
            if isOpen { actionButton }
        }
        .accessibilityHidden(isOver)
        // People can watch the computer's turn but not take it.
        .disabled(model.isComputerTurn)
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .frame(maxWidth: .infinity)
        .besideOthers()
        .onPaper(bleeding: [.horizontal, .bottom])
    }

    private static let smallBoard: CGFloat = 104

    private var unusedResults: [YutResult] { YutResult.allCases.filter(model.match.unused.contains) }

    private var resultPicker: some View {
        Picker("쓸 결과", selection: Binding(get: { model.result }, set: { if let result = $0 { model.use(result) } })) {
            ForEach(unusedResults, id: \.self) { result in
                let count = model.match.unused.count { $0 == result }
                (count > 1 ? Text(result.name) + Text(verbatim: " ×\(count)") : Text(result.name)).tag(Optional(result))
            }
        }
        .pickerStyle(.segmented)
        .controlSize(.large)
        .disabled(model.isMoving)
        .accessibilityIdentifier("results")
    }

    private var actionButton: some View {
        Button(action: model.confirm) { Text("말 놓기").frame(maxWidth: .infinity) }
            .prominentStyle()
            .controlSize(.extraLarge)
            .disabled(model.choice == nil)
            .accessibilityIdentifier("confirm")
            .accessibilityFocused($focus, equals: .confirm)
    }
}

/// The sides' trays in equal columns and rows.
private struct TrayLayout: Layout {
    let columns: Int
    let spacing: CGFloat
    /// Shared by all rows, unless large text needs more.
    let minHeight: CGFloat

    private func rows(_ subviews: Subviews) -> Int { (subviews.count + columns - 1) / columns }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.replacingUnspecifiedDimensions().width
        let column = ProposedViewSize(width: (width - spacing * CGFloat(columns - 1)) / CGFloat(columns), height: nil)
        let row = subviews.map { $0.sizeThatFits(column).height }.max() ?? 0
        let rows = CGFloat(rows(subviews))
        return CGSize(width: width, height: max(minHeight, rows * row + (rows - 1) * spacing))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = CGFloat(rows(subviews)), columns = CGFloat(columns)
        let size = CGSize(width: (bounds.width - spacing * (columns - 1)) / columns, height: (bounds.height - spacing * (rows - 1)) / rows)
        for (i, subview) in subviews.enumerated() {
            let (row, column) = i.quotientAndRemainder(dividingBy: self.columns)
            subview.place(at: CGPoint(x: bounds.minX + CGFloat(column) * (size.width + spacing), y: bounds.minY + CGFloat(row) * (size.height + spacing)),
                          proposal: ProposedViewSize(size))
        }
    }
}

/// One side's pieces that are not on the board: those waiting, and those that finished.
private struct SideTray: View {
    let model: MatchModel
    let side: Int

    private var isTurn: Bool { model.match.side == side }
    private var name: String { model.animal(of: side).name }
    /// What the computer's mark and the frame around the side whose turn it is show.
    private var state: String {
        var parts: [String] = []
        if model.settings.sides[side].isComputer { parts.append(String(localized: "도깨비")) }
        if isTurn { parts.append(String(localized: "지금 차례")) }
        return parts.joined(separator: ", ")
    }
    /// What the counters can do now.
    private var newPiece: Match.Move? { isTurn && model.isBoardOpen ? model.moves.first { $0.from == nil } : nil }
    private var home: MatchModel.Goal? { isTurn && model.isBoardOpen ? model.goals.first { $0.station == nil } : nil }

    var body: some View {
        let isOpen = model.isBoardOpen
        let badge = isOpen ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 6))
        HStack(spacing: 0) {
            badge {
                AnimalBadge(animal: model.animal(of: side)).frame(width: 24, height: 24)
                HStack(spacing: 2) {
                    Text(name).bold().lineLimit(1).minimumScaleFactor(0.5)
                    if model.settings.sides[side].isComputer { ComputerMark() }
                }
                .font(isOpen ? .caption2 : .subheadline)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(name) 편")
            .accessibilityValue(state)
            Spacer(minLength: 0)
            counter("대기 \(model.match.waitingCount(of: side))", spoken: "\(name) 편 대기 \(model.match.waitingCount(of: side))", isOpen: newPiece != nil, move: newPiece, id: "waiting-\(side)")
            counter("나기 \(model.match.finishedCount(of: side))", spoken: "\(name) 편 나기 \(model.match.finishedCount(of: side))",
                    isOpen: home != nil, move: home?.move, id: "finish-\(side)")
        }
        .padding(.leading, 8)
        .padding(.trailing, 3)
        .frame(maxWidth: .infinity, maxHeight: isOpen ? nil : .infinity)
        .background(isTurn ? AnyShapeStyle(.tint.opacity(0.18)) : AnyShapeStyle(.clear), in: .rect(cornerRadius: 12))
        .overlay { if isTurn { RoundedRectangle(cornerRadius: 12).strokeBorder(.tint, lineWidth: 1.5) } }
        // The board needs its room. Holding a finger on a tray shows it large.
        .dynamicTypeSize(...(isOpen ? DynamicTypeSize.xLarge : .xxxLarge))
        .accessibilityShowsLargeContentViewer {
            Text("\(name) 편")
            Text(verbatim: "\(String(localized: "대기 \(model.match.waitingCount(of: side))")) · \(String(localized: "나기 \(model.match.finishedCount(of: side))"))")
        }
        .geometryGroup()
    }

    /// - Parameters:
    ///   - isOpen: whether pieces can come from here or go here.
    ///   - move: nil also when several pieces can, so that one has to be chosen on the board first.
    private func counter(_ text: LocalizedStringResource, spoken: LocalizedStringResource, isOpen: Bool, move: Match.Move?, id: String) -> some View {
        Button {
            if let move { model.choose(move) }
        } label: {
            Text(text)
                .font(.subheadline)
                .monospacedDigit()
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                // So that the ring stays clear of the words.
                .padding(.horizontal, 5)
                // Nothing here can be chosen while the board is small.
                .frame(minWidth: 44, minHeight: model.isBoardOpen ? 44 : 0)
                .contentShape(.rect)
                .overlay { if isOpen { ChoiceRing(isChosen: move != nil && move == model.choice) } }
        }
        .disabled(move == nil)
        .buttonStyle(PressableStyle())
        .accessibilityLabel(Text(spoken))
        .accessibilityHint(move.map(model.words) ?? (isOpen ? String(localized: "어느 말을 놓을까요?") : ""))
        .accessibilityAddTraits(move != nil && move == model.choice ? .isSelected : [])
        .accessibilityIdentifier(id)
    }
}

/// A small piece next to the name of its side.
struct AnimalBadge: View {
    let animal: Animal

    var body: some View {
        PieceArt(animal: animal).accessibilityHidden(true)
    }
}
