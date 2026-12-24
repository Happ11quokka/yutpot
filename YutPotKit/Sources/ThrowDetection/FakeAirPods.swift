#if DEBUG
/// AirPods that do what they are told, for tests and for the simulator, which has none.
@MainActor public final class FakeAirPods: AirPodsSource {
    public var permission: AirPodsPermission
    public var hasSoundRoute: Bool
    public private(set) var isStarted = false
    public private(set) var isHeld = false
    public private(set) var restarts = 0
    /// Runs when the readings are started, where iOS would ask for permission.
    public var onStart: (() -> Void)?
    private var receive: (@MainActor (AirPodsEvent) -> Void)?

    public init(permission: AirPodsPermission = .allowed, hasSoundRoute: Bool = true) {
        self.permission = permission
        self.hasSoundRoute = hasSoundRoute
    }

    public func start(_ receive: @escaping @MainActor (AirPodsEvent) -> Void) {
        self.receive = receive
        isStarted = true
        onStart?()
    }
    public func hold() { isHeld = true }
    public func letGo() { isHeld = false }
    public func restart() { restarts += 1 }
    public func stop() { (receive, isStarted) = (nil, false) }

    /// Reaches the app only while started, as with the real ones.
    public func send(_ event: AirPodsEvent) { receive?(event) }
}
#endif
