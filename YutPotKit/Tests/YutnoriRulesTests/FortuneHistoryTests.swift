import Foundation
import MatchRecords
import Testing
import YutnoriRules

/// Opening the folder anew stands for an app that was started again.
@MainActor @Suite final class FortuneHistoryTests {
    private let folder = FileManager.default.temporaryDirectory.appending(path: "FortuneHistoryTests-\(UUID().uuidString)")
    private let suite = "FortuneHistoryTests-\(UUID().uuidString)"
    private let defaults: UserDefaults
    private let first = YutFortune([.do, .gae, .geol])!, second = YutFortune([.mo, .yut, .backDo])!

    init() { defaults = UserDefaults(suiteName: suite)! }

    deinit {
        UserDefaults.standard.removePersistentDomain(forName: suite)
        try? FileManager.default.removeItem(at: folder)
    }

    private func reopened() -> FortuneHistory { FortuneHistory(folder: folder, oldPlace: defaults) }
    private func file(_ name: String) -> URL { folder.appending(path: name + ".json") }
    private func write(_ text: String) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(text.utf8).write(to: file("fortunes"))
    }

    @Test func fortunesAreKeptNewestFirstAndCanBeRemoved() {
        reopened().add(first)
        reopened().add(second)
        #expect(reopened().records.map(\.fortune) == [second, first])
        reopened().remove(at: [0])
        #expect(reopened().records.map(\.fortune) == [first])
        reopened().removeAll()
        #expect(reopened().records.isEmpty)
    }

    /// Written by the versions before there was a file.
    private let old = #"[{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","date":788918400,"fortune":{"tosses":["do","gae","geol"]}}]"#

    @Test func fortunesFromTheOldPlaceMoveIntoTheFile() throws {
        defaults.set(Data(old.utf8), forKey: "fortunes")
        #expect(reopened().records.map(\.fortune) == [first])
        #expect(defaults.data(forKey: "fortunes") == nil)
        reopened().add(second)
        #expect(reopened().records.map(\.fortune) == [second, first])
    }

    @Test func whatCannotBeReadInTheOldPlaceIsPutAside() throws {
        defaults.set(Data("broken".utf8), forKey: "fortunes")
        let history = reopened()
        #expect(history.records.isEmpty && history.hasUnreadableFile)
        history.add(first)
        #expect(try String(contentsOf: file("fortunes-unreadable"), encoding: .utf8) == "broken")
        #expect(reopened().records.map(\.fortune) == [first] && !reopened().hasUnreadableFile)
    }

    @Test func theOldPlaceIsKeptUntilTheFileIsWritten() throws {
        defaults.set(Data(old.utf8), forKey: "fortunes")
        // A file where the folder should be.
        try Data().write(to: folder)
        #expect(reopened().records.map(\.fortune) == [first])
        #expect(defaults.data(forKey: "fortunes") != nil)
        try FileManager.default.removeItem(at: folder)
        #expect(reopened().records.map(\.fortune) == [first])
        #expect(defaults.data(forKey: "fortunes") == nil)
    }

    @Test func deletingAllForgetsTheOldPlaceToo() throws {
        defaults.set(Data(old.utf8), forKey: "fortunes")
        try Data().write(to: folder)
        let history = reopened()
        try FileManager.default.removeItem(at: folder)
        history.removeAll()
        #expect(reopened().records.isEmpty)
    }

    /// A fortune needs exactly three tosses; showing one with fewer would crash.
    @Test(arguments: [
        "", "not json", "{}", #"{"version":99,"content":[]}"#,
        #"{"version":1,"content":[{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","date":0,"fortune":{"tosses":[]}}]}"#,
        #"{"version":1,"content":[{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","date":0,"fortune":{"tosses":["do","do","do","do"]}}]}"#,
        #"{"version":1,"content":[{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","date":0,"fortune":{"tosses":["do","pig","do"]}}]}"#,
    ])
    func aBrokenFileIsPutAsideAndSaid(text: String) throws {
        try write(text)
        let history = reopened()
        #expect(history.records.isEmpty && history.hasUnreadableFile)
        history.add(first)
        #expect(reopened().records.map(\.fortune) == [first])
        #expect(try String(contentsOf: file("fortunes-unreadable"), encoding: .utf8) == text)
        reopened().removeAll()
        #expect(!FileManager.default.fileExists(atPath: file("fortunes-unreadable").path), "what was put aside is a record too")
    }

    @Test func aFileThatCannotBeReadYetIsNotReplaced() throws {
        reopened().add(first)
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: file("fortunes").path)
        let history = reopened()
        history.add(second)
        #expect(history.records.map(\.fortune) == [second] && history.hasUnreadableFile)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file("fortunes").path)
        history.readAgain()
        #expect(history.records.map(\.fortune) == [second, first] && !history.hasUnreadableFile)
        #expect(reopened().records.map(\.fortune) == [second, first])
    }
}
