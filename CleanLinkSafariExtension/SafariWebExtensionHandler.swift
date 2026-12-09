import SafariServices
import os.log

class SafariWebExtensionHandler: NSObject, NSExtensionRequestHandling {
    func beginRequest(with context: NSExtensionContext) {
        let request = context.inputItems.first as? NSExtensionItem
        let profile = request?.userInfo?[SFExtensionProfileKey] as? UUID
        let message = request?.userInfo?[SFExtensionMessageKey]
        os_log(.debug, "CleanLink Safari extension message (profile: %{public}@): %{public}@", profile?.uuidString ?? "none", String(describing: message))

        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.1.0"
        var payload: [String: Any] = [
            "status": "ok",
            "version": version
        ]

        if let messageDict = message as? [String: Any],
           messageDict["action"] as? String == "getCustomRules" {
            payload["customRules"] = loadCustomRulesPayload()
        }

        let response = NSExtensionItem()
        response.userInfo = [SFExtensionMessageKey: payload]
        context.completeRequest(returningItems: [response], completionHandler: nil)
    }

    private func loadCustomRulesPayload() -> [[String: Any]] {
        let key = "customRules.v1"
        #if os(macOS)
        let suiteName = "SH8BZ79SCC.group.com.zhuziming.cleanlink"
        #else
        let suiteName = "group.com.zhuziming.cleanlink"
        #endif
        let suite = UserDefaults(suiteName: suiteName)
        let data = suite?.data(forKey: key) ?? UserDefaults.standard.data(forKey: key)
        guard let data,
              let decoded = try? JSONSerialization.jsonObject(with: data, options: []),
              let rulesArray = decoded as? [[String: Any]] else {
            return []
        }
        return rulesArray
    }
}
