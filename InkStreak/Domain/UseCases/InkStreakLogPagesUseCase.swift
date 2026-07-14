import Foundation

struct InkStreakLogPagesUseCase: Sendable {
    private let repository: InkStreakBookRepositoryProtocol

    init(repository: InkStreakBookRepositoryProtocol) {
        self.repository = repository
    }

    func execute(bookId: UUID, pages: Int, date: Date = Date()) async throws {
        guard pages > 0 else { return }
        guard let book = try await repository.fetch(by: bookId) else { return }
        let newPage = min(book.currentPage + pages, book.totalPages)
        try await repository.updateProgress(bookId: bookId, currentPage: newPage)
        let session = InkStreakReadingSession(
            id: UUID(),
            bookId: bookId,
            date: date,
            pagesRead: pages,
            duration: 0,
            flavorMeta: "+\(pages) drops"
        )
        try await repository.logSession(session)
    }
}
