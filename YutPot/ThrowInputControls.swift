import SwiftUI
import ThrowDetection

/// What people throw with. Put it in the bar at the top of any screen that throws, where it
/// covers no sticks. The guide it asks for is where the input is chosen.
struct ThrowInputButton: View {
    let input: ThrowInput
    let openGuide: () -> Void
    /// Only the symbol, looking like the other buttons of the bar.
    var isCompact = false

    var body: some View {
        Group {
            if isCompact { Button(action: openGuide) { symbol.symbolRenderingMode(.monochrome) }.tint(.primary) } else { fullButton }
        }
        .accessibilityLabel(Text(ThrowInputText.how))
        .accessibilityValue(Text(ThrowInputText.current(input)))
        .accessibilityIdentifier("input")
    }

    @ViewBuilder private var symbol: some View {
        if input.kind == .airPods, input.airPods.status == .waiting {
            ProgressView()
        } else {
            Image(systemName: input.kind == .shake ? "iphone.radiowaves.left.and.right" : "airpods")
        }
    }

    private var fullButton: some View {
        Button(action: openGuide) {
            HStack {
                symbol
                Text(ThrowInputText.current(input)).lineLimit(1).minimumScaleFactor(0.7)
                Image(systemName: "chevron.right").imageScale(.small).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 8)
            .frame(minHeight: 32)
        }
        .floatingButtonStyle()
    }
}

/// What is wrong with the AirPods, and the ways out. Empty while they work.
struct AirPodsTroubleCard: View {
    let input: ThrowInput
    let openGuide: () -> Void

    var body: some View {
        VStack {
            if input.kind == .airPods, let trouble = ThrowInputText.trouble(input.airPods.status) {
                VStack(spacing: 12) {
                    Text(trouble)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("trouble")
                        .announces(String(localized: trouble))
                    ViewThatFits(in: .horizontal) {
                        HStack { troubleButtons }
                        VStack { troubleButtons }
                    }
                    .controlSize(.large)
                }
                .padding()
                .frame(maxWidth: .infinity)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .background(.regularMaterial, in: .rect(cornerRadius: 20))
            }
        }
    }

    @ViewBuilder private var troubleButtons: some View {
        Button(action: openGuide) { Text(ThrowInputText.showGuide) }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("show guide")
        Button { input.select(.shake) } label: { Text(ThrowInputText.useShake) }
            .prominentStyle()
            .accessibilityIdentifier("use shake")
    }
}

private extension View {
    /// The system's own look for a button that floats over content.
    @ViewBuilder func floatingButtonStyle() -> some View {
        if #available(iOS 26, *) {
            buttonStyle(.glass).tint(.primary)
        } else {
            buttonStyle(.bordered).background(.regularMaterial, in: .capsule).buttonBorderShape(.capsule).tint(.primary)
        }
    }
}
