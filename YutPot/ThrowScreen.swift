import RealityKit
import SwiftUI
import ThrowScene
import YutnoriRules

/// What to say between tosses in place of the usual words. Nil keeps the usual ones.
struct ThrowCaption {
    var title: LocalizedStringResource?
    var detail: LocalizedStringResource?
    /// False when something else on the screen does the talking.
    var isShown = true
    /// Between the two pairs of one throw.
    var secondPair: LocalizedStringResource?
    /// What VoiceOver says by itself instead of the words. Empty says nothing.
    var spoken: String?
}

struct ThrowScreen: View {
    let model: Thrower
    var caption = ThrowCaption()
    /// How far the picture moves up, for a screen with more below the table than above it.
    var lift: CGFloat = 0
    /// Only the symbol of what is thrown with, for a screen with something else in the middle of the bar.
    var hasCompactInput = false
    /// Told how much of the top the words take.
    var statusHeight: Binding<CGFloat>?
    var focus: GameFocusBinding?
    @State private var isOnScreen = false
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
        .offset(y: -lift)
        .background(ThrowScenery.floorColor)
        .ignoresSafeArea()
        .accessibilityHidden(true)
        .overlay(alignment: .top) {
            if caption.isShown { 
                ThrowStatus(model: model, caption: caption, focus: focus).padding(.horizontal).padding(.vertical, 8)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { statusHeight?.wrappedValue = $0 }
            }
        }
        .overlay(alignment: .bottom) {
            if model.acceptsThrows {
                VStack(spacing: 12) {
                    ThrowInputBar(input: model.input)
                    Button(action: model.pressThrowButton) {
                        Text("던지기").frame(maxWidth: .infinity)
                    }
                    .prominentStyle()
                    .controlSize(.extraLarge)
                    .disabled(model.phase == .rolling)
                    .besideOthers()
                    .accessibilityIdentifier("throw")
                    .accessibilityFocused(focus, on: .throwButton)
                }
                .padding()
            }
        }
        .toolbar {
            if model.acceptsThrows {
                ToolbarItem(placement: hasCompactInput ? .topBarLeading : .principal) {
                    ThrowInputButton(input: model.input, isCompact: hasCompactInput)
                }
            }
        }
        .toolbarBackground(.hidden, for: .navigationBar)
        .onAppear {
            isOnScreen = true
            if scenePhase == .active { model.start() }
        }
        .onDisappear {
            isOnScreen = false
            model.stop()
        }
        .onChange(of: scenePhase) { _, phase in
            // In a tab that is not shown it must stay quiet when the app comes back.
            guard isOnScreen else { return }
            switch phase {
            case .active: model.start()
            case .background: model.stop()
            default: model.pause()
            }
        }
        .onChange(of: model.input.kind) { if scenePhase == .active, isOnScreen { model.startFeedback() } }
        #if DEBUG
        .task { await ShakeReplay.runIfAsked(into: model) }
        #endif
    }
}

/// The result, or what to do next.
private struct ThrowStatus: View {
    let model: Thrower
    let caption: ThrowCaption
    let focus: GameFocusBinding?

    /// Nothing is under way: no shake, no roll, and not one pair waiting for the other.
    private var isBetweenTosses: Bool {
        model.phase == .ready && !model.isHalfDone && !model.missedThrow
    }

    private var title: LocalizedStringResource { isBetweenTosses ? caption.title ?? model.title : model.title }
    private var line: LocalizedStringResource { isBetweenTosses ? caption.detail ?? detail : detail }

    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.title.bold())
                .accessibilityIdentifier("status")
                .accessibilityFocused(focus, on: .status)
            Text(line)
                .font(.body)
                .accessibilityIdentifier("detail")
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .besideOthers()
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .onPaper()
        .announces(model.phase == .ready ? caption.spoken ?? spoken : nil)
    }

    /// The words as sentences, with a pause between them.
    private var spoken: String {
        [title, line].map { String(localized: $0) }.map { $0.last?.isPunctuation == true ? $0 : $0 + "." }.joined(separator: " ")
    }

    private var detail: LocalizedStringResource {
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
        let isSecond = model.isHalfDone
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
    var name: LocalizedStringResource {
        switch self {
        case .backDo: "빽도"
        case .do: "도"
        case .gae: "개"
        case .geol: "걸"
        case .yut: "윷"
        case .mo: "모"
        }
    }

    /// The name as a result to move with. In Korean it says it all; other languages add how far.
    var titleInMatch: LocalizedStringResource {
        switch self {
        case .backDo: LocalizedStringResource("move.backDo", defaultValue: "빽도")
        case .do: LocalizedStringResource("move.do", defaultValue: "도")
        case .gae: LocalizedStringResource("move.gae", defaultValue: "개")
        case .geol: LocalizedStringResource("move.geol", defaultValue: "걸")
        case .yut: LocalizedStringResource("move.yut", defaultValue: "윷")
        case .mo: LocalizedStringResource("move.mo", defaultValue: "모")
        }
    }
}
