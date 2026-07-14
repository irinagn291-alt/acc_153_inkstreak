import AVFoundation
import UIKit
import Vision

enum InkStreakISBNScannerEngine {
    static let captureQueueLabel = "inkstreak.isbn.scan"

    static var authorizationStatus: AVAuthorizationStatus {
        InkLensPermission.status
    }

    static func ensureCameraAuthorized() async -> Bool {
        await InkLensPermission.requestIfNeeded()
    }

    static func normalizedISBN(from payload: String) -> String? {
        InkISBNDecoder.parse(payload)
    }

    @MainActor
    static func makeCaptureController() -> InkBlotCaptureController {
        InkBlotCaptureController()
    }
}
