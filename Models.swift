import Foundation
import UIKit

struct PackingSession: Identifiable {
    let id = UUID()
    var postingID: String = ""
    var photo: UIImage? = nil
    var videoURL: URL? = nil
    var savedAt: Date? = nil
    var city: String = "Unknown"
    var photoPath: URL? = nil
    var videoPath: URL? = nil
}
