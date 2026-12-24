// Measures how often each result comes up. Run several at once, one process per strength:
//   for s in gentle button hard; do swift run -c release throw-measure $s 4000 1 & done; wait
// The fourth argument says what is thrown: "yut" (two sticks at a time), "four" (all at once, as for
// a fortune), "juryeonggu", or "dice", with how many as the fifth.
import Foundation
import ThrowDetection
import ThrowLab
import ThrowScene

let args = CommandLine.arguments
let throwsByName = ["gentle": Throw(peakG: 1.8, peakSpin: 3), "button": .button, "hard": Throw(peakG: 12, peakSpin: 30)]
guard args.count >= 2, let input = throwsByName[args[1]] else {
    fatalError("usage: throw-measure gentle|button|hard [throws] [seed] [yut|four|juryeonggu|dice] [number of dice]")
}
let count = args.count > 2 ? Int(args[2])! : 1000
let seed = args.count > 3 ? UInt64(args[3])! : 1
let kind = args.count > 4 ? args[4] : "yut"

@MainActor func timing(_ report: ThrowLab.Report) -> String {
    let times = report.times
    return String(format: "  | nudges %.1f%% mean %.1fs, 99%% within %.1fs, longest %.1fs",
                  100 * Double(report.nudges) / Double(times.count), times.reduce(0, +) / Double(times.count),
                  times[times.count * 99 / 100], times.last!)
}

@MainActor func yut() throws -> String {
    let (results, report) = try (kind == "four" ? ThrowLab.yutAtOnce : ThrowLab.yut)(input, count, seed)
    let sticks = report.faces.flatMap { $0 }
    let flat = Double(sticks.count { $0 == YutStickObject.flatFace }) / Double(sticks.count)
    var line = "n=\(results.count) flat=\(String(format: "%.3f", flat))"
    for t in ThrowLab.targets { line += String(format: "  %@ %.1f", t.name, ThrowLab.percent(t.results, in: results)) }
    line += String(format: "  backDo %.1f", ThrowLab.percent([.backDo], in: results)) + timing(report)
    for j in report.faces[0].indices { line += String(format: " s%d %.3f", j, Double(report.faces.count { $0[j] == 0 }) / Double(report.faces.count)) }
    return line
}

/// Every face should come up equally often.
@MainActor func even(_ report: ThrowLab.Report, faces: Int) -> String {
    let counts = report.counts(of: faces), total = counts.reduce(0, +)
    let percent = counts.map { 100 * Double($0) / Double(total) }, fair = 100 / Double(faces)
    let worst = percent.indices.max { abs(percent[$0] - fair) < abs(percent[$1] - fair) }!
    return "throws=\(report.faces.count) of \(count) n=\(total) " + percent.map { String(format: "%.2f", $0) }.joined(separator: " ")
        + String(format: "  worst #%d %+.2f  chi2 %.1f (df %d)  spread %.3f lift %.4f", worst, percent[worst] - fair, ThrowLab.chiSquare(counts), faces - 1, report.spread, report.lift)
        + (faces == 14 ? String(format: " SQUARES %.2f", percent[0..<6].reduce(0,+)) : "") + timing(report)
        // Each place in the hand on its own: a bias of one could hide behind the others.
        + (report.faces[0].count > 1 ? "\n" + report.faces[0].indices.map { place in
            let counts = (0..<faces).map { face in report.faces.count { $0[place] == face } }
            return "    die \(place + 1): \(counts)" + String(format: " chi2 %.1f", ThrowLab.chiSquare(counts))
        }.joined(separator: "\n") : "")
}

try MainActor.assumeIsolated {
    let start = Date()
    let line = switch kind {
    case "dice": try even(ThrowLab.dice(args.count > 5 ? Int(args[5])! : 1, input, throws: count, seed: seed), faces: 6)
    case "juryeonggu": try even(ThrowLab.juryeonggu(input, throws: count, seed: seed), faces: 14)
    default: try yut()
    }
    print(args[1], line, String(format: " took %.0fs", -start.timeIntervalSinceNow))
}
