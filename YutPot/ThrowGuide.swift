import AVKit
import SwiftUI
import ThrowDetection

/// How to throw: one page for shaking, four for AirPods. The pages show what the sensors say
/// and tick themselves off; nothing here asks people to confirm a step.
struct ThrowGuide: View {
    let input: ThrowInput
    @State private var step = ThrowPractice.Step.connect
    /// The debug panel is open; it counts many throws, so the first one must not close the guide.
    @State private var isChecking = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                switch input.kind {
                case .shake: shakePage
                case .airPods: airPodsPages
                }
            }
            .safeAreaInset(edge: .top) {
                Picker(selection: Binding { input.kind } set: { step = .connect; input.select($0) }) {
                    ForEach(ThrowInput.Kind.allCases, id: \.self) { Text(ThrowInputText.name($0)) }
                } label: { Text(ThrowInputText.how) }
                .pickerStyle(.segmented)
                .padding(.horizontal)
            }
            .navigationTitle(Text(ThrowInputText.how))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel) { dismiss() } label: { Label { Text(ThrowInputText.close) } icon: { Image(systemName: "xmark") } }
                        .accessibilityIdentifier("close guide")
                }
                #if DEBUG
                ToolbarItem(placement: .topBarTrailing) {
                    Button { isChecking = true } label: { Text(verbatim: "기기 확인") }
                }
                #endif
            }
            #if DEBUG
            .navigationDestination(isPresented: $isChecking) { AirPodsCheck(input: input) }
            #endif
        }
        .onAppear {
            input.beginPractice()
            switch input.airPods.status {
            case .takenByOtherDevice, .noData, .disconnected: step = .hold
            default: break
            }
        }
        .onDisappear { input.endPractice() }
        .onChange(of: isChecking ? .toss : step, initial: true) { _, step in input.practice?.step = step }
        .sensoryFeedback(.success, trigger: finishedCount) { $1 > $0 }
        .task(id: isFinished) {
            guard isFinished else { return }
            // Long enough to see that it worked.
            try? await Task.sleep(for: .seconds(1.5))
            if !Task.isCancelled { dismiss() }
        }
    }

    // MARK: Progress

    private func isDone(_ step: ThrowPractice.Step) -> Bool {
        guard let practice = input.practice else { return false }
        return switch step {
        case .connect: input.airPods.isConnected
        case .hold: practice.heldWhileLying
        case .side: practice.sideFound
        case .toss: practice.hasThrown
        }
    }

    private var finishedCount: Int { ThrowPractice.Step.allCases.count(where: isDone) }
    private var isFinished: Bool { input.kind == .airPods && isDone(.toss) && !isChecking }

    // MARK: Pages

    private var airPodsPages: some View {
        TabView(selection: $step) {
            ForEach(ThrowPractice.Step.allCases, id: \.self) { step in
                GuidePage(title: ThrowInputText.title(step), line: ThrowInputText.line(step), isShown: step == self.step) {
                    if step == .side { SidePicture(airPods: input.airPods) } else { GuidePicture(slot: .init(step)) }
                } status: {
                    AirPodsStepStatus(input: input, step: step, isShown: step == self.step, isDone: isDone(step))
                }
                .tag(step)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                PageDots(count: ThrowPractice.Step.allCases.count, current: step.rawValue)
                // Hidden on the last page, not removed, so that nothing jumps.
                let next = ThrowPractice.Step(rawValue: step.rawValue + 1)
                Button { withMotion { step = next ?? step } } label: { Text(ThrowInputText.next).frame(maxWidth: .infinity) }
                    .modifier(Prominent(isOn: isDone(step)))
                    .controlSize(.extraLarge)
                    .besideOthers()
                    .padding(.horizontal)
                    .opacity(next == nil ? 0 : 1)
                    .disabled(next == nil)
                    .accessibilityHidden(next == nil)
                    .accessibilityIdentifier("next")
            }
        }
    }

    private var shakePage: some View {
        GuidePage(title: ThrowInputText.name(.shake), line: ThrowInputText.shakeLine, isShown: true) {
            GuidePicture(slot: .shake)
        } status: {
            if !input.canShake {
                StatusLabel(ThrowInputText.cannotShake, .trouble)
            } else if input.practice?.hasMissed == true {
                StatusLabel(ThrowInputText.shakeMissed, .trouble)
            } else if input.practice?.hasThrown == true {
                StatusLabel(ThrowInputText.shakeFinished, .done)
            } else {
                StatusLabel(ThrowInputText.shakeWaiting, .waiting)
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button { dismiss() } label: { Text(ThrowInputText.start).frame(maxWidth: .infinity) }
                .prominentStyle()
                .controlSize(.extraLarge)
                .besideOthers()
                .padding(.horizontal)
                .accessibilityIdentifier("guide start")
        }
    }
}

/// The system's page dots, below the pages: the ones TabView draws cover the text.
private struct PageDots: UIViewRepresentable {
    let count: Int, current: Int

    func makeUIView(context: Context) -> UIPageControl {
        let dots = UIPageControl()
        dots.isUserInteractionEnabled = false
        dots.pageIndicatorTintColor = .tertiaryLabel
        dots.currentPageIndicatorTintColor = .label
        return dots
    }
    func updateUIView(_ dots: UIPageControl, context: Context) {
        (dots.numberOfPages, dots.currentPage) = (count, current)
    }
}

/// The way on stands out once the step is done, and is there before that too.
private struct Prominent: ViewModifier {
    let isOn: Bool
    func body(content: Content) -> some View {
        if isOn { content.prominentStyle() } else { content.buttonStyle(.bordered) }
    }
}

/// One big picture, a short title, one line, and the live status.
private struct GuidePage<Picture: View, Status: View>: View {
    let title: LocalizedStringResource, line: LocalizedStringResource
    /// Pages beside the one on the screen exist too, and must stay quiet.
    let isShown: Bool
    @Environment(\.dynamicTypeSize) private var textSize
    @ViewBuilder let picture: Picture
    @ViewBuilder let status: Status

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Leaves room for the words and the button that goes on, also on a short iPhone.
                picture.containerRelativeFrame(.vertical, alignment: .center) { height, _ in max(150, min(height * (textSize.isAccessibilitySize ? 0.3 : 0.46), height - 270, 370)) }
                Text(title).font(.title.bold()).accessibilityAddTraits(.isHeader)
                Text(line).font(.body).foregroundStyle(.secondary)
                status.padding(.top, 8)
            }
            .multilineTextAlignment(.center)
            .padding()
        }
        .scrollBounceBehavior(.basedOnSize)
        .announces(isShown ? "\(String(localized: title)). \(String(localized: line))" : nil)
    }
}

// MARK: Status

private struct StatusLabel: View {
    enum Kind { case waiting, done, trouble }
    let text: LocalizedStringResource, kind: Kind, isShown: Bool
    init(_ text: LocalizedStringResource, _ kind: Kind, isShown: Bool = true) { (self.text, self.kind, self.isShown) = (text, kind, isShown) }

    var body: some View {
        HStack(spacing: 10) {
            Group {
                switch kind {
                case .waiting: ProgressView()
                case .done: Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                case .trouble: Image(systemName: "exclamationmark.circle.fill").foregroundStyle(.orange)
                }
            }
            // The words say it too.
            .accessibilityHidden(true)
            Text(text).font(.headline).accessibilityIdentifier("guide status")
        }
        .imageScale(.large)
        .fixedSize(horizontal: false, vertical: true)
        // After the title of a new page.
        .announces(isShown ? String(localized: text) : nil, after: 0.6)
    }
}

/// What the AirPods are doing, and the control that fixes it.
private struct AirPodsStepStatus: View {
    let input: ThrowInput, step: ThrowPractice.Step, isShown: Bool, isDone: Bool
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityVoiceOverEnabled) private var hasVoiceOver

    var body: some View {
        VStack(spacing: 14) {
            let status = input.airPods.status
            if isDone {
                StatusLabel(ThrowInputText.finished(step), .done, isShown: isShown)
            } else if let trouble = ThrowInputText.trouble(status) {
                StatusLabel(trouble, .trouble, isShown: isShown)
            } else if step == .toss, input.practice?.hasMissed == true {
                StatusLabel(ThrowInputText.missedToss, .trouble, isShown: isShown)
            } else if step == .toss, input.practice?.wasTooShort == true {
                StatusLabel(ThrowInputText.shortToss, .waiting, isShown: isShown)
            } else {
                StatusLabel(ThrowInputText.waiting(step), .waiting, isShown: isShown)
            }

            if !isDone { action(for: status) }

            switch step {
            case .connect:
                if hasVoiceOver { Text(ThrowInputText.voiceOver).font(.footnote) }
                Text(ThrowInputText.models).font(.footnote).foregroundStyle(.secondary)
            case .hold: Text(ThrowInputText.earDetectionPath).font(.footnote.bold())
            default: EmptyView()
            }
        }
    }

    @ViewBuilder private func action(for status: AirPodsLink.Status) -> some View {
        switch status {
        case .permissionNotAsked:
            Button { input.askForAirPodsPermission() } label: { Text(ThrowInputText.proceed) }
                .prominentStyle()
                .controlSize(.large)
                .accessibilityIdentifier("continue")
        case .permissionDenied, .fitnessTrackingOff:
            Button { openURL(URL(string: UIApplication.openSettingsURLString)!) } label: { Text(ThrowInputText.openSettings) }
                .buttonStyle(.bordered)
                .controlSize(.large)
        case .takenByOtherDevice, .noData, .disconnected:
            RoutePickerButton()
            Text(ThrowInputText.connectPath).font(.footnote).foregroundStyle(.secondary)
        case .unsupportedHeadphones:
            Button { input.select(.shake) } label: { Text(ThrowInputText.useShake) }
                .buttonStyle(.bordered)
                .controlSize(.large)
        case .notConnected, .waiting, .streaming: EmptyView()
        }
    }
}

/// The system's list of places sound can go to, behind a button that says what it is for.
private struct RoutePickerButton: View {
    var body: some View {
        Label { Text(ThrowInputText.pickAirPods) } icon: { Image(systemName: "airplayaudio") }
            .foregroundStyle(.tint)
            .padding(.horizontal, 20)
            .frame(minHeight: 50)
            .background(.tint.quaternary, in: .capsule)
            .accessibilityHidden(true)
            .overlay { Picker().accessibilityLabel(Text(ThrowInputText.pickAirPods)) }
    }

    private struct Picker: UIViewRepresentable {
        func makeUIView(context: Context) -> AVRoutePickerView {
            let view = AVRoutePickerView()
            view.tintColor = .clear
            view.activeTintColor = .clear
            return view
        }
        func updateUIView(_ view: AVRoutePickerView, context: Context) {}
    }
}

// MARK: Pictures

struct GuidePicture: View {
    enum Slot: String {
        case connect = "guide-1-connect.jpg", hold = "guide-2-setting.jpg", toss = "guide-4-toss.jpg", shake = "guide-shake-iphone.jpg"
        case left = "bud-left.png", right = "bud-right.png"

        init(_ step: ThrowPractice.Step) {
            self = switch step {
            case .connect: .connect
            case .hold: .hold
            case .side: .right
            case .toss: .toss
            }
        }
    }
    let slot: Slot

    var body: some View {
        Image(file: slot.rawValue)
            .resizable()
            .scaledToFit()
            .clipShape(.rect(cornerRadius: 24))
            .accessibilityHidden(true)
    }
}

/// Left and right AirPods. The one that sends stands out and moves when it is shaken.
private struct SidePicture: View {
    let airPods: AirPodsLink
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 16) {
            half(.left, .left, ThrowInputText.left)
            half(.right, .right, ThrowInputText.right)
        }
    }

    private func half(_ side: AirPodsSide, _ slot: GuidePicture.Slot, _ name: LocalizedStringResource) -> some View {
        let sends = airPods.side == side, moves = sends && airPods.isMoving
        return VStack(spacing: 12) {
            GuidePicture(slot: slot).padding(12)
                .opacity(sends ? 1 : 0.35)
                .overlay { if sends { RoundedRectangle(cornerRadius: 24).strokeBorder(.tint, lineWidth: moves ? 8 : 3) } }
                .phaseAnimator([-1.0, 1.0]) { picture, tilt in
                    picture.rotationEffect(.degrees(moves && !reduceMotion ? tilt * 5 : 0))
                } animation: { _ in .easeInOut(duration: 0.12) }
            Label { Text(name) } icon: { Image(systemName: sends ? "checkmark.circle.fill" : "circle") }
                .font(.headline)
                .besideOthers()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .foregroundStyle(sends ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                .accessibilityAddTraits(sends ? .isSelected : [])
        }
    }
}
