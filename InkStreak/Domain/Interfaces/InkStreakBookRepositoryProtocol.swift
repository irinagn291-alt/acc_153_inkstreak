import Foundation

protocol InkStreakBookRepositoryProtocol: Sendable {
    func fetchAll() async throws -> [InkStreakBook]
    func fetchActive() async throws -> InkStreakBook?
    func fetch(by id: UUID) async throws -> InkStreakBook?
    func save(_ book: InkStreakBook) async throws
    func setActive(_ bookId: UUID) async throws
    func archiveAllActive(except bookId: UUID?) async throws
    func updateProgress(bookId: UUID, currentPage: Int) async throws
    func logSession(_ session: InkStreakReadingSession) async throws
    func fetchSessions(for bookId: UUID?) async throws -> [InkStreakReadingSession]
    func fetchSessions(from start: Date, to end: Date) async throws -> [InkStreakReadingSession]
    func saveRitual(_ ritual: ReadingRitual) async throws
    func fetchRituals() async throws -> [ReadingRitual]
    func saveFocus(_ session: FocusSession) async throws
    func fetchFocusSessions(for bookId: UUID?) async throws -> [FocusSession]
    func saveReflection(_ reflection: Reflection) async throws
    func fetchReflections(for bookId: UUID?) async throws -> [Reflection]
}

protocol InkStreakOpenLibraryAPIProtocol: Sendable {
    func fetchBook(isbn: String) async throws -> InkStreakOpenLibraryBook
    func fetchBook(isbns: [String]) async throws -> InkStreakOpenLibraryBook
    func fetchRecommendations(subjects: [String], limit: Int) async throws -> [InkStreakBookRecommendation]
    func searchBooks(query: String, limit: Int) async throws -> [InkStreakBookRecommendation]
    func coverURL(for isbn: String) -> URL
    func bestCoverURL(isbn: String, coverId: Int?) -> URL
    func coverURLs(isbn: String?, coverId: Int?, isbnCandidates: [String]) -> [URL]
    func sourceURL(isbn: String, workKey: String?) -> URL
}
