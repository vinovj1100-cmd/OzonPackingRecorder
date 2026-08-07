import SwiftUI

enum Screen: Hashable {
    case scan
    case confirm
    case photo
    case video
    case saving
    case success
}

struct RootView: View {
    @State private var session = PackingSession()
    @State private var path: [Screen] = []
    @StateObject private var locationManager = LocationManager()

    var body: some View {
        NavigationStack(path: $path) {
            HomeView {
                session = PackingSession()
                session.city = locationManager.city
                path.append(.scan)
            }
            .navigationDestination(for: Screen.self) { screen in
                switch screen {
                case .scan:
                    BarcodeScannerView { code in
                        session.postingID = code
                        path.append(.confirm)
                    }
                    .navigationBarBackButtonHidden(true)

                case .confirm:
                    ConfirmIDView(
                        postingID: session.postingID,
                        onConfirm: { path.append(.photo) },
                        onRescan: {
                            session.postingID = ""
                            // Return to scan screen cleanly
                            path = [.scan]
                        }
                    )

                case .photo:
                    PhotoCaptureView { image in
                        session.photo = image
                        path.append(.video)
                    }

                case .video:
                    VideoCaptureView { url in
                        session.videoURL = url
                        path.append(.saving)
                    }

                case .saving:
                    // Refresh city from live location manager right before saving
                    // so the overlay reflects the most recently resolved city.
                    SavingView(session: session, city: locationManager.city) { saved in
                        session = saved
                        path.append(.success)
                    }
                    .navigationBarBackButtonHidden(true)

                case .success:
                    SuccessView(session: session) {
                        path = []
                    }
                    .navigationBarBackButtonHidden(true)
                }
            }
        }
        .onAppear {
            locationManager.requestLocationIfNeeded()
        }
    }
}
