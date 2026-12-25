import Foundation
import Testing
@testable import YutPot

@Suite struct LibraryTests {
    @MainActor @Test func everyBookHasAllItsWordsAndPictures() {
        #expect(Book.all.count == 11)
        for book in Book.all {
            let keys = ["title"] + (1...book.scenes.count).map(String.init) + (1...book.sources.count).map { "source.\($0)" }
            for key in keys.map({ "\(book.id).\($0)" }) {
                #expect(Bundle.main.localizedString(forKey: key, value: "?", table: "Library") != "?", "\(key)")
            }
            #expect(book.sources.allSatisfy { URL(string: $0)?.scheme == "https" })
            for art in book.scenes.flatMap(\.puppets).filter({ $0.writing == nil }).map(\.art) + [book.emblem] {
                #expect(Bundle.main.url(forResource: "puppet-\(art)", withExtension: "heic") != nil, "\(art)")
            }
        }
    }

    @Test(arguments: [Puppet.Act.walk, .walkLeft, .rise, .fall]) func puppetsComeFromOutsideAndArrive(act: Puppet.Act) {
        let before = PuppetPose(act, at: 0), after = PuppetPose(act, at: 30)
        #expect(abs(before.x) > 1 || abs(before.y) > 0.4)
        #expect(abs(after.x) < 0.05 && abs(after.y) < 0.05 && after.opacity == 1 && after.blur == 0)
    }

    @Test(arguments: [Puppet.Act.walk, .walkLeft, .rise, .drift, .fall, .circle, .turn, .glow, .still]) func withoutMotionEverybodyStandsInPlace(act: Puppet.Act) {
        let pose = PuppetPose(act, at: 60, isMoving: false)
        #expect(pose.x == 0 && pose.y == 0 && pose.degrees == 0 && pose.opacity == 1 && pose.blur == 0)
    }
}
