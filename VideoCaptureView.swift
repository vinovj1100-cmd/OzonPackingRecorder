import SwiftUI
import AVFoundation

struct VideoCaptureView: View {
    let onRecorded: (URL) -> Void

    @StateObject private var recorder = VideoRecorder()
    @State private var recordedURL: URL?
    @State private var errorMessage: String?
    @State private var permissionDenied = false
    @State private var permissionsRequested = false

    var body: some View {
        VStack(spacing: 16) {
            Text("Record Package Video")
                .font(.title2)
                .fontWeight(.semibold)

            ZStack {
                if let layer = recorder.previewLayer {
                    CameraPreviewView(previewLayer: layer)
                        .frame(height: 360)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                } else {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.black.opacity(0.85))
                        .frame(height: 360)
                        .overlay(ProgressView().tint(.white))
                }

                // Recording indicator
                if recorder.isRecording {
                    VStack {
                        HStack {
                            Circle()
                                .fill(Color.red)
                                .frame(width: 12, height: 12)
                            Text("REC")
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                            Spacer()
                        }
                        .padding(12)
                        Spacer()
                    }
                }
            }
            .padding(.horizontal)

            if let errorMessage {
                Text(errorMessage)
                    .font(.subheadline)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }

            if permissionDenied {
                VStack(spacing: 8) {
                    Text("Camera / Microphone permission denied.")
                        .font(.subheadline)
                        .foregroundStyle(.red)

                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        Button("Open Settings") {
                            UIApplication.shared.open(url)
                        }
                        .buttonStyle(.bordered)
                    }
                }
            }

            HStack(spacing: 16) {
                if recorder.isRecording {
                    Button {
                        recorder.stopRecording()
                    } label: {
                        Label("Stop", systemImage: "stop.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                } else if recordedURL == nil {
                    Button {
                        startRecording()
                    } label: {
                        Label("Start Recording", systemImage: "record.circle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(permissionDenied || !recorder.isSessionRunning)
                } else {
                    Button {
                        recordedURL = nil
                        errorMessage = nil
                        startRecording()
                    } label: {
                        Label("Re-record", systemImage: "arrow.counterclockwise")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .disabled(!recorder.isSessionRunning)
                }
            }
            .padding(.horizontal)

            if let url = recordedURL {
                Button {
                    onRecorded(url)
                } label: {
                    Label("Use This Video", systemImage: "checkmark.circle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .padding(.horizontal)
            }

            Spacer()
        }
        .padding(.top)
        .onAppear {
            requestPermissionsAndStart()
        }
        .onDisappear {
            recorder.stopSession()
        }
    }

    private func requestPermissionsAndStart() {
        let videoStatus = AVCaptureDevice.authorizationStatus(for: .video)
        let audioStatus = AVCaptureDevice.authorizationStatus(for: .audio)

        func startVideoSession() {
            recorder.startSession()
            // Audio is optional; if not authorized, video-only is fine.
            permissionsRequested = true
        }

        func requestAudioThenStart() {
            if audioStatus == .notDetermined {
                AVCaptureDevice.requestAccess(for: .audio) { _ in
                    DispatchQueue.main.async { startVideoSession() }
                }
            } else {
                startVideoSession()
            }
        }

        if videoStatus == .authorized {
            requestAudioThenStart()
        } else if videoStatus == .notDetermined {
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if granted {
                        requestAudioThenStart()
                    } else {
                        permissionDenied = true
                    }
                }
            }
        } else {
            // denied or restricted
            permissionDenied = true
        }
    }

    private func startRecording() {
        errorMessage = nil
        recorder.startRecording { url in
            if let url {
                recordedURL = url
            } else {
                errorMessage = "Recording failed. Please try again."
            }
        }
    }
}
