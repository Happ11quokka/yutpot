import Observation
import Signals
import SwiftUI

/// Where the records of use go. Nothing may be sent before `begin` or after `end`.
protocol UsageSink: AnyObject {
    func begin()
    /// Also forgets who this was.
    func end()
    func log(_ name: String, _ values: [String: UsageValue])
    func set(_ property: String, to value: String)
}

/// The records of use, and whether they are allowed. Any screen may log at any time: until
/// somebody says yes it goes nowhere, and it is not kept for later either.
@Observable
final class Usage {
    static let shared = Usage(sink: FirebaseUsage())

    /// Nil until the question was answered.
    private(set) var isAllowed: Bool?

    @ObservationIgnored private let sink: any UsageSink
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var screen: UsageEvent.Screen?
    @ObservationIgnored private var properties: [String: String] = [:]
    private static let key = "sendsUsage"

    init(sink: any UsageSink, defaults: UserDefaults = .standard) {
        self.sink = sink
        self.defaults = defaults
        isAllowed = defaults.object(forKey: Self.key) as? Bool
    }

    /// Call once when the app starts.
    func start() { if isAllowed == true { sink.begin() } }

    func answer(_ isAllowed: Bool) {
        guard isAllowed != self.isAllowed else { return }
        let wasAllowed = self.isAllowed == true
        self.isAllowed = isAllowed
        defaults.set(isAllowed, forKey: Self.key)
        if isAllowed {
            sink.begin()
            properties.forEach { sink.set($0, to: $1) }
            if let screen { log(.screen(screen)) }
        } else if wasAllowed {
            sink.end()
        }
    }

    func log(_ event: UsageEvent) {
        if case .screen(let screen) = event { self.screen = screen }
        if isAllowed == true { sink.log(event.name, event.values) }
    }

    /// Something about how the app is set up, which GA4 adds to every event from then on.
    func set(_ property: String, to value: String) {
        properties[property] = value
        if isAllowed == true { sink.set(property, to: value) }
    }
}

extension View {
    /// Tells which screen this is, whenever it comes into view.
    func logsScreen(_ screen: UsageEvent.Screen) -> some View { onAppear { Usage.shared.log(.screen(screen)) } }
    func logsPanel(_ panel: UsageEvent.Panel) -> some View { onAppear { Usage.shared.log(.panel(panel)) } }
}
