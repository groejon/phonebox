import ActivityKit
import Foundation

@available(iOS 16.2, *)
struct PanelStatus: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        let cpu: Int
        let ram: Int
        let sampled: Date
    }
}
