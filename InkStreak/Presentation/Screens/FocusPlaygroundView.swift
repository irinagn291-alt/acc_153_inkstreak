import SwiftUI

struct FocusPlaygroundView: View {
    let coordinator: InkStreakCoordinator
    @State private var book: InkStreakBook?
    @State private var session: FocusSession?
    @State private var showDrop = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 24)
            Text("Focus")
                .font(InkTheme.serifTitle)
                .foregroundStyle(InkTheme.ink)
            Text("A short metronome ritual. Accuracy multiplies the pages you keep.")
                .font(.system(size: 15, design: .serif))
                .foregroundStyle(InkTheme.inkLight)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)
                .padding(.top, 8)

            Spacer()

            if let book {
                OrbitingCover(book: book)
                    .padding(.bottom, 28)
                Text(book.title)
                    .font(InkTheme.serifHeadline)
                    .foregroundStyle(InkTheme.ink)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                Text(book.author)
                    .font(.system(size: 14, design: .serif))
                    .foregroundStyle(InkTheme.inkLight)
                    .padding(.top, 4)
                Button("Begin") {
                    Task {
                        session = try? await coordinator.makeStartFocusUseCase().execute(bookId: book.id)
                        showDrop = true
                    }
                }
                .buttonStyle(InkBlotButtonStyle(filled: true))
                .padding(.top, 28)
            } else {
                Text("No active volume.")
                    .font(InkTheme.serifBody)
                    .foregroundStyle(InkTheme.inkLight)
            }

            Spacer(minLength: 40)
        }
        .padding(24)
        .inkScreenStyle()
        .task { book = try? await coordinator.makeRepository().fetchActive() }
        .fullScreenCover(isPresented: $showDrop) {
            if let book {
                InkDropGameView(bookId: book.id) { score in
                    Task {
                        if let session {
                            let accuracy = min(1.4, Double(score) / 40.0)
                            _ = try? await coordinator.makeCompleteFocusUseCase().execute(
                                session: session,
                                accuracy: accuracy,
                                basePages: 8
                            )
                        }
                        showDrop = false
                    }
                }
                .preferredColorScheme(.light)
            }
        }
    }
}

private struct OrbitingCover: View {
    let book: InkStreakBook
    @State private var spin = false

    var body: some View {
        ZStack {
            Circle()
                .stroke(InkTheme.terracotta.opacity(0.25), style: StrokeStyle(lineWidth: 1.5, dash: [4, 6]))
                .frame(width: 180, height: 180)
                .rotationEffect(.degrees(spin ? 360 : 0))
                .animation(.linear(duration: 18).repeatForever(autoreverses: false), value: spin)
            InkStreakBookCoverImage(book: book, width: 140, height: 200)
                .shadow(color: InkTheme.ink.opacity(0.12), radius: 12, y: 6)
        }
        .onAppear { spin = true }
    }
}
