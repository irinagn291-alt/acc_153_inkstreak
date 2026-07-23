import Foundation

enum InkStreakMetadata {
    static let name = "Ink Streak"
    static let tagline = "One book. One ritual. Keep the ink flowing."
    static let version = "2.0.0-flow"
    static let seedKey = "com.inkstreak.didSeed.v5"
    static let cameraPrompt = "Dip the pen — scan an ISBN to begin a new flow"
    static let practitioner = "Flow Keeper"
    static let unit = "drops"
    static let recommendationSubjects = ["classics", "poetry", "philosophy"]
    static let curatedTitle = "Quiet Companions"
    static let discoverTitle = "Open Library Currents"
    static let websiteHost = "inkrite-viscosity.pro"
    static var privacyPolicyURL: URL { URL(string: "https://\(websiteHost)/privacy-policy")! }
    static var contactUsURL: URL { URL(string: "https://\(websiteHost)/contact-us")! }
}

struct InkStreakBook: Identifiable, Equatable, Sendable {
    let id: UUID
    let isbn: String
    var title: String
    var author: String
    var coverURL: URL?
    var genre: String
    var totalPages: Int
    var currentPage: Int
    let dateAdded: Date
    var isActive: Bool
    var flavorMeta: String
    var archivedAt: Date?

    var progress: Double {
        guard totalPages > 0 else { return 0 }
        return min(Double(currentPage) / Double(totalPages), 1.0)
    }

    var inkBatch: String { flavorMeta.isEmpty ? "Current Flow" : flavorMeta }
    var flowDepth: Double { progress * 100 }
}

struct InkStreakReadingSession: Identifiable, Equatable, Sendable {
    let id: UUID
    let bookId: UUID
    let date: Date
    var pagesRead: Int
    var duration: TimeInterval
    var flavorMeta: String
}

struct InkStreakReadingStats: Sendable {
    var currentStreak: Int
    var bestStreak: Int
    var totalPages: Int
    var pagesThisWeek: Int
    var averagePagesPerSession: Double
    var consistencyScore: Int
    var dailyPages: [Date: Int]
}

enum ReflectionMood: String, Sendable, CaseIterable {
    case calm, deep, scattered
}

struct ReadingRitual: Identifiable, Equatable, Sendable {
    let id: UUID
    var name: String
    var preferredHour: Int
    var minPages: Int
    var isActive: Bool
}

struct FocusSession: Identifiable, Equatable, Sendable {
    let id: UUID
    let bookId: UUID
    var startedAt: Date
    var endedAt: Date?
    var pagesLogged: Int
    var rhythmAccuracy: Double
}

struct Reflection: Identifiable, Equatable, Sendable {
    let id: UUID
    let bookId: UUID
    var text: String
    var createdAt: Date
    var mood: ReflectionMood
}

struct StreakRecovery: Identifiable, Equatable, Sendable {
    let id: UUID
    var brokenOn: Date
    var recoveredOn: Date?
    var costPages: Int
}

struct ViscositySnapshot: Sendable {
    var value: Int
    var missedDays: Int
    var activeRitualName: String
}

struct InkStreakOpenLibraryBook: Decodable, Sendable {
    let title: String?
    let authors: [String]?
    let numberOfPages: Int?
    let subjects: [String]?
    let workKey: String?
    let editionKey: String?
    let coverId: Int?

    enum CodingKeys: String, CodingKey {
        case title, authors, subjects
        case numberOfPages = "number_of_pages"
        case workKey, editionKey, coverId
    }
}

struct InkStreakBookRecommendation: Identifiable, Equatable, Sendable {
    let id: String
    let isbn: String?
    let isbnCandidates: [String]
    let workKey: String?
    let coverId: Int?
    let coverURLs: [URL]
    let title: String
    let author: String
    let subject: String
    let publishYear: Int?

    var coverURL: URL? { coverURLs.first }
}

struct InkStreakRecommendationFeed: Sendable {
    var curated: [InkStreakBookRecommendation]
    var discover: [InkStreakBookRecommendation]
}
