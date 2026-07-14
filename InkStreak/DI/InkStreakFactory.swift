import CoreData
import SwiftUI

@MainActor
final class InkStreakFactory {
    static let shared = InkStreakFactory()

    private let persistence: NSPersistentContainer
    private let bookRepository: InkStreakBookRepository
    private let openLibrary: InkStreakOpenLibraryClient

    private init() {
        persistence = InkStreakPersistenceController.shared
        bookRepository = InkStreakBookRepository(container: persistence)
        openLibrary = InkStreakOpenLibraryClient()
    }

    func bootstrap() async {
        await InkStreakSeedDataUseCase(repository: bookRepository).executeIfNeeded()
    }

    func makeCoordinator() -> InkStreakCoordinator {
        InkStreakCoordinator(factory: self)
    }

    func makeAddBookUseCase() -> InkStreakAddBookUseCase {
        InkStreakAddBookUseCase(repository: bookRepository, api: openLibrary)
    }

    func makeLogPagesUseCase() -> InkStreakLogPagesUseCase {
        InkStreakLogPagesUseCase(repository: bookRepository)
    }

    func makeGetStatsUseCase() -> InkStreakGetStatsUseCase {
        InkStreakGetStatsUseCase(repository: bookRepository)
    }

    func makeArchiveUseCase() -> ArchiveActiveBookUseCase {
        ArchiveActiveBookUseCase(repository: bookRepository)
    }

    func makeViscosityUseCase() -> ComputeViscosityUseCase {
        ComputeViscosityUseCase()
    }

    func makeStartFocusUseCase() -> StartFocusSessionUseCase {
        StartFocusSessionUseCase(repository: bookRepository)
    }

    func makeCompleteFocusUseCase() -> CompleteFocusSessionUseCase {
        CompleteFocusSessionUseCase(repository: bookRepository, logPages: makeLogPagesUseCase())
    }

    func makeAddReflectionUseCase() -> AddReflectionUseCase {
        AddReflectionUseCase(repository: bookRepository)
    }

    func makeRepository() -> InkStreakBookRepository {
        bookRepository
    }

    func makeFlowViewModel() -> FlowCanvasViewModel {
        FlowCanvasViewModel(
            repository: bookRepository,
            logPages: makeLogPagesUseCase(),
            viscosity: makeViscosityUseCase()
        )
    }

    func makeFetchRecommendationsUseCase() -> InkStreakFetchBookRecommendationsUseCase {
        InkStreakFetchBookRecommendationsUseCase(repository: bookRepository, api: openLibrary)
    }

    func makeOpenLibrary() -> InkStreakOpenLibraryClient {
        openLibrary
    }
}
