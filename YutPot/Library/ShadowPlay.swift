import SwiftUI

/// One scene on the lit paper: who is on it, and what they do.
struct PlayScene: Hashable {
    let puppets: [Puppet]
    /// With the lantern turned low, for stars and fires.
    var isNight = false
}

struct Puppet: Hashable {
    enum Act: String {
        /// Walks in from the left and stays, swaying a little.
        case walk
        /// Comes in from the right.
        case walkLeft
        /// Rises from below and stays in the air.
        case rise
        /// Hangs in the air and drifts.
        case drift
        /// Falls from above, turning, and lies.
        case fall
        /// Turns slowly around its middle.
        case turn
        /// Goes around its place.
        case circle
        /// Glows up and down.
        case glow
        case still
    }

    /// The picture `puppet-<art>.heic`.
    let art: String
    /// Its middle and its width, as shares of the stage.
    let x: Double, y: Double, width: Double
    var act = Act.still
    /// Seconds after the curtain.
    var delay = 0.0
    var isMirrored = false
    /// What it sounds like when it is touched. Nil knocks like wood.
    var sound: Sound?
    /// Old writing to show instead of a picture.
    var writing: String?
}

/// Where a puppet is at one moment. Lengths are shares of the stage's width.
struct PuppetPose: Equatable {
    var x = 0.0, y = 0.0, degrees = 0.0, opacity = 1.0
    /// Puppets away from the paper throw a softer shadow.
    var blur = 0.0

    /// - Parameter isMoving: false for Reduce Motion: everybody stands where they would end up.
    init(_ act: Puppet.Act, at time: Double, isMoving: Bool = true) {
        guard isMoving else { return }
        let t = max(0, time)
        func arrived(in seconds: Double) -> Double { 1 - pow(1 - min(t / seconds, 1), 2) }
        let breath = sin(t * 1.3)
        switch act {
        case .walk, .walkLeft:
            let way = act == .walk ? -1.0 : 1.0, far = 1 - arrived(in: 2.6), step = far > 0.02 ? 1.0 : 0
            x = way * 1.1 * far
            y = -abs(sin(t * 6)) * 0.012 * step
            degrees = sin(t * 6) * 2.2 * step + breath * 1.1 * (1 - step)
            blur = far * 5
        case .rise:
            let far = 1 - arrived(in: 2)
            (y, degrees, opacity, blur) = (0.5 * far + breath * 0.012, breath * 1.5, 1 - far, far * 6)
        case .drift: (x, y, degrees) = (sin(t * 0.7) * 0.03, cos(t * 0.9) * 0.02, breath * 2)
        case .fall:
            let far = 1 - min(t / 0.9, 1) * min(t / 0.9, 1)
            (y, degrees, blur) = (-1.3 * far, 540 * far, far * 3)
        case .turn: degrees = t * 14
        case .circle: (x, y) = (cos(t * 0.8 - .pi / 2) * 0.24, sin(t * 0.8 - .pi / 2) * 0.24)
        case .glow: opacity = min(t / 0.5, 1) * (0.91 + 0.09 * breath)
        case .still: degrees = breath * 0.6
        }
    }
}

struct ShadowStage: View {
    let scene: PlayScene
    /// It begins when it comes into view, and stands still out of view.
    @State private var isPlaying = false
    @State private var start = Date.now
    /// Where it stopped, so that it does not fall apart while it is swiped away.
    @State private var stoppedAt = 0.0
    @State private var touched: [Int: Date] = [:]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geometry in
            TimelineView(.animation(minimumInterval: 1 / 30, paused: !isPlaying || reduceMotion)) { timeline in
                let time = reduceMotion ? 60 : isPlaying ? max(0, timeline.date.timeIntervalSince(start)) : stoppedAt
                ZStack {
                    Image(file: "stage.jpg").resizable().scaledToFill().frame(width: geometry.size.width, height: geometry.size.height).clipped()
                    // The lantern behind the paper.
                    RadialGradient(colors: [.orange.opacity(0.16 + 0.05 * sin(time * 5.1) * sin(time * 2.3)), .clear],
                                   center: .init(x: 0.5, y: 0.46), startRadius: 0, endRadius: geometry.size.width * 0.8)
                        .blendMode(.plusLighter)
                    if scene.isNight { Color.night.opacity(0.72) }
                    ForEach(scene.puppets.indices, id: \.self) { puppet($0, at: time, now: timeline.date, in: geometry.size) }
                }
            }
        }
        .onScrollVisibilityChange(threshold: 0.15) { isVisible in
            // On from where it stood: starting over would empty the stage in full view.
            if isVisible { start = .now - stoppedAt } else if isPlaying { stoppedAt = Date.now.timeIntervalSince(start) }
            isPlaying = isVisible
        }
        // Out of sight it goes back to the beginning.
        .onScrollVisibilityChange(threshold: 0.01) { if !$0 { stoppedAt = 0 } }
        .accessibilityHidden(true)
    }

    /// At night lights shine instead of throwing a shadow. The many stars glow in their picture already.
    private func glow(_ puppet: Puppet) -> (color: Color, radius: Double, offset: Double) {
        guard scene.isNight else { return (.black.opacity(0.35), puppet.art == "star" ? 0 : 5, 1) }
        return switch puppet.art {
        case "star": (.clear, 0, 0)
        case "flame": (.cyan.opacity(0.9), 7, 0)
        case "moon", "lantern": (.orange.opacity(0.9), 7, 0)
        default: (.black.opacity(0.35), 5, 1)
        }
    }

    private func puppet(_ i: Int, at time: Double, now: Date, in size: CGSize) -> some View {
        let puppet = scene.puppets[i], pose = PuppetPose(puppet.act, at: time - puppet.delay, isMoving: !reduceMotion), width = size.width, glow = glow(puppet)
        // A little jump when it is touched.
        let since = touched[i].map { now.timeIntervalSince($0) } ?? 9, jump = !reduceMotion && (0..<0.6).contains(since) ? sin(since / 0.6 * .pi) * 0.09 : 0
        return Group {
            if let writing = puppet.writing {
                Text(verbatim: writing).font(.system(size: puppet.width * width / 4, weight: .semibold, design: .serif)).foregroundStyle(Color.night)
            } else {
                Image(file: "puppet-\(puppet.art).heic").resizable().scaledToFit()
            }
        }
            .frame(width: puppet.width * width)
            .scaleEffect(x: puppet.isMirrored ? -1 : 1)
            // Stars are many and small, and nothing is gained from touching them.
            .allowsHitTesting(puppet.art != "star")
            .rotationEffect(.degrees(pose.degrees))
            .blur(radius: pose.blur)
            .opacity(time < puppet.delay && puppet.act != .still ? 0 : pose.opacity)
            .shadow(color: glow.color, radius: glow.radius, x: glow.offset * 3, y: glow.offset * 5)
            .contentShape(.rect)
            .onTapGesture {
                touched[i] = .now
                GameFeedback.shared.play(.puppet(puppet.sound))
            }
            .position(x: (puppet.x + pose.x) * width, y: puppet.y * size.height + (pose.y - jump) * width)
    }
}
