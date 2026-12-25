import CoreGraphics
import YutnoriRules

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

    static let all: [Book] = [.yutnori, .animals, .stars, .fortune, .juryeonggu, .dokkaebi, .tiger, .peaks, .gold, .sounds, .shadow]
}

extension Book {
    static let yutnori = Book(id: "yutnori", cover: .red, emblem: "thrower", scenes: [
        PlayScene(puppets: [
            Puppet(art: "moon", x: 0.5, y: 0.2, width: 0.26, act: .rise),
            Puppet(art: "thrower", x: 0.29, y: 0.47, width: 0.5, act: .walk),
            Puppet(art: "stick", x: 0.52, y: 0.5, width: 0.24, act: .fall, delay: 1.6),
            Puppet(art: "stick", x: 0.74, y: 0.535, width: 0.24, act: .fall, delay: 1.78),
            Puppet(art: "stick", x: 0.58, y: 0.57, width: 0.24, act: .fall, delay: 1.96),
            Puppet(art: "stick", x: 0.78, y: 0.6, width: 0.24, act: .fall, delay: 2.14),
        ]),
        PlayScene(puppets: [
            Puppet(art: "oldbook", x: 0.5, y: 0.6, width: 0.46),
            Puppet(art: "thrower", x: 0.32, y: 0.38, width: 0.36, act: .rise, delay: 0.8),
            Puppet(art: "thrower", x: 0.7, y: 0.38, width: 0.36, act: .rise, delay: 1.2, isMirrored: true),
        ]),
        PlayScene(puppets: [
            Puppet(art: "sun", x: 0.5, y: 0.19, width: 0.2, act: .rise),
            Puppet(art: "thrower", x: 0.25, y: 0.37, width: 0.42, act: .walk),
            Puppet(art: "thrower", x: 0.75, y: 0.37, width: 0.42, act: .walkLeft, delay: 0.3, isMirrored: true),
            Puppet(art: "rice", x: 0.22, y: 0.62, width: 0.26, act: .rise, delay: 1.4),
            Puppet(art: "rice", x: 0.5, y: 0.62, width: 0.26, act: .rise, delay: 1.7),
            Puppet(art: "rice", x: 0.78, y: 0.62, width: 0.26, act: .rise, delay: 2.0),
        ]),
        PlayScene(puppets: [
            Puppet(art: "moon", x: 0.5, y: 0.25, width: 0.5, act: .glow),
            Puppet(art: "rice", x: 0.7, y: 0.55, width: 0.42, act: .rise, delay: 0.5),
            Puppet(art: "stick", x: 0.18, y: 0.54, width: 0.24),
            Puppet(art: "stick", x: 0.4, y: 0.575, width: 0.24, delay: 0.18),
            Puppet(art: "stick", x: 0.24, y: 0.61, width: 0.24, delay: 0.36),
            Puppet(art: "stick", x: 0.44, y: 0.64, width: 0.24, delay: 0.54),
        ], isNight: true),
    ], sources: [
        "https://folkency.nfm.go.kr/topic/detail/1595",
        "https://encykorea.aks.ac.kr/Article/E0042794",
    ])

    static let animals = Book(id: "animals", cover: .yellow, emblem: "horse", scenes: [
        PlayScene(puppets: [
            Puppet(art: "pig", x: 0.27, y: 0.27, width: 0.36, act: .walk),
            Puppet(art: "dog", x: 0.7, y: 0.33, width: 0.36, act: .walk, delay: 0.5),
            Puppet(art: "ox", x: 0.3, y: 0.47, width: 0.46, act: .walk, delay: 1.0),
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

    static let stars = Book(id: "stars", cover: .blue, emblem: "star", scenes: [
        PlayScene(puppets: [Puppet(art: "scholar", x: 0.5, y: 0.57, width: 0.44, act: .walk)] + Stars.board, isNight: true),
        PlayScene(puppets: Stars.board + [Puppet(art: "sun", x: 0.5, y: 0.37, width: 0.16, act: .circle)], isNight: true),
        PlayScene(puppets: [Puppet(art: "rock", x: 0.5, y: 0.42, width: 1.5)] + Stars.carved, isNight: true),
        PlayScene(puppets: Stars.dippers, isNight: true),
    ], sources: [
        "https://folkency.nfm.go.kr/topic/detail/1595",
        "https://encykorea.aks.ac.kr/Article/E0042794",
        "https://www.earticle.net/Article/A368566",
    ])

    static let fortune = Book(id: "fortune", cover: .green, emblem: "oldbook", scenes: [
        PlayScene(puppets: [
            Puppet(art: "sun", x: 0.72, y: 0.24, width: 0.26, act: .rise),
            Puppet(art: "scholar", x: 0.4, y: 0.47, width: 0.66, act: .walk),
            Puppet(art: "oldbook", x: 0.72, y: 0.62, width: 0.4),
        ]),
        PlayScene(puppets: [
            Puppet(art: "stick", x: 0.38, y: 0.24, width: 0.24, act: .fall, delay: 0.2),
            Puppet(art: "stick", x: 0.6, y: 0.275, width: 0.24, act: .fall, delay: 0.38),
            Puppet(art: "stick", x: 0.44, y: 0.31, width: 0.24, act: .fall, delay: 0.56),
            Puppet(art: "stick", x: 0.64, y: 0.34, width: 0.24, act: .fall, delay: 0.74),
        ] + lights(1, y: 0.44, delay: 1.4) + lights(2, y: 0.52, delay: 2.0) + lights(4, y: 0.60, delay: 2.6), isNight: true),
        PlayScene(puppets: Stars.windows, isNight: true),
        PlayScene(puppets: [
            Puppet(art: "mother", x: 0.38, y: 0.33, width: 0.66, act: .rise),
            Puppet(art: "mouse", x: 0.68, y: 0.58, width: 0.42, act: .walkLeft, delay: 0.9),
        ]),
    ], sources: [
        "https://zh.wikisource.org/wiki/京都雜誌/卷之二",
        "https://encykorea.aks.ac.kr/Article/E0042795",
        "https://encykorea.aks.ac.kr/Article/E0002375",
    ])

    static let juryeonggu = Book(id: "juryeonggu", cover: .blue, emblem: "die", scenes: [
        PlayScene(puppets: [
            Puppet(art: "digger", x: 0.66, y: 0.55, width: 0.62, act: .walkLeft),
            Puppet(art: "die", x: 0.28, y: 0.56, width: 0.3, act: .rise, delay: 1.2),
        ]),
        PlayScene(puppets: [
            Puppet(art: "die", x: 0.5, y: 0.43, width: 0.66, act: .turn),
            Puppet(art: "", x: 0.25, y: 0.23, width: 0.34, act: .rise, delay: 0.6, writing: "禁聲作舞"),
            Puppet(art: "", x: 0.75, y: 0.23, width: 0.34, act: .rise, delay: 1.0, writing: "飮盡大笑"),
            Puppet(art: "", x: 0.25, y: 0.64, width: 0.34, act: .rise, delay: 1.4, writing: "任意請歌"),
            Puppet(art: "", x: 0.75, y: 0.64, width: 0.34, act: .rise, delay: 1.8, writing: "空詠詩過"),
        ]),
        PlayScene(puppets: [
            Puppet(art: "dancer", x: 0.3, y: 0.38, width: 0.56, act: .walk),
            Puppet(art: "laugher", x: 0.72, y: 0.5, width: 0.5, act: .walkLeft, delay: 0.5),
            Puppet(art: "die", x: 0.36, y: 0.65, width: 0.2, act: .fall, delay: 1.4),
        ]),
        PlayScene(puppets: [
            Puppet(art: "die", x: 0.5, y: 0.43, width: 0.62, act: .glow),
            Puppet(art: "star", x: 0.2, y: 0.3, width: 0.05, act: .rise, delay: 0.3),
            Puppet(art: "star", x: 0.8, y: 0.28, width: 0.05, act: .rise, delay: 0.6),
            Puppet(art: "star", x: 0.14, y: 0.5, width: 0.05, act: .rise, delay: 0.9),
            Puppet(art: "star", x: 0.86, y: 0.52, width: 0.05, act: .rise, delay: 0.5),
            Puppet(art: "star", x: 0.3, y: 0.62, width: 0.05, act: .rise, delay: 1.1),
            Puppet(art: "star", x: 0.7, y: 0.64, width: 0.05, act: .rise, delay: 0.8),
        ], isNight: true),
    ], sources: [
        "https://contents.history.go.kr/mobile/hm/view.do?levelId=hm_036_0050",
        "https://www.data.go.kr/data/15165322/fileData.do",
        "https://koreascience.kr/article/JAKO200509409832260.pdf",
    ])

    static let dokkaebi = Book(id: "dokkaebi", cover: .red, emblem: "dokkaebi", scenes: [
        PlayScene(puppets: [
            Puppet(art: "moon", x: 0.74, y: 0.2, width: 0.28, act: .rise),
            Puppet(art: "broom", x: 0.22, y: 0.52, width: 0.34),
            Puppet(art: "dokkaebi", x: 0.66, y: 0.5, width: 0.62, act: .walkLeft, delay: 1.4),
        ], isNight: true),
        PlayScene(puppets: [
            Puppet(art: "traveler", x: 0.27, y: 0.48, width: 0.56, act: .walk),
            Puppet(art: "dokkaebi", x: 0.7, y: 0.46, width: 0.64, act: .walkLeft, delay: 0.3),
        ], isNight: true),
        PlayScene(puppets: [
            Puppet(art: "moon", x: 0.5, y: 0.2, width: 0.3, act: .rise),
            Puppet(art: "flame", x: 0.16, y: 0.36, width: 0.13, act: .walkLeft, delay: 0.2),
            Puppet(art: "flame", x: 0.34, y: 0.42, width: 0.13, act: .walkLeft, delay: 0.6),
            Puppet(art: "flame", x: 0.52, y: 0.35, width: 0.13, act: .walkLeft, delay: 1.0),
            Puppet(art: "flame", x: 0.7, y: 0.43, width: 0.13, act: .walkLeft, delay: 1.4),
            Puppet(art: "flame", x: 0.87, y: 0.37, width: 0.13, act: .walkLeft, delay: 1.8),
            Puppet(art: "rice", x: 0.2, y: 0.6, width: 0.28, act: .rise, delay: 1.6),
            Puppet(art: "rice", x: 0.5, y: 0.6, width: 0.28, act: .rise, delay: 1.9),
            Puppet(art: "rice", x: 0.8, y: 0.6, width: 0.28, act: .rise, delay: 2.2),
        ], isNight: true),
        PlayScene(puppets: [
            Puppet(art: "dokkaebi", x: 0.5, y: 0.42, width: 0.74, act: .glow),
            Puppet(art: "flame", x: 0.16, y: 0.32, width: 0.16, act: .drift),
            Puppet(art: "flame", x: 0.85, y: 0.36, width: 0.16, act: .drift, delay: 0.4),
            Puppet(art: "broom", x: 0.84, y: 0.6, width: 0.22),
        ], isNight: true),
    ], sources: [
        "https://encykorea.aks.ac.kr/Article/E0015531",
        "https://encykorea.aks.ac.kr/Article/E0015527",
        "https://koreascience.kr/article/JAKO201909469054603.pdf",
    ])

    static let tiger = Book(id: "tiger", cover: .yellow, emblem: "tiger", scenes: [
        PlayScene(puppets: [
            Puppet(art: "pine", x: 0.3, y: 0.34, width: 0.7),
            Puppet(art: "magpie", x: 0.66, y: 0.29, width: 0.34, act: .walkLeft, delay: 0.4),
            Puppet(art: "tiger", x: 0.62, y: 0.54, width: 0.6, act: .rise, delay: 1.0),
        ]),
        PlayScene(puppets: [
            Puppet(art: "sun", x: 0.24, y: 0.2, width: 0.22, act: .rise),
            Puppet(art: "magpie", x: 0.66, y: 0.28, width: 0.44, act: .walkLeft, delay: 0.5),
            Puppet(art: "tiger", x: 0.4, y: 0.54, width: 0.68, act: .walk),
        ]),
        PlayScene(puppets: [
            Puppet(art: "tiger", x: 0.5, y: 0.44, width: 0.9, act: .walk),
        ]),
        PlayScene(puppets: [
            Puppet(art: "magpie", x: 0.64, y: 0.31, width: 0.6, act: .walkLeft),
            Puppet(art: "tiger", x: 0.36, y: 0.57, width: 0.48, act: .glow),
        ]),
    ], sources: [
        "https://folkency.nfm.go.kr/topic/detail/6565",
        "https://encykorea.aks.ac.kr/Article/E0048152",
        "https://www.museum.go.kr/site/main/exhiSpecialTheme/view/specialGallery?exhiSpThemId=635461&listType=list&current=present",
    ])

    static let peaks = Book(id: "peaks", cover: .blue, emblem: "peaks", scenes: [
        PlayScene(puppets: [
            Puppet(art: "peaks", x: 0.5, y: 0.37, width: 0.92, act: .rise),
            Puppet(art: "moon", x: 0.2, y: 0.23, width: 0.15, act: .rise, delay: 0.4),
            Puppet(art: "sun", x: 0.8, y: 0.23, width: 0.15, act: .rise, delay: 0.4),
            Puppet(art: "throne", x: 0.5, y: 0.53, width: 0.48, act: .rise, delay: 1.0),
        ]),
        PlayScene(puppets: [
            Puppet(art: "peaks", x: 0.5, y: 0.5, width: 0.92, act: .rise),
            Puppet(art: "sun", x: 0.78, y: 0.23, width: 0.2, act: .rise, delay: 0.6),
            Puppet(art: "moon", x: 0.22, y: 0.23, width: 0.2, act: .rise, delay: 0.9),
            Puppet(art: "pine", x: 0.1, y: 0.56, width: 0.36, act: .rise, delay: 1.2),
            Puppet(art: "pine", x: 0.9, y: 0.56, width: 0.36, act: .rise, delay: 1.2, isMirrored: true),
        ]),
        PlayScene(puppets: [
            Puppet(art: "sun", x: 0.7, y: 0.24, width: 0.24, act: .circle),
            Puppet(art: "moon", x: 0.3, y: 0.24, width: 0.24, act: .circle),
            Puppet(art: "peaks", x: 0.5, y: 0.53, width: 0.8, act: .glow),
        ]),
        PlayScene(puppets: [
            Puppet(art: "peaks", x: 0.5, y: 0.33, width: 0.84, act: .glow),
            Puppet(art: "moon", x: 0.24, y: 0.2, width: 0.13),
            Puppet(art: "sun", x: 0.76, y: 0.2, width: 0.13),
            Puppet(art: "throne", x: 0.6, y: 0.49, width: 0.44),
            Puppet(art: "scholar", x: 0.24, y: 0.6, width: 0.38, act: .walk, delay: 0.5),
        ]),
    ], sources: [
        "https://encykorea.aks.ac.kr/Article/E0047296",
        "https://encykorea.aks.ac.kr/Article/E0076318",
    ])

    static let gold = Book(id: "gold", cover: .green, emblem: "goldbowl", scenes: [
        PlayScene(puppets: [
            Puppet(art: "goldbowl", x: 0.5, y: 0.44, width: 0.78, act: .glow),
        ]),
        PlayScene(puppets: [
            Puppet(art: "lantern", x: 0.2, y: 0.25, width: 0.26, act: .drift),
            Puppet(art: "monk", x: 0.52, y: 0.5, width: 0.78, act: .walkLeft),
        ], isNight: true),
        PlayScene(puppets: [
            Puppet(art: "sutra", x: 0.5, y: 0.5, width: 0.9, act: .rise),
            Puppet(art: "lantern", x: 0.24, y: 0.24, width: 0.28, act: .drift, delay: 0.5),
            Puppet(art: "lantern", x: 0.76, y: 0.24, width: 0.28, act: .drift, delay: 0.8),
        ], isNight: true),
        PlayScene(puppets: [
            Puppet(art: "buddha", x: 0.5, y: 0.42, width: 0.74, act: .rise),
            Puppet(art: "star", x: 0.14, y: 0.24, width: 0.045, act: .glow, delay: 1),
            Puppet(art: "star", x: 0.86, y: 0.22, width: 0.045, act: .glow, delay: 1.3),
            Puppet(art: "star", x: 0.1, y: 0.5, width: 0.045, act: .glow, delay: 1.6),
            Puppet(art: "star", x: 0.9, y: 0.48, width: 0.045, act: .glow, delay: 1.9),
            Puppet(art: "star", x: 0.22, y: 0.64, width: 0.045, act: .glow, delay: 2.2),
            Puppet(art: "star", x: 0.78, y: 0.65, width: 0.045, act: .glow, delay: 2.5),
        ], isNight: true),
    ], sources: [
        "https://khs.go.kr/newsBbz/selectNewsBbzView.do?newsItemId=155705505&sectionId=b_sec_1&mn=NS_01_02",
        "https://encykorea.aks.ac.kr/Article/E0000836",
        "https://heritage.go.kr/heri/mem/selectHaejeDetail.do?s_kdcd=12&s_asno=08870000&s_ctcd=00&s_cnum=0001",
    ])

    static let sounds = Book(id: "sounds", cover: .red, emblem: "chime", scenes: [
        PlayScene(puppets: [
            Puppet(art: "eave", x: 0.32, y: 0.27, width: 0.72),
            Puppet(art: "chime", x: 0.62, y: 0.46, width: 0.36, act: .drift, sound: .chime),
        ], isNight: true),
        PlayScene(puppets: [
            Puppet(art: "chime", x: 0.62, y: 0.32, width: 0.52, act: .drift, sound: .chime),
            Puppet(art: "monk", x: 0.4, y: 0.58, width: 0.52, act: .walkLeft, delay: 0.5),
        ]),
        PlayScene(puppets: [
            Puppet(art: "gong", x: 0.5, y: 0.32, width: 0.5, act: .glow, sound: .jing),
            Puppet(art: "smith", x: 0.25, y: 0.55, width: 0.5, act: .walk),
            Puppet(art: "smith", x: 0.76, y: 0.55, width: 0.5, act: .walkLeft, delay: 0.4, isMirrored: true),
        ]),
        PlayScene(puppets: [
            Puppet(art: "gong", x: 0.5, y: 0.28, width: 0.52, act: .drift, sound: .jing),
            Puppet(art: "soldier", x: 0.2, y: 0.57, width: 0.32, act: .walkLeft, delay: 0.3, isMirrored: true),
            Puppet(art: "soldier", x: 0.5, y: 0.57, width: 0.32, act: .walkLeft, delay: 0.6, isMirrored: true),
            Puppet(art: "soldier", x: 0.8, y: 0.57, width: 0.32, act: .walkLeft, delay: 0.9, isMirrored: true),
        ]),
    ], sources: [
        "https://encykorea.aks.ac.kr/Article/E0060338",
        "https://encykorea.aks.ac.kr/Article/E0055085",
        "https://www.koreatimes.co.kr/amp/lifestyle/others/20100708/wooden-fish-gongs-and-wind-chimes-symbols-of-buddhist-cultivation",
    ])

    static let shadow = Book(id: "shadow", cover: .yellow, emblem: "manseok", scenes: [
        PlayScene(puppets: [
            Puppet(art: "lantern", x: 0.22, y: 0.3, width: 0.3, act: .rise),
            Puppet(art: "lantern", x: 0.54, y: 0.23, width: 0.34, act: .rise, delay: 0.3),
            Puppet(art: "lantern", x: 0.82, y: 0.33, width: 0.28, act: .rise, delay: 0.6),
            Puppet(art: "lantern", x: 0.36, y: 0.5, width: 0.32, act: .rise, delay: 0.9),
            Puppet(art: "lantern", x: 0.7, y: 0.53, width: 0.34, act: .rise, delay: 1.2),
        ], isNight: true),
        PlayScene(puppets: [
            Puppet(art: "manseok", x: 0.5, y: 0.47, width: 0.52),
            Puppet(art: "dragon", x: 0.34, y: 0.26, width: 0.6, act: .walk, delay: 0.3),
            Puppet(art: "carp", x: 0.78, y: 0.57, width: 0.36, act: .walkLeft, delay: 0.6),
            Puppet(art: "lantern", x: 0.72, y: 0.36, width: 0.17, act: .drift, delay: 1.0),
        ]),
        PlayScene(puppets: [
            Puppet(art: "deer", x: 0.27, y: 0.45, width: 0.5, act: .walk),
            Puppet(art: "deer", x: 0.74, y: 0.45, width: 0.5, act: .walkLeft, delay: 0.2, isMirrored: true),
        ]),
        PlayScene(puppets: [
            Puppet(art: "sun", x: 0.78, y: 0.2, width: 0.2, act: .rise),
            Puppet(art: "moon", x: 0.22, y: 0.22, width: 0.18, act: .rise, delay: 0.4),
            Puppet(art: "pine", x: 0.32, y: 0.5, width: 0.6, act: .rise, delay: 0.8),
            Puppet(art: "crane", x: 0.68, y: 0.4, width: 0.46, act: .walkLeft, delay: 1.2),
            Puppet(art: "deer", x: 0.72, y: 0.61, width: 0.34, act: .walkLeft, delay: 1.6, isMirrored: true),
        ]),
    ], sources: [
        "https://koreascience.kr/article/JAKO200271663777263.pdf",
        "https://encykorea.aks.ac.kr/Article/E0017622",
        "https://www.earticle.net/Article/A214150",
    ])
}

/// Stars in exact places, which no painting could be trusted with.
private enum Stars {
    private static func star(_ x: Double, _ y: Double, width: Double = 0.045, delay: Double) -> Puppet {
        Puppet(art: "star", x: x, y: y, width: width, act: .glow, delay: delay)
    }
    /// The stage is this many times as high as wide, about.
    private static let height = 2.1

    /// The game's own board, lighting up star by star. The pole star is larger.
    static let board: [Puppet] = Station.all.map { station in
        let point = BoardLayout.positions[station]!, isPole = station == 22
        let x = 0.5 + (Double(point.x) - 0.5) * 0.62, y = 0.32 + (Double(point.y) - 0.5) * 0.62 / height
        return star(x, y, width: isPole ? 0.10 : 0.045, delay: isPole ? 0.2 : 0.5 + Double(station.number) * 0.06)
    }

    /// A ring of twenty and a cross of nine, the way boards were cut into rock.
    static let carved: [Puppet] = {
        let ring: [(Double, Double)] = (0..<20).map { i in (cos(Double(i) * .pi / 10), sin(Double(i) * .pi / 10)) }
        let arms: [(Double, Double)] = [(1.0, 0.0), (-1, 0), (0, 1), (0, -1)].flatMap { (x: Double, y: Double) -> [(Double, Double)] in [(x / 3, y / 3), (x * 2 / 3, y * 2 / 3)] }
        return (ring + [(0, 0)] + arms).enumerated().map { i, point in star(0.5 + point.0 * 0.23, 0.43 + point.1 * 0.23 / height, width: 0.032, delay: 0.4 + Double(i) * 0.07) }
    }()

    /// The Big Dipper on four sides of the pole star, as it stands in the four seasons.
    static let dippers: [Puppet] = {
        var all = [star(0.5, 0.40, width: 0.12, delay: 0)]
        for season in 0..<4 {
            let angle = Double(season) * .pi / 2
            for (i, point) in BigDipper.unit.enumerated() {
                // Beside the pole star, then turned around it.
                let x = Double(point.x) * 0.22, y = 0.32 + Double(point.y) * 0.22
                let turnedX = x * cos(angle) - y * sin(angle), turnedY = x * sin(angle) + y * cos(angle)
                all.append(star(0.5 + turnedX, 0.40 + turnedY / height, width: 0.04, delay: 0.5 + Double(season) * 0.8 + Double(i) * 0.08))
            }
        }
        return all
    }()

    /// Sixty-four small lights, one of them brighter.
    static let windows: [Puppet] = (0..<64).map { i in
        let column = Double(i % 8) - 3.5, row = Double(i / 8) - 3.5, isChosen = i == 27
        return star(0.5 + column * 0.10, 0.42 + row * 0.115 / height, width: isChosen ? 0.10 : 0.05, delay: isChosen ? 2.6 : Double(i) * 0.03)
    }
}

/// A row of small lights.
private func lights(_ count: Int, y: Double, delay: Double) -> [Puppet] {
    (0..<count).map { Puppet(art: "star", x: 0.5 + (Double($0) - Double(count - 1) / 2) * 0.13, y: y, width: 0.08, act: .glow, delay: delay + Double($0) * 0.15) }
}
