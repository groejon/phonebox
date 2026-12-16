import ActivityKit
import Foundation

@available(iOS 16.2, *)
@MainActor
enum PanelActivity {
    static var last = Date.distantPast
    static var starting = false
    static func sample(_ json: String) {
        guard UserDefaults.standard.bool(forKey: "liveStats"),
              ActivityAuthorizationInfo().areActivitiesEnabled, !starting,
              Date().timeIntervalSince(last) >= 15,
              let root = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any],
              let pc = root["pc"] as? [String: Any],
              let cpu = pc["cpu"] as? Double, (0...100).contains(cpu),
              let used = pc["ramUsedGb"] as? Double,
              let total = pc["ramTotalGb"] as? Double, total > 0,
              (0...1).contains(used / total) else { return }
        last = Date()
        let state = PanelStatus.ContentState(cpu: Int(cpu.rounded()),
            ram: Int((used / total * 100).rounded()), sampled: last)
        let content = ActivityContent(state: state, staleDate: last.addingTimeInterval(45))
        if let current = Activity<PanelStatus>.activities.first {
            Task { await current.update(content) }
        } else {
            starting = true
            defer { starting = false }
            _ = try? Activity.request(attributes: PanelStatus(), content: content, pushType: nil)
        }
    }

    static func end() {
        last = .distantPast
        for activity in Activity<PanelStatus>.activities {
            Task { await activity.end(nil, dismissalPolicy: .immediate) }
        }
    }
}
