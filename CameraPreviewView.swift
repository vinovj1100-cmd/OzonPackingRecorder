import SwiftUI
import AVFoundation

/// Shared camera preview for barcode scanner and video recorder.
struct CameraPreviewView: UIViewRepresentable {
    let previewLayer: AVCaptureVideoPreviewLayer

    func makeUIView(context: Context) -> PreviewUIView {
        let view = PreviewUIView()
        view.previewLayer = previewLayer
        view.layer.addSublayer(previewLayer)
        return view
    }

    func updateUIView(_ uiView: PreviewUIView, context: Context) {
        // Only update if the layer reference has actually changed —
        // prevents adding duplicate sublayers on re-renders.
        if uiView.previewLayer !== previewLayer {
            uiView.previewLayer?.removeFromSuperlayer()
            uiView.previewLayer = previewLayer
            uiView.layer.addSublayer(previewLayer)
        }
        DispatchQueue.main.async {
            previewLayer.frame = uiView.bounds
        }
    }

    final class PreviewUIView: UIView {
        var previewLayer: AVCaptureVideoPreviewLayer?

        override func layoutSubviews() {
            super.layoutSubviews()
            previewLayer?.frame = bounds
        }
    }
}
