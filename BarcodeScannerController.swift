import AVFoundation
import UIKit

/// High-performance barcode scanner using AVCaptureMetadataOutput
/// (preferred over Vision frame-by-frame for battery and latency).
final class BarcodeScannerController: NSObject, ObservableObject {
    @Published var previewLayer: AVCaptureVideoPreviewLayer?
    @Published var detectedCode: String?
    @Published private(set) var isConfigured = false

    private let session = AVCaptureSession()
    private let metadataOutput = AVCaptureMetadataOutput()
    private let sessionQueue = DispatchQueue(label: "com.ozonpacking.barcode.session")

    // Queue-owned flags — read/written only on sessionQueue to avoid
    // races between configureSession() and start()/stop().
    private var configuredOnQueue = false
    private var pendingStart = false

    override init() {
        super.init()
        configureSession()
    }

    private func configureSession() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.session.beginConfiguration()
            self.session.sessionPreset = .high

            guard
                let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                let input = try? AVCaptureDeviceInput(device: device),
                self.session.canAddInput(input)
            else {
                self.session.commitConfiguration()
                self.configuredOnQueue = true
                self.processPendingStart()
                DispatchQueue.main.async { self.isConfigured = true }
                return
            }

            self.session.addInput(input)

            if self.session.canAddOutput(self.metadataOutput) {
                self.session.addOutput(self.metadataOutput)
                self.metadataOutput.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
                // Common shipping / logistics barcodes
                let types: [AVMetadataObject.ObjectType] = [
                    .ean8, .ean13, .upce, .code39, .code93, .code128,
                    .interleaved2of5, .itf14, .qr, .pdf417, .aztec, .dataMatrix
                ]
                self.metadataOutput.metadataObjectTypes = types.filter {
                    self.metadataOutput.availableMetadataObjectTypes.contains($0)
                }
            }

            self.session.commitConfiguration()
            self.configuredOnQueue = true

            let layer = AVCaptureVideoPreviewLayer(session: self.session)
            layer.videoGravity = .resizeAspectFill
            DispatchQueue.main.async {
                self.previewLayer = layer
                self.isConfigured = true
            }

            // If start() was called before configuration finished, start now.
            self.processPendingStart()
        }
    }

    private func processPendingStart() {
        // Must be called on sessionQueue
        if pendingStart && !session.isRunning {
            session.startRunning()
        }
        pendingStart = false
    }

    func start() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if self.configuredOnQueue {
                guard !self.session.isRunning else { return }
                self.session.startRunning()
            } else {
                // Configuration still in progress — defer until it completes.
                self.pendingStart = true
            }
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else { return }
            self.session.stopRunning()
        }
    }
}

extension BarcodeScannerController: AVCaptureMetadataOutputObjectsDelegate {
    func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {
        guard
            let object = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
            let value = object.stringValue,
            !value.isEmpty
        else { return }

        // Keep updating so user sees the latest stable read
        if detectedCode != value {
            detectedCode = value
        }
    }
}
