import SwiftUI
import UIKit
import AVFoundation

struct PhotoCaptureView: View {
    let onCaptured: (UIImage) -> Void

    @State private var showCamera = false
    @State private var image: UIImage?
    @State private var cameraUnavailable = false
    @State private var cameraDenied = false

    var body: some View {
        VStack(spacing: 16) {
            Text("Capture Package Photo")
                .font(.title2)
                .fontWeight(.semibold)

            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 320)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(.horizontal)
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.secondarySystemBackground))
                    .frame(height: 260)
                    .overlay {
                        VStack(spacing: 8) {
                            Image(systemName: "camera.fill")
                                .font(.largeTitle)
                                .foregroundStyle(.secondary)
                            Text("No photo captured")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal)
            }

            if cameraUnavailable {
                Text("Camera not available on this device.")
                    .font(.subheadline)
                    .foregroundStyle(.red)
            }

            if cameraDenied {
                VStack(spacing: 8) {
                    Text("Camera permission denied.")
                        .font(.subheadline)
                        .foregroundStyle(.red)

                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        Button("Open Settings") {
                            UIApplication.shared.open(url)
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            }

            Button {
                openCamera()
            } label: {
                Label(image == nil ? "Open Camera" : "Retake Photo", systemImage: "camera")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(cameraDenied || cameraUnavailable)
            .padding(.horizontal)

            if let image {
                Button {
                    onCaptured(image)
                } label: {
                    Label("Use This Photo", systemImage: "checkmark.circle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .padding(.horizontal)
            }

            Spacer()
        }
        .padding(.top)
        .sheet(isPresented: $showCamera) {
            ImagePicker(image: $image)
                .ignoresSafeArea()
        }
        .onAppear {
            checkCameraPermission()
        }
    }

    // MARK: - Permission handling

    private func checkCameraPermission() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            break
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    if !granted {
                        cameraDenied = true
                    }
                }
            }
        case .denied, .restricted:
            cameraDenied = true
        @unknown default:
            cameraDenied = true
        }
    }

    private func openCamera() {
        guard !cameraDenied else { return }
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            showCamera = true
        } else {
            cameraUnavailable = true
        }
    }
}

// MARK: - UIImagePickerController wrapper

struct ImagePicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.cameraCaptureMode = .photo
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: ImagePicker

        init(_ parent: ImagePicker) {
            self.parent = parent
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let img = info[.originalImage] as? UIImage {
                parent.image = img
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
