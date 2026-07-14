import SwiftUI

@MainActor
@Observable
final class FlowCanvasViewModel {
    var book: InkStreakBook?
    var viscosity: ViscositySnapshot = ViscositySnapshot(value: 80, missedDays: 0, activeRitualName: "Morning ink")
    var dragPages: Int = 0

    private let repository: InkStreakBookRepositoryProtocol
    private let logPages: InkStreakLogPagesUseCase
    private let viscosityUseCase: ComputeViscosityUseCase

    init(
        repository: InkStreakBookRepositoryProtocol,
        logPages: InkStreakLogPagesUseCase,
        viscosity: ComputeViscosityUseCase
    ) {
        self.repository = repository
        self.logPages = logPages
        self.viscosityUseCase = viscosity
    }

    func load() async {
        book = try? await repository.fetchActive()
        let sessions = (try? await repository.fetchSessions(for: nil)) ?? []
        let ritual = (try? await repository.fetchRituals())?.first
        viscosity = viscosityUseCase.execute(sessions: sessions, ritual: ritual)
    }

    func log(pages: Int) async {
        guard let book, pages > 0 else { return }
        try? await logPages.execute(bookId: book.id, pages: pages)
        await load()
    }
}

struct FlowCanvasView: View {
    let coordinator: InkStreakCoordinator
    @State private var vm: FlowCanvasViewModel
    @State private var dragTranslation: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(coordinator: InkStreakCoordinator) {
        self.coordinator = coordinator
        _vm = State(initialValue: coordinator.makeFlowViewModel())
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                topBar
                if let book = vm.book {
                    activeDesk(book)
                } else {
                    emptyDesk
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 28)
        }
        .refreshable { coordinator.presentScanner() }
        .task(id: coordinator.deskEpoch) { await vm.load() }
        .toolbar(.hidden, for: .navigationBar)
        .preferredColorScheme(.light)
        .safeAreaInset(edge: .bottom) { bottomBar }
    }

    private var topBar: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(InkStreakMetadata.name)
                .font(.system(size: 28, weight: .medium, design: .serif))
                .foregroundStyle(InkTheme.ink)
            Spacer()
            Text("Viscosity \(vm.viscosity.value)")
                .font(.system(size: 13, design: .serif))
                .foregroundStyle(InkTheme.terracotta)
            Button { coordinator.presentSettings() } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(InkTheme.ink)
            }
            .accessibilityLabel("Settings")
        }
        .padding(.top, 12)
        .padding(.bottom, 20)
    }

    private func activeDesk(_ book: InkStreakBook) -> some View {
        VStack(spacing: 18) {
            InkStreakOpenLibraryCoverImage(
                urls: book.coverCandidateURLs.isEmpty ? (book.coverURL.map { [$0] } ?? []) : book.coverCandidateURLs,
                width: 200,
                height: 300,
                cornerRadius: 6,
                placeholderFill: InkTheme.mist,
                placeholderIconColor: InkTheme.inkLight
            )
            .shadow(color: InkTheme.ink.opacity(0.18), radius: 20, y: 12)
            .scaleEffect(reduceMotion ? 1 : 1 + min(0.03, abs(dragTranslation) / 900))
            .gesture(pourGesture)

            VStack(spacing: 4) {
                Text(book.title)
                    .font(.system(size: 24, weight: .semibold, design: .serif))
                    .foregroundStyle(InkTheme.ink)
                    .multilineTextAlignment(.center)
                Text(book.author)
                    .font(.system(size: 15, design: .serif))
                    .foregroundStyle(InkTheme.inkLight)
            }

            progressBlock(book)

            InkStreakViewAtSourceButton(url: book.openLibrarySourceURL)
                .font(.system(size: 14, design: .serif))
                .foregroundStyle(InkTheme.terracotta)

            if vm.dragPages > 0 {
                Text("Release to pour +\(vm.dragPages) drops")
                    .font(.system(size: 13, weight: .semibold, design: .serif))
                    .foregroundStyle(InkTheme.terracotta)
            }

            HStack(spacing: 10) {
                Button("+10") { Task { await vm.log(pages: 10) } }
                    .buttonStyle(InkBlotButtonStyle())
                Button("+25") { Task { await vm.log(pages: 25) } }
                    .buttonStyle(InkBlotButtonStyle())
                Button("Find") { coordinator.presentFindVolumes() }
                    .buttonStyle(InkBlotButtonStyle())
                if book.progress >= 0.25 {
                    Button("Fragments") { coordinator.presentPuzzle() }
                        .buttonStyle(InkBlotButtonStyle(filled: true))
                }
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
    }

    private func progressBlock(_ book: InkStreakBook) -> some View {
        VStack(spacing: 8) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(InkTheme.mist)
                    Capsule()
                        .fill(InkTheme.ink)
                        .frame(width: max(10, geo.size.width * book.progress))
                }
            }
            .frame(height: 10)
            HStack {
                Text("\(Int(book.progress * 100))%")
                    .font(.system(size: 13, weight: .semibold, design: .serif))
                    .foregroundStyle(InkTheme.ink)
                Spacer()
                Text("\(book.currentPage) / \(book.totalPages) drops")
                    .font(.system(size: 13, design: .serif))
                    .foregroundStyle(InkTheme.inkLight)
            }
        }
        .padding(.top, 4)
    }

    private var emptyDesk: some View {
        VStack(spacing: 18) {
            RoundedRectangle(cornerRadius: 8)
                .fill(InkTheme.mist)
                .frame(width: 180, height: 260)
                .overlay {
                    Image(systemName: "book.closed")
                        .font(.system(size: 40))
                        .foregroundStyle(InkTheme.inkLight)
                }
            Text("No volume on the desk")
                .font(.system(size: 20, weight: .semibold, design: .serif))
                .foregroundStyle(InkTheme.ink)
            Text("Search Open Library, pick a companion, or scan an ISBN.")
                .font(.system(size: 14, design: .serif))
                .foregroundStyle(InkTheme.inkLight)
                .multilineTextAlignment(.center)
            Button("Find volumes") { coordinator.presentFindVolumes() }
                .buttonStyle(InkBlotButtonStyle(filled: true))
                .padding(.top, 4)
            Button("Scan ISBN") { coordinator.presentScanner() }
                .buttonStyle(InkBlotButtonStyle())
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }

    private var pourGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                dragTranslation = value.translation.height
                vm.dragPages = max(0, Int((-value.translation.height) / 28))
            }
            .onEnded { _ in
                let pages = vm.dragPages
                dragTranslation = 0
                vm.dragPages = 0
                Task { await vm.log(pages: pages) }
                if !reduceMotion {
                    UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                }
            }
    }

    private var bottomBar: some View {
        HStack(spacing: 0) {
            chromeButton("River", icon: "water.waves") { coordinator.open(.inkRiver) }
            chromeButton("Journal", icon: "book.closed") { coordinator.open(.journal) }
            chromeButton("Find", icon: "magnifyingglass") { coordinator.presentFindVolumes() }
            chromeButton("Focus", icon: "drop.fill") { coordinator.open(.playground) }
            chromeButton("Scan", icon: "barcode.viewfinder") { coordinator.presentScanner() }
        }
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background(InkTheme.paper)
        .overlay(alignment: .top) {
            Rectangle().fill(InkTheme.mist).frame(height: 1)
        }
    }

    private func chromeButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 18))
                Text(title)
                    .font(.system(size: 11, design: .serif))
            }
            .foregroundStyle(InkTheme.ink)
            .frame(maxWidth: .infinity)
        }
    }
}

struct InkBlotButtonStyle: ButtonStyle {
    var filled = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold, design: .serif))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Capsule().fill(filled ? InkTheme.ink : InkTheme.mist))
            .foregroundStyle(filled ? InkTheme.paper : InkTheme.ink)
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
