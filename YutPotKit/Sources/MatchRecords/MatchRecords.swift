import Foundation
import Observation
import YutnoriRules

/// The match under way, the finished matches and the last settings, kept in one folder.
///
/// Every change is on disk when the call returns. A file that cannot be read counts as empty, so
/// it never stops a new match, and is never written over; see `RecordFiles`.
@MainActor @Observable
public final class MatchRecords {
    /// The match to go on with. Never one that is over.
    public private(set) var current: SavedMatch?
    /// Newest first.
    public private(set) var finished: [FinishedMatch] = []
    /// What the last match was started with.
    public private(set) var settings = MatchSettings()
    /// Nothing was ever saved here before.
    public let isNew: Bool
    /// Some file could not be read this time.
    public var hasUnreadableFile: Bool { hasPutAside || !locked.isEmpty }

    private var hasPutAside = false
    /// Files that are there but could not be opened yet.
    private var locked: Set<File> = []
    /// `finished` has a match that is not in its file.
    @ObservationIgnored private var isFinishedUnsaved = false
    @ObservationIgnored private let files: RecordFiles

    /// In the order they are read. A match that turns out to be over joins the finished ones, so those come first.
    private enum File: String, CaseIterable { case finished, match, settings }

    public init(folder: URL) {
        let files = RecordFiles(folder: folder)
        self.files = files
        isNew = !File.allCases.contains { files.exists($0.rawValue) }
        File.allCases.forEach(read)
    }

    /// Reads what could not be opened so far. Call when the app comes to the front.
    public func readAgain() {
        File.allCases.filter(locked.contains).forEach(read)
        guard isFinishedUnsaved else { return }
        saveFinished()
        removeSettledMatch()
    }

    /// Keeps a match to go on with, or records it if it is over.
    public func save(_ saved: SavedMatch) {
        guard case .over(let winner) = saved.match.phase else {
            // The file may still hold the match before, as its only trace.
            if isFinishedUnsaved { saveFinished() }
            current = saved
            write(saved, to: .match)
            return
        }
        if !finished.contains(where: { $0.id == saved.id }) {
            finished.insert(FinishedMatch(id: saved.id, date: .now, settings: saved.settings, winner: winner), at: 0)
        }
        saveFinished()
        // Until it is in the history its own file is the only trace of it. The next start tries again.
        if isFinishedUnsaved { write(saved, to: .match) } else { removeMatchFile() }
        current = nil
    }

    /// Gives up the match under way, for one with these settings. That one is saved with its first throw.
    public func begin(_ settings: MatchSettings) -> SavedMatch {
        if isFinishedUnsaved { saveFinished() }
        if !isFinishedUnsaved { removeMatchFile() }
        current = nil
        self.settings = settings
        write(settings, to: .settings)
        return SavedMatch(settings: settings)
    }

    public func removeFinished(_ ids: Set<FinishedMatch.ID>) {
        let wasUnsaved = isFinishedUnsaved
        finished.removeAll { ids.contains($0.id) }
        saveFinished()
        if wasUnsaved { removeSettledMatch() }
    }

    public func removeAllFinished() {
        let wasUnsaved = isFinishedUnsaved
        finished = []
        putAsideIfLocked(.finished)
        isFinishedUnsaved = !files.write(finished, to: File.finished.rawValue)
        if wasUnsaved { removeSettledMatch() }
        // What was put aside is a record too.
        files.removePutAside(File.finished.rawValue)
    }

    // MARK: Files

    /// What was done since the app started is newer than what a file turns out to say.
    private func read(_ file: File) {
        switch file {
        case .match:
            guard let saved: SavedMatch = content(of: file), current == nil else { return }
            // The app may have been killed between recording the end and removing the match.
            save(saved)
        case .finished:
            guard let old: [FinishedMatch] = content(of: file) else { return }
            finished += old.filter { old in !finished.contains { $0.id == old.id } }
            if isFinishedUnsaved { saveFinished() }
        case .settings:
            settings = content(of: file) ?? settings
        }
    }

    private func content<Content: Codable>(of file: File) -> Content? {
        locked.remove(file)
        switch files.read(file.rawValue, as: Content.self) {
        case .content(let content): return content
        case .missing: break
        case .putAside: hasPutAside = true
        case .locked: locked.insert(file)
        }
        return nil
    }

    private func saveFinished() {
        isFinishedUnsaved = true
        if locked.contains(.finished) { read(.finished) }
        // Older matches may be in there.
        guard isFinishedUnsaved, !locked.contains(.finished) else { return }
        isFinishedUnsaved = !files.write(finished, to: File.finished.rawValue)
    }

    /// The match file still holds a match that is over. It has done its part once the history is written.
    private func removeSettledMatch() {
        if !isFinishedUnsaved, current == nil { removeMatchFile() }
    }

    private func write(_ content: some Codable, to file: File) {
        putAsideIfLocked(file)
        files.write(content, to: file.rawValue)
    }

    private func removeMatchFile() {
        putAsideIfLocked(.match)
        files.remove(File.match.rawValue)
    }

    /// Nobody has seen what is in it, so it is not simply replaced.
    private func putAsideIfLocked(_ file: File) {
        guard locked.remove(file) != nil else { return }
        files.putAside(file.rawValue)
        hasPutAside = true
    }
}
