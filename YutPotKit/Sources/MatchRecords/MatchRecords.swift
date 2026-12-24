import Foundation
import Observation
import OSLog
import YutnoriRules

/// The match under way, the finished matches and the last settings, kept in one folder.
///
/// Every change is on disk when the call returns. A file that cannot be read is put aside as
/// `<name>-unreadable.json` and counts as empty, so it never stops a new match.
@MainActor @Observable
public final class MatchRecords {
    /// The match to go on with. Never one that is over.
    public private(set) var current: SavedMatch?
    /// Newest first.
    public private(set) var finished: [FinishedMatch] = []
    /// What the last match was started with.
    public private(set) var settings = MatchSettings()
    /// Some file could not be read this time.
    public private(set) var hasUnreadableFile = false

    @ObservationIgnored private let folder: URL
    @ObservationIgnored private let log = Logger(subsystem: "MatchRecords", category: "files")

    private enum File: String { case match, finished, settings }

    /// Raise `version` when the format changes in a way old files do not fit, and convert them in `read`.
    private struct Header: Codable { var version: Int }
    private struct Versioned<Content: Codable>: Codable {
        var version = currentVersion
        var content: Content
    }
    private nonisolated static let currentVersion = 1

    public init(folder: URL) {
        self.folder = folder
        settings = read(.settings) ?? settings
        finished = read(.finished) ?? []
        current = read(.match)
        // The app may have been killed between recording the end and removing the match.
        if let current { save(current) }
    }

    /// Keeps a match to go on with, or records it if it is over.
    public func save(_ saved: SavedMatch) {
        guard case .over(let winner) = saved.match.phase else {
            current = saved
            write(saved, to: .match)
            return
        }
        if !finished.contains(where: { $0.id == saved.id }) {
            finished.insert(FinishedMatch(id: saved.id, date: .now, settings: saved.settings, winner: winner), at: 0)
            write(finished, to: .finished)
        }
        dropCurrent()
    }

    /// Gives up the match under way, for one with these settings. That one is saved with its first throw.
    public func begin(_ settings: MatchSettings) -> SavedMatch {
        dropCurrent()
        self.settings = settings
        write(settings, to: .settings)
        return SavedMatch(settings: settings)
    }

    public func removeFinished(_ ids: Set<FinishedMatch.ID>) {
        finished.removeAll { ids.contains($0.id) }
        write(finished, to: .finished)
    }

    public func removeAllFinished() {
        finished = []
        write(finished, to: .finished)
        // What was put aside is a record too.
        try? FileManager.default.removeItem(at: url(.finished, isUnreadable: true))
    }

    // MARK: Files

    private func dropCurrent() {
        current = nil
        try? FileManager.default.removeItem(at: url(.match))
    }

    private func url(_ file: File, isUnreadable: Bool = false) -> URL {
        folder.appending(path: file.rawValue + (isUnreadable ? "-unreadable" : "") + ".json")
    }

    private func read<Content: Codable>(_ file: File) -> Content? {
        let url = url(file)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        do {
            let data = try Data(contentsOf: url)
            let version = try JSONDecoder().decode(Header.self, from: data).version
            guard version == Self.currentVersion else { throw CocoaError(.fileReadUnknown) }
            return try JSONDecoder().decode(Versioned<Content>.self, from: data).content
        } catch {
            log.error("Cannot read \(file.rawValue): \(error)")
            hasUnreadableFile = true
            let aside = self.url(file, isUnreadable: true)
            try? FileManager.default.removeItem(at: aside)
            try? FileManager.default.moveItem(at: url, to: aside)
            return nil
        }
    }

    private func write(_ content: some Codable, to file: File) {
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try JSONEncoder().encode(Versioned(content: content)).write(to: url(file), options: .atomic)
        } catch {
            log.error("Cannot write \(file.rawValue): \(error)")
        }
    }
}
