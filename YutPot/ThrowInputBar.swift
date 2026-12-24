import SwiftUI
import ThrowDetection

/// What people throw with. Put it in the bar at the top of any screen that throws, where it
/// covers no sticks. It opens the guide, where the input is chosen.
struct ThrowInputButton: View {
    let input: ThrowInput
    /// Only the symbol, looking like the other buttons of the bar.
    var isCompact = false
    @State private var showsGuide = false

    var body: some View {
        Group {
            if isCompact { Button { showsGuide = true } label: { symbol.symbolRenderingMode(.monochrome) }.tint(.primary) } else { fullButton }
        }
        .accessibilityLabel(Text(ThrowInputText.how))
        .accessibilityValue(Text(ThrowInputText.current(input)))
        .accessibilityIdentifier("input")
        .sheet(isPresented: $showsGuide) { ThrowGuide(input: input) }
    }

    @ViewBuilder private var symbol: some View {
        if input.kind == .airPods, input.airPods.status == .waiting {
            ProgressView()
        } else {
            Image(systemName: input.kind == .shake ? "iphone.radiowaves.left.and.right" : "airpods")
        }
    }

    private var fullButton: some View {
        Button { showsGuide = true } label: {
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
struct ThrowInputBar: View {
    let input: ThrowInput
    @State private var showsGuide = false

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
        .sheet(isPresented: $showsGuide) { ThrowGuide(input: input) }
    }

    @ViewBuilder private var troubleButtons: some View {
        Button { showsGuide = true } label: { Text(ThrowInputText.showGuide) }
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
