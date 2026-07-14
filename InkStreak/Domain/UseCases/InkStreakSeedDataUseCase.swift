import Foundation

struct InkStreakSeedDataUseCase: Sendable {
    private let repository: InkStreakBookRepositoryProtocol

    init(repository: InkStreakBookRepositoryProtocol) {
        self.repository = repository
    }

    func executeIfNeeded() async {
        guard !UserDefaults.standard.bool(forKey: InkStreakMetadata.seedKey) else { return }
        guard ((try? await repository.fetchAll()) ?? []).isEmpty else {
            UserDefaults.standard.set(true, forKey: InkStreakMetadata.seedKey)
            return
        }
        for book in InkStreakMockCatalog.books {
            try? await repository.save(book)
        }
        for session in InkStreakMockCatalog.sessions() {
            try? await repository.logSession(session)
        }
        try? await repository.saveRitual(InkStreakMockCatalog.ritual)
        UserDefaults.standard.set(true, forKey: InkStreakMetadata.seedKey)
    }
}
