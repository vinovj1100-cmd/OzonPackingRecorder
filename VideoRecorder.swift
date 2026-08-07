import AVFoundation
import UIKit

final class VideoRecorder: NSObject, ObservableObject {
    @Published var isRecording = false
    @Published var previewLayer: AVCaptureVideoPreviewLayer?
    @Published private(set) var isSessionConfigured = false
    @Published private(set) var isSessionRunning = false

    private let session = AVCaptureSession()
    private let movieOutput = AVCaptureMovieFileOutput()
    private let sessionQueue = DispatchQueue(label: "com.ozonpacking.video.session")
    private var completion: ((URL?) -> Void)?
    private var pendingStopSession = false

    // Queue-owned flags — read/written only on sessionQueue to avoid
    // races between configureSession() and startSession().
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

            // Video input
            if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
               let input = try? AVCaptureDeviceInput(device: device),
               self.session.canAddInput(input) {
                self.session.addInput(input)
            }

            // Audio input (optional – app still works without mic permission)
            if let audioDevice = AVCaptureDevice.default(for: .audio),
               let audioInput = try? AVCaptureDeviceInput(device: audioDevice),
               self.session.canAddInput(audioInput) {
                self.session.addInput(audioInput)
            }

            if self.session.canAddOutput(self.movieOutput) {
                self.session.addOutput(self.movieOutput)
                if let connection = self.movieOutput.connection(with: .video),
                   connection.isVideoOrientationSupported {
                    connection.videoOrientation = .portrait
                }
            }

            self.session.commitConfiguration()
            self.configuredOnQueue = true

            let layer = AVCaptureVideoPreviewLayer(session: self.session)
            layer.videoGravity = .resizeAspectFill
            DispatchQueue.main.async {
                self.previewLayer = layer
                self.isSessionConfigured = true
            }

            // If startSession() was called before configuration finished.
            self.processPendingStart()
        }
    }

    private func processPendingStart() {
        // Must be called on sessionQueue.
        if pendingStart && !session.isRunning {
            session.startRunning()
            DispatchQueue.main.async {
                self.isSessionRunning = true
            }
        }
        pendingStart = false
    }

    func startSession() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if self.configuredOnQueue {
                guard self.session.isRunning == false else { return }
                self.session.startRunning()
                DispatchQueue.main.async {
                    self.isSessionRunning = true
                }
            } else {
                // Configuration still in progress — defer.
                self.pendingStart = true
            }
        }
    }

    func stopSession() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if self.movieOutput.isRecording {
                // Recording is still active — defer session stop until the
                // recording delegate confirms the file is finalized.
                self.pendingStopSession = true
                self.movieOutput.stopRecording()
            } else {
                if self.session.isRunning {
                    self.session.stopRunning()
                    DispatchQueue.main.async {
                        self.isSessionRunning = false
                    }
                }
            }
        }
    }

    func startRecording(completion: @escaping (URL?) -> Void) {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            guard self.configuredOnQueue, self.session.isRunning else { return }
            guard !self.movieOutput.isRecording else { return }

            // Update orientation just before recording
            if let connection = self.movieOutput.connection(with: .video),
               connection.isVideoOrientationSupported {
                connection.videoOrientation = Self.currentVideoOrientation()
            }

            self.completion = completion
            let tempURL = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString)
                .appendingPathExtension("mov")

            self.movieOutput.startRecording(to: tempURL, recordingDelegate: self)
            DispatchQueue.main.async {
                self.isRecording = true
            }
        }
    }

    func stopRecording() {
        sessionQueue.async { [weak self] in
            guard let self, self.movieOutput.isRecording else { return }
            self.movieOutput.stopRecording()
        }
    }

    private static func currentVideoOrientation() -> AVCaptureVideoOrientation {
        // Prefer interface orientation when available
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        if let orientation = scenes.first?.interfaceOrientation {
            switch orientation {
            case .portrait: return .portrait
            case .portraitUpsideDown: return .portraitUpsideDown
            case .landscapeLeft: return .landscapeLeft
            case .landscapeRight: return .landscapeRight
            default: break
            }
        }
        return .portrait
    }
}

extension VideoRecorder: AVCaptureFileOutputRecordingDelegate {
    func fileOutput(
        _ output: AVCaptureFileOutput,
        didFinishRecordingTo outputFileURL: URL,
        from connections: [AVCaptureConnection],
        error: Error?
    ) {
        DispatchQueue.main.async {
            self.isRecording = false
            self.completion?(error == nil ? outputFileURL : nil)
            self.completion = nil
        }

        // If stopSession was requested while recording was active, stop the
        // session now that the recording is finalized.
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if self.pendingStopSession {
                self.pendingStopSession = false
                if self.session.isRunning {
                    self.session.stopRunning()
                    DispatchQueue.main.async {
                        self.isSessionRunning = false
                    }
                }
            }
        }
    }
}
