import SwiftUI

extension Notification.Name {
    static let cleanLinkReplayOnboarding = Notification.Name("cleanLinkReplayOnboarding")
}

@main
struct CleanLinkApp: App {
    @AppStorage("appLanguage") private var appLanguage = AppLanguage.system.rawValue
    @AppStorage("appearance") private var appearance = "system"
    @AppStorage("preserveTitleOnClean") private var preserveTitleOnClean = false

    init() {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let idx = args.firstIndex(of: "-appLanguage"), idx + 1 < args.count,
           let override = AppLanguage(rawValue: args[idx + 1]) {
            UserDefaults.standard.set(override.rawValue, forKey: "appLanguage")
        }
        if UserDefaults.standard.bool(forKey: "debugPro") {
            ProStore.shared.debugProOverride = true
        }
        #endif
    }

    private var colorScheme: ColorScheme? {
        switch appearance {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }

    var body: some Scene {
        WindowGroup(id: "main") {
            Group {
                RootView()
                    .environment(\.locale, (AppLanguage(rawValue: appLanguage) ?? .system).locale)
                    .id(appLanguage)
            }
            .preferredColorScheme(colorScheme)
            .onChange(of: appLanguage) { _, newValue in
                SharedDefaults.set(newValue, forKey: "appLanguage")
            }
            .task {
                #if os(macOS)
                PlatformAppIcon.restoreSavedMacIconIfNeeded()
                #endif
                await ProStore.shared.refreshEntitlements()
                await ProStore.shared.loadProducts()
            }
        }
        #if os(macOS)
        .defaultSize(width: 980, height: 680)
        .commands {
            CommandMenu(L10n.text("menubar.menuTitle")) {
                Button(L10n.text("menubar.cleanClipboard")) {
                    cleanClipboardFromShortcut()
                }
                .keyboardShortcut("k", modifiers: [.command, .shift])
            }
        }
        #endif

        #if os(macOS)
        Settings {
            SettingsView(showDoneButton: false) {
                NotificationCenter.default.post(name: .cleanLinkReplayOnboarding, object: nil)
            }
            .environment(\.locale, (AppLanguage(rawValue: appLanguage) ?? .system).locale)
            .id(appLanguage)
            .preferredColorScheme(colorScheme)
            .onChange(of: appLanguage) { _, newValue in
                SharedDefaults.set(newValue, forKey: "appLanguage")
            }
            .frame(minWidth: 780, idealWidth: 880, minHeight: 560, idealHeight: 640)
        }

        MenuBarExtra(L10n.text("app.title"), systemImage: "link.badge.plus") {
            MenuBarView()
                .environment(\.locale, (AppLanguage(rawValue: appLanguage) ?? .system).locale)
                .id(appLanguage)
                .preferredColorScheme(colorScheme)
        }
        .menuBarExtraStyle(.window)
        #endif
    }

    #if os(macOS)
    @MainActor
    private func cleanClipboardFromShortcut() {
        guard let rawText = PlatformPasteboard.string,
              !rawText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return
        }

        if let batch = LinkAnalyzer.analyzeBatch(rawText) {
            let output = preserveTitleOnClean ? batch.cleanedText : batch.cleanedLinksOnly
            PlatformPasteboard.setString(output)
            if output != rawText {
                for item in batch.items {
                    let a = item.analysis
                    let count = a.defaultRemoved.count
                        + (a.unwrappedFrom != nil ? 1 : 0)
                        + (a.strippedPathSegment != nil ? 1 : 0)
                    if count > 0 {
                        PrivacyStatsStore.shared.record(removedCount: count)
                    }
                }
            }
            return
        }

        if let analysis = LinkAnalyzer.analyze(rawText) {
            let output = analysis.cleanedOutput(removing: analysis.defaultRemoved, preserveTitle: preserveTitleOnClean)
            PlatformPasteboard.setString(output)
            let count = analysis.defaultRemoved.count
                + (analysis.unwrappedFrom != nil ? 1 : 0)
                + (analysis.strippedPathSegment != nil ? 1 : 0)
            if output != rawText && count > 0 {
                PrivacyStatsStore.shared.record(removedCount: count)
            }
        }
    }
    #endif
}
