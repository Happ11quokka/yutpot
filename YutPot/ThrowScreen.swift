import RealityKit
import SwiftUI
import ThrowScene
import YutnoriRules

/// What to say between tosses in place of the usual words. Nil keeps the usual ones.
struct ThrowCaption {
    var title: LocalizedStringKey?
    var detail: LocalizedStringKey?
    /// False when something else on the screen does the talking.
    var isShown = true
    /// Between the two pairs of one throw.
    var secondPair: LocalizedStringKey?
}

struct ThrowScreen: View {
    let model: YutThrowModel
    var caption = ThrowCaption()
    @State private var updates: EventSubscription?
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        RealityView { content in
            content.camera = .virtual
            content.add(model.table.root)
            content.add(ThrowView.makeCamera())
            updates = content.subscribe(to: SceneEvents.Update.self) { model.update(deltaTime: $0.deltaTime) }
            content.add(ThrowScenery.make())
        } placeholder: {
            Color.clear
        }
        .background(ThrowScenery.floorColor)
        .ignoresSafeArea()
        .accessibilityHidden(true)
        .overlay(alignment: .top) {
            if caption.isShown { ThrowStatus(model: model, caption: caption).padding(.horizontal).padding(.vertical, 8) }
        }
        .overlay(alignment: .bottom) {
            if model.acceptsThrows {
                VStack(spacing: 12) {
                    ThrowInputBar(input: model.input)
                    Button(action: model.pressThrowButton) {
                        Text("던지기").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.extraLarge)
                    .disabled(model.phase == .rolling)
                    .accessibilityIdentifier("throw")
                }
                .padding()
            }
        }
        .toolbar {
            if model.acceptsThrows {
                ToolbarItem(placement: .principal) { ThrowInputButton(input: model.input) }
            }
        }
        .toolbarBackground(.hidden, for: .navigationBar)
        .onChange(of: scenePhase, initial: true) { _, phase in
            switch phase {
            case .active: model.start()
            case .background: model.stop()
            default: model.pause()
            }
        }
        .onChange(of: model.input.kind) { if scenePhase == .active { model.startFeedback() } }
        #if DEBUG
        .task { await ShakeReplay.runIfAsked(into: model) }
        #endif
    }
}

/// The result, or what to do next.
private struct ThrowStatus: View {
    let model: YutThrowModel
    let caption: ThrowCaption

    /// Nothing is under way: no shake, no roll, and not one pair waiting for the other.
    private var isBetweenTosses: Bool {
        model.phase == .ready && model.toss.sticks.count != 2 && !model.missedThrow
    }

    var body: some View {
        VStack(spacing: 4) {
            Text(isBetweenTosses ? caption.title ?? title : title)
                .font(.title.bold())
                .accessibilityIdentifier("status")
            Text(isBetweenTosses ? caption.detail ?? detail : detail)
                .font(.body)
                .accessibilityIdentifier("detail")
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .onPaper()
    }

    private var flatCount: Int { model.toss.sticks.count(where: \.isFlatUp) }

    private var title: LocalizedStringKey {
        if let result = model.toss.result { return result.name }
        if model.toss.sticks.count == 2 { return "첫 번째 \(flatFaces)" }
        return "윷 던지기"
    }

    private var flatFaces: String { flatCount == 0 ? String(localized: "모두 둥근 면") : String(localized: "평평한 면 \(flatCount)개") }

    private var detail: LocalizedStringKey {
        let usesAirPods = model.input.kind == .airPods
        if model.missedThrow {
            return usesAirPods ? "던지기를 읽지 못했어요. 다시 던지거나 버튼을 누르세요."
                : "흔들기를 읽지 못했어요. 다시 흔들거나 버튼을 누르세요."
        }
        switch model.phase {
        case .shaking: return usesAirPods ? "떨어지는 중" : "멈추면 던져요"
        case .rolling: return "구르는 중"
        case .ready: break
        }
        let isSecond = model.toss.sticks.count == 2
        if isSecond, let secondPair = caption.secondPair { return secondPair }
        if usesAirPods, model.input.airPods.isStreaming {
            return isSecond ? "한 번 더 던져 완성하세요" : "AirPods을 베개 위로 살짝 던지세요"
        }
        if !usesAirPods, model.input.canShake {
            return isSecond ? "한 번 더 흔들어 완성하세요" : "iPhone을 흔들어 던지세요"
        }
        return isSecond ? "한 번 더 던져 완성하세요" : "버튼을 눌러 던지세요"
    }
}

extension YutResult {
    var name: LocalizedStringKey {
        switch self {
        case .backDo: "빽도"
        case .do: "도"
        case .gae: "개"
        case .geol: "걸"
        case .yut: "윷"
        case .mo: "모"
        }
    }
}
