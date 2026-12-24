import SwiftUI
import YutnoriRules

/// A whole match on one iPhone: the throwing scene with the board below it. The board grows
/// when a piece has to be moved.
struct MatchScreen: View {
    #if DEBUG
    @State private var model = MatchModel.staged
    #else
    @State private var model = MatchModel()
    #endif

    var body: some View {
        GeometryReader { geometry in
            ThrowScreen(model: model.throwing, caption: caption)
                .safeAreaInset(edge: .bottom, spacing: 0) { panel(in: geometry.size) }
        }
        .onChange(of: model.throwing.toss.result) { _, result in
            if let result { model.finishToss(result) }
        }
        .task(id: model.step) { await model.takeComputerStep() }
    }

    // MARK: Words

    private var caption: ThrowCaption {
        let side = model.match.side + 1
        if model.isComputerTurn { return computerCaption }
        switch model.match.phase {
        case .over(let winner):
            return ThrowCaption(title: "\(winner + 1)편 승리!", detail: "말이 모두 났어요")
        case .moving:
            let detail: LocalizedStringKey = model.isMoving ? "옮기는 중" : model.choice == nil ? "움직일 말을 고르세요" : "옮기기를 누르면 확정돼요"
            return ThrowCaption(title: model.result?.name, detail: detail)
        case .throwing:
            switch model.news {
            case .captured: return ThrowCaption(title: "잡았어요!", detail: "\(side)편이 한 번 더 던지세요")
            case .passed: return ThrowCaption(title: YutResult.backDo.name, detail: "움직일 말이 없어요. \(side)편이 던지세요")
            case nil where model.match.unused.isEmpty: return ThrowCaption(title: "\(side)편 차례")
            case nil: return ThrowCaption(detail: "\(side)편이 한 번 더 던지세요")
            }
        }
    }

    private var computerCaption: ThrowCaption {
        let side = model.match.side + 1
        guard model.match.phase == .throwing else {
            return ThrowCaption(title: model.result?.name, detail: model.isMoving ? "컴퓨터가 옮기는 중" : "컴퓨터가 고르는 중")
        }
        let again: LocalizedStringKey = "컴퓨터가 한 번 더 던져요"
        var caption = switch model.news {
        case .captured: ThrowCaption(title: "잡았어요!", detail: again)
        case .passed: ThrowCaption(title: YutResult.backDo.name, detail: "움직일 말이 없어요. 컴퓨터가 던져요")
        case nil where model.match.unused.isEmpty: ThrowCaption(title: "\(side)편 차례", detail: "컴퓨터가 던져요")
        case nil: ThrowCaption(detail: again)
        }
        caption.secondPair = again
        return caption
    }

    // MARK: Board and sides

    private func panel(in size: CGSize) -> some View {
        let isOpen = model.isBoardOpen
        // Leaves room for the words above and the controls below, also on the smallest screen.
        let boardWidth = isOpen ? min(size.width - 32, size.height - 300) : 104
        let layout = isOpen ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 12))
        let sides = isOpen ? AnyLayout(HStackLayout(spacing: 12)) : AnyLayout(VStackLayout(spacing: 8))
        return VStack(spacing: 12) {
            // Ticket 08 moves this to the match setup.
            if model.isUntouched { ComputerOption(side: 1, isOn: isPlayedByComputer(1)).toggleStyle(.button).controlSize(.large) }
            if isOpen, unusedResults.count > 1 { resultPicker }
            layout {
                BoardView(model: model).frame(width: boardWidth, height: boardWidth)
                sides {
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
        .background(.regularMaterial, ignoresSafeAreaEdges: .bottom)
    }

    private func isPlayedByComputer(_ side: Int) -> Binding<Bool> {
        Binding { model.computerSides.contains(side) } set: { isOn in
            if isOn { model.computerSides.insert(side) } else { model.computerSides.remove(side) }
        }
    }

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

    @ViewBuilder private var actionButton: some View {
        if case .over = model.match.phase {
            Button(action: model.restart) { Text("다시 하기").frame(maxWidth: .infinity) }
                .buttonStyle(.borderedProminent)
                .controlSize(.extraLarge)
                .accessibilityIdentifier("restart")
        } else {
            Button(action: model.confirm) { Text("옮기기").frame(maxWidth: .infinity) }
                .buttonStyle(.borderedProminent)
                .controlSize(.extraLarge)
                .disabled(model.choice == nil)
                .accessibilityIdentifier("confirm")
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
        HStack(spacing: 4) {
            PieceArt(side: side).frame(width: 22, height: 22)
            VStack(spacing: 0) {
                Text("\(side + 1)편").font(.headline).fixedSize()
                if model.computerSides.contains(side) { ComputerMark() }
            }
            Spacer(minLength: 0)
            counter("대기 \(model.match.waitingCount(of: side))", move: moves.first { $0.from == nil }, id: "waiting-\(side)")
            // Several pieces may be able to finish; keep the one already chosen.
            counter("나기 \(model.match.finishedCount(of: side))",
                    move: moves.first { $0.finishes && $0 == model.choice } ?? moves.first { $0.finishes }, id: "finish-\(side)")
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .background(isTurn ? AnyShapeStyle(.tint.opacity(0.18)) : AnyShapeStyle(.clear), in: .rect(cornerRadius: 12))
        .overlay { if isTurn { RoundedRectangle(cornerRadius: 12).strokeBorder(.tint, lineWidth: 1.5) } }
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
                .touchArea()
                .overlay { if let move { ChoiceRing(isChosen: move == model.choice) } }
        }
        .disabled(move == nil)
        .buttonStyle(PressableStyle())
        .accessibilityAddTraits(move != nil && move == model.choice ? .isSelected : [])
        .accessibilityIdentifier(id)
    }
}
