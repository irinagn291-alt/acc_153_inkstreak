import CoreData

enum InkStreakPersistenceController {
    static let shared = makeController(storeName: "InkStreak")

    static func makeController(storeName: String) -> NSPersistentContainer {
        let model = Self.makeModel()
        let container = NSPersistentContainer(name: storeName, managedObjectModel: model)
        container.persistentStoreDescriptions.first?.shouldAddStoreAsynchronously = false
        var loadError: Error?
        container.loadPersistentStores { _, error in
            loadError = error
        }
        if loadError != nil {
            let memory = NSPersistentContainer(name: storeName, managedObjectModel: model)
            let description = NSPersistentStoreDescription()
            description.type = NSInMemoryStoreType
            memory.persistentStoreDescriptions = [description]
            memory.loadPersistentStores { _, _ in }
            memory.viewContext.automaticallyMergesChangesFromParent = true
            memory.viewContext.mergePolicy = NSMergePolicy.mergeByPropertyObjectTrump
            return memory
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergePolicy.mergeByPropertyObjectTrump
        return container
    }

    private static func makeModel() -> NSManagedObjectModel {
        let model = NSManagedObjectModel()

        func attr(_ name: String, _ type: NSAttributeType, optional: Bool = false) -> NSAttributeDescription {
            let a = NSAttributeDescription()
            a.name = name
            a.attributeType = type
            a.isOptional = optional
            return a
        }

        let bookEntity = NSEntityDescription()
        bookEntity.name = "InkStreakBookEntity"
        bookEntity.managedObjectClassName = "InkStreakBookEntity"
        bookEntity.properties = [
            attr("id", .UUIDAttributeType),
            attr("isbn", .stringAttributeType),
            attr("title", .stringAttributeType),
            attr("author", .stringAttributeType),
            attr("coverURLString", .stringAttributeType, optional: true),
            attr("genre", .stringAttributeType),
            attr("totalPages", .integer32AttributeType),
            attr("currentPage", .integer32AttributeType),
            attr("dateAdded", .dateAttributeType),
            attr("isActive", .booleanAttributeType),
            attr("flavorMeta", .stringAttributeType, optional: true),
            attr("archivedAt", .dateAttributeType, optional: true)
        ]

        let sessionEntity = NSEntityDescription()
        sessionEntity.name = "InkStreakSessionEntity"
        sessionEntity.managedObjectClassName = "InkStreakSessionEntity"
        sessionEntity.properties = [
            attr("id", .UUIDAttributeType),
            attr("bookId", .UUIDAttributeType),
            attr("date", .dateAttributeType),
            attr("pagesRead", .integer32AttributeType),
            attr("duration", .doubleAttributeType),
            attr("flavorMeta", .stringAttributeType, optional: true)
        ]

        let ritualEntity = NSEntityDescription()
        ritualEntity.name = "InkStreakRitualEntity"
        ritualEntity.managedObjectClassName = "InkStreakRitualEntity"
        ritualEntity.properties = [
            attr("id", .UUIDAttributeType),
            attr("name", .stringAttributeType),
            attr("preferredHour", .integer32AttributeType),
            attr("minPages", .integer32AttributeType),
            attr("isActive", .booleanAttributeType)
        ]

        let focusEntity = NSEntityDescription()
        focusEntity.name = "InkStreakFocusEntity"
        focusEntity.managedObjectClassName = "InkStreakFocusEntity"
        focusEntity.properties = [
            attr("id", .UUIDAttributeType),
            attr("bookId", .UUIDAttributeType),
            attr("startedAt", .dateAttributeType),
            attr("endedAt", .dateAttributeType, optional: true),
            attr("pagesLogged", .integer32AttributeType),
            attr("rhythmAccuracy", .doubleAttributeType)
        ]

        let reflectionEntity = NSEntityDescription()
        reflectionEntity.name = "InkStreakReflectionEntity"
        reflectionEntity.managedObjectClassName = "InkStreakReflectionEntity"
        reflectionEntity.properties = [
            attr("id", .UUIDAttributeType),
            attr("bookId", .UUIDAttributeType),
            attr("text", .stringAttributeType),
            attr("createdAt", .dateAttributeType),
            attr("mood", .stringAttributeType)
        ]

        model.entities = [bookEntity, sessionEntity, ritualEntity, focusEntity, reflectionEntity]
        return model
    }
}

@objc(InkStreakBookEntity)
final class InkStreakBookEntity: NSManagedObject {
    @NSManaged var id: UUID?
    @NSManaged var isbn: String?
    @NSManaged var title: String?
    @NSManaged var author: String?
    @NSManaged var coverURLString: String?
    @NSManaged var genre: String?
    @NSManaged var totalPages: Int32
    @NSManaged var currentPage: Int32
    @NSManaged var dateAdded: Date?
    @NSManaged var isActive: Bool
    @NSManaged var flavorMeta: String?
    @NSManaged var archivedAt: Date?

    func toDomain() -> InkStreakBook? {
        guard let id, let isbn, let title, let author, let genre, let dateAdded else { return nil }
        return InkStreakBook(
            id: id, isbn: isbn, title: title, author: author,
            coverURL: coverURLString.flatMap(URL.init(string:)), genre: genre,
            totalPages: Int(totalPages), currentPage: Int(currentPage),
            dateAdded: dateAdded, isActive: isActive, flavorMeta: flavorMeta ?? "",
            archivedAt: archivedAt
        )
    }
}

@objc(InkStreakSessionEntity)
final class InkStreakSessionEntity: NSManagedObject {
    @NSManaged var id: UUID?
    @NSManaged var bookId: UUID?
    @NSManaged var date: Date?
    @NSManaged var pagesRead: Int32
    @NSManaged var duration: Double
    @NSManaged var flavorMeta: String?

    func toDomain() -> InkStreakReadingSession? {
        guard let id, let bookId, let date else { return nil }
        return InkStreakReadingSession(
            id: id, bookId: bookId, date: date,
            pagesRead: Int(pagesRead), duration: duration, flavorMeta: flavorMeta ?? ""
        )
    }
}

@objc(InkStreakRitualEntity)
final class InkStreakRitualEntity: NSManagedObject {
    @NSManaged var id: UUID?
    @NSManaged var name: String?
    @NSManaged var preferredHour: Int32
    @NSManaged var minPages: Int32
    @NSManaged var isActive: Bool

    func toDomain() -> ReadingRitual? {
        guard let id, let name else { return nil }
        return ReadingRitual(id: id, name: name, preferredHour: Int(preferredHour), minPages: Int(minPages), isActive: isActive)
    }
}

@objc(InkStreakFocusEntity)
final class InkStreakFocusEntity: NSManagedObject {
    @NSManaged var id: UUID?
    @NSManaged var bookId: UUID?
    @NSManaged var startedAt: Date?
    @NSManaged var endedAt: Date?
    @NSManaged var pagesLogged: Int32
    @NSManaged var rhythmAccuracy: Double

    func toDomain() -> FocusSession? {
        guard let id, let bookId, let startedAt else { return nil }
        return FocusSession(id: id, bookId: bookId, startedAt: startedAt, endedAt: endedAt, pagesLogged: Int(pagesLogged), rhythmAccuracy: rhythmAccuracy)
    }
}

@objc(InkStreakReflectionEntity)
final class InkStreakReflectionEntity: NSManagedObject {
    @NSManaged var id: UUID?
    @NSManaged var bookId: UUID?
    @NSManaged var text: String?
    @NSManaged var createdAt: Date?
    @NSManaged var mood: String?

    func toDomain() -> Reflection? {
        guard let id, let bookId, let text, let createdAt, let moodRaw = mood, let mood = ReflectionMood(rawValue: moodRaw) else { return nil }
        return Reflection(id: id, bookId: bookId, text: text, createdAt: createdAt, mood: mood)
    }
}
