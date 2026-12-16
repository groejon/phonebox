import Foundation
import WebKit
import UIKit

/// Exposes the small set of native panel actions that iOS can safely match.
@MainActor
final class PanelNativeBridge: NSObject, WKScriptMessageHandlerWithReply {
    static let messageName = "phoneboxNative"

    private let bridgeKey: String
    private let computerIDs: Set<String>
    private let onSelect: @MainActor (String) -> Void

    init(
        bridgeKey: String,
        computers: [PairedComputer],
        onSelect: @escaping @MainActor (String) -> Void
    ) {
        self.bridgeKey = bridgeKey
        self.computerIDs = Set(computers.map(\.id))
        self.onSelect = onSelect
        super.init()
    }

    private let speech = PanelSpeech()
    private var original: CGFloat?
    private var requested: CGFloat?
    private var lastFeedback = Date.distantPast

    func pause() {
        speech.cancel()
        if let original { UIScreen.main.brightness = original }
        original = nil
    }

    func resume() {
        guard let requested, UIApplication.shared.applicationState == .active else { return }
        if original == nil { original = UIScreen.main.brightness }
        UIScreen.main.brightness = requested
    }

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage,
        replyHandler: @escaping (Any?, String?) -> Void
    ) {
        guard message.frameInfo.isMainFrame,
              let body = message.body as? [String: Any],
              body["key"] as? String == bridgeKey,
              let method = body["method"] as? String else {
            replyHandler(["ok": false], nil)
            return
        }
        var ok = true
        switch method {
        case "selectPc":
            if let id = body["id"] as? String, computerIDs.contains(id) {
                DispatchQueue.main.async { [onSelect] in onSelect(id) }
            } else { ok = false }
        case "haptic", "buzz":
            if !UserDefaults.standard.bool(forKey: "muteFeedback"),
               Date().timeIntervalSince(lastFeedback) > 0.1 {
                lastFeedback = Date()
                if method == "buzz" { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
                else { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
            }
        case "brightness":
            if let v = body["value"] as? Double, v.isFinite {
                requested = v < 0 ? nil : CGFloat(min(1, max(0.02, v)))
                if requested == nil {
                    if let original { UIScreen.main.brightness = original }
                    original = nil
                } else { resume() }
            } else { ok = false }
        case "listen", "stop", "cancel":
            if let id = body["id"] as? Int, let view = message.webView {
                if method == "listen" {
                    speech.start(id, view: view, language: body["language"] as? String ?? "")
                } else if speech.id == id {
                    if method == "stop" { speech.stop() } else { speech.cancel() }
                }
            } else { ok = false }
        default: ok = false
        }
        replyHandler(["ok": ok], nil)
    }
}
