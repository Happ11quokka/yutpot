/// What stands on the shelf, in this order. The words are in the catalog "Library" under the id: "animals.title",
/// one caption for each scene ("animals.1") and one name for each source ("animals.source.1").
struct Book: Identifiable, Hashable {
    enum Cover: String { case blue, red, yellow, green }

    let id: String
    let cover: Cover
    /// The puppet on the cover.
    let emblem: String
    let scenes: [PlayScene]
    let sources: [String]

    static let all: [Book] = [animals]

    /// The one the juryeonggu's own guide leads to.
    static var juryeonggu: Book? { all.first { $0.id == "juryeonggu" } }
}

private extension Book {
    static let animals = Book(id: "animals", cover: .yellow, emblem: "horse", scenes: [
        PlayScene(puppets: [
            Puppet(art: "pig", x: 0.27, y: 0.27, width: 0.36, act: .walk),
            Puppet(art: "dog", x: 0.70, y: 0.33, width: 0.36, act: .walk, delay: 0.5),
            Puppet(art: "ox", x: 0.30, y: 0.47, width: 0.46, act: .walk, delay: 1.0),
            Puppet(art: "horse", x: 0.66, y: 0.61, width: 0.52, act: .walk, delay: 1.5),
        ]),
        PlayScene(puppets: [
            Puppet(art: "pig", x: 0.22, y: 0.32, width: 0.36, act: .walk),
            Puppet(art: "horse", x: 0.62, y: 0.52, width: 0.68, act: .walk, delay: 0.4),
        ]),
        PlayScene(puppets: [
            Puppet(art: "sheep", x: 0.5, y: 0.43, width: 0.72, act: .glow),
        ]),
        PlayScene(puppets: [
            Puppet(art: "sheep", x: 0.5, y: 0.36, width: 0.92, act: .rise),
            Puppet(art: "pig", x: 0.22, y: 0.62, width: 0.28, act: .walk, delay: 0.6),
            Puppet(art: "dog", x: 0.76, y: 0.62, width: 0.28, act: .walkLeft, delay: 0.9, isMirrored: true),
        ]),
    ], sources: [
            "https://folkency.nfm.go.kr/topic/detail/1595",
            "https://encykorea.aks.ac.kr/Article/E0042794",
            "https://www.earticle.net/Article/A237693",
    ])
}
