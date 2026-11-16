import SwiftUI

struct RulesView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("autoCleanClipboard") private var autoCleanClipboard = true
    @State private var appeared = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Toggle(L10n.text("rules.behavior.autoClean"), isOn: $autoCleanClipboard)
                        .tint(Color.brand)
                } header: {
                    Text(L10n.text("rules.behavior.header"))
                } footer: {
                    Text(L10n.text("rules.behavior.autoCleanFooter"))
                }

                Section {
                    Text(L10n.text("rules.principle.onlyKnown"))
                    Text(L10n.text("rules.principle.local"))
                } header: {
                    Text(L10n.text("rules.principle.header"))
                }

                Section {
                    ForEach(TrackingRules.platforms) { rule in
                        LabeledContent {
                            Text(L10n.format("rules.platform.count", rule.remove.count, rule.keep.count))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } label: {
                            Text(L10n.text(rule.name))
                        }
                    }
                } header: {
                    Text(L10n.text("rules.platform.header"))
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
            .navigationTitle(L10n.text("nav.rules"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.text("rules.done")) { dismiss() }
                }
            }
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 12)
            .animation(.spring(response: 0.5, dampingFraction: 0.9), value: appeared)
            .onAppear { appeared = true }
        }
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }
}
