import AVFoundation
import SwiftUI

struct InkStreakScannerView: View {
    let onScan: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var manualISBN = ""
    @State private var showManual = false
    @State private var cameraReady = InkStreakISBNScannerEngine.authorizationStatus == .authorized
    @State private var cameraDenied = {
        let status = InkStreakISBNScannerEngine.authorizationStatus
        return status == .denied || status == .restricted
    }()

    var body: some View {
        ZStack {
            InkTheme.paper.ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                titleBlock
                viewfinder
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                Text("Center the ISBN barcode in the frame. A new scan archives the current book.")
                    .font(.system(size: 13, design: .serif))
                    .foregroundStyle(InkTheme.inkLight)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
                    .padding(.top, 16)
                Spacer(minLength: 12)
                Button("Enter ISBN manually") { showManual = true }
                    .font(.system(size: 15, weight: .semibold, design: .serif))
                    .foregroundStyle(InkTheme.terracotta)
                    .padding(.bottom, 28)
            }

            if !cameraReady {
                InkStreakCameraAccessView(prompt: InkStreakMetadata.cameraPrompt, denied: cameraDenied)
            }
        }
        .preferredColorScheme(.light)
        .statusBarHidden(false)
        .alert("Enter ISBN", isPresented: $showManual) {
            TextField("978...", text: $manualISBN)
                .keyboardType(.numbersAndPunctuation)
            Button("Add") {
                if let isbn = InkStreakISBNScannerEngine.normalizedISBN(from: manualISBN) {
                    onScan(isbn)
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .task {
            let granted = await InkStreakISBNScannerEngine.ensureCameraAuthorized()
            cameraReady = granted
            cameraDenied = !granted
        }
    }

    private var topBar: some View {
        HStack {
            Button("Close") { dismiss() }
                .font(.system(size: 16, design: .serif))
                .foregroundStyle(InkTheme.ink)
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 8)
    }

    private var titleBlock: some View {
        VStack(spacing: 6) {
            Text("Dip the pen")
                .font(.system(size: 28, weight: .medium, design: .serif))
                .foregroundStyle(InkTheme.ink)
            Text("Scan to start a new flow")
                .font(.system(size: 14, design: .serif))
                .foregroundStyle(InkTheme.inkLight)
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 8)
    }

    private var viewfinder: some View {
        ZStack {
            if cameraReady {
                InkStreakBarcodeScannerRepresentable { isbn in
                    onScan(isbn)
                    dismiss()
                }
            } else {
                InkTheme.mist
            }

            RoundedRectangle(cornerRadius: 18)
                .stroke(InkTheme.terracotta, lineWidth: 3)
                .padding(28)
                .allowsHitTesting(false)

            VStack {
                Spacer()
                Text("ISBN / barcode")
                    .font(.system(size: 12, weight: .semibold, design: .serif))
                    .foregroundStyle(InkTheme.paper)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(InkTheme.ink.opacity(0.72))
                    .clipShape(Capsule())
                    .padding(.bottom, 18)
            }
            .allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 420)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(InkTheme.mist, lineWidth: 1)
        )
    }
}

struct InkStreakBarcodeScannerRepresentable: UIViewControllerRepresentable {
    let onDetect: (String) -> Void

    func makeUIViewController(context: Context) -> InkBlotCaptureController {
        let controller = InkStreakISBNScannerEngine.makeCaptureController()
        controller.onDetect = onDetect
        return controller
    }

    func updateUIViewController(_ uiViewController: InkBlotCaptureController, context: Context) {}
}
