import Foundation

final class MockInkStreakRepository: InkStreakBookRepositoryProtocol, @unchecked Sendable {
    var books: [InkStreakBook] = []
    var sessions: [InkStreakReadingSession] = []
    var rituals: [ReadingRitual] = []
    var focus: [FocusSession] = []
    var reflections: [Reflection] = []

    func fetchAll() async throws -> [InkStreakBook] { books }
    func fetchActive() async throws -> InkStreakBook? { books.first(where: \.isActive) }
    func fetch(by id: UUID) async throws -> InkStreakBook? { books.first { $0.id == id } }
    func save(_ book: InkStreakBook) async throws { books.append(book) }
    func setActive(_ bookId: UUID) async throws { try await archiveAllActive(except: bookId) }
    func archiveAllActive(except bookId: UUID?) async throws {
        let now = Date()
        books = books.map { book in
            var copy = book
            if copy.id == bookId {
                copy.isActive = true
                copy.archivedAt = nil
            } else if copy.isActive {
                copy.isActive = false
                copy.archivedAt = now
            }
            return copy
        }
    }
    func updateProgress(bookId: UUID, currentPage: Int) async throws {
        guard let index = books.firstIndex(where: { $0.id == bookId }) else { return }
        books[index].currentPage = currentPage
    }
    func logSession(_ session: InkStreakReadingSession) async throws { sessions.append(session) }
    func fetchSessions(for bookId: UUID?) async throws -> [InkStreakReadingSession] {
        guard let bookId else { return sessions }
        return sessions.filter { $0.bookId == bookId }
    }
    func fetchSessions(from start: Date, to end: Date) async throws -> [InkStreakReadingSession] {
        sessions.filter { $0.date >= start && $0.date <= end }
    }
    func saveRitual(_ ritual: ReadingRitual) async throws { rituals.append(ritual) }
    func fetchRituals() async throws -> [ReadingRitual] { rituals }
    func saveFocus(_ session: FocusSession) async throws { focus.append(session) }
    func fetchFocusSessions(for bookId: UUID?) async throws -> [FocusSession] {
        guard let bookId else { return focus }
        return focus.filter { $0.bookId == bookId }
    }
    func saveReflection(_ reflection: Reflection) async throws { reflections.append(reflection) }
    func fetchReflections(for bookId: UUID?) async throws -> [Reflection] {
        guard let bookId else { return reflections }
        return reflections.filter { $0.bookId == bookId }
    }
}

enum ArchiveActiveBookUseCaseTests {
    static func run() async throws {
        let repo = MockInkStreakRepository()
        let a = InkStreakBook(id: UUID(), isbn: "1", title: "A", author: "A", coverURL: nil, genre: "Poetry", totalPages: 100, currentPage: 10, dateAdded: Date(), isActive: true, flavorMeta: "x", archivedAt: nil)
        let b = InkStreakBook(id: UUID(), isbn: "2", title: "B", author: "B", coverURL: nil, genre: "Poetry", totalPages: 100, currentPage: 0, dateAdded: Date(), isActive: false, flavorMeta: "y", archivedAt: nil)
        repo.books = [a, b]
        try await ArchiveActiveBookUseCase(repository: repo).execute(keeping: b.id)
        precondition(repo.books.first(where: { $0.id == b.id })?.isActive == true)
        precondition(repo.books.first(where: { $0.id == a.id })?.isActive == false)
        precondition(repo.books.first(where: { $0.id == a.id })?.archivedAt != nil)
    }
}

enum ComputeViscosityUseCaseTests {
    static func run() {
        let useCase = ComputeViscosityUseCase()
        let old = InkStreakReadingSession(id: UUID(), bookId: UUID(), date: Date().addingTimeInterval(-86_400 * 3), pagesRead: 10, duration: 1, flavorMeta: "")
        let snap = useCase.execute(sessions: [old], ritual: ReadingRitual(id: UUID(), name: "Dawn", preferredHour: 6, minPages: 8, isActive: true))
        precondition(snap.missedDays >= 2)
        precondition(snap.value < 100)
        precondition(snap.activeRitualName == "Dawn")
    }
}
