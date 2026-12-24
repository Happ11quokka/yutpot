/// One throw, whatever it was made with. Everything after detection works from
/// this alone and cannot tell a shake from an AirPods toss or a button.
public struct Throw: Equatable, Sendable {
    /// Strongest reading while moving, in g.
    public var peakG: Double
    /// Fastest rotation while moving, in rad/s.
    public var peakSpin: Double

    public init(peakG: Double, peakSpin: Double) {
        self.peakG = peakG
        self.peakSpin = peakSpin
    }

    /// The throw a button press makes: a middling shake.
    public static let button = Throw(peakG: 3, peakSpin: 9)
}
