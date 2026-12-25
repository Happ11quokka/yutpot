import Foundation
import OSLog

/// Small versioned JSON files in one folder.
///
/// A file whose content makes no sense is put aside as `<name>-unreadable.json`, the next one as
/// `<name>-unreadable-2.json`, and counts as missing. A file that cannot be opened now, such as
/// before the iPhone is unlocked for the first time, stays where it is.
@MainActor struct RecordFiles {
    enum Reading<Content> { case content(Content), missing, putAside, locked }

    /// Raise `version` when the format changes in a way old files do not fit, and convert them in `read`.
    private struct Header: Codable { var version: Int }
    private struct Versioned<Content: Codable>: Codable {
        var version = currentVersion
        var content: Content
    }
    private nonisolated static let currentVersion = 1

    let folder: URL
    private let log = Logger(subsystem: "MatchRecords", category: "files")

    init(folder: URL) { self.folder = folder }

    func exists(_ name: String) -> Bool { FileManager.default.fileExists(atPath: url(name).path) }

    func read<Content: Codable>(_ name: String, as type: Content.Type = Content.self) -> Reading<Content> {
        guard exists(name) else { return .missing }
        let data: Data
        do { data = try Data(contentsOf: url(name)) } catch {
            log.error("Cannot open \(name): \(error)")
            return .locked
        }
        do {
            let version = try JSONDecoder().decode(Header.self, from: data).version
            guard version == Self.currentVersion else { throw CocoaError(.fileReadUnknown) }
            return .content(try JSONDecoder().decode(Versioned<Content>.self, from: data).content)
        } catch {
            log.error("Cannot read \(name): \(error)")
            putAside(name)
            return .putAside
        }
    }

    /// Returns whether it is on disk.
    @discardableResult func write(_ content: some Codable, to name: String) -> Bool {
        do { try write(JSONEncoder().encode(Versioned(content: content)), to: url(name)) } catch {
            log.error("Cannot write \(name): \(error)")
            return false
        }
        return true
    }

    func remove(_ name: String) { try? FileManager.default.removeItem(at: url(name)) }

    // MARK: Put aside

    func putAside(_ name: String) { try? FileManager.default.moveItem(at: url(name), to: freeAside(name)) }

    /// The same for something that was never a file here. Returns whether it is on disk.
    func putAside(_ data: Data, as name: String) -> Bool { (try? write(data, to: freeAside(name))) != nil }

    func removePutAside(_ name: String) { asides(name).prefix { isThere($0) }.forEach { try? FileManager.default.removeItem(at: $0) } }

    private func freeAside(_ name: String) -> URL { asides(name).first { !isThere($0) }! }

    private func asides(_ name: String) -> some Sequence<URL> {
        (1...).lazy.map { url(name + "-unreadable" + ($0 == 1 ? "" : "-\($0)")) }
    }

    private func isThere(_ url: URL) -> Bool { FileManager.default.fileExists(atPath: url.path) }

    private func url(_ name: String) -> URL { folder.appending(path: name + ".json") }

    private func write(_ data: Data, to url: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
    }
}
