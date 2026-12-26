import SwiftUI
import YutnoriRules

/// The rules on one page, for people who never played or forgot them.
struct HowToPlay: View {
    var body: some View {
        List {
            Group {
            Section {
                Text("번갈아 윷을 던져 말을 움직여요. 윷판을 돌아 말을 모두 먼저 내보내는 편이 이겨요.")
                Text("윷판은 북극성을 가운데 둔 밤하늘이에요. 조선 학자 김문표가 그렇게 풀이했어요.")
            }
            Section {
                ForEach([YutResult.do, .gae, .geol, .yut, .mo, .backDo], id: \.self) { result in
                    LabeledContent { Text(result.meaning) } label: { Text(result.name).bold() }
                }
            } header: {
                Text("윷가락 읽기")
            } footer: {
                Text("평평한 면이 위로 온 윷가락을 세요. 빽도는 표시가 있는 윷가락 하나만 평평한 면일 때예요.")
            }
            Section("말 움직이기") {
                Text("상대 말이 있는 자리에 서면 잡아서 처음으로 돌려보내고, 한 번 더 던져요.")
                Text("같은 편 말이 있는 자리에 서면 업어서 그때부터 함께 움직여요.")
                Text("모퉁이 별이나 한가운데 북극성에 딱 멈춘 말은 다음에 지름길로 가요.")
                Text("참먹이는 말이 떠나고 돌아오는 자리예요. 이곳을 지나면 말이 나요.")
            }
            }
            .nightRow()
        }
        .onNight()
        .logsScreen(.howToPlay)
        .navigationTitle("노는 법")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private extension YutResult {
    var meaning: LocalizedStringResource {
        switch self {
        case .do: "평평한 면 하나, 한 칸"
        case .gae: "평평한 면 둘, 두 칸"
        case .geol: "평평한 면 셋, 세 칸"
        case .yut: "평평한 면 넷, 네 칸 가고 한 번 더"
        case .mo: "평평한 면 없음, 다섯 칸 가고 한 번 더"
        case .backDo: "한 칸 뒤로"
        }
    }
}
