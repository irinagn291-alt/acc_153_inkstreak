import SwiftUI

struct InkStreakOnboardingView: View {
    @Binding var isPresented: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var strokeProgress: CGFloat = 0
    @State private var pourOffset: CGFloat = 0
    @State private var dropCount = 0
    @State private var phase = 0
    @State private var inkPool: CGFloat = 0.15

    var body: some View {
        ZStack {
            InkTheme.paper.ignoresSafeArea()
            paperGrain
            VStack(spacing: 0) {
                Text(InkStreakMetadata.name)
                    .font(.system(size: 34, weight: .medium, design: .serif))
                    .foregroundStyle(InkTheme.ink)
                    .padding(.top, 48)
                Text(phaseCopy.eyebrow)
                    .font(.system(size: 13, design: .serif))
                    .foregroundStyle(InkTheme.terracotta)
                    .padding(.top, 8)

                Spacer(minLength: 24)

                inkDesk
                    .frame(height: 280)

                Spacer(minLength: 16)

                Text(phaseCopy.title)
                    .font(.system(size: 26, weight: .semibold, design: .serif))
                    .foregroundStyle(InkTheme.ink)
                    .multilineTextAlignment(.center)
                Text(phaseCopy.body)
                    .font(.system(size: 15, design: .serif))
                    .foregroundStyle(InkTheme.inkLight)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .padding(.top, 8)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 20)

                if phase < 2 {
                    Text(phase == 0 ? "Drag down to pour the first drops" : "Tap to blot the next page")
                        .font(.system(size: 13, design: .serif))
                        .foregroundStyle(InkTheme.terracotta)
                        .padding(.bottom, 10)
                }

                Button(action: primaryAction) {
                    Text(phase < 2 ? (phase == 0 ? "Skip pour" : "Continue") : "Enter the flow")
                        .font(.system(size: 16, weight: .semibold, design: .serif))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Capsule().fill(phase == 2 ? InkTheme.ink : InkTheme.mist))
                        .foregroundStyle(phase == 2 ? InkTheme.paper : InkTheme.ink)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 28)
                .padding(.bottom, 36)
            }
        }
        .preferredColorScheme(.light)
        .onAppear { animateStroke() }
    }

    private var paperGrain: some View {
        Canvas { context, size in
            for i in 0..<40 {
                let x = CGFloat((i * 97) % Int(size.width))
                let y = CGFloat((i * 53) % Int(size.height))
                context.fill(
                    Path(ellipseIn: CGRect(x: x, y: y, width: 2, height: 2)),
                    with: .color(InkTheme.ink.opacity(0.04))
                )
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private var inkDesk: some View {
        ZStack {
            Capsule()
                .stroke(InkTheme.ink.opacity(0.15), lineWidth: 2)
                .frame(width: 4, height: 160)
                .offset(y: -20)
                .overlay(
                    Capsule()
                        .fill(InkTheme.ink)
                        .frame(width: 4, height: 160 * strokeProgress)
                        .offset(y: -20 + (160 * (1 - strokeProgress) / 2)),
                    alignment: .top
                )

            Circle()
                .fill(InkTheme.ink)
                .frame(width: 18 + inkPool * 40, height: 18 + inkPool * 40)
                .offset(y: 70 + pourOffset)
                .scaleEffect(reduceMotion ? 1 : 1 + CGFloat(dropCount) * 0.02)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            guard phase == 0 else { return }
                            pourOffset = min(40, max(0, value.translation.height / 4))
                            inkPool = min(1, 0.15 + abs(value.translation.height) / 200)
                        }
                        .onEnded { _ in
                            guard phase == 0 else { return }
                            dropCount += 1
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                pourOffset = 0
                                inkPool = min(1, inkPool + 0.12)
                            }
                            if dropCount >= 2 || inkPool > 0.55 {
                                withAnimation { phase = 1 }
                            }
                        }
                )
                .onTapGesture {
                    guard phase == 1 else { return }
                    dropCount += 1
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.65)) {
                        inkPool = min(1, inkPool + 0.18)
                    }
                    if dropCount >= 4 {
                        withAnimation { phase = 2 }
                    }
                }

            ForEach(0..<min(dropCount, 5), id: \.self) { i in
                Capsule()
                    .fill(InkTheme.ink.opacity(0.35))
                    .frame(width: 10, height: 22)
                    .offset(x: CGFloat(i * 18 - 36), y: 110)
            }
        }
    }

    private var phaseCopy: (eyebrow: String, title: String, body: String) {
        switch phase {
        case 0:
            return ("RITUAL 1", "One volume on the desk", "There is no library grid. The cover in your hands is the only active flow.")
        case 1:
            return ("RITUAL 2", "Pour pages as ink", "Drag or tap to log drops. Missed days thin your viscosity — focus restores it.")
        default:
            return ("RITUAL 3", "Scan to archive", "A new ISBN seals the previous book into the river. Keep the ink moving.")
        }
    }

    private func animateStroke() {
        guard !reduceMotion else {
            strokeProgress = 1
            return
        }
        withAnimation(.easeInOut(duration: 1.4)) { strokeProgress = 1 }
    }

    private func primaryAction() {
        if phase < 2 {
            withAnimation { phase += 1 }
        } else {
            UserDefaults.standard.set(true, forKey: "inkstreak.onboarded.v2")
            isPresented = false
        }
    }
}
