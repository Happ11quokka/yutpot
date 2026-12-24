import SwiftUI
import ThrowDetection

/// What people throw with, and what is wrong with it. Put it on any screen that throws;
/// it opens the guide, where the input is chosen.
struct ThrowInputBar: View {
    let input: ThrowInput
    @State private var showsGuide = false

    var body: some View {
        VStack(spacing: 12) {
            if input.kind == .airPods, let trouble = ThrowInputText.trouble(input.airPods.status) {
                VStack(spacing: 12) {
                    Text(trouble)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("trouble")
                    ViewThatFits(in: .horizontal) {
                        HStack { troubleButtons }
                        VStack { troubleButtons }
                    }
                    .controlSize(.large)
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(.regularMaterial, in: .rect(cornerRadius: 20))
            }
            Button { showsGuide = true } label: {
                HStack {
                    if input.kind == .airPods, input.airPods.status == .waiting {
                        ProgressView()
                    } else {
                        Image(systemName: input.kind == .shake ? "iphone.radiowaves.left.and.right" : "airpods")
                    }
                    Text(ThrowInputText.current(input))
                    Image(systemName: "chevron.right").imageScale(.small).foregroundStyle(.secondary)
                }
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .background(.regularMaterial, in: .capsule)
            }
            .accessibilityLabel(Text(ThrowInputText.how))
            .accessibilityValue(Text(ThrowInputText.current(input)))
            .accessibilityIdentifier("input")
        }
        .sheet(isPresented: $showsGuide) { ThrowGuide(input: input) }
    }

    @ViewBuilder private var troubleButtons: some View {
        Button { showsGuide = true } label: { Text(ThrowInputText.showGuide) }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("show guide")
        Button { input.select(.shake) } label: { Text(ThrowInputText.useShake) }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("use shake")
    }
}
