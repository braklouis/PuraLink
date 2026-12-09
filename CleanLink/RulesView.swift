import SwiftUI

struct RulesView: View {
    var embedded: Bool = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("autoCleanClipboard") private var autoCleanClipboard = true
    @State private var searchQuery = ""
    #if os(macOS)
    @State private var safariExtensionEnabled: Bool?
    #endif

    private var filteredPlatforms: [PlatformRule] {
        let trimmed = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return TrackingRules.platforms }
        return TrackingRules.platforms.filter { rule in
            rule.name.lowercased().contains(trimmed)
                || L10n.text(rule.name).lowercased().contains(trimmed)
                || rule.suffixes.contains { $0.lowercased().contains(trimmed) }
        }
    }

    var body: some View {
        if embedded {
            listContent
        } else {
            NavigationStack {
                listContent
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button(L10n.text("rules.done")) { dismiss() }
                        }
                    }
            }
        }
    }

    private var showsSurroundingConfigSections: Bool {
        #if os(macOS)
        !embedded
        #else
        true
        #endif
    }

    private var usesMacEmbeddedForm: Bool {
        #if os(macOS)
        embedded
        #else
        false
        #endif
    }

    @ViewBuilder
    private var listContent: some View {
        if usesMacEmbeddedForm {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField(L10n.text("rules.searchPrompt"), text: $searchQuery)
                        .textFieldStyle(.plain)
                    if !searchQuery.isEmpty {
                        Button {
                            searchQuery = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.tertiary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.platformSecondaryGroupedBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .padding(.horizontal, 20)
                .padding(.vertical, 12)

                Divider()

                Form {
                    rulesSections
                }
                .formStyle(.grouped)
            }
            .background(Color.platformGroupedBackground)
        } else {
            List {
                rulesSections
            }
            .searchable(text: $searchQuery, prompt: L10n.text("rules.searchPrompt"))
            .navigationTitle(L10n.text("nav.rules"))
            .platformInlineTitle()
            #if os(macOS)
            .task {
                safariExtensionEnabled = await PlatformSafari.fetchExtensionEnabledState()
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    Task {
                        safariExtensionEnabled = await PlatformSafari.fetchExtensionEnabledState()
                    }
                }
            }
            #endif
        }
    }

    @ViewBuilder
    private var rulesSections: some View {
                if showsSurroundingConfigSections {
                    Section {
                        Toggle(L10n.text("rules.behavior.autoClean"), isOn: $autoCleanClipboard)
                            .tint(Color.brand)
                    } header: {
                        Text(L10n.text("rules.behavior.header"))
                    } footer: {
                        Text(L10n.text("rules.behavior.autoCleanFooter"))
                    }

                    Section {
                        NavigationLink {
                            CustomRulesView(embedded: true)
                        } label: {
                            HStack {
                                Label(L10n.text("customRules.title"), systemImage: "slider.horizontal.3")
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
                    } header: {
                        Text(L10n.text("customRules.title"))
                    } footer: {
                        Text(L10n.text("customRules.subtitle"))
                    }
                }

                Section {
                    Text(L10n.text("rules.principle.onlyKnown"))
                    Text(L10n.text("rules.principle.local"))
                } header: {
                    Text(L10n.text("rules.principle.header"))
                }

                if showsSurroundingConfigSections {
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
                        Text(L10n.text("safari.rules.header"))
                    }
                }

                Section {
                    Text(L10n.text("rules.capabilities.body"))
                } header: {
                    Text(L10n.text("rules.capabilities.header"))
                }

                Section {
                    ForEach(filteredPlatforms) { rule in
                        LabeledContent {
                            Text(L10n.format("rules.platform.count", rule.remove.count, rule.keep.count))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } label: {
                            Text(L10n.text(rule.name))
                        }
                    }
                } header: {
                    Text("\(L10n.text("rules.platform.header")) (\(TrackingRules.platforms.count))")
                } footer: {
                    Text(L10n.text("rules.platform.footer"))
                }

                Section {
                    Text(L10n.text("rules.keep.xhs"))
                    Text(L10n.text("rules.keep.position"))
                    Text(L10n.text("rules.keep.unknown"))
                } header: {
                    Text(L10n.text("rules.keep.header"))
                }

                Section {
                    Text(L10n.format("rules.version", version))
                } footer: {
                    Text(L10n.text("rules.version.footer"))
                }
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }
}
