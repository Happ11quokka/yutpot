// Measures the yut distribution. Run several at once, one process per strength:
//   for s in gentle button hard; do swift run -c release throw-measure $s 4000 1 & done; wait
// A fourth argument, "four", throws all sticks at once as for a fortune.
import Foundation
import ThrowDetection
import ThrowLab
import ThrowScene

let args = CommandLine.arguments
let throwsByName = ["gentle": Throw(peakG: 1.8, peakSpin: 3), "button": .button, "hard": Throw(peakG: 12, peakSpin: 30)]
guard args.count >= 2, let input = throwsByName[args[1]] else { fatalError("usage: throw-measure gentle|button|hard [tosses] [seed]") }
let tosses = args.count > 2 ? Int(args[2])! : 1000
let seed = args.count > 3 ? UInt64(args[3])! : 1

MainActor.assumeIsolated {
    let start = Date()
    let throwing = args.count > 4 && args[4] == "four" ? ThrowLab.yutAtOnce : ThrowLab.yut
    let (results, report) = try! throwing(input, tosses, seed)
    let sticks = report.faces.flatMap { $0 }
    let flat = Double(sticks.count { $0 == YutStickObject.flatFace }) / Double(sticks.count)
    var line = "\(args[1]) n=\(results.count) flat=\(String(format: "%.3f", flat))"
    for t in ThrowLab.targets { line += String(format: "  %@ %.1f", t.name, ThrowLab.percent(t.results, in: results)) }
    line += String(format: "  backDo %.1f", ThrowLab.percent([.backDo], in: results))
    let times = report.times
    line += String(format: "  | nudges %.1f%% mean %.1fs, 99%% within %.1fs, longest %.1fs  took %.0fs",
                   100 * Double(report.nudges) / Double(times.count), times.reduce(0, +) / Double(times.count),
                   times[times.count * 99 / 100], times.last!, -start.timeIntervalSinceNow)
    for j in report.faces[0].indices { line += String(format: " s%d %.3f", j, Double(report.faces.count { $0[j] == 0 }) / Double(report.faces.count)) }
    print(line)
}
