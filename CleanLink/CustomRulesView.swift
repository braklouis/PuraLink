import SwiftUI

private enum CustomRulesEditorMode: String, CaseIterable, Identifiable {
    case list
    case script

    var id: String { rawValue }
}

struct CustomRulesView: View {
    var embedded: Bool = true

    @Environment(\.dismiss) private var dismiss
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif

    @State private var mode: CustomRulesEditorMode = .list
    @State private var isPresentingAdd = false
    @State private var editingRule: CustomRule?
    @State private var testInput = ""
    @State private var scriptText = ""
    @State private var parseResult: (rules: [CustomRule], errors: [CustomRuleParseError]) = ([], [])
    @State private var scriptSaved = false
    @State private var suppressNextScriptSync = false
    @State private var showPaywall = false
    @State private var didApplyDebugOverrides = false
    @FocusState private var scriptFocused: Bool

    private static let freeSampleRules: [CustomRule] = [
        CustomRule(domain: "bilibili.com", pattern: "share_", matchMode: .prefix, action: .remove),
        CustomRule(domain: "", pattern: "utm_custom", matchMode: .exact, action: .remove),
        CustomRule(domain: "xiaohongshu.com", pattern: "xsec_token", matchMode: .exact, action: .keep)
    ]

    init(embedded: Bool = true) {
        self.embedded = embedded
    }

    private var store: CustomRuleStore { CustomRuleStore.shared }
    private var isPro: Bool { ProStore.shared.isPro }
    private var atFreeRuleLimit: Bool { !isPro && store.enabledCount >= ProStore.freeCustomRuleLimit }
    private var usesSideBySide: Bool {
        #if os(iOS)
        !embedded && horizontalSizeClass == .regular
        #else
        !embedded
        #endif
    }

    var body: some View {
        if embedded {
            mainContent
        } else {
            NavigationStack {
                mainContent
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button(L10n.text("customRules.done")) {
                                dismiss()
                            }
                        }
                    }
            }
        }
    }

    private var usesInlineMacHeaderActions: Bool {
        #if os(macOS)
        embedded
        #else
        false
        #endif
    }

    private var mainContent: some View {
        VStack(spacing: 0) {
            modeHeader
            Divider()

            if usesSideBySide {
                wideSplitContent
            } else {
                Group {
                    switch mode {
                    case .list:
                        listModeView
                    case .script:
                        scriptModeView
                    }
                }
            }
        }
        .background(Color.platformGroupedBackground)
        #if os(iOS)
        .navigationTitle(L10n.text("customRules.title"))
        .platformInlineTitle()
        #endif
        .toolbar {
            if !usesInlineMacHeaderActions && (usesSideBySide || mode == .list) {
                ToolbarItem(placement: PlatformToolbar.topTrailing) {
                    Button {
                        if atFreeRuleLimit {
                            showPaywall = true
                        } else {
                            isPresentingAdd = true
                        }
                    } label: {
                        Label(L10n.text("customRules.add"), systemImage: "plus")
                    }
                }
            }
        }
        .sheet(isPresented: $isPresentingAdd) {
            CustomRuleEditorSheet(existingRule: nil) { newRule in
                store.add(newRule)
            }
        }
        .sheet(item: $editingRule) { rule in
            CustomRuleEditorSheet(existingRule: rule) { updatedRule in
                store.update(updatedRule)
            }
        }
        .sheet(isPresented: $showPaywall) {
            ProPaywallView()
                .platformSheetFrame(detentsLargeOnly: true, cornerRadius: 28)
        }
        .onChange(of: mode) { _, newMode in
            if newMode == .script {
                syncScriptFromStore()
            } else {
                scriptFocused = false
            }
        }
        .onChange(of: usesSideBySide) { _, isSideBySide in
            if isSideBySide {
                syncScriptFromStore()
            }
        }
        .onChange(of: store.revision) { _, _ in
            if suppressNextScriptSync {
                suppressNextScriptSync = false
                return
            }
            if usesSideBySide {
                syncScriptFromStore()
            }
        }
        .onAppear {
            applyDebugOverridesIfNeeded()
            if usesSideBySide || mode == .script {
                syncScriptFromStore()
            }
        }
    }

    @ViewBuilder
    private var wideSplitContent: some View {
        #if os(iOS)
        if #available(iOS 27.1, *) {
            ArrangementView {
                listModeView
                    .splitArrangementLayoutRatio(0.5)
            } secondary: {
                scriptModeView
            }
            .arrangementViewStyle(.split.axes([.horizontal, .vertical]))
        } else {
            GeometryReader { proxy in
                HStack(spacing: 0) {
                    listModeView
                        .frame(width: proxy.size.width * 0.5)

                    Divider()

                    scriptModeView
                        .frame(maxWidth: .infinity)
                }
            }
        }
        #else
        GeometryReader { proxy in
            HStack(spacing: 0) {
                listModeView
                    .frame(width: proxy.size.width * 0.5)

                Divider()

                scriptModeView
                    .frame(maxWidth: .infinity)
            }
        }
        #endif
    }

    private var modeHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(L10n.text("customRules.subtitle"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 8)

                if store.enabledCount > 0 {
                    Text(L10n.format("customRules.countBadge", store.enabledCount))
                        .font(.caption2.weight(.semibold).monospacedDigit())
                        .foregroundStyle(Color.brand)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.brand.opacity(0.12), in: Capsule(style: .continuous))
                }

                if usesInlineMacHeaderActions && (usesSideBySide || mode == .list) {
                    Button {
                        if atFreeRuleLimit {
                            showPaywall = true
                        } else {
                            isPresentingAdd = true
                        }
                    } label: {
                        Label(L10n.text("customRules.add"), systemImage: "plus")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }

            if !usesSideBySide {
                Picker(L10n.text("customRules.title"), selection: $mode) {
                    Text(L10n.text("customRules.mode.list")).tag(CustomRulesEditorMode.list)
                    Text(L10n.text("customRules.mode.script")).tag(CustomRulesEditorMode.script)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.platformSecondaryGroupedBackground)
    }

    // MARK: - List Mode

    @ViewBuilder
    private var listModeView: some View {
        #if os(macOS)
        Form {
            listModeSections
        }
        .formStyle(.grouped)
        #else
        List {
            listModeSections
        }
        .listStyle(.insetGrouped)
        .platformScrollDismissesKeyboard()
        #endif
    }

    @ViewBuilder
    private var listModeSections: some View {
        if !isPro {
            Section {
                proUpsellBanner(bodyKey: "pro.gate.rulesBody")
            }
        }

        if store.rules.isEmpty {
            Section {
                emptyStateCard
            }
        } else {
            Section {
                ForEach(store.rules) { rule in
                    CustomRuleRow(
                        rule: rule,
                        onTap: { editingRule = rule },
                        onToggle: {
                            if !rule.enabled && !isPro
                                && (rule.matchMode == .regex || store.enabledCount >= ProStore.freeCustomRuleLimit) {
                                showPaywall = true
                            } else {
                                store.toggle(id: rule.id)
                            }
                        },
                        onDelete: { store.delete(id: rule.id) }
                    )
                }
                #if os(iOS)
                .onDelete { offsets in
                    store.delete(at: offsets)
                }
                #endif
            } header: {
                Text(L10n.format("customRules.countBadge", store.enabledCount))
            }
        }

        Section {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 8) {
                    TextField(
                        L10n.text("customRules.testerPlaceholder"),
                        text: $testInput,
                        axis: .vertical
                    )
                    .font(.footnote.monospaced())
                    .lineLimit(1...3)
                    .platformURLFieldStyle()
                    .autocorrectionDisabled()

                    if !testInput.isEmpty {
                        Button {
                            testInput = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.tertiary)
                        }
                        .buttonStyle(.plain)
                    }
                }

                testerResultView
            }
            .padding(.vertical, 4)
        } header: {
            Text(L10n.text("customRules.testerHeader"))
        }
    }

    private var emptyStateCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "slider.horizontal.3")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color.brand)
                    .frame(width: 38, height: 38)
                    .background(Color.brand.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                Text(L10n.text("customRules.emptyTitle"))
                    .font(.headline)
            }

            Text(L10n.text("customRules.emptyBody"))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 10) {
                Button {
                    store.replaceAll(isPro ? CustomRuleStore.sampleRules : Self.freeSampleRules)
                } label: {
                    Text(L10n.text("customRules.insertSamples"))
                        .font(.footnote.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.brand)

                Button {
                    if atFreeRuleLimit {
                        showPaywall = true
                    } else {
                        isPresentingAdd = true
                    }
                } label: {
                    Text(L10n.text("customRules.add"))
                        .font(.footnote.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(.vertical, 6)
    }

    @ViewBuilder
    private var testerResultView: some View {
        let trimmed = testInput.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            let evaluation = evaluateTester(input: trimmed)
            Divider()

            if let evaluation, !evaluation.matches.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text(L10n.text("customRules.testerResult"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Text(evaluation.cleanedURL)
                        .font(.caption.monospaced())
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                        .background(
                            Color.platformTertiaryFill,
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                        )

                    ForEach(evaluation.matches) { item in
                        HStack(spacing: 8) {
                            Text(item.paramName)
                                .font(.caption.monospaced().weight(.medium))
                                .lineLimit(1)

                            Text(
                                item.rule.action == .keep
                                    ? L10n.text("customRules.badgeKeep")
                                    : L10n.text("customRules.badgeRemove")
                            )
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(item.rule.action == .keep ? Color.kept : Color.brand)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                (item.rule.action == .keep ? Color.kept : Color.brand).opacity(0.12),
                                in: Capsule(style: .continuous)
                            )

                            Spacer(minLength: 4)

                            Text(item.rule.displayExpression)
                                .font(.caption2.monospaced())
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }
            } else {
                Text(L10n.text("customRules.testerNoMatch"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private struct TesterMatch: Identifiable {
        let id: Int
        let paramName: String
        let rule: CustomRule
    }

    private func evaluateTester(input: String) -> (cleanedURL: String, matches: [TesterMatch])? {
        guard let analysis = LinkAnalyzer.analyze(input, customRules: store.rules) else {
            return nil
        }

        let activeRules = store.rules.filter(\.enabled)
        let domainRules = activeRules.filter { !$0.domain.isEmpty && $0.matches(host: analysis.host) }
        let globalRules = activeRules.filter { $0.domain.isEmpty }

        var matches: [TesterMatch] = []
        for param in analysis.params {
            let lower = param.name.lowercased()
            if let matchedRule = domainRules.first(where: { $0.matchesParam(param.name, lowercased: lower) })
                ?? globalRules.first(where: { $0.matchesParam(param.name, lowercased: lower) }) {
                matches.append(TesterMatch(id: param.id, paramName: param.name, rule: matchedRule))
            }
        }

        return (analysis.cleanedURL(removing: analysis.defaultRemoved), matches)
    }

    // MARK: - Script Mode

    private var scriptModeView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if !isPro {
                    proUpsellBanner(bodyKey: "pro.gate.scriptBody")
                        .padding(14)
                        .background(
                            Color.platformSecondaryGroupedBackground,
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.platformSeparator.opacity(0.45), lineWidth: 0.5)
                        }
                }

                scriptValidationBanner

                TextEditor(text: $scriptText)
                    .font(.footnote.monospaced())
                    .platformDisableAutocap()
                    .autocorrectionDisabled()
                    .focused($scriptFocused)
                    .disabled(!isPro)
                    .scrollContentBackground(.hidden)
                    .padding(10)
                    .frame(minHeight: 220)
                    .background(
                        Color.platformSecondaryGroupedBackground,
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.platformSeparator.opacity(0.45), lineWidth: 0.5)
                    }
                    .overlay {
                        if !isPro {
                            Color.clear
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    showPaywall = true
                                }
                        }
                    }
                    .onChange(of: scriptText) { _, newValue in
                        parseResult = CustomRuleParser.parse(newValue)
                        scriptSaved = false
                    }

                HStack(spacing: 10) {
                    Button {
                        if !isPro {
                            showPaywall = true
                        } else {
                            insertSampleScript()
                        }
                    } label: {
                        Text(L10n.text("customRules.insertSamples"))
                            .font(.subheadline.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.bordered)

                    Button {
                        if !isPro {
                            showPaywall = true
                        } else {
                            applyScript()
                        }
                    } label: {
                        Text(L10n.text("customRules.applyScript"))
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.brand)
                    .disabled(isPro && !parseResult.errors.isEmpty)
                }

                syntaxGuideCard
            }
            .padding(16)
        }
        .platformScrollDismissesKeyboard()
    }

    @ViewBuilder
    private var scriptValidationBanner: some View {
        if parseResult.errors.isEmpty {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Color.kept)

                Text(L10n.format("customRules.scriptValidCount", parseResult.rules.count))
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Color.kept)

                Spacer()

                if scriptSaved {
                    Text(L10n.text("customRules.scriptSaved"))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Color.kept)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.kept.opacity(0.14), in: Capsule(style: .continuous))
                }
            }
            .padding(12)
            .background(
                Color.kept.opacity(0.10),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
        } else {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(parseResult.errors) { err in
                    VStack(alignment: .leading, spacing: 2) {
                        Label(
                            L10n.format("customRules.scriptErrorLine", err.line, err.reason),
                            systemImage: "exclamationmark.triangle.fill"
                        )
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.brand)

                        Text(err.source)
                            .font(.caption2.monospaced())
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(
                Color.brand.opacity(0.10),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
        }
    }

    private var syntaxGuideCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.text("customRules.syntaxHeader"))
                .font(.subheadline.weight(.semibold))

            Text(L10n.text("customRules.syntaxGuide"))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Text(
                """
                utm_custom
                ref_*
                /^fb_.*$/
                bilibili.com: spm_id
                +xiaohongshu.com: xsec_token
                !bilibili.com: foo # disabled
                """
            )
            .font(.caption.monospaced())
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(
                Color.platformTertiaryFill,
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color.platformSecondaryGroupedBackground,
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.platformSeparator.opacity(0.45), lineWidth: 0.5)
        }
    }

    private func syncScriptFromStore() {
        let serialized = CustomRuleParser.serialize(store.rules)
        scriptText = serialized
        parseResult = CustomRuleParser.parse(serialized)
        scriptSaved = false
    }

    private func insertSampleScript() {
        let sampleScript = CustomRuleParser.serialize(CustomRuleStore.sampleRules)
        let trimmed = scriptText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            scriptText = sampleScript
        } else {
            scriptText = trimmed + "\n" + sampleScript
        }
        parseResult = CustomRuleParser.parse(scriptText)
        scriptSaved = false
    }

    private func applyScript() {
        let parsed = CustomRuleParser.parse(scriptText)
        parseResult = parsed
        guard parsed.errors.isEmpty else { return }
        suppressNextScriptSync = true
        store.replaceAll(parsed.rules)
        scriptSaved = true
        scriptFocused = false
    }

    private func proUpsellBanner(bodyKey: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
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

                Text(L10n.text("pro.gate.rulesTitle"))
                    .font(.subheadline.weight(.semibold))

                Spacer(minLength: 4)

                Button {
                    showPaywall = true
                } label: {
                    Text(L10n.text("pro.gate.unlockButton"))
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.brand)
            }

            Text(L10n.text(bodyKey))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 2)
    }

    private func applyDebugOverridesIfNeeded() {
        guard !didApplyDebugOverrides else { return }
        didApplyDebugOverrides = true

        #if DEBUG
        if UserDefaults.standard.bool(forKey: "demoSeedCustomRules") {
            if isPro {
                if store.rules.isEmpty {
                    store.replaceAll(CustomRuleStore.sampleRules)
                }
            } else if store.rules.isEmpty || store.rules == CustomRuleStore.sampleRules {
                store.replaceAll(Self.freeSampleRules)
            }
        }
        if let demoMode = UserDefaults.standard.string(forKey: "demoCustomRuleMode"),
           let resolved = CustomRulesEditorMode(rawValue: demoMode) {
            mode = resolved
        }
        #endif
    }
}

private struct CustomRuleRow: View {
    let rule: CustomRule
    let onTap: () -> Void
    let onToggle: () -> Void
    var onDelete: (() -> Void)? = nil

    private var actionBadgeTitle: String {
        rule.action == .keep
            ? L10n.text("customRules.badgeKeep")
            : L10n.text("customRules.badgeRemove")
    }

    private var actionBadgeColor: Color {
        rule.action == .keep ? .kept : .brand
    }

    private var matchModeTitle: String {
        switch rule.matchMode {
        case .exact: return L10n.text("customRules.match.exact")
        case .prefix: return L10n.text("customRules.match.prefix")
        case .regex: return L10n.text("customRules.match.regex")
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onTap) {
                VStack(alignment: .leading, spacing: 6) {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 6) {
                            domainBadge
                                .fixedSize(horizontal: true, vertical: false)
                            actionBadge
                            matchModeBadge
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            domainBadge
                            HStack(spacing: 6) {
                                actionBadge
                                matchModeBadge
                            }
                        }
                    }

                    Text(rule.displayExpression)
                        .font(.subheadline.monospaced().weight(.medium))
                        .foregroundStyle(rule.enabled ? .primary : .secondary)
                        .lineLimit(1)

                    if !rule.note.isEmpty {
                        Text(rule.note)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Toggle("", isOn: Binding(get: { rule.enabled }, set: { _ in onToggle() }))
                .labelsHidden()
                .tint(Color.brand)

            #if os(macOS)
            if let onDelete {
                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            #endif
        }
        .padding(.vertical, 2)
    }

    private var domainBadge: some View {
        Text(rule.domain.isEmpty ? L10n.text("customRules.domainGlobal") : rule.domain)
            .font(.caption2.weight(.medium))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(Color.platformTertiaryFill, in: Capsule(style: .continuous))
            .lineLimit(1)
    }

    private var actionBadge: some View {
        Text(actionBadgeTitle)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(actionBadgeColor)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(actionBadgeColor.opacity(0.12), in: Capsule(style: .continuous))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
    }

    private var matchModeBadge: some View {
        Text(matchModeTitle)
            .font(.caption2)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Color.platformTertiaryFill, in: Capsule(style: .continuous))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
    }
}

private struct CustomRuleEditorSheet: View {
    let existingRule: CustomRule?
    let onSave: (CustomRule) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var domain: String
    @State private var pattern: String
    @State private var matchMode: CustomMatchMode
    @State private var action: CustomRuleAction
    @State private var note: String
    @State private var enabled: Bool
    @State private var showPaywall = false

    init(existingRule: CustomRule?, onSave: @escaping (CustomRule) -> Void) {
        self.existingRule = existingRule
        self.onSave = onSave
        _domain = State(initialValue: existingRule?.domain ?? "")
        _pattern = State(initialValue: existingRule?.pattern ?? "")
        _matchMode = State(initialValue: existingRule?.matchMode ?? .exact)
        _action = State(initialValue: existingRule?.action ?? .remove)
        _note = State(initialValue: existingRule?.note ?? "")
        _enabled = State(initialValue: existingRule?.enabled ?? true)
    }

    private var trimmedPattern: String {
        pattern.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var validationError: String? {
        if trimmedPattern.isEmpty {
            return L10n.text("customRules.emptyPattern")
        }
        if matchMode == .prefix {
            let stripped = trimmedPattern.hasSuffix("*") ? String(trimmedPattern.dropLast()) : trimmedPattern
            if stripped.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return L10n.text("customRules.emptyPattern")
            }
        }
        if matchMode == .regex && !CustomRule.isValidRegex(trimmedPattern) {
            return L10n.text("customRules.invalidRegex")
        }
        return nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(L10n.text("customRules.domainPlaceholder"), text: $domain)
                        .font(.body.monospaced())
                        .platformURLFieldStyle()
                        .autocorrectionDisabled()
                } header: {
                    Text(L10n.text("customRules.domain"))
                } footer: {
                    if domain.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text(L10n.text("customRules.domainGlobal"))
                    }
                }

                Section {
                    TextField(L10n.text("customRules.patternPlaceholder"), text: $pattern)
                        .font(.body.monospaced())
                        .platformDisableAutocap()
                        .autocorrectionDisabled()
                } header: {
                    Text(L10n.text("customRules.pattern"))
                } footer: {
                    if let validationError, !pattern.isEmpty {
                        Text(validationError)
                            .foregroundStyle(Color.brand)
                    }
                }

                Section {
                    Picker(L10n.text("customRules.matchMode"), selection: $matchMode) {
                        Text(L10n.text("customRules.match.exact")).tag(CustomMatchMode.exact)
                        Text(L10n.text("customRules.match.prefix")).tag(CustomMatchMode.prefix)
                        Text(
                            ProStore.shared.isPro
                                ? L10n.text("customRules.match.regex")
                                : "\(L10n.text("customRules.match.regex")) · \(L10n.text("pro.badge"))"
                        )
                        .tag(CustomMatchMode.regex)
                    }
                    .onChange(of: matchMode) { oldValue, newValue in
                        if newValue == .regex && !ProStore.shared.isPro {
                            matchMode = oldValue == .regex ? .exact : oldValue
                            showPaywall = true
                        }
                    }

                    Picker(L10n.text("customRules.action"), selection: $action) {
                        Text(L10n.text("customRules.action.remove")).tag(CustomRuleAction.remove)
                        Text(L10n.text("customRules.action.keep")).tag(CustomRuleAction.keep)
                    }
                }

                Section {
                    TextField(L10n.text("customRules.notePlaceholder"), text: $note)
                } header: {
                    Text(L10n.text("customRules.note"))
                }
            }
            .navigationTitle(
                existingRule == nil ? L10n.text("customRules.add") : L10n.text("customRules.edit")
            )
            .platformInlineTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.text("customRules.cancel")) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.text("customRules.save")) {
                        save()
                    }
                    .disabled(validationError != nil)
                }
            }
            .sheet(isPresented: $showPaywall) {
                ProPaywallView()
                    .platformSheetFrame(detentsLargeOnly: true, cornerRadius: 28)
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, idealWidth: 500, minHeight: 380)
        #endif
    }

    private func save() {
        if matchMode == .regex && !ProStore.shared.isPro {
            showPaywall = true
            return
        }
        guard validationError == nil else { return }
        let savedRule = CustomRule(
            id: existingRule?.id ?? UUID(),
            enabled: enabled,
            domain: domain,
            pattern: trimmedPattern,
            matchMode: matchMode,
            action: action,
            note: note
        )
        onSave(savedRule)
        dismiss()
    }
}
