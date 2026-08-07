# Ozon Packing Recorder

Production-ready iOS app for warehouse packing documentation.

**Flow:** Scan / enter Posting-ID → Confirm → Capture package photo → Record short video → Overlay (ID + timestamp + city) → Save to Documents.

Saved files are accessible via the **Files** app → *On My iPhone* → **Ozon Packing** (File Sharing enabled).

---

## Requirements

- **App Maker** (free iOS app) — build and deploy directly on-device
- Or **Xcode 15+** on macOS (Swift 5.9 / iOS 17 SDK recommended) for advanced distribution
- Physical iPhone recommended (camera + barcode scanning)
- Apple Developer account only if distributing via TestFlight / App Store
- **iOS 16.0+** deployment target

---

## Deploy with App Maker

See **[APP_MAKER_DEPLOYMENT.md](APP_MAKER_DEPLOYMENT.md)** for the complete step-by-step guide.

**Quick start:**

1. Open **App Maker** on your iPhone.
2. Tap **"Make an App"** → **"Start with existing iOS projects"**.
3. Import the `OzonPacking/` source folder (via GitHub sync or direct zip import).
4. Tap **Build** → app launches on-device.
5. Optionally **Export to real Swift code** for Xcode/TestFlight/App Store.

---

## Quick setup (new Xcode project — alternative to App Maker)

1. Open **Xcode** → **File → New → Project**
2. Choose **iOS → App**
3. Settings:
   - Product Name: `OzonPacking`
   - Team: your team
   - Organization Identifier: e.g. `com.yourcompany`
   - Interface: **SwiftUI**
   - Language: **Swift**
   - Storage: None
4. After the project is created, **delete** the default `ContentView.swift` (and any auto-generated app file if you prefer).
5. Drag the entire contents of the `OzonPacking/` source folder into the Xcode project navigator (check **Copy items if needed** and target membership).
6. In the target **Info** tab (or build settings):
   - Ensure `Info.plist` is used, or merge the privacy keys from the provided `Info.plist`.
7. Set **Deployment Target** to iOS 16.0 or later.
8. Select your development team under **Signing & Capabilities**.
9. Run on a real device.

### Required capabilities / privacy (already in Info.plist)

| Key | Purpose |
|-----|---------|
| `NSCameraUsageDescription` | Barcode + photo + video |
| `NSMicrophoneUsageDescription` | Video audio track |
| `NSLocationWhenInUseUsageDescription` | City stamp on overlays |
| `UIFileSharingEnabled` | Access saved media via Files / iTunes |

---

## Project structure

```
OzonPacking/
├── OzonPackingApp.swift          # @main entry
├── RootView.swift                # Navigation stack + session state
├── Models.swift                  # PackingSession model
├── Info.plist
├── Views/
│   ├── HomeView.swift
│   ├── BarcodeScannerView.swift
│   ├── ConfirmIDView.swift
│   ├── PhotoCaptureView.swift
│   ├── VideoCaptureView.swift
│   ├── SavingView.swift
│   └── SuccessView.swift
├── Services/
│   ├── BarcodeScannerController.swift   # AVCaptureMetadataOutput
│   ├── VideoRecorder.swift
│   └── LocationManager.swift
└── Helpers/
    ├── CameraPreviewView.swift
    └── OverlayHelpers.swift             # Photo/video overlays + save
```

---

## What was fixed & enhanced (v2 — from original sources)

### Bug fixes

| Issue | Fix |
|-------|-----|
| `VideoCaptureView.swift` contained Info.plist XML | Recreated proper video capture UI |
| Vision barcode detection every frame | Switched to `AVCaptureMetadataOutput` (faster, lower battery) |
| No audio on video | Optional microphone input added |
| Fragile navigation on Rescan | Clean path reset to `[.scan]` |
| Video orientation often wrong after overlay | Transform-aware render size + layer instruction |
| Weak permission handling | Explicit camera / mic / location flows + manual fallback |
| Session defaults | City from Core Location; model has paths after save |
| Missing production structure | Clean folders, shared preview, Info.plist, README |

### v2 enhancements

| Issue | Fix |
|-------|-----|
| **iOS 16 incompatibility**: `.onChange(of:) { _, new in }` is iOS 17+ only | Changed to single-parameter `.onChange(of:) { new in }` for iOS 16+ |
| **City staleness**: city copied at Start could stay "Unknown" if location resolved later | Pass live `LocationManager.city` to `SavingView` — overlay uses most recent value |
| **Photo step had no camera permission check**: denied camera led to broken UI | Added `AVCaptureDevice.authorizationStatus` check + "Open Settings" link |
| **Video record button tappable before session ready** | Added `isSessionConfigured` / `isSessionRunning` published states; button disabled until ready |
| **`stopSession()` could stop capture while recording still finalizing** | Deferred session stop until `AVCaptureFileOutputRecordingDelegate` confirms file is saved |
| **Outdated `armv7` in `UIRequiredDeviceCapabilities`** | Removed — armv7 hasn't been supported since iOS 11 |
| **Video overlay at top, photo at bottom — inconsistent** | Video overlay now positioned at the bottom to match photo |
| **Overlay text hard to read on bright backgrounds** | Added translucent black background strip (45% opacity) behind overlay text on both photo and video |
| **Duplicate Posting IDs on same day overwrote previous files** | Auto-suffix: both photo and video get same suffix (`_2`, `_3`, etc.) via pair-level resolver |
| **Filename sanitization only handled `/` and `:`** | Now strips all invalid filesystem characters (`\ ? % * | " < >`) and replaces spaces with underscores |
| **`CameraPreviewView` could add duplicate sublayers** | `updateUIView` now checks if layer reference changed before adding |
| **`BarcodeScannerController.start()` could race with async config** | Added `isConfigured` guard — `start()` waits for configuration to complete |
| **Video permission flow was convoluted** | Simplified: request video first, then audio (optional), then start session |
| **No "Open Settings" link when permissions denied** | Added deep-link to Settings for camera and video permission denied states |

---

## Output layout on device

```
Documents/
└── yyyy-MM-dd/
    └── <Posting-ID>/
        ├── <Posting-ID>.jpg
        └── <Posting-ID>.mov
```

For repeated Posting IDs on the same day:

```
Documents/
└── 2025-08-08/
    └── 12345678-0001-1/
        ├── 12345678-0001-1.jpg
        ├── 12345678-0001-1_2.jpg
        ├── 12345678-0001-1.mov
        └── 12345678-0001-1_2.mov
```

Both media files have a bottom overlay with translucent background:
`PostingID  |  yyyy-MM-dd HH:mm  |  City`

---

## Deploy

### App Maker (on-device)

1. Open App Maker → **Make an App** → **Start with existing iOS projects**
2. Import source (GitHub sync or zip)
3. Build → Run
4. Optionally export to Swift code for Xcode

### Development (Xcode)

- Connect iPhone → select device in Xcode → Run (⌘R).

### Ad-hoc / internal

1. Archive (Product → Archive)
2. Distribute App → Ad Hoc or Enterprise
3. Install via Apple Configurator / MDM / link

### TestFlight / App Store

1. Archive
2. Distribute → App Store Connect
3. Submit for review (include privacy descriptions matching Info.plist)

---

## Notes

- Portrait orientation is enforced on iPhone for consistent warehouse use.
- Barcode types: EAN, UPC, Code 39/93/128, ITF, QR, PDF417, Aztec, DataMatrix.
- If location is denied, city falls back to `"Unknown"`.
- Camera denial automatically switches the scanner to manual entry.
- All camera/microphone permission denials show an "Open Settings" link.

---

## License

Internal / warehouse use. Adapt bundle ID and team for your organization.
