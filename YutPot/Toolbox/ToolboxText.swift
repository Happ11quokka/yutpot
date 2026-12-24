import Foundation

/// Everything the toolbox says.
enum ToolboxText {
    typealias Text = LocalizedStringResource

    static let title = Text("도구함", table: "Toolbox")
    static let settings = Text("설정", table: "Toolbox")
    static let recent = Text("최근", table: "Toolbox")
    static let nothingYet = Text("던진 결과가 여기에 남아요", table: "Toolbox")

    static func name(_ tool: ToolboxScreen.Tool) -> LocalizedStringResource {
        switch tool {
        case .yut: Text("윷", table: "Toolbox")
        case .dice: Text("주사위", table: "Toolbox")
        case .juryeonggu: JuryeongguText.name
        }
    }

    static let steps = Text("도 1 · 개 2 · 걸 3 · 윷 4 · 모 5 · 빽도 −1", table: "Toolbox")

    static let throwDice = Text("주사위 던지기", table: "Toolbox")
    static let diceCount = Text("주사위 개수", table: "Toolbox")
    static func dice(_ count: Int) -> LocalizedStringResource { Text("\(count)개", table: "Toolbox") }
    static func sum(_ sum: Int) -> LocalizedStringResource { Text("합계 \(sum)", table: "Toolbox") }
}
