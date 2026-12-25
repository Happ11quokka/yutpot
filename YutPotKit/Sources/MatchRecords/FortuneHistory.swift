import Foundation
import Observation
import YutnoriRules

/// The fortunes seen so far, newest first. Kept in one file on this iPhone and sent nowhere.
/// A file that cannot be read counts as empty and is never written over; see `RecordFiles`.
@MainActor @Observable
public final class FortuneHistory {
    public struct Record: Identifiable, Hashable, Codable, Sendable {
        public let id: UUID
        public let date: Date
        public let fortune: YutFortune
    }

    public private(set) var records: [Record] = []
    /// Some earlier fortunes could not be read this time.
    public var hasUnreadableFile: Bool { hasPutAside || isLocked }

    private var hasPutAside = false
    /// The file is there but could not be opened yet.
    private var isLocked = false
    @ObservationIgnored private let files: RecordFiles
    @ObservationIgnored private let oldPlace: UserDefaults
    private static let name = "fortunes"

    /// - Parameter oldPlace: where the first versions kept them. They move into the file.
    public init(folder: URL, oldPlace: UserDefaults = .standard) {
        files = RecordFiles(folder: folder)
        self.oldPlace = oldPlace
        read()
        moveIn(from: oldPlace)
    }

    /// Reads what could not be opened so far. Call when the app comes to the front.
    public func readAgain() {
        guard isLocked else { return }
        let hasNew = !records.isEmpty
        read()
        if hasNew { save() }
    }

    public func add(_ fortune: YutFortune) {
        records.insert(Record(id: UUID(), date: .now, fortune: fortune), at: 0)
        save()
    }

    public func remove(at offsets: IndexSet) {
        for index in offsets.reversed() { records.remove(at: index) }
        save()
    }

    public func removeAll() {
        records = []
        isLocked = false
        files.write(records, to: Self.name)
        oldPlace.removeObject(forKey: Self.name)
        // What was put aside is a record too.
        files.removePutAside(Self.name)
        hasPutAside = false
    }

    private func read() {
        isLocked = false
        switch files.read(Self.name, as: [Record].self) {
        case .content(let old): append(old)
        case .missing: break
        case .putAside: hasPutAside = true
        case .locked: isLocked = true
        }
    }

    private func append(_ old: [Record]) { records += old.filter { old in !records.contains { $0.id == old.id } } }

    /// Returns whether they are on disk.
    @discardableResult private func save() -> Bool {
        if isLocked { read() }
        // Older fortunes may be in there.
        return !isLocked && files.write(records, to: Self.name)
    }

    private func moveIn(from defaults: UserDefaults) {
        guard let data = defaults.data(forKey: Self.name) else { return }
        let isSafe: Bool
        if let old = try? JSONDecoder().decode([Record].self, from: data) {
            append(old)
            isSafe = save()
        } else {
            hasPutAside = true
            isSafe = files.putAside(data, as: Self.name)
        }
        if isSafe { defaults.removeObject(forKey: Self.name) }
    }
}
