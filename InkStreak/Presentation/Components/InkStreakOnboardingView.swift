import SwiftUI

struct InkStreakOnboardingView: View {
    @Binding var isPresented: Bool

    var body: some View {
        ZStack {
            InkTheme.paper.ignoresSafeArea()
            VStack(spacing: 20) {
                Text("One book at a time")
                    .font(InkTheme.serifTitle)
                    .foregroundStyle(InkTheme.ink)
                Text("Hold a single volume. Drag to pour drops. Scanning a new ISBN archives the current flow.")
                    .font(InkTheme.serifBody)
                    .foregroundStyle(InkTheme.inkLight)
                    .multilineTextAlignment(.center)
                Button("Enter the flow") {
                    UserDefaults.standard.set(true, forKey: "inkstreak.onboarded.v1")
                    isPresented = false
                }
                .buttonStyle(InkBlotButtonStyle(filled: true))
            }
            .padding(28)
        }
    }
}
