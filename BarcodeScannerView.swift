import SwiftUI
import AVFoundation

struct BarcodeScannerView: View {
    let onScanned: (String) -> Void

    @StateObject private var controller = BarcodeScannerController()
    @State private var manualCode: String = ""
    @State private var useCamera = true
    @State private var cameraDenied = false

    var body: some View {
        VStack(spacing: 16) {
            Text("Posting-ID")
                .font(.title2)
                .fontWeight(.semibold)

            Picker("", selection: $useCamera) {
                Text("Camera").tag(true)
                Text("Manual").tag(false)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .disabled(cameraDenied)

            if useCamera && !cameraDenied {
                ZStack {
                    if let layer = controller.previewLayer {
                        CameraPreviewView(previewLayer: layer)
                            .frame(height: 280)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    } else {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color.black.opacity(0.85))
                            .frame(height: 280)
                            .overlay(
                                ProgressView()
                                    .tint(.white)
                            )
                    }

                    // Scan frame guide
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.green.opacity(0.8), lineWidth: 2)
                        .frame(width: 260, height: 120)

                    VStack {
                        Spacer()
                        Text(controller.detectedCode ?? "Align barcode in frame")
                            .font(.headline)
                            .lineLimit(1)
                            .padding(10)
                            .frame(maxWidth: .infinity)
                            .background(Color.black.opacity(0.65))
                            .foregroundStyle(.white)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(.horizontal)

                Button {
                    if let code = controller.detectedCode?
                        .trimmingCharacters(in: .whitespacesAndNewlines),
                       !code.isEmpty {
                        onScanned(code)
                    }
                } label: {
                    Label("Use Detected Code", systemImage: "checkmark.circle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(controller.detectedCode == nil)
                .padding(.horizontal)
            } else {
                if cameraDenied {
                    Text("Camera access denied. Enter Posting-ID manually.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                TextField("Enter Posting-ID", text: $manualCode)
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(.asciiCapable)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .onSubmit {
                        let trimmed = manualCode.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        onScanned(trimmed)
                    }
                    .padding(.horizontal)

                Button {
                    let trimmed = manualCode.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    onScanned(trimmed)
                } label: {
                    Label("Use This Posting-ID", systemImage: "arrow.right.circle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(manualCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .padding(.horizontal)
            }

            Spacer()
        }
        .padding(.top)
        .onAppear {
            requestCameraAndStart()
        }
        .onDisappear {
            controller.stop()
        }
        // iOS 16 compatible onChange (single-parameter closure)
        .onChange(of: useCamera) { enabled in
            if enabled && !cameraDenied {
                controller.start()
            } else {
                controller.stop()
            }
        }
    }

    private func requestCameraAndStart() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            controller.start()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if granted {
                        controller.start()
                    } else {
                        cameraDenied = true
                        useCamera = false
                    }
                }
            }
        default:
            cameraDenied = true
            useCamera = false
        }
    }
}
