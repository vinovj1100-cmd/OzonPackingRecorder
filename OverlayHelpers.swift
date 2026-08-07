import UIKit
import AVFoundation

// MARK: - Overlay text

func overlayString(postingID: String, city: String) -> String {
    let formatter = DateFormatter()
    formatter.dateFormat = "yyyy-MM-dd HH:mm"
    let dateString = formatter.string(from: Date())
    return "\(postingID)  |  \(dateString)  |  \(city)"
}

// MARK: - Photo overlay (bottom, right-aligned with translucent background strip)

func overlayOnPhoto(image: UIImage, text: String) -> UIImage {
    let renderer = UIGraphicsImageRenderer(size: image.size)
    return renderer.image { _ in
        image.draw(at: .zero)

        let fontSize = max(14, image.size.width * 0.035)
        let padding: CGFloat = max(16, image.size.width * 0.03)
        let textHeight = fontSize * 1.6

        // Translucent background strip at the bottom for readability
        let bgRect = CGRect(
            x: 0,
            y: image.size.height - textHeight - padding * 1.5,
            width: image.size.width,
            height: textHeight + padding * 1.5
        )
        UIColor.black.withAlphaComponent(0.45).setFill()
        UIRectFill(bgRect)

        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .right

        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: fontSize),
            .foregroundColor: UIColor.white,
            .strokeColor: UIColor.black,
            .strokeWidth: -2.5,
            .paragraphStyle: paragraph
        ]

        let rect = CGRect(
            x: padding,
            y: image.size.height - textHeight - padding,
            width: image.size.width - padding * 2,
            height: textHeight
        )

        text.draw(in: rect, withAttributes: attributes)
    }
}

// MARK: - Video overlay with correct orientation handling (bottom-right)

func overlayOnVideo(inputURL: URL, text: String, completion: @escaping (URL?) -> Void) {
    let asset = AVAsset(url: inputURL)

    guard let videoTrack = asset.tracks(withMediaType: .video).first else {
        completion(nil)
        return
    }

    let composition = AVMutableComposition()
    guard let compTrack = composition.addMutableTrack(
        withMediaType: .video,
        preferredTrackID: kCMPersistentTrackID_Invalid
    ) else {
        completion(nil)
        return
    }

    do {
        try compTrack.insertTimeRange(
            CMTimeRange(start: .zero, duration: asset.duration),
            of: videoTrack,
            at: .zero
        )
    } catch {
        completion(nil)
        return
    }

    // Copy audio if present
    if let audioTrack = asset.tracks(withMediaType: .audio).first,
       let compAudio = composition.addMutableTrack(
            withMediaType: .audio,
            preferredTrackID: kCMPersistentTrackID_Invalid
       ) {
        try? compAudio.insertTimeRange(
            CMTimeRange(start: .zero, duration: asset.duration),
            of: audioTrack,
            at: .zero
        )
    }

    let transform = videoTrack.preferredTransform
    let naturalSize = videoTrack.naturalSize

    // Compute display size after transform (handles portrait recordings)
    var renderSize = CGSize(width: abs(naturalSize.width), height: abs(naturalSize.height))
    let isPortrait = abs(transform.b) == 1 && abs(transform.c) == 1
    if isPortrait {
        renderSize = CGSize(width: abs(naturalSize.height), height: abs(naturalSize.width))
    }

    let fontSize = max(18, renderSize.width * 0.04)
    let textHeight = fontSize * 1.8
    let bottomMargin: CGFloat = max(20, renderSize.height * 0.04)

    // Translucent background strip at the bottom of the video
    let bgLayer = CALayer()
    bgLayer.backgroundColor = UIColor.black.withAlphaComponent(0.45).cgColor
    bgLayer.frame = CGRect(
        x: 0,
        y: renderSize.height - textHeight - bottomMargin * 1.5,
        width: renderSize.width,
        height: textHeight + bottomMargin * 1.5
    )

    let textLayer = CATextLayer()
    textLayer.string = text
    textLayer.font = UIFont.boldSystemFont(ofSize: fontSize) as CFTypeRef
    textLayer.fontSize = fontSize
    textLayer.alignmentMode = .right
    textLayer.foregroundColor = UIColor.white.cgColor
    textLayer.shadowOpacity = 0.9
    textLayer.shadowRadius = 3
    textLayer.shadowOffset = CGSize(width: 0, height: 1)
    textLayer.shadowColor = UIColor.black.cgColor
    textLayer.contentsScale = UIScreen.main.scale
    // Position at the BOTTOM of the video (matching the photo overlay)
    textLayer.frame = CGRect(
        x: 20,
        y: renderSize.height - textHeight - bottomMargin,
        width: renderSize.width - 40,
        height: textHeight
    )

    let parentLayer = CALayer()
    let videoLayer = CALayer()
    parentLayer.frame = CGRect(origin: .zero, size: renderSize)
    videoLayer.frame = CGRect(origin: .zero, size: renderSize)
    parentLayer.addSublayer(videoLayer)
    parentLayer.addSublayer(bgLayer)
    parentLayer.addSublayer(textLayer)

    let videoComposition = AVMutableVideoComposition()
    videoComposition.renderSize = renderSize
    videoComposition.frameDuration = CMTime(value: 1, timescale: 30)
    videoComposition.animationTool = AVVideoCompositionCoreAnimationTool(
        postProcessingAsVideoLayer: videoLayer,
        in: parentLayer
    )

    let instruction = AVMutableVideoCompositionInstruction()
    instruction.timeRange = CMTimeRange(start: .zero, duration: asset.duration)

    let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: compTrack)
    // Apply original transform so orientation is correct
    layerInstruction.setTransform(transform, at: .zero)
    instruction.layerInstructions = [layerInstruction]
    videoComposition.instructions = [instruction]

    let outputURL = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString)
        .appendingPathExtension("mov")

    guard let exporter = AVAssetExportSession(
        asset: composition,
        presetName: AVAssetExportPresetHighestQuality
    ) else {
        completion(nil)
        return
    }

    exporter.outputURL = outputURL
    exporter.outputFileType = .mov
    exporter.videoComposition = videoComposition

    exporter.exportAsynchronously {
        DispatchQueue.main.async {
            completion(exporter.status == .completed ? outputURL : nil)
        }
    }
}

// MARK: - Persist media under Documents / yyyy-MM-dd / PostingID /

func saveMedia(postingID: String, photo: UIImage, videoURL: URL) throws -> (photoURL: URL, videoURL: URL) {
    let fm = FileManager.default
    guard let base = fm.urls(for: .documentDirectory, in: .userDomainMask).first else {
        throw NSError(domain: "OzonPacking", code: 1, userInfo: [
            NSLocalizedDescriptionKey: "Documents directory unavailable"
        ])
    }

    let df = DateFormatter()
    df.dateFormat = "yyyy-MM-dd"
    let dateFolder = df.string(from: Date())

    // Sanitize posting ID for filesystem — remove all path separators and
    // other characters that are problematic on iOS filesystem.
    let invalidCharacters = CharacterSet(charactersIn: "/:\\?%*|\"<>")
    let safeID = postingID
        .components(separatedBy: invalidCharacters)
        .joined(separator: "-")
        .trimmingCharacters(in: .whitespacesAndNewlines)
        .replacingOccurrences(of: " ", with: "_")

    let folder = base
        .appendingPathComponent(dateFolder)
        .appendingPathComponent(safeID)

    try fm.createDirectory(at: folder, withIntermediateDirectories: true)

    // Handle duplicates: if files already exist (same posting ID on same day),
    // append a numeric suffix to avoid overwriting previous recordings.
    // Use a pair-level resolver so the photo and video share the same suffix.
    let (finalPhotoURL, finalVideoURL) = resolveDuplicatePair(
        baseName: safeID,
        folder: folder,
        fm: fm
    )

    guard let data = photo.jpegData(compressionQuality: 0.92) else {
        throw NSError(domain: "OzonPacking", code: 2, userInfo: [
            NSLocalizedDescriptionKey: "Failed to encode photo"
        ])
    }
    try data.write(to: finalPhotoURL, options: .atomic)

    if fm.fileExists(atPath: finalVideoURL.path) {
        try fm.removeItem(at: finalVideoURL)
    }
    try fm.copyItem(at: videoURL, to: finalVideoURL)

    return (finalPhotoURL, finalVideoURL)
}

/// Resolve a unique (photo, video) filename pair so both share the same suffix.
/// If either `<name>.jpg` or `<name>.mov` already exists, try `<name>_2`,
/// then `<name>_3`, etc. until both target paths are free.
private func resolveDuplicatePair(
    baseName: String,
    folder: URL,
    fm: FileManager
) -> (photoURL: URL, videoURL: URL) {
    var name = baseName
    var counter = 1

    while true {
        let photoCandidate = folder.appendingPathComponent("\(name).jpg")
        let videoCandidate = folder.appendingPathComponent("\(name).mov")

        let photoExists = fm.fileExists(atPath: photoCandidate.path)
        let videoExists = fm.fileExists(atPath: videoCandidate.path)

        if !photoExists && !videoExists {
            return (photoCandidate, videoCandidate)
        }

        counter += 1
        name = "\(baseName)_\(counter)"
    }
}
