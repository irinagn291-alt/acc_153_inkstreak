import CoreData

final class InkStreakBookRepository: InkStreakBookRepositoryProtocol, @unchecked Sendable {
    private let container: NSPersistentContainer

    init(container: NSPersistentContainer) {
        self.container = container
    }

    private var context: NSManagedObjectContext { container.viewContext }

    func fetchAll() async throws -> [InkStreakBook] {
        try await perform {
            let request = NSFetchRequest<InkStreakBookEntity>(entityName: "InkStreakBookEntity")
            request.sortDescriptors = [NSSortDescriptor(key: "dateAdded", ascending: false)]
            return try self.context.fetch(request).compactMap { $0.toDomain() }
        }
    }

    func fetchActive() async throws -> InkStreakBook? {
        try await perform {
            let request = NSFetchRequest<InkStreakBookEntity>(entityName: "InkStreakBookEntity")
            request.predicate = NSPredicate(format: "isActive == YES")
            request.fetchLimit = 1
            return try self.context.fetch(request).first?.toDomain()
        }
    }

    func fetch(by id: UUID) async throws -> InkStreakBook? {
        try await perform {
            let request = NSFetchRequest<InkStreakBookEntity>(entityName: "InkStreakBookEntity")
            request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
            return try self.context.fetch(request).first?.toDomain()
        }
    }

    func save(_ book: InkStreakBook) async throws {
        try await perform {
            let entity = InkStreakBookEntity(context: self.context)
            entity.id = book.id
            entity.isbn = book.isbn
            entity.title = book.title
            entity.author = book.author
            entity.coverURLString = book.coverURL?.absoluteString
            entity.genre = book.genre
            entity.totalPages = Int32(book.totalPages)
            entity.currentPage = Int32(book.currentPage)
            entity.dateAdded = book.dateAdded
            entity.isActive = book.isActive
            entity.flavorMeta = book.flavorMeta
            entity.archivedAt = book.archivedAt
            try self.context.save()
        }
    }

    func setActive(_ bookId: UUID) async throws {
        try await archiveAllActive(except: bookId)
    }

    func archiveAllActive(except bookId: UUID?) async throws {
        try await perform {
            let all = NSFetchRequest<InkStreakBookEntity>(entityName: "InkStreakBookEntity")
            let books = try self.context.fetch(all)
            let now = Date()
            for book in books {
                if book.id == bookId {
                    book.isActive = true
                    book.archivedAt = nil
                } else if book.isActive {
                    book.isActive = false
                    book.archivedAt = now
                }
            }
            try self.context.save()
        }
    }

    func updateProgress(bookId: UUID, currentPage: Int) async throws {
        try await perform {
            let request = NSFetchRequest<InkStreakBookEntity>(entityName: "InkStreakBookEntity")
            request.predicate = NSPredicate(format: "id == %@", bookId as CVarArg)
            guard let entity = try self.context.fetch(request).first else { return }
            entity.currentPage = Int32(currentPage)
            try self.context.save()
        }
    }

    func logSession(_ session: InkStreakReadingSession) async throws {
        try await perform {
            let entity = InkStreakSessionEntity(context: self.context)
            entity.id = session.id
            entity.bookId = session.bookId
            entity.date = session.date
            entity.pagesRead = Int32(session.pagesRead)
            entity.duration = session.duration
            entity.flavorMeta = session.flavorMeta
            try self.context.save()
        }
    }

    func fetchSessions(for bookId: UUID?) async throws -> [InkStreakReadingSession] {
        try await perform {
            let request = NSFetchRequest<InkStreakSessionEntity>(entityName: "InkStreakSessionEntity")
            if let bookId {
                request.predicate = NSPredicate(format: "bookId == %@", bookId as CVarArg)
            }
            request.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]
            return try self.context.fetch(request).compactMap { $0.toDomain() }
        }
    }

    func fetchSessions(from start: Date, to end: Date) async throws -> [InkStreakReadingSession] {
        try await perform {
            let request = NSFetchRequest<InkStreakSessionEntity>(entityName: "InkStreakSessionEntity")
            request.predicate = NSPredicate(format: "date >= %@ AND date <= %@", start as NSDate, end as NSDate)
            return try self.context.fetch(request).compactMap { $0.toDomain() }
        }
    }

    func saveRitual(_ ritual: ReadingRitual) async throws {
        try await perform {
            let entity = InkStreakRitualEntity(context: self.context)
            entity.id = ritual.id
            entity.name = ritual.name
            entity.preferredHour = Int32(ritual.preferredHour)
            entity.minPages = Int32(ritual.minPages)
            entity.isActive = ritual.isActive
            try self.context.save()
        }
    }

    func fetchRituals() async throws -> [ReadingRitual] {
        try await perform {
            let request = NSFetchRequest<InkStreakRitualEntity>(entityName: "InkStreakRitualEntity")
            return try self.context.fetch(request).compactMap { $0.toDomain() }
        }
    }

    func saveFocus(_ session: FocusSession) async throws {
        try await perform {
            let entity = InkStreakFocusEntity(context: self.context)
            entity.id = session.id
            entity.bookId = session.bookId
            entity.startedAt = session.startedAt
            entity.endedAt = session.endedAt
            entity.pagesLogged = Int32(session.pagesLogged)
            entity.rhythmAccuracy = session.rhythmAccuracy
            try self.context.save()
        }
    }

    func fetchFocusSessions(for bookId: UUID?) async throws -> [FocusSession] {
        try await perform {
            let request = NSFetchRequest<InkStreakFocusEntity>(entityName: "InkStreakFocusEntity")
            if let bookId {
                request.predicate = NSPredicate(format: "bookId == %@", bookId as CVarArg)
            }
            return try self.context.fetch(request).compactMap { $0.toDomain() }
        }
    }

    func saveReflection(_ reflection: Reflection) async throws {
        try await perform {
            let entity = InkStreakReflectionEntity(context: self.context)
            entity.id = reflection.id
            entity.bookId = reflection.bookId
            entity.text = reflection.text
            entity.createdAt = reflection.createdAt
            entity.mood = reflection.mood.rawValue
            try self.context.save()
        }
    }

    func fetchReflections(for bookId: UUID?) async throws -> [Reflection] {
        try await perform {
            let request = NSFetchRequest<InkStreakReflectionEntity>(entityName: "InkStreakReflectionEntity")
            if let bookId {
                request.predicate = NSPredicate(format: "bookId == %@", bookId as CVarArg)
            }
            request.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: false)]
            return try self.context.fetch(request).compactMap { $0.toDomain() }
        }
    }

    private func perform<T>(_ work: @escaping () throws -> T) async throws -> T {
        try await context.perform {
            try work()
        }
    }
}
