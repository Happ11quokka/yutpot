import Foundation
import ThrowDetection

/// The sensor prototype's logs of real AirPods (ticket 01).
enum Recording {
    struct Row { var sample: MotionSample, arrival: Double, side: AirPodsSide? }

    /// `sample,sensorTime,arrival,totalG,spin,...,bud` rows.
    static func rows(_ name: String) throws -> [Row] {
        let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../..")
        let text = try String(contentsOf: root.appending(path: ".scratch/yutpot/sensor-logs/\(name).csv"), encoding: .utf8)
        return text.split(separator: "\n").filter { $0.hasPrefix("sample,") }.compactMap { line in
            let columns = line.split(separator: ",").dropFirst()
            let v = columns.prefix(4).compactMap { Double($0) }
            guard v.count == 4 else { return nil }
            return Row(sample: MotionSample(time: v[0], totalG: v[2], spin: v[3]), arrival: v[1],
                       side: columns.last == "L" ? .left : columns.last == "R" ? .right : nil)
        }
    }
}
