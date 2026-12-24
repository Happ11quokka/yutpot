import Foundation
import Observation
import YutnoriRules

/// The fortunes seen so far, newest first. Kept in the app's own settings on this iPhone and sent nowhere.
@Observable
final class FortuneHistory {
    struct Record: Identifiable, Hashable, Codable {
        var id = UUID()
        var date = Date.now
        var fortune: YutFortune
    }

    private(set) var records: [Record]
    @ObservationIgnored private let defaults: UserDefaults
    private static let key = "fortunes"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        records = defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode([Record].self, from: $0) } ?? []
    }

    func add(_ fortune: YutFortune) {
        records.insert(Record(fortune: fortune), at: 0)
        save()
    }

    func remove(at offsets: IndexSet) {
        records.remove(atOffsets: offsets)
        save()
    }

    func removeAll() {
        records = []
        save()
    }

    private func save() { defaults.set(try? JSONEncoder().encode(records), forKey: Self.key) }
}
