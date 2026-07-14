import Foundation

struct InkStreakSeedDataUseCase: Sendable {
    private let repository: InkStreakBookRepositoryProtocol

    init(repository: InkStreakBookRepositoryProtocol) {
        self.repository = repository
    }

    func executeIfNeeded() async {
        let existing = (try? await repository.fetchAll()) ?? []

        if existing.isEmpty {
            for book in InkStreakMockCatalog.books {
                try? await repository.save(book)
            }
            for session in InkStreakMockCatalog.sessions() {
                try? await repository.logSession(session)
            }
            try? await repository.saveRitual(InkStreakMockCatalog.ritual)
            UserDefaults.standard.set(true, forKey: InkStreakMetadata.seedKey)
            return
        }

        let ids = Set(existing.map(\.id))
        for book in InkStreakMockCatalog.books where !ids.contains(book.id) {
            try? await repository.save(book)
        }
        UserDefaults.standard.set(true, forKey: InkStreakMetadata.seedKey)
    }
}
