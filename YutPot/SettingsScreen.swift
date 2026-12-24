import SwiftUI
import ThrowDetection

/// Opens the settings from the bar of any screen.
struct SettingsButton: View {
    @State private var isOpen = false

    var body: some View {
        Button("설정", systemImage: "gearshape") { isOpen = true }
            .tint(.primary)
            .accessibilityIdentifier("settings")
            .sheet(isPresented: $isOpen) { SettingsScreen() }
    }
}

/// Switches for what the game plays. How a match is set up is chosen elsewhere.
struct SettingsScreen: View {
    @AppStorage(FeedbackSettings.sound.rawValue) private var sound = true
    @AppStorage(FeedbackSettings.music.rawValue) private var music = true
    @AppStorage(FeedbackSettings.haptics.rawValue) private var haptics = true
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("효과음", isOn: $sound).accessibilityIdentifier("sound")
                    Toggle("배경 음악", isOn: $music).accessibilityIdentifier("music")
                } footer: {
                    if ThrowInput.shared.airPods.isHeld {
                        Text("AirPods을 던지는 동안에는 소리가 무음 모드에서도 AirPods에서 나요. 배경 음악은 쉬고, 다른 앱의 소리는 멈춰요.")
                    } else {
                        Text("무음 모드에서는 소리가 나지 않아요. 다른 앱에서 음악을 듣고 있으면 배경 음악은 쉬어요.")
                    }
                }
                Section {
                    Toggle("진동", isOn: $haptics).accessibilityIdentifier("haptics")
                }
            }
            .navigationTitle("설정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }.accessibilityIdentifier("done")
                }
            }
        }
        .presentationDetents([.medium, .large])
        .onChange(of: music) { GameFeedback.shared.updateMusic() }
    }
}
