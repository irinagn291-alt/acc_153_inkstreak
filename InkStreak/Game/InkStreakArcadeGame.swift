import Foundation

enum InkStreakArcadeGame: String, CaseIterable, Identifiable {
    case inkDrop
    case coverPuzzle

    var id: String { rawValue }

    var title: String {
        switch self {
        case .inkDrop: "Ink Drop"
        case .coverPuzzle: "Cover Fragments"
        }
    }

    var subtitle: String {
        switch self {
        case .inkDrop: "Rhythm tap — log pages in 60s"
        case .coverPuzzle: "Slide tiles — restore the cover"
        }
    }

    var icon: String {
        switch self {
        case .inkDrop: "drop.fill"
        case .coverPuzzle: "square.grid.3x3.fill"
        }
    }
}

struct InkStreakArcadeSession: Identifiable {
    let game: InkStreakArcadeGame
    let book: InkStreakBook

    var id: String { "\(game.rawValue)-\(book.id.uuidString)" }
}
