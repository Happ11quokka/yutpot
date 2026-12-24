import SwiftUI
import YutnoriRules

/// A whole match on one iPhone: the throwing scene with the board below it. The board grows
/// when a piece has to be moved.
struct MatchScreen: View {
    let model: MatchModel

    @State private var showsSettings = false

    var body: some View {
        GeometryReader { geometry in
            ThrowScreen(model: model.throwing, caption: caption)
                .safeAreaInset(edge: .bottom, spacing: 0) { panel(in: geometry.size) }
        }
        .accessibilityHidden(isOver)
        .overlay {
            if case .over(let winner) = model.match.phase {
                VictoryScreen(winner: model.animal(of: winner), restart: model.restart)
                    // Late enough to see the last piece go home.
                    .transition(.opacity.animation(.easeIn(duration: 0.5).delay(0.4)))
            }
        }
        .toolbar {
            if !isOver {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("설정", systemImage: "gearshape") { showsSettings = true }.tint(.primary).accessibilityIdentifier("settings")
                }
            }
        }
        // It would cover the magpie of the victory painting, which has its own way back.
        .navigationBarBackButtonHidden(isOver)
        .sheet(isPresented: $showsSettings) { SettingsScreen() }
        .onChange(of: model.throwing.toss) { _, toss in model.update(with: toss) }
        .task(id: model.step) { await model.takeComputerStep() }
        .onDisappear(perform: model.throwing.stop)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
    }

    private var isOver: Bool { if case .over = model.match.phase { true } else { false } }

    // MARK: Words

    private var caption: ThrowCaption {
        if model.isComputerTurn { return computerCaption }
        let side = model.animal(of: model.match.side).name
        switch model.match.phase {
        case .over:
            return ThrowCaption(isShown: false)
        case .moving:
            let detail: LocalizedStringKey = model.isMoving ? "옮기는 중" : model.choice == nil ? "움직일 말을 고르세요" : "옮기기를 누르면 확정돼요"
            return ThrowCaption(title: model.result?.name, detail: detail)
        case .throwing:
            switch model.news {
            case .captured: return ThrowCaption(title: "잡았어요!", detail: "\(side) 편이 한 번 더 던지세요")
            case .passed: return ThrowCaption(title: YutResult.backDo.name, detail: "움직일 말이 없어요. \(side) 편이 던지세요")
            case nil where model.match.unused.isEmpty: return ThrowCaption(title: "\(side) 편 차례")
            // The rules' own result: with back-do off it can differ from what the sticks say.
            case nil: return ThrowCaption(title: model.match.unused.last?.name, detail: "\(side) 편이 한 번 더 던지세요")
            }
        }
    }

    private var computerCaption: ThrowCaption {
        guard model.match.phase == .throwing else {
            return ThrowCaption(title: model.result?.name, detail: model.isMoving ? "컴퓨터가 옮기는 중" : "컴퓨터가 고르는 중")
        }
        let again: LocalizedStringKey = "컴퓨터가 한 번 더 던져요"
        var caption = switch model.news {
        case .captured: ThrowCaption(title: "잡았어요!", detail: again)
        case .passed: ThrowCaption(title: YutResult.backDo.name, detail: "움직일 말이 없어요. 컴퓨터가 던져요")
        case nil where model.match.unused.isEmpty: ThrowCaption(title: "\(model.animal(of: model.match.side).name) 편 차례", detail: "컴퓨터가 던져요")
        case nil: ThrowCaption(title: model.match.unused.last?.name, detail: again)
        }
        caption.secondPair = again
        return caption
    }

    // MARK: Board and sides

    private func panel(in size: CGSize) -> some View {
        let isOpen = model.isBoardOpen
        let trays = TrayLayout(columns: isOpen ? 2 : 1, spacing: isOpen ? 6 : 2, minHeight: isOpen ? 0 : Self.smallBoard)
        // Leaves room for the words above and the controls below, also on the smallest screen.
        let reserved: CGFloat = model.match.sides.count > 2 ? 350 : 300
        let boardWidth = isOpen ? min(size.width - 32, size.height - reserved) : Self.smallBoard
        let layout = isOpen ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
        return VStack(spacing: 12) {
            if isOpen, unusedResults.count > 1 { resultPicker }
            layout {
                BoardView(model: model).frame(width: boardWidth, height: boardWidth)
                trays {
                    ForEach(model.match.sides, id: \.self) { SideTray(model: model, side: $0) }
                }
            }
            if isOpen { actionButton }
        }
        // People can watch the computer's turn but not take it.
        .disabled(model.isComputerTurn)
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .frame(maxWidth: .infinity)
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
        Button(action: model.confirm) { Text("옮기기").frame(maxWidth: .infinity) }
            .buttonStyle(.borderedProminent)
            .controlSize(.extraLarge)
            .disabled(model.choice == nil)
            .accessibilityIdentifier("confirm")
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
    private var moves: [Match.Move] { isTurn && model.isBoardOpen ? model.moves : [] }

    var body: some View {
        let isOpen = model.isBoardOpen
        let badge = isOpen ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 6))
        HStack(spacing: 0) {
            badge {
                AnimalBadge(animal: model.animal(of: side)).frame(width: 24, height: 24)
                HStack(spacing: 2) {
                    Text(model.animal(of: side).name).bold().lineLimit(1).minimumScaleFactor(0.5)
                    if model.settings.sides[side].isComputer { ComputerMark() }
                }
                .font(isOpen ? .caption2 : .subheadline)
            }
            Spacer(minLength: 0)
            counter("대기 \(model.match.waitingCount(of: side))", move: moves.first { $0.from == nil }, id: "waiting-\(side)")
            // Several pieces may be able to finish; keep the one already chosen.
            counter("나기 \(model.match.finishedCount(of: side))",
                    move: moves.first { $0.finishes && $0 == model.choice } ?? moves.first { $0.finishes }, id: "finish-\(side)")
        }
        .padding(.leading, 8)
        .padding(.trailing, 3)
        .frame(maxWidth: .infinity, maxHeight: isOpen ? nil : .infinity)
        .background(isTurn ? AnyShapeStyle(.tint.opacity(0.18)) : AnyShapeStyle(.clear), in: .rect(cornerRadius: 12))
        .overlay { if isTurn { RoundedRectangle(cornerRadius: 12).strokeBorder(.tint, lineWidth: 1.5) } }
        // The board beside it needs its room.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .geometryGroup()
    }

    private func counter(_ text: LocalizedStringKey, move: Match.Move?, id: String) -> some View {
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
                .overlay { if let move { ChoiceRing(isChosen: move == model.choice) } }
        }
        .disabled(move == nil)
        .buttonStyle(PressableStyle())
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
