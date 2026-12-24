import AVFoundation
import CoreMotion
import Observation
import UIKit

/// Throwaway: answers whether AirPods motion survives a toss, and from which bud.
@MainActor @Observable
final class MotionLab: NSObject {
    enum Source: String, CaseIterable, Identifiable { case airpods = "AirPods", phone = "iPhone"; var id: Self { self } }
    struct Entry: Identifiable { let id = UUID(); let title: String; let detail: String; let good: Bool }

    var source = Source.airpods { didSet { if running { stop(); start() } } }
    /// Plays a silent loop, to compare streaming with and without an audio session.
    var keepAlive = false { didSet { updateKeepAlive() } }

    private(set) var running = false
    private(set) var connection = "대기 중"
    private(set) var last: MotionSample?
    private(set) var rate = 0.0
    private(set) var phase = ThrowDetector.Phase.idle
    private(set) var entries: [Entry] = []
    private(set) var budSwitches = 0
    private(set) var message: String?
    private(set) var logURL: URL?

    @ObservationIgnored private let headphones = CMHeadphoneMotionManager()
    @ObservationIgnored private let phone = CMMotionManager()
    @ObservationIgnored private var detector = ThrowDetector()
    @ObservationIgnored private var lastArrival: TimeInterval = 0
    @ObservationIgnored private var recentTimes: [TimeInterval] = []
    @ObservationIgnored private var log: FileHandle?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private let haptic = UIImpactFeedbackGenerator(style: .heavy)

    override init() {
        super.init()
        headphones.delegate = self
    }

    func start() {
        guard !running else { return }
        message = nil
        detector = ThrowDetector()
        last = nil; rate = 0; recentTimes = []; budSwitches = 0; phase = .idle
        openLog()
        running = true
        UIApplication.shared.isIdleTimerDisabled = true
        switch source {
        case .airpods:
            guard headphones.isDeviceMotionAvailable else { return fail("이 기기에서는 AirPods 동작 센서를 쓸 수 없습니다") }
            if CMHeadphoneMotionManager.authorizationStatus() == .denied { return fail("설정에서 '동작 및 피트니스' 권한을 켜 주세요") }
            connection = "AirPods 연결 기다리는 중"
            headphones.startDeviceMotionUpdates(to: .main) { [weak self] motion, error in
                MainActor.assumeIsolated { self?.receive(motion, error) }
            }
        case .phone:
            connection = "iPhone 센서"
            phone.deviceMotionUpdateInterval = 1 / 100
            phone.startDeviceMotionUpdates(to: .main) { [weak self] motion, error in
                MainActor.assumeIsolated { self?.receive(motion, error) }
            }
        }
        timer = .scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    func stop() {
        headphones.stopDeviceMotionUpdates()
        phone.stopDeviceMotionUpdates()
        timer?.invalidate(); timer = nil
        try? log?.close(); log = nil
        running = false
        connection = "멈춤"
        UIApplication.shared.isIdleTimerDisabled = false
    }

    func clear() { entries = [] }

    private func fail(_ text: String) { stop(); message = text }

    private func receive(_ m: CMDeviceMotion?, _ error: Error?) {
        guard let m else {
            if let error { message = error.localizedDescription; write("error", error.localizedDescription) }
            return
        }
        let g = m.gravity, a = m.userAcceleration, r = m.rotationRate, q = m.attitude.quaternion
        let bud = switch m.sensorLocation {
        case .headphoneLeft: "L"
        case .headphoneRight: "R"
        default: "phone"
        }
        let total = SIMD3(g.x + a.x, g.y + a.y, g.z + a.z)
        let s = MotionSample(time: m.timestamp, totalG: (total * total).sum().squareRoot(),
                             spin: (r.x * r.x + r.y * r.y + r.z * r.z).squareRoot(),
                             gravity: SIMD3(g.x, g.y, g.z), source: bud)
        if let last, last.source != s.source { budSwitches += 1; write("switch", "\(last.source)>\(s.source)") }
        last = s
        lastArrival = ProcessInfo.processInfo.systemUptime
        recentTimes.append(s.time)
        recentTimes.removeAll { $0 < s.time - 2 }
        if let first = recentTimes.first, s.time > first { rate = Double(recentTimes.count - 1) / (s.time - first) }
        write("sample", [s.time, lastArrival, s.totalG, s.spin, g.x, g.y, g.z, a.x, a.y, a.z, r.x, r.y, r.z, q.w, q.x, q.y, q.z]
            .map { String(format: "%.5f", $0) }.joined(separator: ",") + "," + bud)
        handle(detector.add(s))
    }

    private func tick() {
        guard let last else { return }
        let silent = ProcessInfo.processInfo.systemUptime - lastArrival
        if silent > 0.5 { rate = 0 }
        handle(detector.checkForSilence(now: last.time + silent))
    }

    private func handle(_ event: ThrowDetector.Event?) {
        phase = detector.phase
        switch event {
        case .launched: write("launch", "")
        case .finished(let r): haptic.impactOccurred(); add(r, ok: true)
        case .lost(let r): add(r, ok: false)
        case nil: break
        }
    }

    private func add(_ r: ThrowResult, ok: Bool) {
        let title = ok ? (r.sawFreeFall ? "던지기 성공" : "흔들기로 감지") : "놓침 (멈춤을 못 찾음)"
        let v = r.restGravity
        let detail = String(format: "%.2f초 · 샘플 %d개 · 최대 공백 %.0fms · 최대 %.1fg / %.0frad/s · 최소 %.2fg\n멈춘 방향 (%.2f, %.2f, %.2f)%@",
                            r.duration, r.sampleCount, r.longestGap * 1000, r.peakG, r.peakSpin, r.minG,
                            v.x, v.y, v.z, r.sourceChanged ? " · 도중에 좌우 바뀜" : "")
        entries.insert(Entry(title: title, detail: detail, good: ok), at: 0)
        write(ok ? "finished" : "lost", detail.replacingOccurrences(of: "\n", with: " "))
    }

    private func openLog() {
        let f = DateFormatter(); f.dateFormat = "yyyyMMdd-HHmmss"
        let url = URL.documentsDirectory.appending(path: "\(source.rawValue)-\(f.string(from: .now)).csv")
        FileManager.default.createFile(atPath: url.path, contents: nil)
        log = try? FileHandle(forWritingTo: url)
        logURL = url
        write("header", "sensorTime,arrival,totalG,spin,gx,gy,gz,ax,ay,az,rx,ry,rz,qw,qx,qy,qz,bud")
        write("info", "keepAlive=\(keepAlive)")
    }

    private func write(_ kind: String, _ text: String) { try? log?.write(contentsOf: Data("\(kind),\(text)\n".utf8)) }

    private func updateKeepAlive() {
        write("info", "keepAlive=\(keepAlive)")
        let session = AVAudioSession.sharedInstance()
        do {
            if keepAlive {
                try session.setCategory(.playback, options: .mixWithOthers)
                try session.setActive(true)
                player = try AVAudioPlayer(data: Self.silence)
                player?.numberOfLoops = -1
                player?.play()
            } else {
                player?.stop(); player = nil
                try session.setActive(false, options: .notifyOthersOnDeactivation)
            }
        } catch { message = "오디오: \(error.localizedDescription)" }
    }

    /// One second of 16-bit mono silence as a WAV file.
    private static let silence: Data = {
        let rate: UInt32 = 44_100, bytes = rate * 2
        var d = Data("RIFF".utf8)
        func put<T: FixedWidthInteger>(_ v: T) { withUnsafeBytes(of: v.littleEndian) { d.append(contentsOf: $0) } }
        put(36 + bytes); d.append(Data("WAVEfmt ".utf8))
        put(UInt32(16)); put(UInt16(1)); put(UInt16(1)); put(rate); put(bytes); put(UInt16(2)); put(UInt16(16))
        d.append(Data("data".utf8)); put(bytes); d.append(Data(count: Int(bytes)))
        return d
    }()
}

extension MotionLab: CMHeadphoneMotionManagerDelegate {
    nonisolated func headphoneMotionManagerDidConnect(_ manager: CMHeadphoneMotionManager) {
        Task { @MainActor in self.connection = "AirPods 연결됨"; self.write("connect", "") }
    }
    nonisolated func headphoneMotionManagerDidDisconnect(_ manager: CMHeadphoneMotionManager) {
        Task { @MainActor in self.connection = "AirPods 끊김"; self.write("disconnect", "") }
    }
}
