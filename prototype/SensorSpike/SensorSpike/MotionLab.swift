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
    var keepAlive = true { didSet { updateKeepAlive() } }

    private(set) var running = false
    private(set) var connection = "대기 중"
    private(set) var last: MotionSample?
    private(set) var rate = 0.0
    private(set) var phase = ThrowDetector.Phase.idle
    private(set) var entries: [Entry] = []
    private(set) var budSwitches = 0
    private(set) var message: String?
    private(set) var logURL: URL?
    private(set) var permission = "-"
    private(set) var route = "-"
    private(set) var restarts = 0
    private(set) var sampleTotal = 0

    @ObservationIgnored private let headphones = CMHeadphoneMotionManager()
    @ObservationIgnored private let phone = CMMotionManager()
    @ObservationIgnored private var detector = ThrowDetector()
    @ObservationIgnored private var lastArrival: TimeInterval = 0
    @ObservationIgnored private var recentTimes: [TimeInterval] = []
    @ObservationIgnored private var log: FileHandle?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var player: AVAudioPlayer?
    @ObservationIgnored private var tone: AVAudioPlayer?
    @ObservationIgnored private var waitingSince: TimeInterval = 0
    @ObservationIgnored private var lastStatus = ""
    @ObservationIgnored private let haptic = UIImpactFeedbackGenerator(style: .heavy)

    override init() {
        super.init()
        headphones.delegate = self
        NotificationCenter.default.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { [weak self] note in
            let reason = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt ?? 0
            let old = (note.userInfo?[AVAudioSessionRouteChangePreviousRouteKey] as? AVAudioSessionRouteDescription)?.outputs.map(\.portName).joined(separator: "+") ?? "-"
            MainActor.assumeIsolated {
                self?.write("route", "reason=\(reason) from=\(old)")
                self?.updateStatus()
            }
        }
        NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] note in
            let type = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt ?? 99
            MainActor.assumeIsolated { self?.write("interruption", "type=\(type)") }
        }
    }

    func start() {
        guard !running else { return }
        message = nil
        detector = ThrowDetector()
        last = nil; rate = 0; recentTimes = []; budSwitches = 0; phase = .idle; restarts = 0; sampleTotal = 0; lastStatus = ""
        openLog()
        running = true
        UIApplication.shared.isIdleTimerDisabled = true
        switch source {
        case .airpods:
            guard headphones.isDeviceMotionAvailable else { return fail("이 기기에서는 AirPods 동작 센서를 쓸 수 없습니다") }
            switch CMHeadphoneMotionManager.authorizationStatus() {
            case .denied: return fail("설정 › 개인정보 보호 및 보안 › 동작 및 피트니스에서 '윷팟 센서'를 켜 주세요")
            case .restricted: return fail("설정 › 개인정보 보호 및 보안 › 동작 및 피트니스에서 맨 위 '피트니스 추적'을 켜 주세요")
            default: break
            }
            connection = "AirPods 연결 기다리는 중"
            updateKeepAlive()
            headphones.startConnectionStatusUpdates()
            startHeadphones()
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

    private func startHeadphones() {
        waitingSince = ProcessInfo.processInfo.systemUptime
        headphones.startDeviceMotionUpdates(to: .main) { [weak self] motion, error in
            MainActor.assumeIsolated { self?.receive(motion, error) }
        }
    }

    /// A short audible tone: some headphones may only wake their sensors once real audio plays.
    func playWakeTone() {
        write("info", "wakeTone")
        do {
            let session = AVAudioSession.sharedInstance()
            if !keepAlive { try session.setCategory(.playback, mode: .default, policy: .longFormAudio) }
            try session.setActive(true)
            tone = try AVAudioPlayer(data: Self.wav(seconds: 1, amplitude: 0.05))
            tone?.play()
        } catch { message = "오디오: \(error.localizedDescription)" }
    }

    /// Logs everything that could explain silence, whenever it changes.
    private func updateStatus() {
        permission = switch CMHeadphoneMotionManager.authorizationStatus() {
        case .authorized: "허용됨"
        case .denied: "거부됨"
        case .restricted: "피트니스 추적 꺼짐"
        case .notDetermined: "아직 묻지 않음"
        @unknown default: "알 수 없음"
        }
        route = AVAudioSession.sharedInstance().currentRoute.outputs
            .map { "\($0.portName) (\($0.portType.rawValue))" }.joined(separator: ", ")
        let status = "permission=\(permission) route=\(route) connection=\(headphones.isConnectionStatusActive) active=\(headphones.isDeviceMotionActive) available=\(headphones.isDeviceMotionAvailable) polled=\(headphones.deviceMotion != nil)"
        if status != lastStatus { lastStatus = status; write("status", status) }
    }

    func stop() {
        headphones.stopConnectionStatusUpdates()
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
        sampleTotal += 1
        lastArrival = ProcessInfo.processInfo.systemUptime
        recentTimes.append(s.time)
        recentTimes.removeAll { $0 < s.time - 2 }
        if let first = recentTimes.first, s.time > first { rate = Double(recentTimes.count - 1) / (s.time - first) }
        write("sample", [s.time, lastArrival, s.totalG, s.spin, g.x, g.y, g.z, a.x, a.y, a.z, r.x, r.y, r.z, q.w, q.x, q.y, q.z]
            .map { String(format: "%.5f", $0) }.joined(separator: ",") + "," + bud)
        handle(detector.add(s))
    }

    private func tick() {
        if source == .airpods {
            updateStatus()
            let quiet = ProcessInfo.processInfo.systemUptime - max(waitingSince, lastArrival)
            if quiet > 3, restarts < 100 {
                restarts += 1
                write("restart", "\(restarts)")
                headphones.stopDeviceMotionUpdates()
                startHeadphones()
            }
        }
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
                // Not mixable and not fully silent: iOS should treat this as the app that owns the AirPods.
                try session.setCategory(.playback, mode: .default, policy: .longFormAudio)
                try session.setActive(true)
                player = try AVAudioPlayer(data: Self.wav(seconds: 1, amplitude: 0.0005))
                player?.numberOfLoops = -1
                player?.play()
            } else {
                player?.stop(); player = nil
                try session.setActive(false, options: .notifyOthersOnDeactivation)
            }
        } catch { message = "오디오: \(error.localizedDescription)" }
    }

    /// 16-bit mono 440 Hz tone as a WAV file; amplitude 0 gives silence.
    private static func wav(seconds: Int, amplitude: Double) -> Data {
        let rate = 44_100, count = rate * seconds
        var d = Data("RIFF".utf8)
        func put<T: FixedWidthInteger>(_ v: T) { withUnsafeBytes(of: v.littleEndian) { d.append(contentsOf: $0) } }
        put(UInt32(36 + count * 2)); d.append(Data("WAVEfmt ".utf8))
        put(UInt32(16)); put(UInt16(1)); put(UInt16(1)); put(UInt32(rate)); put(UInt32(rate * 2)); put(UInt16(2)); put(UInt16(16))
        d.append(Data("data".utf8)); put(UInt32(count * 2))
        for i in 0..<count { put(Int16(sin(Double(i) * 440 * 2 * .pi / Double(rate)) * amplitude * 32_767)) }
        return d
    }
}

extension MotionLab: CMHeadphoneMotionManagerDelegate {
    nonisolated func headphoneMotionManagerDidConnect(_ manager: CMHeadphoneMotionManager) {
        Task { @MainActor in self.connection = "AirPods 연결됨"; self.write("connect", "") }
    }
    nonisolated func headphoneMotionManagerDidDisconnect(_ manager: CMHeadphoneMotionManager) {
        Task { @MainActor in self.connection = "AirPods 끊김"; self.write("disconnect", "") }
    }
}
