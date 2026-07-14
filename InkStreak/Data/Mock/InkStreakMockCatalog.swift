import Foundation

enum InkStreakMockCatalog {
    private static func cover(_ isbn: String) -> URL? {
        URL(string: "https://covers.openlibrary.org/b/isbn/\(isbn)-L.jpg")
    }

    static let walden = InkStreakBook(
        id: UUID(uuidString: "B0000001-0000-0000-0000-000000000001")!,
        isbn: "9780486284958", title: "Walden", author: "Henry David Thoreau",
        coverURL: cover("9780486284958"), genre: "Philosophy", totalPages: 352, currentPage: 198,
        dateAdded: daysAgo(21), isActive: true, flavorMeta: "Sumi Ink · Batch 07", archivedAt: nil
    )
    static let oldMan = InkStreakBook(
        id: UUID(uuidString: "B0000002-0000-0000-0000-000000000002")!,
        isbn: "9780684801223", title: "The Old Man and the Sea", author: "Ernest Hemingway",
        coverURL: cover("9780684801223"), genre: "Classic", totalPages: 127, currentPage: 127,
        dateAdded: daysAgo(45), isActive: false, flavorMeta: "Indigo · Batch 03", archivedAt: daysAgo(20)
    )
    static let murakami = InkStreakBook(
        id: UUID(uuidString: "B0000003-0000-0000-0000-000000000003")!,
        isbn: "9780307278734", title: "Kafka on the Shore", author: "Haruki Murakami",
        coverURL: cover("9780307278734"), genre: "Magical Realism", totalPages: 505, currentPage: 89,
        dateAdded: daysAgo(5), isActive: false, flavorMeta: "Sienna · Batch 11", archivedAt: daysAgo(4)
    )
    static let leaves = InkStreakBook(
        id: UUID(uuidString: "B0000004-0000-0000-0000-000000000004")!,
        isbn: "9780140421996", title: "Leaves of Grass", author: "Walt Whitman",
        coverURL: cover("9780140421996"), genre: "Poetry", totalPages: 145, currentPage: 145,
        dateAdded: daysAgo(60), isActive: false, flavorMeta: "Sepia · Batch 01", archivedAt: daysAgo(50)
    )
    static let gatsby = InkStreakBook(
        id: UUID(uuidString: "B0000005-0000-0000-0000-000000000005")!,
        isbn: "9780743273565", title: "The Great Gatsby", author: "F. Scott Fitzgerald",
        coverURL: cover("9780743273565"), genre: "Classic", totalPages: 180, currentPage: 180,
        dateAdded: daysAgo(38), isActive: false, flavorMeta: "Gold Leaf · Batch 05", archivedAt: daysAgo(28)
    )
    static let meditations = InkStreakBook(
        id: UUID(uuidString: "B0000006-0000-0000-0000-000000000006")!,
        isbn: "9780140449334", title: "Meditations", author: "Marcus Aurelius",
        coverURL: cover("9780140449334"), genre: "Philosophy", totalPages: 254, currentPage: 254,
        dateAdded: daysAgo(70), isActive: false, flavorMeta: "Charcoal · Batch 02", archivedAt: daysAgo(55)
    )
    static let duneMessiah = InkStreakBook(
        id: UUID(uuidString: "B0000007-0000-0000-0000-000000000007")!,
        isbn: "9780441172696", title: "Dune Messiah", author: "Frank Herbert",
        coverURL: cover("9780441172696"), genre: "Science Fiction", totalPages: 256, currentPage: 40,
        dateAdded: daysAgo(12), isActive: false, flavorMeta: "Ochre · Batch 09", archivedAt: daysAgo(10)
    )

    static let books = [walden, oldMan, murakami, leaves, gatsby, meditations, duneMessiah]

    static let ritual = ReadingRitual(
        id: UUID(uuidString: "C0000001-0000-0000-0000-000000000001")!,
        name: "Morning ink", preferredHour: 7, minPages: 10, isActive: true
    )

    static let stats = InkStreakReadingStats(
        currentStreak: 14, bestStreak: 21, totalPages: 1240, pagesThisWeek: 148,
        averagePagesPerSession: 19.2, consistencyScore: 92,
        dailyPages: mockDaily(base: 16)
    )

    static func sessions() -> [InkStreakReadingSession] {
        let cal = Calendar.current
        var list: [InkStreakReadingSession] = []
        let pairs: [(InkStreakBook, Int, String)] = [
            (walden, 18, "Morning flow"), (walden, 22, "Deep breath"), (walden, 15, "Evening drop"),
            (oldMan, 20, "Sea mist"), (gatsby, 24, "Gold hour"), (leaves, 12, "Whitman stroke"),
            (meditations, 16, "Stoic drip"), (murakami, 19, "Kafka current")
        ]
        for (i, pair) in pairs.enumerated() {
            list.append(InkStreakReadingSession(
                id: UUID(), bookId: pair.0.id,
                date: cal.date(byAdding: .day, value: -(i + 1), to: Date())!,
                pagesRead: pair.1, duration: TimeInterval(pair.1 * 70), flavorMeta: pair.2
            ))
        }
        return list
    }

    private static func daysAgo(_ n: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -n, to: Date()) ?? Date()
    }

    private static func mockDaily(base: Int) -> [Date: Int] {
        let cal = Calendar.current
        var r: [Date: Int] = [:]
        for i in 0..<42 {
            if let d = cal.date(byAdding: .day, value: -i, to: Date()) {
                r[cal.startOfDay(for: d)] = base + (i % 7) * 2
            }
        }
        return r
    }
}
