import Foundation

enum SharedDefaults {
    #if os(macOS)
    static let appGroupID = "SH8BZ79SCC.group.com.zhuziming.cleanlink"
    #else
    static let appGroupID = "group.com.zhuziming.cleanlink"
    #endif
    static let linksCleanedKey = "privacyStats.totalLinksCleaned.v1"
    static let paramsRemovedKey = "privacyStats.totalParamsRemoved.v1"

    static var suite: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    static func readData(forKey key: String) -> Data? {
        let suiteDefaults = suite
        if let data = suiteDefaults.data(forKey: key) {
            return data
        }
        if suiteDefaults !== UserDefaults.standard,
           let standardData = UserDefaults.standard.data(forKey: key) {
            suiteDefaults.set(standardData, forKey: key)
            return standardData
        }
        return nil
    }

    static func readInteger(forKey key: String) -> Int {
        let suiteDefaults = suite
        if suiteDefaults.object(forKey: key) != nil {
            return suiteDefaults.integer(forKey: key)
        }
        if suiteDefaults !== UserDefaults.standard,
           UserDefaults.standard.object(forKey: key) != nil {
            let value = UserDefaults.standard.integer(forKey: key)
            suiteDefaults.set(value, forKey: key)
            return value
        }
        return 0
    }

    static func set(_ value: Any?, forKey key: String) {
        let suiteDefaults = suite
        if let value {
            suiteDefaults.set(value, forKey: key)
        } else {
            suiteDefaults.removeObject(forKey: key)
        }
        if suiteDefaults !== UserDefaults.standard {
            if let value {
                UserDefaults.standard.set(value, forKey: key)
            } else {
                UserDefaults.standard.removeObject(forKey: key)
            }
        }
    }

    static func removeObject(forKey key: String) {
        set(nil, forKey: key)
    }

    static func recordCleanedStats(removedCount: Int) {
        guard removedCount > 0 else { return }
        let nextLinks = readInteger(forKey: linksCleanedKey) + 1
        let nextParams = readInteger(forKey: paramsRemovedKey) + removedCount
        set(nextLinks, forKey: linksCleanedKey)
        set(nextParams, forKey: paramsRemovedKey)
    }
}
