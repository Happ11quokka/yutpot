import SwiftUI
import YutnoriRules

/// The board with its pieces, and while a move is chosen, what can move and where to.
struct BoardView: View {
    let model: MatchModel
    let focus: GameFocusBinding

    /// Pieces of one side on one station.
    private struct Stack: Identifiable {
        let id: PieceID
        let station: Station
        let count: Int
    }

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            ZStack {
                // Pieces and goals say where they are, so the empty stations say nothing.
                Group {
                    ForEach(BoardLayout.lines.indices, id: \.self) { line(BoardLayout.lines[$0], width: width) }
                    ForEach(Station.all, id: \.self) { station in
                        StationArt(kind: station == 22 ? .pole : BoardLayout.isLarge(station) ? .corner : .small)
                            .frame(width: width * BoardLayout.size(station))
                            .position(point(station, width))
                    }
                    Text("참먹이")
                        .font(.system(size: width * 0.04, weight: .semibold))
                        .position(x: point(.start, width).x, y: width * 0.995)
                        .opacity(model.isBoardOpen ? 1 : 0)
                }
                .accessibilityHidden(true)
                ForEach(stacks) { piece($0, width: width) }
                if model.isBoardOpen {
                    ForEach(model.goals) { goal in
                        if let station = goal.station { self.goal(goal, at: station, width: width) }
                    }
                }
            }
        }
        // Pieces and goals move with the board while it grows, not each on its own.
        .geometryGroup()
        .allowsHitTesting(model.isBoardOpen)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("윷판")
    }

    private func point(_ station: Station, _ width: CGFloat) -> CGPoint {
        let unit = BoardLayout.positions[station]!
        return CGPoint(x: unit.x * width, y: unit.y * width)
    }

    /// Dim, but bright where the chosen move leads and where the last piece has walked.
    private func line(_ line: BoardLayout.Line, width: CGFloat) -> some View {
        let a = line.from, b = line.to, isLit = trail.contains(line.stations)
        return GoldLineArt()
            .frame(width: hypot(b.x - a.x, b.y - a.y) * width, height: width * BoardLayout.lineWidth)
            .scaleEffect(y: isLit ? 2.2 : 1)
            .opacity(isLit ? 1 : 0.55)
            .shadow(color: Color.accentColor.opacity(isLit ? 0.9 : 0), radius: width * 0.012)
            .rotationEffect(.radians(atan2(b.y - a.y, b.x - a.x)))
            .position(x: (a.x + b.x) / 2 * width, y: (a.y + b.y) / 2 * width)
    }

    // MARK: Pieces

    private var stacks: [Stack] {
        let walking = model.walk?.pieces ?? []
        var stacks = model.match.sides.flatMap { side in
            let pieces = (0..<model.match.piecesPerSide).map { PieceID(side: side, number: $0) }.filter { !walking.contains($0) }
            return Dictionary(grouping: pieces, by: model.match.station).compactMap { station, pieces in
                station.map { Stack(id: pieces[0], station: $0, count: pieces.count) }
            }
        }
        if let walk = model.walk { stacks.append(Stack(id: walk.pieces[0], station: walk.station, count: walk.pieces.count)) }
        return stacks
    }

    private func piece(_ stack: Stack, width: CGFloat) -> some View {
        let move = model.moves.first { $0.pieces.contains(stack.id) }
        let animal = model.animal(of: stack.id.side)
        return Button {
            if let move { model.choose(move) }
        } label: {
            PieceArt(animal: animal)
                .frame(width: width * BoardLayout.piece, height: width * BoardLayout.piece)
                .shadow(color: .black.opacity(0.4), radius: width * 0.006, y: width * 0.006)
                .overlay(alignment: .topTrailing) {
                    if stack.count > 1 {
                        Text(verbatim: "\(stack.count)")
                            .font(.system(size: width * 0.045, weight: .bold))
                            .foregroundStyle(Color.night)
                            .frame(width: width * 0.065, height: width * 0.065)
                            .background(.ink, in: .circle)
                            .offset(x: width * 0.015, y: -width * 0.015)
                    }
                }
                .overlay { if move != nil { ChoiceRing(isChosen: move == model.choice, cornerRadius: 100).padding(-4) } }
                .touchArea()
        }
        .disabled(move == nil)
        .buttonStyle(PressableStyle())
        .accessibilityLabel("\(animal.name) 편 말 \(stack.count)개")
        .accessibilityValue(stack.station.name)
        .accessibilityHint(move.map(model.words) ?? "")
        .accessibilityAddTraits(move != nil && move == model.choice ? .isSelected : [])
        .accessibilityIdentifier("piece-\(stack.station.number)")
        // One place on the board to begin at: the first piece that can move.
        .accessibilityFocused(focus, equals: move != nil && move == model.moves.first { $0.from != nil } ? .piece : .otherPiece(stack.station.number))
        .position(point(stack.station, width))
        // A piece on its way is on top, and must not catch touches while it joins a stack and fades.
        .allowsHitTesting(model.walk?.pieces.first != stack.id)
        .zIndex(model.walk?.pieces.first == stack.id ? 1 : 0)
    }

    // MARK: Goals

    /// Neighbouring stations on the way of the chosen move, or else on the way just walked.
    private var trail: Set<Set<Station>> {
        let way = model.choice.map(MatchModel.way) ?? model.trail
        return Set(zip(way, way.dropFirst()).map { [$0, $1] })
    }

    /// One that ends on the board. Going home is shown beside it.
    private func goal(_ goal: MatchModel.Goal, at station: Station, width: CGFloat) -> some View {
        let isChosen = goal.move != nil && goal.move == model.choice
        // Whoever stands there stays clear to see; the ring is enough.
        let isTaken = stacks.contains { $0.station == station }
        // A touch there is for the piece, which may want to be chosen itself.
        let isOwn = stacks.contains { $0.station == station && $0.id.side == model.match.side }
        return Button { model.choose(goal) } label: {
            PieceArt(animal: model.animal(of: model.match.side))
                .opacity(isTaken ? 0 : isChosen ? 0.9 : 0.65)
                .frame(width: width * BoardLayout.piece, height: width * BoardLayout.piece)
                .overlay { ChoiceRing(isChosen: isChosen, cornerRadius: 100).padding(-4) }
                .touchArea()
        }
        .buttonStyle(PressableStyle())
        .disabled(goal.move == nil)
        .accessibilityLabel(goal.moves[0].captured.isEmpty ? "갈 수 있는 자리" : "상대 말을 잡는 자리")
        .accessibilityValue(station.name)
        .accessibilityHint(goal.move.map(model.words) ?? String(localized: "어느 말을 놓을까요?"))
        .accessibilityAddTraits(isChosen ? .isSelected : [])
        .accessibilityIdentifier("goal-\(station.number)")
        .accessibilityHidden(isOwn)
        .position(point(station, width))
        .allowsHitTesting(!isOwn)
    }
}

/// Dashed around everything that can be chosen, solid around the choice.
struct ChoiceRing: View {
    let isChosen: Bool
    var cornerRadius: CGFloat = 12

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .strokeBorder(.tint, style: StrokeStyle(lineWidth: isChosen ? 4 : 2, dash: isChosen ? [] : [4, 3]))
    }
}

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.9 : 1)
    }
}

extension View {
    /// At least 44 by 44 points to touch, whatever the size of the picture.
    func touchArea() -> some View { frame(minWidth: 44, minHeight: 44).contentShape(.rect) }
}
