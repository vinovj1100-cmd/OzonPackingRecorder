# App Maker Deployment Guide

This guide walks you through importing, building, and deploying the **Ozon Packing Recorder** iOS app using [App Maker](https://apps.apple.com/us/app/app-maker/id6504248524).

---

## Prerequisites

- **App Maker** installed on your iPhone or iPad (free from the App Store)
- An iPhone or iPad running **iOS 16.0+**
- The enhanced `OzonPacking.zip` from this package

---

## Step 1 — Start with an Existing Project

1. Open **App Maker** on your device.
2. On the welcome screen, tap **"Make an App"**.
3. Choose **"Start with existing iOS projects"** (one of the three features listed on the welcome screen).

> App Maker supports importing existing Swift/SwiftUI source code and building it directly on-device.

---

## Step 2 — Import the Source Code

### Option A — GitHub Sync (recommended)

App Maker automatically syncs projects with GitHub.

1. Push the contents of the `OzonPacking/` folder to a GitHub repository:
   ```bash
   cd OzonPacking
   git init
   git add .
   git commit -m "Ozon Packing Recorder — enhanced"
   git branch -M main
   git remote add origin https://github.com/<your-username>/OzonPacking.git
   git push -U origin main
   ```
2. In App Maker, connect your GitHub account.
3. Select the `OzonPacking` repository from the project list.
4. App Maker will sync the source code automatically.

### Option B — Direct Import

1. Transfer the `OzonPacking.zip` to your iPhone (AirDrop, iCloud Drive, Files app).
2. In App Maker, choose **Import Project**.
3. Select the zip file from the Files app.
4. App Maker will extract and load the project.

---

## Step 3 — Configure Project Settings

After import, verify the following in App Maker's project settings:

| Setting | Value |
|---------|-------|
| Product Name | `OzonPacking` |
| Bundle Identifier | `com.yourcompany.OzonPacking` (change to your org) |
| Display Name | `Ozon Packing` |
| Deployment Target | iOS 16.0 |
| Interface | SwiftUI |
| Language | Swift 5 |

### Info.plist Privacy Keys (already configured)

These keys are included in `Info.plist` and are required for App Store review:

| Key | Purpose |
|-----|---------|
| `NSCameraUsageDescription` | Barcode scanning, photo and video capture |
| `NSMicrophoneUsageDescription` | Audio track during video recording |
| `NSLocationWhenInUseUsageDescription` | City name stamp on overlays |
| `UIFileSharingEnabled` | Access saved media via the Files app |
| `LSSupportsOpeningDocumentsInPlace` | Allow Files app to browse documents |

---

## Step 4 — Build and Run

1. In App Maker, tap **Build** (or **Run**).
2. App Maker compiles the SwiftUI code on-device.
3. The app will launch in preview mode.

### What to test

- **Barcode Scanner**: Scan a logistics barcode (Code 128, QR, EAN, etc.)
- **Manual Entry**: Switch to Manual mode and type a Posting-ID
- **Photo Capture**: Take a package photo with the camera
- **Video Recording**: Record a short video of the package
- **Overlay**: Verify the overlay text (Posting-ID, timestamp, city) appears at the bottom of both photo and video
- **Save**: Check that files appear in Files app → On My iPhone → Ozon Packing

---

## Step 5 — Export to Swift Code (optional)

App Maker lets you export to real Swift code at any time:

1. Open the project in App Maker.
2. Tap the **Export** button (or **Share → Export to Xcode**).
3. App Maker generates a standard Xcode project with all source files.
4. Open the exported project in Xcode on a Mac for advanced features, archiving, or App Store submission.

---

## Step 6 — Deploy via TestFlight / App Store

To distribute beyond your device:

1. **Export to Xcode** (Step 5 above) on a Mac.
2. In Xcode:
   - Select your development team under **Signing & Capabilities**.
   - Archive the project: **Product → Archive**.
   - In the Organizer window: **Distribute App → App Store Connect**.
3. In **App Store Connect**:
   - Create a new App with the Bundle Identifier from Step 3.
   - Upload the build.
   - Add screenshots, description, and privacy policy.
   - Submit for review.

> Ensure your privacy descriptions in `Info.plist` match exactly what App Store Connect expects.

---

## Step 7 — Ad-Hoc / Enterprise Distribution (alternative)

For internal warehouse distribution without the App Store:

1. Export to Xcode on a Mac.
2. Archive → **Distribute App → Ad Hoc** or **Enterprise**.
3. Install via Apple Configurator, MDM, or a direct download link.

---

## File Sharing Access

Saved packing records are accessible via:

```
Files app → On My iPhone → Ozon Packing → Documents → yyyy-MM-dd → PostingID →
    ├── PostingID.jpg
    └── PostingID.mov
```

If a posting ID is recorded multiple times on the same day, duplicate files are automatically suffixed:

```
    ├── PostingID.jpg
    ├── PostingID_2.jpg
    ├── PostingID.mov
    └── PostingID_2.mov
```

---

## Troubleshooting

| Issue | Solution |
|-------|----------|
| Camera shows black screen | Check Settings → Ozon Packing → Camera is enabled |
| City shows "Unknown" | Enable Location in Settings → Ozon Packing → Location → While Using |
| Barcode not detected | Ensure good lighting; try Manual entry as fallback |
| Video has no audio | Enable Microphone in Settings → Ozon Packing |
| Build fails in App Maker | Ensure iOS 16+ is installed; check that all `.swift` files imported correctly |
| Files not visible in Files app | Ensure `UIFileSharingEnabled` and `LSSupportsOpeningDocumentsInPlace` are in Info.plist |

---

## Project Structure

```
OzonPacking/
├── OzonPackingApp.swift              # @main entry point
├── RootView.swift                    # NavigationStack + session state
├── Models.swift                      # PackingSession model
├── Info.plist                        # Privacy keys + file sharing
├── Views/
│   ├── HomeView.swift                # Start screen with date
│   ├── BarcodeScannerView.swift      # Camera + manual entry
│   ├── ConfirmIDView.swift           # Confirm scanned ID
│   ├── PhotoCaptureView.swift       # UIImagePickerController photo
│   ├── VideoCaptureView.swift       # AVCaptureSession video
│   ├── SavingView.swift             # Overlay + save progress
│   └── SuccessView.swift            # Completion summary
├── Services/
│   ├── BarcodeScannerController.swift   # AVCaptureMetadataOutput
│   ├── VideoRecorder.swift              # AVCaptureMovieFileOutput
│   └── LocationManager.swift           # CLGeocoder city lookup
└── Helpers/
    ├── CameraPreviewView.swift          # UIViewRepresentable preview
    └── OverlayHelpers.swift             # Photo/video overlays + file save
```
