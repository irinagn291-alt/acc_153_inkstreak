import Foundation

struct InkStreakFetchBookRecommendationsUseCase: Sendable {
    private let repository: InkStreakBookRepositoryProtocol
    private let api: InkStreakOpenLibraryAPIProtocol

    init(repository: InkStreakBookRepositoryProtocol, api: InkStreakOpenLibraryAPIProtocol) {
        self.repository = repository
        self.api = api
    }

    func execute() async -> InkStreakRecommendationFeed {
        let books = (try? await repository.fetchAll()) ?? []
        let existing = Set(books.map(\.isbn))
        let curatedSubject = subjectForGenre(mostCommonGenre(in: books))

        async let curated = load(subjects: [curatedSubject], limit: 6, excluding: existing)
        async let discover = load(subjects: InkStreakMetadata.recommendationSubjects, limit: 10, excluding: existing)
        return InkStreakRecommendationFeed(curated: await curated, discover: await discover)
    }

    private func load(subjects: [String], limit: Int, excluding: Set<String>) async -> [InkStreakBookRecommendation] {
        guard let items = try? await api.fetchRecommendations(subjects: subjects, limit: limit) else { return [] }
        return items.filter { rec in
            let candidates = rec.isbnCandidates.isEmpty ? (rec.isbn.map { [$0] } ?? []) : rec.isbnCandidates
            return candidates.contains { isbn in
                let normalized = isbn.filter(\.isNumber)
                return !normalized.isEmpty && !excluding.contains(normalized)
            }
        }
    }

    private func mostCommonGenre(in books: [InkStreakBook]) -> String? {
        var counts: [String: Int] = [:]
        books.forEach { counts[$0.genre, default: 0] += 1 }
        return counts.max(by: { $0.value < $1.value })?.key
    }

    private func subjectForGenre(_ genre: String?) -> String {
        guard let genre, !genre.isEmpty else { return InkStreakMetadata.recommendationSubjects[0] }
        return genre.lowercased().replacingOccurrences(of: " ", with: "_")
    }
}
