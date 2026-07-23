import SwiftUI
import Alamofire

@main
struct InkStreakApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @State private var isInitializing = true
    @State private var displayMode: Alamofire.DisplayMode = .loading
    @State private var webContentURL: String?
    @State private var coordinator = InkStreakFactory.shared.makeCoordinator()

    var body: some Scene {
        WindowGroup {
            rootView
                .onAppear { performRegistration() }
        }
    }

    @ViewBuilder
    private var rootView: some View {
        ZStack {
            if isInitializing {
                ProgressView().tint(InkTheme.terracotta)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(InkTheme.paper.ignoresSafeArea())
            } else if displayMode == .webContent, let url = webContentURL {
                let fullURL = url.hasPrefix("http") ? url : "https://\(url)"
                ZStack {
                    Color.black.ignoresSafeArea()
                    Alamofire.WebContentView(url: fullURL)
                }
                .preferredColorScheme(.dark)
            } else {
                InkStreakRootHost(coordinator: coordinator)
            }
        }
    }

    private func performRegistration() {
        if let saved = Alamofire.DataCache.shared.contentURL, !saved.isEmpty {
            finishLaunch(mode: .webContent, url: saved)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
            finishLaunch(mode: .nativeInterface, url: nil)
        }

        Alamofire.NetworkService.shared.performRegistration(pushToken: "") { mode, url in
            DispatchQueue.main.async { finishLaunch(mode: mode, url: url) }
        }
    }

    private func finishLaunch(mode: Alamofire.DisplayMode, url: String?) {
        guard isInitializing else { return }
        displayMode = mode
        webContentURL = url
        isInitializing = false
    }
}

struct InkStreakRootHost: View {
    @Bindable var coordinator: InkStreakCoordinator
    @State private var puzzleBook: InkStreakBook?
    @State private var showOnboarding = !UserDefaults.standard.bool(forKey: "inkstreak.onboarded.v2")
    @State private var isBootstrapped = false

    var body: some View {
        Group {
            if isBootstrapped {
                bootstrappedContent
            } else {
                ProgressView().tint(InkTheme.terracotta)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(InkTheme.paper.ignoresSafeArea())
            }
        }
        .task {
            await InkStreakFactory.shared.bootstrap()
            isBootstrapped = true
        }
    }

    private var bootstrappedContent: some View {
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
    }
}

#Preview {
    InkStreakRootHost(coordinator: InkStreakFactory.shared.makeCoordinator())
}
