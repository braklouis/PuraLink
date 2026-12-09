import SwiftUI

private enum SettingsDetailDestination: String, Hashable, Identifiable {
    case pro
    case appIcons
    case customRules
    case rules

    var id: String { rawValue }
}

#if os(macOS)
private enum MacSettingsTab: String, Hashable, Identifiable {
    case general
    case safari
    case customRules
    case rules
    case appIcons
    case stats
    case pro

    var id: String { rawValue }
}
#endif

struct SettingsView: View {
    var showDoneButton: Bool = true
    let onReplayOnboarding: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #else
    @Environment(\.openWindow) private var openWindow
    #endif
    @AppStorage("appLanguage") private var appLanguage = AppLanguage.system.rawValue
    @AppStorage("appearance") private var appearance = "system"
    @AppStorage("autoCleanClipboard") private var autoCleanClipboard = true
    #if os(macOS)
    @AppStorage("preserveTitleOnClean") private var preserveTitleOnClean = false
    @State private var macTab: MacSettingsTab? = .general
    @State private var safariExtensionEnabled: Bool?
    #endif

    @State private var showPaywall = false
    @State private var showPrivacyPoster = false
    @State private var showPrivacyPolicy = false
    @State private var currentIconTitle = AppIconOption.currentTitle
    @State private var selectedDetail: SettingsDetailDestination? = .appIcons

    private static let appleStandardEULAURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!

    #if DEBUG
    @State private var showDebugCustomRules = false
    @State private var showDebugAppIcons = false
    @State private var showDebugPaywall = false
    @State private var didApplyDebugRoute = false
    #endif

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }

    private var usesSplitLayout: Bool {
        #if os(iOS)
        horizontalSizeClass == .regular
        #else
        true
        #endif
    }

    var body: some View {
        Group {
            #if os(macOS)
            macSettingsBody
            #else
            if usesSplitLayout {
                splitBody
            } else {
                compactBody
            }
            #endif
        }
        .sheet(isPresented: $showPaywall) {
            ProPaywallView()
                .platformSheetFrame(detentsLargeOnly: true, cornerRadius: 28)
        }
        .sheet(isPresented: $showPrivacyPoster) {
            PrivacyShareCardSheet(
                linksCleaned: PrivacyStatsStore.shared.totalLinksCleaned,
                paramsRemoved: PrivacyStatsStore.shared.totalParamsRemoved
            )
            .platformSheetFrame(detentsLargeOnly: true, cornerRadius: 28)
        }
        .sheet(isPresented: $showPrivacyPolicy) {
            PrivacyPolicySheet()
                .platformSheetFrame(detentsLargeOnly: true, cornerRadius: 28)
        }
        .onChange(of: appLanguage) { _, newValue in
            SharedDefaults.set(newValue, forKey: "appLanguage")
        }
        .onAppear {
            PrivacyStatsStore.shared.reloadFromDefaults()
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                PrivacyStatsStore.shared.reloadFromDefaults()
                #if os(macOS)
                Task {
                    safariExtensionEnabled = await PlatformSafari.fetchExtensionEnabledState()
                }
                #endif
            }
        }
        #if os(macOS)
        .task {
            safariExtensionEnabled = await PlatformSafari.fetchExtensionEnabledState()
        }
        #endif
        #if DEBUG
        .onAppear {
            applyDebugRoutesIfNeeded()
        }
        #endif
    }

    private var splitBody: some View {
        NavigationSplitView(columnVisibility: .constant(.all)) {
            List(selection: $selectedDetail) {
                Section {
                    NavigationLink(value: SettingsDetailDestination.pro) {
                        proBannerLabel(showChevron: false)
                    }
                }

                generalSection(isSplit: true)
                statsSection
                clipboardSection
                rulesSection(isSplit: true)
                safariSection
                supportSection(isSplit: true)
            }
            .navigationTitle(L10n.text("settings.title"))
            .platformInlineTitle()
            .toolbar {
                if showDoneButton {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(L10n.text("settings.done")) {
                            dismiss()
                        }
                    }
                }
            }
        } detail: {
            detailView(for: selectedDetail ?? .appIcons)
        }
        .navigationSplitViewStyle(.balanced)
    }

    private var compactBody: some View {
        NavigationStack {
            Form {
                Section {
                    Button {
                        showPaywall = true
                    } label: {
                        proBannerLabel(showChevron: true)
                    }
                    .buttonStyle(.plain)
                }

                generalSection(isSplit: false)
                statsSection
                clipboardSection
                rulesSection(isSplit: false)
                safariSection
                supportSection(isSplit: false)
            }
            .navigationTitle(L10n.text("settings.title"))
            .platformInlineTitle()
            .toolbar {
                if showDoneButton {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(L10n.text("settings.done")) {
                            dismiss()
                        }
                    }
                }
            }
            #if DEBUG
            .navigationDestination(isPresented: $showDebugCustomRules) {
                CustomRulesView(embedded: true)
            }
            .navigationDestination(isPresented: $showDebugAppIcons) {
                AppIconPickerView()
            }
            .sheet(isPresented: $showDebugPaywall) {
                ProPaywallView()
            }
            #endif
        }
    }

    #if os(macOS)
    private var macSettingsBody: some View {
        HStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    macSidebarRow(tab: .general, title: L10n.text("settings.general"), icon: "gearshape")

                    macSidebarRow(
                        tab: .safari,
                        title: L10n.text("settings.tab.safari"),
                        icon: "safari",
                        statusDot: safariExtensionEnabled == true ? Color.kept : nil
                    )

                    macSidebarRow(
                        tab: .customRules,
                        title: L10n.text("customRules.title"),
                        icon: "slider.horizontal.3",
                        badgeText: CustomRuleStore.shared.enabledCount > 0 ? "\(CustomRuleStore.shared.enabledCount)" : nil
                    )

                    macSidebarRow(
                        tab: .rules,
                        title: L10n.text("settings.rulesLink"),
                        icon: "list.bullet.rectangle",
                        trailingText: "\(TrackingRules.platforms.count)"
                    )

                    Divider()
                        .padding(.vertical, 6)
                        .padding(.horizontal, 6)

                    macSidebarRow(tab: .appIcons, title: L10n.text("icon.settingRow"), icon: "app.dashed")

                    macSidebarRow(tab: .stats, title: L10n.text("stats.header"), icon: "chart.bar.xaxis")

                    Divider()
                        .padding(.vertical, 6)
                        .padding(.horizontal, 6)

                    macSidebarRow(
                        tab: .pro,
                        title: L10n.text(ProStore.shared.isPro ? "pro.activeTitle" : "pro.bannerTitle"),
                        icon: ProStore.shared.isPro ? "checkmark.seal.fill" : "sparkles",
                        showProBadge: true
                    )
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 12)
            }
            .frame(width: 220)
            .background(Color(nsColor: .controlBackgroundColor).opacity(0.55))

            Divider()

            VStack(spacing: 0) {
                if showDoneButton {
                    HStack {
                        Spacer()
                        Button(L10n.text("settings.done")) {
                            dismiss()
                        }
                        .keyboardShortcut(.defaultAction)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)

                    Divider()
                }

                macDetailView(for: macTab ?? .general)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.platformGroupedBackground)
            }
        }
    }

    private func macSidebarRow(
        tab: MacSettingsTab,
        title: String,
        icon: String,
        badgeText: String? = nil,
        trailingText: String? = nil,
        statusDot: Color? = nil,
        showProBadge: Bool = false
    ) -> some View {
        let isSelected = (macTab ?? .general) == tab
        return Button {
            macTab = tab
        } label: {
            HStack(spacing: 9) {
                Image(systemName: icon)
                    .font(.subheadline.weight(isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? Color.brand : Color.secondary)
                    .frame(width: 18)

                Text(title)
                    .font(.subheadline.weight(isSelected ? .semibold : .regular))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Spacer(minLength: 4)

                if let statusDot {
                    Circle()
                        .fill(statusDot)
                        .frame(width: 7, height: 7)
                }

                if let badgeText {
                    Text(badgeText)
                        .font(.caption2.weight(.semibold).monospacedDigit())
                        .foregroundStyle(Color.brand)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1)
                        .background(Color.brand.opacity(0.14), in: Capsule(style: .continuous))
                }

                if let trailingText {
                    Text(trailingText)
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                if showProBadge {
                    proBadgePill
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(isSelected ? Color.brand.opacity(0.14) : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func macDetailView(for tab: MacSettingsTab) -> some View {
        switch tab {
        case .general:
            Form {
                Section {
                    Picker(L10n.text("settings.language"), selection: $appLanguage) {
                        ForEach(AppLanguage.allCases) { language in
                            Text(language.displayName).tag(language.rawValue)
                        }
                    }

                    Picker(L10n.text("settings.appearance"), selection: $appearance) {
                        Text(L10n.text("settings.appearance.system")).tag("system")
                        Text(L10n.text("settings.appearance.light")).tag("light")
                        Text(L10n.text("settings.appearance.dark")).tag("dark")
                    }
                } header: {
                    Text(L10n.text("settings.general"))
                }

                Section {
                    Toggle(L10n.text("settings.clipboard.autoRead"), isOn: $autoCleanClipboard)
                        .tint(Color.brand)

                    Toggle(L10n.text("preserveTitle.toggle"), isOn: $preserveTitleOnClean)
                        .tint(Color.brand)
                } header: {
                    Text(L10n.text("settings.clipboard.header"))
                } footer: {
                    Text(L10n.text("settings.clipboard.footer"))
                }

                Section {
                    Button {
                        openWindow(id: "main")
                        NSApp.activate(ignoringOtherApps: true)
                        onReplayOnboarding()
                        if showDoneButton {
                            dismiss()
                        }
                    } label: {
                        Label(L10n.text("settings.replayTutorial"), systemImage: "sparkles")
                    }

                    Button {
                        showPrivacyPolicy = true
                    } label: {
                        Label(L10n.text("legal.privacyPolicy"), systemImage: "hand.raised")
                    }

                    Link(destination: Self.appleStandardEULAURL) {
                        Label(L10n.text("legal.termsOfUse"), systemImage: "doc.text")
                    }

                    LabeledContent(L10n.text("settings.version"), value: version)
                } header: {
                    Text(L10n.text("settings.support.header"))
                }
            }
            .formStyle(.grouped)

        case .safari:
            Form {
                Section {
                    if let enabled = safariExtensionEnabled {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(enabled ? Color.kept : Color.brand)
                                .frame(width: 8, height: 8)
                            Text(L10n.text(enabled ? "safari.mac.statusEnabled" : "safari.mac.statusDisabled"))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(enabled ? Color.kept : Color.brand)
                            Spacer()
                        }
                    }

                    Text(L10n.text("safari.mac.step1"))
                    Text(L10n.text("safari.mac.step2"))

                    Button {
                        PlatformSafari.openSafariExtensionSettings()
                    } label: {
                        Label(L10n.text("safari.mac.openButton"), systemImage: "safari")
                    }
                } header: {
                    Text(L10n.text("safari.rules.header"))
                }
            }
            .formStyle(.grouped)

        case .customRules:
            CustomRulesView(embedded: true)

        case .rules:
            RulesView(embedded: true)

        case .appIcons:
            AppIconPickerView()

        case .stats:
            Form {
                statsSection
            }
            .formStyle(.grouped)

        case .pro:
            ProPaywallView(embedded: true)
        }
    }
    #endif

    @ViewBuilder
    private func detailView(for destination: SettingsDetailDestination) -> some View {
        switch destination {
        case .pro:
            ProPaywallView(embedded: true)
        case .appIcons:
            AppIconPickerView()
        case .customRules:
            CustomRulesView(embedded: true)
        case .rules:
            RulesView(embedded: true)
        }
    }

    private func generalSection(isSplit: Bool) -> some View {
        Section {
            Picker(L10n.text("settings.language"), selection: $appLanguage) {
                ForEach(AppLanguage.allCases) { language in
                    Text(language.displayName).tag(language.rawValue)
                }
            }

            Picker(L10n.text("settings.appearance"), selection: $appearance) {
                Text(L10n.text("settings.appearance.system")).tag("system")
                Text(L10n.text("settings.appearance.light")).tag("light")
                Text(L10n.text("settings.appearance.dark")).tag("dark")
            }

            if isSplit {
                NavigationLink(value: SettingsDetailDestination.appIcons) {
                    appIconRowLabel
                }
            } else {
                NavigationLink {
                    AppIconPickerView()
                } label: {
                    appIconRowLabel
                }
            }
        } header: {
            Text(L10n.text("settings.general"))
        }
    }

    private var appIconRowLabel: some View {
        LabeledContent(L10n.text("icon.settingRow"), value: currentIconTitle)
            .onAppear {
                currentIconTitle = AppIconOption.currentTitle
            }
    }

    private var statsSection: some View {
        Section {
            LabeledContent(
                L10n.text("stats.linksCleaned"),
                value: "\(PrivacyStatsStore.shared.totalLinksCleaned)"
            )
            .monospacedDigit()

            LabeledContent(
                L10n.text("stats.paramsRemoved"),
                value: "\(PrivacyStatsStore.shared.totalParamsRemoved)"
            )
            .monospacedDigit()

            Button {
                showPrivacyPoster = true
            } label: {
                Label(L10n.text("poster.openButton"), systemImage: "sparkles.rectangle.stack")
            }

            if !ProStore.shared.isPro {
                Button {
                    #if os(macOS)
                    macTab = .pro
                    #else
                    if usesSplitLayout {
                        selectedDetail = .pro
                    } else {
                        showPaywall = true
                    }
                    #endif
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "lock.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.brand)

                        Text(L10n.text("pro.gate.unlockButton"))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)

                        Spacer()

                        proBadgePill
                    }
                }
            }

            Button(role: .destructive) {
                PrivacyStatsStore.shared.reset()
            } label: {
                Text(L10n.text("stats.reset"))
            }
            .disabled(
                PrivacyStatsStore.shared.totalLinksCleaned == 0
                    && PrivacyStatsStore.shared.totalParamsRemoved == 0
            )
        } header: {
            HStack {
                Text(L10n.text("stats.header"))
                Spacer()
                if !ProStore.shared.isPro {
                    proBadgePill
                }
            }
        } footer: {
            Text(L10n.text("stats.footer"))
        }
    }

    private var clipboardSection: some View {
        Section {
            Toggle(L10n.text("settings.clipboard.autoRead"), isOn: $autoCleanClipboard)
                .tint(Color.brand)
        } header: {
            Text(L10n.text("settings.clipboard.header"))
        } footer: {
            Text(L10n.text("settings.clipboard.footer"))
        }
    }

    private func rulesSection(isSplit: Bool) -> some View {
        Section {
            if isSplit {
                NavigationLink(value: SettingsDetailDestination.customRules) {
                    customRulesRowLabel
                }
                NavigationLink(L10n.text("settings.rulesLink"), value: SettingsDetailDestination.rules)
            } else {
                NavigationLink {
                    CustomRulesView(embedded: true)
                } label: {
                    customRulesRowLabel
                }
                NavigationLink(L10n.text("settings.rulesLink")) {
                    RulesView(embedded: true)
                }
            }
        } header: {
            Text(L10n.text("settings.rules.header"))
        }
    }

    private var safariSection: some View {
        Section {
            #if os(iOS)
            Text(L10n.text("safari.rules.step1"))
            Text(L10n.text("safari.rules.step2"))
            Text(L10n.text("safari.rules.step3"))

            Button {
                PlatformSafari.openSafariExtensionSettings()
            } label: {
                Label(L10n.text("safari.card.settings"), systemImage: "gear")
            }
            #else
            if let enabled = safariExtensionEnabled {
                HStack(spacing: 8) {
                    Circle()
                        .fill(enabled ? Color.kept : Color.brand)
                        .frame(width: 8, height: 8)
                    Text(L10n.text(enabled ? "safari.mac.statusEnabled" : "safari.mac.statusDisabled"))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(enabled ? Color.kept : Color.brand)
                    Spacer()
                }
                .padding(.vertical, 2)
            }

            Text(L10n.text("safari.mac.step1"))
            Text(L10n.text("safari.mac.step2"))

            Button {
                PlatformSafari.openSafariExtensionSettings()
            } label: {
                Label(L10n.text("safari.mac.openButton"), systemImage: "safari")
            }
            #endif
        } header: {
            Text(L10n.text("settings.safari.header"))
        }
    }

    private var customRulesRowLabel: some View {
        HStack {
            Text(L10n.text("customRules.title"))
            Spacer()
            if CustomRuleStore.shared.enabledCount > 0 {
                Text("\(CustomRuleStore.shared.enabledCount)")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(Color.brand)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Color.brand.opacity(0.12), in: Capsule(style: .continuous))
            }
        }
    }

    private func supportSection(isSplit: Bool) -> some View {
        Section {
            Button {
                dismiss()
                onReplayOnboarding()
            } label: {
                Label(L10n.text("settings.replayTutorial"), systemImage: "sparkles")
            }

            LabeledContent(L10n.text("settings.version"), value: version)
        } header: {
            Text(L10n.text("settings.support.header"))
        }
    }

    #if DEBUG
    private func applyDebugRoutesIfNeeded() {
        guard !didApplyDebugRoute else { return }
        didApplyDebugRoute = true

        if usesSplitLayout {
            if UserDefaults.standard.bool(forKey: "showProPaywall") {
                selectedDetail = .pro
            } else if UserDefaults.standard.bool(forKey: "showCustomRules") {
                selectedDetail = .customRules
            } else if UserDefaults.standard.bool(forKey: "showAppIcons") {
                selectedDetail = .appIcons
            }
            return
        }

        if UserDefaults.standard.bool(forKey: "showCustomRules") {
            showDebugCustomRules = true
        } else if UserDefaults.standard.bool(forKey: "showAppIcons") {
            showDebugAppIcons = true
        } else if UserDefaults.standard.bool(forKey: "showProPaywall") {
            showDebugPaywall = true
        }
    }
    #endif

    private func proBannerLabel(showChevron: Bool) -> some View {
        let isPro = ProStore.shared.isPro
        let activeSubtitle: String = switch ProStore.shared.activePlan {
        case .yearly: L10n.text("pro.activeYearly")
        case .lifetime, nil: L10n.text("pro.activeLifetime")
        }

        return HStack(spacing: 12) {
            Image(systemName: isPro ? "checkmark.seal.fill" : "sparkles")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(
                    LinearGradient(
                        colors: isPro
                            ? [Color.kept, Color.kept.opacity(0.8)]
                            : [Color.brand, Color.brandBright],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(isPro ? L10n.text("pro.activeTitle") : L10n.text("pro.bannerTitle"))
                        .font(.headline)
                        .foregroundStyle(.primary)

                    proBadgePill
                }

                let inactiveSubtitle = ProStore.shared.isWelcomeOfferActive()
                    ? L10n.text("pro.bannerSubtitleWelcome")
                    : L10n.text("pro.bannerSubtitle")

                Text(isPro ? activeSubtitle : inactiveSubtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 4)

            if showChevron {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
    }

    private var proBadgePill: some View {
        Text(L10n.text("pro.badge"))
            .font(.caption2.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(
                LinearGradient(
                    colors: [Color.brand, Color.brandBright],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: Capsule(style: .continuous)
            )
    }
}
