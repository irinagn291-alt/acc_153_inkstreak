import SwiftUI

struct InkDropGameView: View {
    let bookId: UUID
    var onFinished: ((Int) -> Void)?
    @Environment(\.dismiss) private var dismiss
    @State private var dropY: CGFloat = 0
    @State private var score = 0
    @State private var timeLeft = 60
    @State private var isPlaying = false
    @State private var beatPhase = false
    @State private var tickTask: Task<Void, Never>?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            InkTheme.paper.ignoresSafeArea()
            VStack {
                HStack {
                    Button {
                        finish()
                    } label: {
                        Image(systemName: "xmark")
                            .foregroundStyle(InkTheme.ink)
                    }
                    Spacer()
                    Text("\(timeLeft)s")
                        .font(InkTheme.serifHeadline)
                    Spacer()
                    Text("+\(score)")
                        .font(InkTheme.serifBody)
                        .foregroundStyle(InkTheme.terracotta)
                }
                .padding()
                Spacer()
                ZStack {
                    Circle()
                        .fill(InkTheme.terracotta.opacity(beatPhase ? 0.8 : 0.3))
                        .frame(width: 80, height: 80)
                        .scaleEffect(reduceMotion ? 1 : (beatPhase ? 1.2 : 1.0))
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: beatPhase)
                    Circle()
                        .fill(InkTheme.ink)
                        .frame(width: 24, height: 24)
                        .offset(y: dropY)
                }
                .frame(height: 300)
                .contentShape(Rectangle())
                .onTapGesture { handleTap() }
                Text("Tap with the falling drop — accuracy fuels the ritual.")
                    .font(InkTheme.serifBody)
                    .foregroundStyle(InkTheme.inkLight)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 40)
            }
        }
        .onAppear { startGame() }
        .onDisappear { tickTask?.cancel() }
    }

    private func startGame() {
        isPlaying = true
        animateDrop()
        tickTask = Task { @MainActor in
            while !Task.isCancelled && isPlaying {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                timeLeft -= 1
                beatPhase.toggle()
                if timeLeft <= 0 {
                    finish()
                    break
                }
            }
        }
    }

    private func animateDrop() {
        guard isPlaying else { return }
        if reduceMotion {
            dropY = 80
            return
        }
        withAnimation(.easeIn(duration: 0.8)) { dropY = 100 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            withAnimation(.easeOut(duration: 0.2)) { dropY = 0 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                if isPlaying { animateDrop() }
            }
        }
    }

    private func handleTap() {
        guard isPlaying else { return }
        if dropY > 60 {
            score += 1
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        }
    }

    private func finish() {
        guard isPlaying || timeLeft <= 0 else {
            onFinished?(score)
            dismiss()
            return
        }
        isPlaying = false
        tickTask?.cancel()
        onFinished?(score)
        dismiss()
    }
}
