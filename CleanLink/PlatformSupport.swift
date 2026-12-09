import SwiftUI
#if canImport(UIKit)
import UIKit
#endif
#if canImport(AppKit)
import AppKit
#endif
#if canImport(SafariServices)
import SafariServices
#endif

// MARK: - Pasteboard

enum PlatformPasteboard {
    static var changeCount: Int {
        #if os(iOS)
        UIPasteboard.general.changeCount
        #elseif os(macOS)
        NSPasteboard.general.changeCount
        #else
        0
        #endif
    }

    static var string: String? {
        #if os(iOS)
        UIPasteboard.general.string
        #elseif os(macOS)
        NSPasteboard.general.string(forType: .string)
        #else
        nil
        #endif
    }

    static func setString(_ value: String) {
        #if os(iOS)
        UIPasteboard.general.string = value
        #elseif os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(value, forType: .string)
        #endif
    }
}

// MARK: - Safari Extension

enum PlatformSafari {
    static let extensionBundleIdentifier = "com.zhuziming.cleanlink.safari-extension"

    @MainActor
    static func openSafariExtensionSettings() {
        #if os(iOS)
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
        #elseif os(macOS)
        SFSafariApplication.showPreferencesForExtension(withIdentifier: extensionBundleIdentifier) { _ in }
        #endif
    }

    static func fetchExtensionEnabledState() async -> Bool? {
        #if os(iOS)
        return nil
        #elseif os(macOS)
        do {
            let state = try await SFSafariExtensionManager.stateOfSafariExtension(
                withIdentifier: extensionBundleIdentifier
            )
            return state.isEnabled
        } catch {
            return nil
        }
        #else
        return nil
        #endif
    }
}

// MARK: - App Icon

enum PlatformAppIcon {
    private static let macSelectedIconKey = "macSelectedAppIcon"

    @MainActor
    static var currentAlternateIconName: String? {
        #if os(iOS)
        UIApplication.shared.alternateIconName
        #elseif os(macOS)
        UserDefaults.standard.string(forKey: macSelectedIconKey)
        #else
        nil
        #endif
    }

    @MainActor
    static var supportsAlternateIcons: Bool {
        #if os(iOS)
        UIApplication.shared.supportsAlternateIcons
        #elseif os(macOS)
        true
        #else
        false
        #endif
    }

    @MainActor
    static func setAlternateIconName(_ name: String?, previewAssetName: String) async throws {
        #if os(iOS)
        try await UIApplication.shared.setAlternateIconName(name)
        #elseif os(macOS)
        if let name {
            UserDefaults.standard.set(name, forKey: macSelectedIconKey)
            NSApplication.shared.applicationIconImage = NSImage(named: NSImage.Name(previewAssetName))
        } else {
            UserDefaults.standard.removeObject(forKey: macSelectedIconKey)
            NSApplication.shared.applicationIconImage = nil
        }
        #endif
    }

    @MainActor
    static func restoreSavedMacIconIfNeeded() {
        #if os(macOS)
        guard let savedName = UserDefaults.standard.string(forKey: macSelectedIconKey),
              !savedName.isEmpty else {
            return
        }
        let previewAssetName: String
        if savedName.hasPrefix("AppIcon-") {
            previewAssetName = "IconPreview-" + savedName.dropFirst("AppIcon-".count)
        } else {
            previewAssetName = savedName
        }
        if let image = NSImage(named: NSImage.Name(previewAssetName)) {
            NSApplication.shared.applicationIconImage = image
        }
        #endif
    }
}

// MARK: - Colors

extension Color {
    static var platformGroupedBackground: Color {
        #if os(iOS)
        Color(.systemGroupedBackground)
        #elseif os(macOS)
        Color(nsColor: .windowBackgroundColor)
        #else
        Color.clear
        #endif
    }

    static var platformSecondaryGroupedBackground: Color {
        #if os(iOS)
        Color(.secondarySystemGroupedBackground)
        #elseif os(macOS)
        Color(nsColor: .controlBackgroundColor)
        #else
        Color.clear
        #endif
    }

    static var platformTertiaryFill: Color {
        #if os(iOS)
        Color(.tertiarySystemFill)
        #elseif os(macOS)
        Color.primary.opacity(0.06)
        #else
        Color.primary.opacity(0.06)
        #endif
    }

    static var platformSeparator: Color {
        #if os(iOS)
        Color(.separator)
        #elseif os(macOS)
        Color(nsColor: .separatorColor)
        #else
        Color.secondary.opacity(0.3)
        #endif
    }

    static var platformBackground: Color {
        #if os(iOS)
        Color(.systemBackground)
        #elseif os(macOS)
        Color(nsColor: .windowBackgroundColor)
        #else
        Color.clear
        #endif
    }

    static func adaptiveRGB(light: (CGFloat, CGFloat, CGFloat), dark: (CGFloat, CGFloat, CGFloat)) -> Color {
        #if os(iOS)
        Color(uiColor: UIColor { traits in
            let components = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: components.0, green: components.1, blue: components.2, alpha: 1)
        })
        #elseif os(macOS)
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let components = isDark ? dark : light
            return NSColor(red: components.0, green: components.1, blue: components.2, alpha: 1)
        })
        #else
        Color(red: light.0, green: light.1, blue: light.2)
        #endif
    }

    static func adaptiveHex(_ light: UInt32, _ dark: UInt32) -> Color {
        func rgb(_ hex: UInt32) -> (CGFloat, CGFloat, CGFloat) {
            (
                CGFloat((hex >> 16) & 0xFF) / 255.0,
                CGFloat((hex >> 8) & 0xFF) / 255.0,
                CGFloat(hex & 0xFF) / 255.0
            )
        }
        return adaptiveRGB(light: rgb(light), dark: rgb(dark))
    }
}

// MARK: - View Modifiers

extension View {
    @ViewBuilder
    func platformInlineTitle() -> some View {
        #if os(iOS)
        navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }

    @ViewBuilder
    func platformURLFieldStyle() -> some View {
        #if os(iOS)
        textInputAutocapitalization(.never)
            .keyboardType(.URL)
        #else
        self
        #endif
    }

    @ViewBuilder
    func platformDisableAutocap() -> some View {
        #if os(iOS)
        textInputAutocapitalization(.never)
        #else
        self
        #endif
    }

    @ViewBuilder
    func platformFullScreenModal<Content: View>(
        isPresented: Binding<Bool>,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        #if os(iOS)
        fullScreenCover(isPresented: isPresented, content: content)
        #else
        sheet(isPresented: isPresented) {
            content()
                .frame(minWidth: 760, minHeight: 540)
        }
        #endif
    }

    @ViewBuilder
    func platformSheetFrame(detentsLargeOnly: Bool = true, cornerRadius: CGFloat = 28) -> some View {
        #if os(iOS)
        presentationDetents(detentsLargeOnly ? [.large] : [.medium, .large])
            .presentationCornerRadius(cornerRadius)
        #else
        frame(minWidth: 560, idealWidth: 660, minHeight: 520, idealHeight: 640)
        #endif
    }

    @ViewBuilder
    func platformScrollDismissesKeyboard() -> some View {
        #if os(iOS)
        scrollDismissesKeyboard(.interactively)
        #else
        self
        #endif
    }
}

// MARK: - Toolbar

enum PlatformToolbar {
    static var topTrailing: ToolbarItemPlacement {
        #if os(iOS)
        .topBarTrailing
        #else
        .automatic
        #endif
    }

    static var topLeading: ToolbarItemPlacement {
        #if os(iOS)
        .topBarLeading
        #else
        .cancellationAction
        #endif
    }
}
