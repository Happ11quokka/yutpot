import SwiftUI

@main
struct SensorSpikeApp: App {
    var body: some Scene { WindowGroup { LabView() } }
}

struct LabView: View {
    @State private var lab = MotionLab()

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("센서", selection: $lab.source) {
                        ForEach(MotionLab.Source.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Toggle("소리 재생으로 AirPods 붙잡기", isOn: $lab.keepAlive)
                    Button(lab.running ? "멈추기" : "시작") { lab.running ? lab.stop() : lab.start() }
                        .font(.headline)
                    if lab.source == .airpods { Button("깨우는 소리 재생 (작은 '삐')") { lab.playWakeTone() } }
                    if let message = lab.message { Text(message).foregroundStyle(.red) }
                } footer: {
                    Text("설정 › Bluetooth › AirPods ⓘ 에서 '자동으로 착용 감지'를 끄고, 베개나 이불 위로 손바닥 높이에서 살살 던지세요.")
                }

                Section("실시간") {
                    LabeledContent("상태", value: lab.connection)
                    if lab.source == .airpods {
                        LabeledContent("동작 권한", value: lab.permission)
                        LabeledContent("소리 나가는 곳", value: lab.route)
                        LabeledContent("자동 재시도", value: "\(lab.restarts)회")
                    }
                    LabeledContent("받은 데이터", value: "\(lab.sampleTotal)개")
                    LabeledContent("데이터를 보내는 쪽", value: lab.last?.source ?? "-")
                    LabeledContent("좌우 바뀐 횟수", value: "\(lab.budSwitches)")
                    LabeledContent("초당 샘플", value: String(format: "%.0f", lab.rate))
                    LabeledContent("힘", value: String(format: "%.2f g", lab.last?.totalG ?? 0))
                    LabeledContent("회전", value: String(format: "%.1f rad/s", lab.last?.spin ?? 0))
                    LabeledContent("판정", value: lab.phase == .idle ? "대기" : lab.phase == .moving ? "움직이는 중" : "결과 나옴")
                }
                .monospacedDigit()

                Section("던진 기록 \(lab.entries.count)회 · 성공 \(lab.entries.filter(\.good).count)회") {
                    ForEach(lab.entries) { e in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(e.title).font(.headline).foregroundStyle(e.good ? Color.primary : .red)
                            Text(e.detail).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("윷팟 센서 테스트")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("지우기") { lab.clear() } }
                ToolbarItem(placement: .topBarTrailing) { if let url = lab.logURL { ShareLink(item: url) } }
            }
        }
    }
}
