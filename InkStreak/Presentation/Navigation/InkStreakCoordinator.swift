import SwiftUI

enum InkStreakRoute: Hashable {
    case flow
    case inkRiver
    case journal
    case playground
    case reflectionComposer
}

@MainActor
@Observable
final class InkStreakCoordinator {
    var path: [InkStreakRoute] = []
    var showScanner = false
    var showPuzzle = false
    var showFindVolumes = false
    var showSettings = false
    var deskEpoch = 0

    private let factory: InkStreakFactory

    init(factory: InkStreakFactory) {
        self.factory = factory
    }

    func open(_ route: InkStreakRoute) {
        path.append(route)
    }

    func presentScanner() {
        showScanner = true
    }

    func presentFindVolumes() {
        showFindVolumes = true
    }

    func presentPuzzle() {
        showPuzzle = true
    }

    func presentSettings() {
        showSettings = true
    }

    func noteDeskChanged() {
        deskEpoch += 1
    }

    func makeFlowViewModel() -> FlowCanvasViewModel {
        factory.makeFlowViewModel()
    }

    func makeAddBookUseCase() -> InkStreakAddBookUseCase {
        factory.makeAddBookUseCase()
    }

    func makeLogPagesUseCase() -> InkStreakLogPagesUseCase {
        factory.makeLogPagesUseCase()
    }

    func makeRepository() -> InkStreakBookRepository {
        factory.makeRepository()
    }

    func makeCompleteFocusUseCase() -> CompleteFocusSessionUseCase {
        factory.makeCompleteFocusUseCase()
    }

    func makeStartFocusUseCase() -> StartFocusSessionUseCase {
        factory.makeStartFocusUseCase()
    }

    func makeAddReflectionUseCase() -> AddReflectionUseCase {
        factory.makeAddReflectionUseCase()
    }

    func makeViscosityUseCase() -> ComputeViscosityUseCase {
        factory.makeViscosityUseCase()
    }
}
