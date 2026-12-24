#if DEBUG
import SwiftUI
import ThrowDetection

/// Debug builds only: counts throws for ticket 07's 20 tosses and tries the sound routes on a
/// real iPhone. Not translated; nobody but us sees it.
struct AirPodsCheck: View {
    let input: ThrowInput
    @State private var effects = EffectPlayer()
    @State private var stops = 0
    @State private var error: String?

    var body: some View {
        List {
            Section {
                LabeledContent { Text(verbatim: "\(input.airPods.status)") } label: { Text(verbatim: "상태") }
                LabeledContent { Text(verbatim: "\(stops)") } label: { Text(verbatim: "데이터가 끊긴 횟수") }
                LabeledContent { Text(verbatim: "\(input.practice?.throwCount ?? 0)").accessibilityIdentifier("throw count") } label: { Text(verbatim: "던지기 성공") }
                LabeledContent { Text(verbatim: "\(input.practice?.missCount ?? 0)") } label: { Text(verbatim: "놓침") }
            }
            Section {
                ForEach(EffectPlayer.Route.allCases, id: \.self) { route in
                    Button { play(route) } label: { Text(verbatim: "소리 내기: \(route.rawValue)") }
                        .accessibilityIdentifier("sound \(route.rawValue)")
                }
                if let error { Text(verbatim: error).foregroundStyle(.red).accessibilityIdentifier("sound error") }
            } footer: {
                Text(verbatim: "소리가 iPhone에서 났는지, 그 뒤에 '데이터가 끊긴 횟수'가 늘었는지 확인하세요.")
            }
        }
        .onChange(of: input.airPods.isStreaming) { was, _ in if was { stops += 1 } }
    }

    private func play(_ route: EffectPlayer.Route) {
        do {
            let url = URL.temporaryDirectory.appending(path: "check.wav")
            try Tone.wav(seconds: 0.4, amplitude: 0.3).write(to: url)
            effects.route = route
            try effects.play(url)
            error = nil
        } catch { self.error = error.localizedDescription }
    }
}
#endif
