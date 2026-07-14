import SwiftUI

@main
struct InkStreakApp: App {
    @State private var coordinator = InkStreakFactory.shared.makeCoordinator()

    var body: some Scene {
        WindowGroup {
            InkStreakRootHost(coordinator: coordinator)
        }
    }
}

struct InkStreakRootHost: View {
    @Bindable var coordinator: InkStreakCoordinator
    @State private var puzzleBook: InkStreakBook?
    @State private var showOnboarding = !UserDefaults.standard.bool(forKey: "inkstreak.onboarded.v1")

    var body: some View {
        NavigationStack(path: $coordinator.path) {
            FlowCanvasView(coordinator: coordinator)
                .navigationDestination(for: InkStreakRoute.self) { route in
                    switch route {
                    case .flow:
                        FlowCanvasView(coordinator: coordinator)
                    case .inkRiver:
                        InkRiverView(coordinator: coordinator)
                    case .journal:
                        TypographicJournalView(coordinator: coordinator)
                    case .playground:
                        FocusPlaygroundView(coordinator: coordinator)
                    case .reflectionComposer:
                        TypographicJournalView(coordinator: coordinator)
                    }
                }
        }
        .tint(InkTheme.terracotta)
        .preferredColorScheme(.light)
        .inkScreenStyle()
        .fullScreenCover(isPresented: $coordinator.showScanner) {
            InkStreakScannerView { isbn in
                Task {
                    _ = try? await coordinator.makeAddBookUseCase().execute(isbn: isbn)
                    coordinator.noteDeskChanged()
                }
            }
            .preferredColorScheme(.light)
        }
        .sheet(isPresented: $coordinator.showFindVolumes) {
            InkStreakFindVolumesView(
                onBookAdded: { coordinator.noteDeskChanged() },
                onScan: { coordinator.presentScanner() }
            )
        }
        .sheet(isPresented: $coordinator.showSettings) {
            InkStreakSettingsView()
        }
        .fullScreenCover(isPresented: $coordinator.showPuzzle) {
            Group {
                if let puzzleBook {
                    InkStreakCoverPuzzleView(book: puzzleBook)
                } else {
                    ProgressView()
                }
            }
            .preferredColorScheme(.light)
            .task {
                puzzleBook = try? await coordinator.makeRepository().fetchActive()
            }
        }
        .fullScreenCover(isPresented: $showOnboarding) {
            InkStreakOnboardingView(isPresented: $showOnboarding)
                .preferredColorScheme(.light)
        }
        .task { await InkStreakFactory.shared.bootstrap() }
    }
}

#Preview {
    InkStreakRootHost(coordinator: InkStreakFactory.shared.makeCoordinator())
}
