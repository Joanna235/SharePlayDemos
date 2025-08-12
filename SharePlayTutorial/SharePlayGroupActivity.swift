import Foundation
import GroupActivities
import UIKit

struct PlayTogetherGroupActivity: GroupActivity {
    
    
    static let activityIdentifier = "com.spatialdevs.SharePlayTutorial.PlayTogether"

    var metadata: GroupActivityMetadata {
        var metadata = GroupActivityMetadata()
        metadata.title = "Spatial Devs SharePlay Tutorial"
        metadata.subtitle = "Let's play together!"
        metadata.previewImage = UIImage(named: "birdicon")?.cgImage
        metadata.type = .generic
        return metadata
    }
}
