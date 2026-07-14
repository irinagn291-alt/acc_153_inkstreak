import AVFoundation
import SwiftUI

struct InkStreakCameraAccessView: View {
    let prompt: String
    @State private var authorized = InkStreakISBNScannerEngine.authorizationStatus == .authorized
    @State private var denied = InkStreakISBNScannerEngine.authorizationStatus == .denied

    var body: some View {
        Group {
            if authorized {
                Color.clear
            } else if denied {
                VStack(spacing: 16) {
                    Image(systemName: "camera.fill")
                        .font(.largeTitle)
                        .foregroundStyle(InkTheme.terracotta)
                    Text("Camera access required")
                        .font(.system(size: 18, weight: .semibold, design: .serif))
                        .foregroundStyle(InkTheme.ink)
                    Text(prompt)
                        .font(.system(size: 14, design: .serif))
                        .foregroundStyle(InkTheme.inkLight)
                        .multilineTextAlignment(.center)
                    Button("Open Settings") { openSettings() }
                        .font(.system(size: 15, weight: .semibold, design: .serif))
                        .foregroundStyle(InkTheme.paper)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(InkTheme.ink)
                        .clipShape(Capsule())
                }
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(InkTheme.paper.opacity(0.96))
            } else {
                ProgressView("Requesting camera…")
                    .font(.system(size: 14, design: .serif))
                    .tint(InkTheme.terracotta)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(InkTheme.paper.opacity(0.96))
                    .task {
                        let granted = await InkStreakISBNScannerEngine.ensureCameraAuthorized()
                        authorized = granted
                        denied = !granted
                    }
            }
        }
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
