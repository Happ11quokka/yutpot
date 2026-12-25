import Foundation
import MatchRecords
import Testing
import YutnoriRules

/// Opening the folder anew stands for an app that was killed and started again.
@MainActor @Suite final class MatchRecordsTests {
    private let folder = FileManager.default.temporaryDirectory.appending(path: "MatchRecordsTests-\(UUID().uuidString)")

    deinit { try? FileManager.default.removeItem(at: folder) }

    private func reopened() -> MatchRecords { MatchRecords(folder: folder) }

    private func settings(sides: Int, pieces: Int, usesBackDo: Bool) -> MatchSettings {
        var settings = MatchSettings()
        settings.sideCount = sides
        settings.piecesPerSide = pieces
        settings.usesBackDo = usesBackDo
        return settings
    }

    @Test(arguments: MatchTests.allSettings)
    func aMatchGoesOnAfterBeingKilledBetweenAnyTwoActions(sides: Int, pieces: Int, usesBackDo: Bool) throws {
        let settings = settings(sides: sides, pieces: pieces, usesBackDo: usesBackDo)
        var saved = reopened().begin(settings)
        let results: [YutResult] = [.gae, .geol, .do, .yut, .gae, .backDo, .geol, .mo, .gae, .do, .geol]
        for turn in 0..<5000 {
            switch saved.match.phase {
            case .throwing:
                saved.firstPair = [YutStick(isFlatUp: turn % 2 == 0, isMarked: false), YutStick(isFlatUp: turn % 3 == 0, isMarked: true)]
                reopened().save(saved)
                #expect(reopened().current == saved, "half a throw")
                saved.firstPair = []
                saved.match.record(results[turn % results.count])
            case .moving:
                saved.match.play(saved.match.legalMoves[turn % saved.match.legalMoves.count])
            case .over(let winner):
                let records = reopened()
                #expect(records.current == nil)
                #expect(records.finished.map(\.id) == [saved.id])
                #expect(records.finished.first?.winner == winner && records.finished.first?.settings == settings)
                return
            }
            reopened().save(saved)
            if case .over = saved.match.phase { continue }
            // Everything that follows is played from what was read back.
            #expect(reopened().current == saved)
            saved = try #require(reopened().current)
        }
        Issue.record("the match did not end")
    }

    @Test func aNewMatchReplacesTheOldOneAndRemembersItsSettings() {
        let records = reopened()
        records.save(SavedMatch(settings: MatchSettings()))
        #expect(reopened().current != nil)
        let quick = settings(sides: 3, pieces: 2, usesBackDo: false)
        let new = records.begin(quick)
        #expect(new.match == Match(quick))
        #expect(reopened().current == nil, "nothing has been thrown yet")
        #expect(reopened().settings == quick)
    }

    @Test func theComputersSidesAreRemembered() {
        var settings = settings(sides: 3, pieces: 4, usesBackDo: true)
        settings.setComputer(true, ofSide: 1)
        let records = reopened()
        records.save(records.begin(settings))
        #expect(reopened().current?.settings.sides.map(\.isComputer) == [false, true, false])
        #expect(reopened().settings == settings)
        settings.setComputer(true, ofSide: 2)
        settings.sideCount = 2
        settings.sideCount = 3
        #expect(settings.sides.map(\.isComputer) == [false, true, false], "a side that was removed comes back as a person")
    }

    @Test func finishedMatchesAreKeptOnceNewestFirstAndCanBeRemoved() throws {
        var ids: [UUID] = []
        for _ in 0..<3 {
            let over = try wonMatch()
            reopened().save(over)
            reopened().save(over)
            ids.insert(over.id, at: 0)
        }
        #expect(reopened().finished.map(\.id) == ids)
        reopened().removeFinished([ids[1]])
        #expect(reopened().finished.map(\.id) == [ids[0], ids[2]])
        reopened().removeAllFinished()
        #expect(reopened().finished.isEmpty)
    }

    nonisolated private static let bad: [String] = [
        "", "not json", "{}", #"{"version":1}"#, #"{"version":1,"content":{}}"#,
        #"{"version":999,"content":[]}"#, #"{"version":1,"content":[1,2]}"#,
    ]

    @Test(arguments: bad)
    func unreadableFilesCountAsEmptyAndDoNotBlockANewMatch(text: String) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for name in ["match", "finished", "settings"] { try write(text, to: name) }
        let records = reopened()
        #expect(records.current == nil && records.finished.isEmpty && records.settings == MatchSettings())
        #expect(records.hasUnreadableFile)
        #expect(try String(contentsOf: folder.appending(path: "finished-unreadable.json"), encoding: .utf8) == text, "kept aside")

        let new = records.begin(MatchSettings())
        records.save(new)
        records.save(try wonMatch())
        #expect(reopened().finished.count == 1 && !reopened().hasUnreadableFile)
    }

    @Test func aSecondBadFileDoesNotReplaceTheFirstOnePutAside() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for text in ["first", "second", "third"] {
            try write(text, to: "finished")
            #expect(reopened().finished.isEmpty)
        }
        let kept = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent.contains("unreadable") }.map { try String(contentsOf: $0, encoding: .utf8) }
        #expect(kept.sorted() == ["first", "second", "third"])
        reopened().removeAllFinished()
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).allSatisfy { !$0.contains("unreadable") })
    }

    /// Stands for a disk that is full or a file that is locked: a folder in the place of the file cannot be written over.
    @Test func aFinishedMatchIsNotLostWhenTheHistoryCannotBeWritten() throws {
        let records = reopened()
        var saved = try wonMatch()
        let over = saved.match
        saved.match = Match(saved.settings)
        records.save(saved)
        let obstacle = folder.appending(path: "finished.json")
        try FileManager.default.createDirectory(at: obstacle.appending(path: "in the way"), withIntermediateDirectories: true)
        saved.match = over
        records.save(saved)
        #expect(records.current == nil)
        #expect(records.finished.map(\.id) == [saved.id], "it was won all the same")

        try FileManager.default.removeItem(at: obstacle)
        #expect(reopened().finished.map(\.id) == [saved.id])
        #expect(reopened().current == nil)
    }

    @Test func theHistoryIsWrittenAgainBeforeTheNextMatchReplacesTheLast() throws {
        let records = reopened()
        let obstacle = folder.appending(path: "finished.json")
        try FileManager.default.createDirectory(at: obstacle.appending(path: "in the way"), withIntermediateDirectories: true)
        let over = try wonMatch()
        records.save(over)
        try FileManager.default.removeItem(at: obstacle)
        records.save(records.begin(MatchSettings()))
        #expect(reopened().finished.map(\.id) == [over.id])
    }

    /// Stands for a full disk: a folder where the history belongs.
    private func blockHistory() throws -> () throws -> Void {
        let history = folder.appending(path: "finished.json"), kept = folder.appending(path: "kept")
        let hasHistory = FileManager.default.fileExists(atPath: history.path)
        if hasHistory { try FileManager.default.moveItem(at: history, to: kept) }
        try FileManager.default.createDirectory(at: history.appending(path: "in the way"), withIntermediateDirectories: true)
        return {
            try FileManager.default.removeItem(at: history)
            if hasHistory { try FileManager.default.moveItem(at: kept, to: history) }
        }
    }

    @Test func aMatchLeftOverFromAKilledAppJoinsTheOlderOnes() throws {
        let first = try wonMatch(), second = try wonMatch()
        reopened().save(first)
        let records = reopened()
        let unblock = try blockHistory()
        records.save(second)
        try unblock()
        #expect(reopened().finished.map(\.id) == [second.id, first.id])
        #expect(reopened().finished.map(\.id) == [second.id, first.id])
    }

    @Test func aMatchThatCannotJoinTheHistoryOutlivesTheStartOfTheNext() throws {
        let over = try wonMatch(), records = reopened()
        let unblock = try blockHistory()
        records.save(over)
        _ = records.begin(MatchSettings())
        try unblock()
        #expect(reopened().finished.map(\.id) == [over.id])
    }

    @Test func theHistoryIsWrittenAgainWhenTheAppComesBack() throws {
        let over = try wonMatch(), records = reopened()
        let unblock = try blockHistory()
        records.save(over)
        try unblock()
        records.readAgain()
        #expect(!FileManager.default.fileExists(atPath: folder.appending(path: "match.json").path))
        #expect(reopened().finished.map(\.id) == [over.id])
    }

    @Test(arguments: [true, false]) func aDeletedMatchDoesNotComeBack(all: Bool) throws {
        let over = try wonMatch(), records = reopened()
        let unblock = try blockHistory()
        records.save(over)
        try unblock()
        if all { records.removeAllFinished() } else { records.removeFinished([over.id]) }
        #expect(reopened().finished.isEmpty)
    }

    /// Before the iPhone is unlocked for the first time files are there but cannot be read.
    @Test func filesThatCannotBeReadYetAreNotTakenForBrokenOnes() throws {
        let over = try wonMatch(), quick = settings(sides: 3, pieces: 2, usesBackDo: false)
        reopened().save(over)
        let going = reopened().begin(quick)
        reopened().save(going)
        try lock(true)
        let records = reopened()
        #expect(records.current == nil && records.finished.isEmpty && records.hasUnreadableFile && !records.isNew)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted() == ["finished.json", "match.json", "settings.json"])
        try lock(false)
        records.readAgain()
        #expect(records.current == going && records.finished.map(\.id) == [over.id] && records.settings == quick)
        #expect(!records.hasUnreadableFile)
    }

    @Test func aMatchWonWhileTheHistoryIsLockedJoinsIt() throws {
        let first = try wonMatch(), second = try wonMatch(), third = try wonMatch()
        reopened().save(first)
        try lock(true)
        let records = reopened()
        records.save(second)
        #expect(records.finished.map(\.id) == [second.id])
        try lock(false)
        records.save(third)
        #expect(records.finished.map(\.id) == [third.id, second.id, first.id])
        #expect(reopened().finished.map(\.id) == [third.id, second.id, first.id])
    }

    @Test func onlyAFolderWithoutAnyFileIsNew() throws {
        let records = reopened()
        #expect(records.isNew)
        _ = records.begin(MatchSettings())
        #expect(!reopened().isNew)
        for name in ["match", "finished", "settings"] {
            try FileManager.default.removeItem(at: folder)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try write("broken", to: name)
            #expect(!reopened().isNew)
        }
    }

    /// Files that parse but describe a match that cannot be, which must not get as far as the rules.
    @Test(arguments: [
        (#""side":0"#, #""side":7"#), (#""side":0"#, #""side":-1"#), (#""throwsOwed":0"#, #""throwsOwed":-3"#),
        (#""unused":["gae"]"#, #""unused":[]"#), (#""unused":["gae"]"#, #""unused":["pig"]"#),
        ("[1,2,3]", "[1,2,99]"), ("[1,2,3]", "[]"), ("[1,2,3]", "7"),
        (#""tiger""#, #""magpie""#), (#""piecesPerSide":4"#, #""piecesPerSide":3"#), (#""piecesPerSide":4"#, #""piecesPerSide":2"#),
        (#","usesBackDo":true"#, ""), (#""firstPair":[]"#, #""firstPair":[{"isFlatUp":true,"isMarked":false}]"#),
    ])
    func anImpossibleMatchIsUnreadable(part: String, replacement: String) throws {
        var match = Match()
        match.record(.geol)
        match.play(match.legalMoves[0])
        match.record(.backDo)
        match.record(.gae)
        reopened().save(SavedMatch(settings: MatchSettings(), match: match))
        #expect(reopened().current?.match == match)

        let file = folder.appending(path: "match.json")
        // Sorted, so that every part looks the same each time.
        let text = String(decoding: try JSONSerialization.data(withJSONObject: JSONSerialization.jsonObject(with: Data(contentsOf: file)), options: .sortedKeys), as: UTF8.self)
        #expect(text.contains(part), "\(text)")
        try write(text.replacingOccurrences(of: part, with: replacement), to: "match")
        let records = reopened()
        #expect(records.current == nil && records.hasUnreadableFile)
    }

    /// A file as version 1 wrote it. It has to stay readable: change `MatchRecords.currentVersion`, not this.
    @Test func aVersionOneFileStaysReadable() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try write(#"""
        {"version":1,"content":{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF",
         "settings":{"sides":[{"animal":"rabbit"},{"animal":"turtle"}],"piecesPerSide":2,"usesBackDo":true},
         "match":{"pieces":[[[1,2,3],"waiting"],["finished","waiting"]],"side":1,"unused":["yut"],"throwsOwed":1,"usesBackDo":true},
         "firstPair":[{"isFlatUp":true,"isMarked":false},{"isFlatUp":false,"isMarked":true}]}}
        """#, to: "match")
        let current = try #require(reopened().current)
        #expect(current.settings.sides.map(\.animal) == [.rabbit, .turtle])
        #expect(current.settings.sides.allSatisfy { !$0.isComputer }, "it does not say")
        #expect(current.match.stations(of: 0) == [3] && current.match.finishedCount(of: 1) == 1)
        #expect(current.match.side == 1 && current.match.unused == [.yut] && current.match.phase == .throwing)
        #expect(current.firstPair.map(\.isFlatUp) == [true, false])
    }

    // MARK: Helpers

    /// Takes away the right to read every file, or gives it back.
    private func lock(_ isLocked: Bool) throws {
        for file in try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) {
            try FileManager.default.setAttributes([.posixPermissions: isLocked ? 0 : 0o600], ofItemAtPath: file.path)
        }
    }

    private func write(_ text: String, to name: String) throws {
        try Data(text.utf8).write(to: folder.appending(path: name + ".json"))
    }

    private func wonMatch() throws -> SavedMatch {
        var saved = SavedMatch(settings: settings(sides: 2, pieces: 2, usesBackDo: true))
        while saved.match.phase == .throwing || saved.match.phase == .moving {
            if let move = saved.match.legalMoves.first { saved.match.play(move) } else { saved.match.record(.geol) }
        }
        return saved
    }
}
