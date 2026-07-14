import AVFoundation
import UIKit
import Vision

enum InkISBNDecoder {
    static let symbologies: [VNBarcodeSymbology] = [.ean13, .ean8, .qr, .code128]

    static func parse(_ payload: String) -> String? {
        let text = payload.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        let upper = text.uppercased()
        for pattern in [#"ISBN[\s:/_-]*([0-9]{13})"#, #"ISBN[\s:/_-]*([0-9]{9}[0-9X])"#] {
            if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
               let match = regex.firstMatch(in: upper, range: NSRange(upper.startIndex..., in: upper)),
               let range = Range(match.range(at: 1), in: upper) {
                return parse(String(upper[range]))
            }
        }
        let digits = upper.filter { $0.isNumber || $0 == "X" }
        if digits.count >= 13 { return String(digits.suffix(13)) }
        if digits.count == 12 { return "0" + digits }
        if digits.count >= 10 { return String(digits.suffix(10)) }
        return nil
    }
}

enum InkLensPermission {
    static var status: AVAuthorizationStatus {
        AVCaptureDevice.authorizationStatus(for: .video)
    }

    static func requestIfNeeded() async -> Bool {
        switch status {
        case .authorized: true
        case .notDetermined:
            await withCheckedContinuation { continuation in
                AVCaptureDevice.requestAccess(for: .video) { continuation.resume(returning: $0) }
            }
        default: false
        }
    }
}

final class InkBlotFrameWatcher: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    private let normalize: @Sendable (String) -> String?
    private let emit: @Sendable (String) -> Void
    private let gate = NSLock()
    private var done = false

    init(normalize: @escaping @Sendable (String) -> String?, emit: @escaping @Sendable (String) -> Void) {
        self.normalize = normalize
        self.emit = emit
    }

    func reset() {
        gate.lock(); done = false; gate.unlock()
    }

    private func canScan() -> Bool {
        gate.lock(); defer { gate.unlock() }
        return !done
    }

    private func seal() -> Bool {
        gate.lock(); defer { gate.unlock() }
        if done { return false }
        done = true
        return true
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard canScan(), let pixel = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let request = VNDetectBarcodesRequest { [weak self] req, _ in
            guard let self, self.canScan(),
                  let hits = req.results as? [VNBarcodeObservation] else { return }
            for hit in hits.sorted(by: { Self.weight($0.symbology) < Self.weight($1.symbology) }) {
                guard let payload = hit.payloadStringValue,
                      let isbn = self.normalize(payload),
                      self.seal() else { continue }
                DispatchQueue.main.async {
                    UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                    self.emit(isbn)
                }
                return
            }
        }
        request.symbologies = InkISBNDecoder.symbologies
        try? VNImageRequestHandler(cvPixelBuffer: pixel, options: [:]).perform([request])
    }

    private static func weight(_ s: VNBarcodeSymbology) -> Int {
        switch s {
        case .ean13: 0
        case .ean8: 1
        case .qr: 2
        default: 3
        }
    }
}

final class InkBlotCaptureController: UIViewController {
    var onDetect: ((String) -> Void)?
    private let work = DispatchQueue(label: "inkstreak.blot.scan")
    private let session = AVCaptureSession()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var watcher: InkBlotFrameWatcher?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        work.async { self.wireCamera() }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        watcher?.reset()
        work.async { if !self.session.isRunning { self.session.startRunning() } }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        work.async { if self.session.isRunning { self.session.stopRunning() } }
    }

    private func wireCamera() {
        let watcher = InkBlotFrameWatcher(
            normalize: { InkISBNDecoder.parse($0) },
            emit: { [weak self] isbn in self?.onDetect?(isbn) }
        )
        self.watcher = watcher
        session.beginConfiguration()
        session.sessionPreset = .hd1280x720
        guard let cam = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: cam),
              session.canAddInput(input) else {
            session.commitConfiguration()
            return
        }
        session.addInput(input)
        let out = AVCaptureVideoDataOutput()
        out.alwaysDiscardsLateVideoFrames = true
        out.setSampleBufferDelegate(watcher, queue: work)
        guard session.canAddOutput(out) else {
            session.commitConfiguration()
            return
        }
        session.addOutput(out)
        session.commitConfiguration()
        DispatchQueue.main.async {
            let layer = AVCaptureVideoPreviewLayer(session: self.session)
            layer.videoGravity = .resizeAspectFill
            layer.frame = self.view.bounds
            self.view.layer.insertSublayer(layer, at: 0)
            self.previewLayer = layer
        }
    }
}
