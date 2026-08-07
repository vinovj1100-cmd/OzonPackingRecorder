import SwiftUI

struct SavingView: View {
    var session: PackingSession
    let city: String
    let onFinished: (PackingSession) -> Void

    @State private var isSaving = true
    @State private var errorMessage: String?
    @State private var statusText = "Applying overlay and saving…"

    var body: some View {
        VStack(spacing: 20) {
            Text("Saving Session")
                .font(.title2)
                .fontWeight(.semibold)

            if isSaving {
                ProgressView(statusText)
                    .padding()
            } else if let errorMessage {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.largeTitle)
                    .foregroundStyle(.orange)

                Text(errorMessage)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                Button("Retry") {
                    startSaving()
                }
                .buttonStyle(.borderedProminent)
            }

            Spacer()
        }
        .padding()
        .onAppear {
            startSaving()
        }
    }

    private func startSaving() {
        guard let photo = session.photo, let videoURL = session.videoURL else {
            isSaving = false
            errorMessage = "Missing photo or video"
            return
        }

        isSaving = true
        errorMessage = nil
        statusText = "Applying overlay and saving…"

        // Use the most recently resolved city (live from LocationManager)
        let effectiveCity = city.isEmpty ? "Unknown" : city
        let overlay = overlayString(postingID: session.postingID, city: effectiveCity)
        let photoWithOverlay = overlayOnPhoto(image: photo, text: overlay)

        statusText = "Processing video…"

        overlayOnVideo(inputURL: videoURL, text: overlay) { processedURL in
            guard let processedURL else {
                self.isSaving = false
                self.errorMessage = "Video overlay failed"
                return
            }

            self.statusText = "Writing files…"

            do {
                let paths = try saveMedia(
                    postingID: self.session.postingID,
                    photo: photoWithOverlay,
                    videoURL: processedURL
                )

                var updated = self.session
                updated.city = effectiveCity
                updated.savedAt = Date()
                updated.photoPath = paths.photoURL
                updated.videoPath = paths.videoURL
                self.isSaving = false
                self.onFinished(updated)
            } catch {
                self.isSaving = false
                self.errorMessage = "Saving failed: \(error.localizedDescription)"
            }
        }
    }
}
