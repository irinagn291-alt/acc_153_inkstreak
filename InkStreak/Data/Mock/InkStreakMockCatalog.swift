import Foundation

enum InkStreakMockCatalog {
    static let walden = InkStreakBook(
        id: UUID(uuidString: "B0000001-0000-0000-0000-000000000001")!,
        isbn: "9780486284958", title: "Walden", author: "Henry David Thoreau",
        coverURL: URL(string: "https://covers.openlibrary.org/b/isbn/9780486284958-L.jpg"),
        genre: "Philosophy", totalPages: 352, currentPage: 198, dateAdded: daysAgo(21), isActive: true,
        flavorMeta: "Sumi Ink · Batch 07", archivedAt: nil
    )
    static let oldMan = InkStreakBook(
        id: UUID(uuidString: "B0000002-0000-0000-0000-000000000002")!,
        isbn: "9780684801223", title: "The Old Man and the Sea", author: "Ernest Hemingway",
        coverURL: URL(string: "https://covers.openlibrary.org/b/isbn/9780684801223-L.jpg"),
        genre: "Classic", totalPages: 127, currentPage: 127, dateAdded: daysAgo(45), isActive: false,
        flavorMeta: "Indigo · Batch 03", archivedAt: daysAgo(20)
    )
    static let murakami = InkStreakBook(
        id: UUID(uuidString: "B0000003-0000-0000-0000-000000000003")!,
        isbn: "9780307278734", title: "Kafka on the Shore", author: "Haruki Murakami",
        coverURL: URL(string: "https://covers.openlibrary.org/b/isbn/9780307278734-L.jpg"),
        genre: "Magical Realism", totalPages: 505, currentPage: 89, dateAdded: daysAgo(5), isActive: false,
        flavorMeta: "Sienna · Batch 11", archivedAt: daysAgo(4)
    )
    static let books = [walden, oldMan, murakami]

    static let ritual = ReadingRitual(
        id: UUID(uuidString: "C0000001-0000-0000-0000-000000000001")!,
        name: "Morning ink",
        preferredHour: 7,
        minPages: 10,
        isActive: true
    )

    static let stats = InkStreakReadingStats(
        currentStreak: 14, bestStreak: 21, totalPages: 890, pagesThisWeek: 112,
        averagePagesPerSession: 18.5, consistencyScore: 92,
        dailyPages: mockDaily(base: 16)
    )

    static func sessions() -> [InkStreakReadingSession] {
        let cal = Calendar.current
        return [
            InkStreakReadingSession(id: UUID(), bookId: walden.id, date: cal.date(byAdding: .day, value: -1, to: Date())!, pagesRead: 18, duration: 1200, flavorMeta: "Morning flow"),
            InkStreakReadingSession(id: UUID(), bookId: walden.id, date: cal.date(byAdding: .day, value: -2, to: Date())!, pagesRead: 22, duration: 1500, flavorMeta: "Deep breath"),
            InkStreakReadingSession(id: UUID(), bookId: walden.id, date: cal.date(byAdding: .day, value: -3, to: Date())!, pagesRead: 15, duration: 900, flavorMeta: "Evening drop"),
        ]
    }

    private static func daysAgo(_ n: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -n, to: Date()) ?? Date()
    }

    private static func mockDaily(base: Int) -> [Date: Int] {
        let cal = Calendar.current
        var r: [Date: Int] = [:]
        for i in 0..<30 {
            if let d = cal.date(byAdding: .day, value: -i, to: Date()) {
                r[cal.startOfDay(for: d)] = base + (i % 7) * 2
            }
        }
        return r
    }
}
