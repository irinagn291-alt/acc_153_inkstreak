import Foundation

struct InkStreakAddBookUseCase: Sendable {
    private let repository: InkStreakBookRepositoryProtocol
    private let api: InkStreakOpenLibraryAPIProtocol

    init(repository: InkStreakBookRepositoryProtocol, api: InkStreakOpenLibraryAPIProtocol) {
        self.repository = repository
        self.api = api
    }

    func execute(isbn: String) async throws -> InkStreakBook {
        let normalized = isbn.uppercased().filter { $0.isNumber || $0 == "X" }
        let metadata = try await api.fetchBook(isbn: normalized)
        return try await save(metadata: metadata, isbn: normalized)
    }

    func execute(recommendation: InkStreakBookRecommendation) async throws -> InkStreakBook {
        let candidates = recommendation.isbnCandidates.isEmpty
            ? (recommendation.isbn.map { [$0] } ?? [])
            : recommendation.isbnCandidates
        guard !candidates.isEmpty else { throw InkStreakOpenLibraryError.notFound }
        var lastError: Error = InkStreakOpenLibraryError.notFound
        for isbn in candidates {
            do { return try await execute(isbn: isbn) }
            catch { lastError = error }
        }
        throw lastError
    }

    private func save(metadata: InkStreakOpenLibraryBook, isbn: String) async throws -> InkStreakBook {
        try await repository.archiveAllActive(except: nil)
        let genre = metadata.subjects?.first ?? "General"
        let book = InkStreakBook(
            id: UUID(),
            isbn: isbn,
            title: metadata.title ?? "Untitled Volume",
            author: metadata.authors?.first ?? "Unknown Author",
            coverURL: api.bestCoverURL(isbn: isbn, coverId: metadata.coverId),
            genre: genre,
            totalPages: metadata.numberOfPages ?? 280,
            currentPage: 0,
            dateAdded: Date(),
            isActive: true,
            flavorMeta: "Flow \(Calendar.current.component(.month, from: Date()))",
            archivedAt: nil
        )
        try await repository.save(book)
        try await repository.setActive(book.id)
        return book
    }
}

struct ArchiveActiveBookUseCase: Sendable {
    private let repository: InkStreakBookRepositoryProtocol

    init(repository: InkStreakBookRepositoryProtocol) {
        self.repository = repository
    }

    func execute(keeping bookId: UUID?) async throws {
        try await repository.archiveAllActive(except: bookId)
    }
}

struct ComputeViscosityUseCase: Sendable {
    func execute(sessions: [InkStreakReadingSession], ritual: ReadingRitual?) -> ViscositySnapshot {
        let calendar = Calendar.current
        let days = Set(sessions.map { calendar.startOfDay(for: $0.date) }).sorted()
        var missed = 0
        if let last = days.last {
            var cursor = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: Date()))!
            while cursor > last {
                missed += 1
                cursor = calendar.date(byAdding: .day, value: -1, to: cursor)!
                if missed > 14 { break }
            }
        } else {
            missed = 3
        }
        let base = max(12, 100 - missed * 18)
        return ViscositySnapshot(value: base, missedDays: missed, activeRitualName: ritual?.name ?? "Morning ink")
    }
}

struct StartFocusSessionUseCase: Sendable {
    private let repository: InkStreakBookRepositoryProtocol

    init(repository: InkStreakBookRepositoryProtocol) {
        self.repository = repository
    }

    func execute(bookId: UUID) async throws -> FocusSession {
        let session = FocusSession(id: UUID(), bookId: bookId, startedAt: Date(), endedAt: nil, pagesLogged: 0, rhythmAccuracy: 0)
        try await repository.saveFocus(session)
        return session
    }
}

struct CompleteFocusSessionUseCase: Sendable {
    private let repository: InkStreakBookRepositoryProtocol
    private let logPages: InkStreakLogPagesUseCase

    init(repository: InkStreakBookRepositoryProtocol, logPages: InkStreakLogPagesUseCase) {
        self.repository = repository
        self.logPages = logPages
    }

    func execute(session: FocusSession, accuracy: Double, basePages: Int) async throws -> FocusSession {
        let awarded = max(1, Int(Double(basePages) * max(0.4, min(accuracy, 1.4))))
        var finished = session
        finished.endedAt = Date()
        finished.pagesLogged = awarded
        finished.rhythmAccuracy = accuracy
        try await repository.saveFocus(finished)
        try await logPages.execute(bookId: session.bookId, pages: awarded)
        return finished
    }
}

struct AddReflectionUseCase: Sendable {
    private let repository: InkStreakBookRepositoryProtocol

    init(repository: InkStreakBookRepositoryProtocol) {
        self.repository = repository
    }

    func execute(bookId: UUID, text: String, mood: ReflectionMood) async throws -> Reflection {
        let item = Reflection(id: UUID(), bookId: bookId, text: text, createdAt: Date(), mood: mood)
        try await repository.saveReflection(item)
        return item
    }
}
