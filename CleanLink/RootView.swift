import SwiftUI

private enum DiffFilter: String, CaseIterable, Identifiable {
    case all
    case removed
    case kept

    var id: String { rawValue }
}

struct RootView: View {
    @State private var input = ""
    @State private var analysis: LinkAnalysis?
    @State private var removed: Set<Int> = []
    @State private var copied = false
    @State private var copyCount = 0
    @State private var toggleCount = 0
    @State private var showRules = false
    @State private var showSettings = false
    @State private var showPaywall = false
    @State private var showOnboarding = false
    @State private var pendingReplayOnboarding = false
    @State private var didHandleLaunch = false
    @State private var diffFilter: DiffFilter = .all
    @State private var autoCleanToast = false
    @State private var toastMessage: String?
    @State private var copyResetTask: Task<Void, Never>?
    @State private var toastResetTask: Task<Void, Never>?
    @FocusState private var inputFocused: Bool
    @Namespace private var animationNS
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #else
    @Environment(\.openSettings) private var openSettings
    @State private var safariExtensionEnabled: Bool?
    #endif
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("autoCleanClipboard") private var autoCleanClipboard = true
    @AppStorage("didOnboard") private var didOnboard = false
    @AppStorage("preserveTitleOnClean") private var preserveTitleOnClean = false
    @State private var batchAnalysis: BatchLinkAnalysis?
    @State private var expandingShortLink = false
    @State private var shortLinkError: String?
    @State private var shortLinkTask: Task<Void, Never>?
    @State private var showCleanQR = false
    @State private var showQRScanner = false
    @State private var shakeTrigger = 0
    @State private var lastPasteboardChangeCount = -1
    @State private var lastRecordedURL: String?

    var body: some View {
        let ruleRevision = CustomRuleStore.shared.revision
        NavigationStack {
            Group {
                if usesWideLayout {
                    wideContent
                } else {
                    compactContent
                }
            }
            .background(Color.platformGroupedBackground)
            .navigationTitle(L10n.text("app.title"))
            .toolbar {
                ToolbarItem(placement: PlatformToolbar.topTrailing) {
                    Button {
                        #if os(macOS)
                        openSettings()
                        #else
                        showSettings = true
                        #endif
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel(L10n.text("settings.title"))
                }
            }
            .overlay(alignment: .top) {
                if autoCleanToast {
                    Label(toastMessage ?? L10n.text("clipboard.autoCleaned"), systemImage: "sparkles")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(
                            Capsule(style: .continuous)
                                .fill(Color.kept)
                                .shadow(color: Color.kept.opacity(0.28), radius: 10, y: 4)
                        )
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .sheet(isPresented: $showCleanQR) {
                if let analysis {
                    let removedCount = removed.count
                        + (analysis.unwrappedFrom != nil ? 1 : 0)
                        + (analysis.strippedPathSegment != nil ? 1 : 0)
                    CleanQRCodeSheet(
                        cleanURL: analysis.cleanedURL(removing: removed),
                        removedCount: removedCount,
                        platformName: analysis.platformName
                    )
                    .platformSheetFrame(detentsLargeOnly: true, cornerRadius: 28)
                }
            }
            .sheet(isPresented: $showQRScanner) {
                QRScannerSheet { scanned in
                    input = scanned
                    inputFocused = false
                }
                .platformSheetFrame(detentsLargeOnly: true, cornerRadius: 28)
            }
            .sheet(isPresented: $showSettings, onDismiss: {
                if pendingReplayOnboarding {
                    pendingReplayOnboarding = false
                    showOnboarding = true
                }
            }) {
                SettingsView {
                    pendingReplayOnboarding = true
                }
                .platformSheetFrame(detentsLargeOnly: true, cornerRadius: 28)
            }
            .sheet(isPresented: $showRules) {
                RulesView()
                    .platformSheetFrame(detentsLargeOnly: false, cornerRadius: 28)
                    #if os(iOS)
                    .presentationDragIndicator(.visible)
                    #endif
            }
            .sheet(isPresented: $showPaywall) {
                ProPaywallView()
                    .platformSheetFrame(detentsLargeOnly: true, cornerRadius: 28)
            }
            .platformFullScreenModal(isPresented: $showOnboarding) {
                OnboardingView {
                    didOnboard = true
                    showOnboarding = false
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .cleanLinkReplayOnboarding)) { _ in
                showOnboarding = true
            }
            .onChange(of: input) { _, newValue in
                refresh(newValue)
            }
            .onChange(of: ruleRevision) { _, _ in
                refresh(input, force: true)
            }
            .onAppear {
                handleLaunchIfNeeded()
                readClipboardIfNeeded()
            }
            #if os(macOS)
            .task {
                safariExtensionEnabled = await PlatformSafari.fetchExtensionEnabledState()
            }
            #endif
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    readClipboardIfNeeded()
                    #if os(macOS)
                    Task {
                        safariExtensionEnabled = await PlatformSafari.fetchExtensionEnabledState()
                    }
                    #endif
                }
            }
            .sensoryFeedback(.success, trigger: copyCount)
            .sensoryFeedback(.selection, trigger: toggleCount)
            .sensoryFeedback(.error, trigger: shakeTrigger)
        }
    }

    private var usesWideLayout: Bool {
        #if os(iOS)
        horizontalSizeClass == .regular
        #else
        true
        #endif
    }

    private var standardSpring: Animation? {
        reduceMotion ? nil : .spring(response: 0.38, dampingFraction: 0.86)
    }

    private var snappySpring: Animation? {
        reduceMotion ? nil : .snappy(duration: 0.26)
    }

    private var compactContent: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 18) {
                    inputBlock

                    if let batchAnalysis {
                        BatchCleanView(batch: batchAnalysis)
                            .transition(cardTransition)
                    } else if let analysis {
                        let viewModel = makePresentation(for: analysis)
                        summaryCard(analysis, presentation: viewModel)
                            .transition(cardTransition)

                        cleanCard(analysis, presentation: viewModel)
                            .transition(cardTransition)

                        diffBreakdownCard(analysis, presentation: viewModel)
                            .id("diffSection")
                            .transition(cardTransition)

                        if !viewModel.groups.isEmpty {
                            revealsCard(groups: viewModel.groups)
                                .id("revealsSection")
                                .transition(cardTransition)
                        }
                    } else {
                        emptyCard
                            .transition(.opacity)

                        safariExtensionCard
                            .transition(.opacity)
                    }
                }
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 32)
                .animation(standardSpring, value: analysis?.original)
                .animation(standardSpring, value: batchAnalysis?.items.count)
                .animation(snappySpring, value: removed)
                .animation(snappySpring, value: diffFilter)
            }
            .platformScrollDismissesKeyboard()
            .onAppear {
                handleDebugScroll(proxy: proxy)
            }
        }
    }

    @ViewBuilder
    private var wideContent: some View {
        #if os(iOS)
        if #available(iOS 27.1, *) {
            ArrangementView {
                widePrimaryPane
                    .splitArrangementLayoutRatio(0.45)
            } secondary: {
                wideSecondaryPane
            }
            .arrangementViewStyle(.split.axes([.horizontal, .vertical]))
        } else {
            GeometryReader { proxy in
                HStack(spacing: 0) {
                    widePrimaryPane
                        .frame(width: proxy.size.width * 0.45)

                    Divider()

                    wideSecondaryPane
                        .frame(maxWidth: .infinity)
                }
            }
        }
        #else
        GeometryReader { proxy in
            let availableWidth = max(0, proxy.size.width - 18)
            HStack(alignment: .top, spacing: 18) {
                widePrimaryPane
                    .frame(width: availableWidth * 0.44)

                wideSecondaryPane
                    .frame(width: availableWidth * 0.56)
            }
        }
        #endif
    }

    private var widePrimaryPane: some View {
        ScrollView {
            VStack(spacing: 18) {
                inputBlock

                if batchAnalysis != nil {
                    wideSamplesCard
                        .transition(.opacity)
                } else if let analysis {
                    let viewModel = makePresentation(for: analysis)
                    summaryCard(analysis, presentation: viewModel)
                        .transition(cardTransition)

                    cleanCard(analysis, presentation: viewModel)
                        .transition(cardTransition)
                } else {
                    wideSamplesCard
                        .transition(.opacity)
                }
            }
            #if os(iOS)
            .padding(.horizontal, 16)
            #else
            .padding(.leading, 20)
            #endif
            .padding(.top, 8)
            .padding(.bottom, 32)
            .animation(standardSpring, value: analysis?.original)
            .animation(standardSpring, value: batchAnalysis?.items.count)
            .animation(snappySpring, value: removed)
        }
        .platformScrollDismissesKeyboard()
    }

    private var wideSecondaryPane: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 18) {
                    if let batchAnalysis {
                        BatchCleanView(batch: batchAnalysis)
                            .transition(cardTransition)
                    } else if let analysis {
                        let viewModel = makePresentation(for: analysis)
                        diffBreakdownCard(analysis, presentation: viewModel)
                            .id("diffSection")
                            .transition(cardTransition)

                        if !viewModel.groups.isEmpty {
                            revealsCard(groups: viewModel.groups)
                                .id("revealsSection")
                                .transition(cardTransition)
                        }
                    } else {
                        emptyCard
                            .transition(.opacity)

                        safariExtensionCard
                            .transition(.opacity)
                    }
                }
                #if os(iOS)
                .padding(.horizontal, 16)
                #else
                .padding(.trailing, 20)
                #endif
                .padding(.top, 8)
                .padding(.bottom, 32)
                .animation(standardSpring, value: analysis?.original)
                .animation(standardSpring, value: batchAnalysis?.items.count)
                .animation(snappySpring, value: removed)
                .animation(snappySpring, value: diffFilter)
            }
            .platformScrollDismissesKeyboard()
            .onAppear {
                handleDebugScroll(proxy: proxy)
            }
        }
    }

    private var wideSamplesCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                cardHeader(L10n.text("input.sample"))

                ForEach(LinkAnalyzer.samples) { sample in
                    if sample.id != LinkAnalyzer.samples.first?.id {
                        Divider()
                    }
                    Button {
                        selectSample(sample.url)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "link")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Color.accentColor)
                                .frame(width: 24, height: 24)
                                .background(
                                    Color.accentColor.opacity(0.12),
                                    in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                                )

                            Text(L10n.text(sample.titleKey))
                                .font(.subheadline)
                                .foregroundStyle(.primary)
                                .multilineTextAlignment(.leading)

                            Spacer(minLength: 4)

                            Image(systemName: "arrow.up.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var cardTransition: AnyTransition {
        reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity)
    }

    private struct AnalysisPresentation {
        let cleaned: String
        let groups: [RevealGroup]
        let keptParams: [LinkParam]
        let removedParams: [LinkParam]
        let keptTotalCount: Int
        let removedTotalCount: Int
    }

    private func makePresentation(for analysis: LinkAnalysis) -> AnalysisPresentation {
        let cleaned = analysis.cleanedOutput(removing: removed, preserveTitle: preserveTitleOnClean)
        let groups: [RevealGroup] = analysis.groups.compactMap { group in
            let items = group.items.filter { removed.contains($0.id) }
            guard !items.isEmpty else { return nil }
            return RevealGroup(kind: group.kind, items: items)
        }
        let keptParams = analysis.params.filter { !removed.contains($0.id) }
        let removedParams = analysis.params.filter { removed.contains($0.id) }
        let structuralRemoved = (analysis.unwrappedFrom != nil ? 1 : 0) + (analysis.strippedPathSegment != nil ? 1 : 0)
        return AnalysisPresentation(
            cleaned: cleaned,
            groups: groups,
            keptParams: keptParams,
            removedParams: removedParams,
            keptTotalCount: 1 + keptParams.count,
            removedTotalCount: removedParams.count + structuralRemoved
        )
    }

    private var inputBlock: some View {
        VStack(spacing: 6) {
            inputCard
                .modifier(ShakeEffect(animatableData: CGFloat(shakeTrigger)))
                .animation(.linear(duration: 0.35), value: shakeTrigger)

            Text(L10n.text("input.footer"))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 4)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var inputCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "link")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 22)
                        .padding(.top, 2)

                    TextField(L10n.text("input.placeholder"), text: $input, axis: .vertical)
                        .lineLimit(1...2)
                        .font(.body.monospaced())
                        .platformURLFieldStyle()
                        .autocorrectionDisabled()
                        .focused($inputFocused)
                        .accessibilityIdentifier("linkField")

                    if !input.isEmpty {
                        Button {
                            withAnimation(snappySpring) {
                                input = ""
                                inputFocused = false
                            }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.body)
                                .foregroundStyle(.tertiary)
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 2)
                        .accessibilityLabel(L10n.text("input.clear"))
                    }
                }

                Divider()

                inputActionBar
            }
        }
    }

    private var inputActionBar: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                pasteActionButton
                qrScanButton(compact: false)
                Spacer(minLength: 4)
                sampleMenuButton
            }

            HStack(spacing: 8) {
                pasteActionButton
                qrScanButton(compact: true)
                Spacer(minLength: 4)
                sampleMenuButton
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    pasteActionButton
                    qrScanButton(compact: false)
                }
                sampleMenuButton
            }
        }
    }

    @ViewBuilder
    private var pasteActionButton: some View {
        #if os(iOS)
        PasteButton(payloadType: String.self) { strings in
            guard let text = strings.first, !text.isEmpty else { return }
            input = text
            inputFocused = false
            if LinkAnalyzer.extractURL(from: text) == nil {
                shakeTrigger += 1
            }
        }
        .labelStyle(.titleAndIcon)
        .buttonBorderShape(.roundedRectangle(radius: 10))
        .controlSize(.small)
        .fixedSize(horizontal: true, vertical: false)
        #else
        Button {
            guard let text = PlatformPasteboard.string, !text.isEmpty else {
                shakeTrigger += 1
                return
            }
            input = text
            inputFocused = false
            if LinkAnalyzer.extractURL(from: text) == nil {
                shakeTrigger += 1
            }
        } label: {
            Label(L10n.text("input.pasteButton"), systemImage: "doc.on.clipboard")
                .lineLimit(1)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.roundedRectangle(radius: 10))
        .controlSize(.small)
        .fixedSize(horizontal: true, vertical: false)
        #endif
    }

    private func qrScanButton(compact: Bool) -> some View {
        Button {
            inputFocused = false
            showQRScanner = true
        } label: {
            if compact {
                Image(systemName: "qrcode.viewfinder")
                    .accessibilityLabel(L10n.text("qr.scanButton"))
            } else {
                Label(L10n.text("qr.scanButton"), systemImage: "qrcode.viewfinder")
                    .lineLimit(1)
            }
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.roundedRectangle(radius: 10))
        .controlSize(.small)
        .fixedSize(horizontal: true, vertical: false)
        .help(L10n.text("qr.scanButton"))
    }

    private var sampleMenuButton: some View {
        Menu {
            ForEach(LinkAnalyzer.samples) { sample in
                Button(L10n.text(sample.titleKey)) {
                    selectSample(sample.url)
                }
            }
        } label: {
            HStack(spacing: 4) {
                Text(L10n.text("input.sample"))
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.semibold))
            }
            .font(.footnote.weight(.medium))
            .fixedSize(horizontal: true, vertical: false)
        } primaryAction: {
            selectSample(LinkAnalyzer.sample)
        }
    }

    @ViewBuilder
    private func summaryCard(_ analysis: LinkAnalysis, presentation: AnalysisPresentation) -> some View {
        let hasTracking = analysis.params.contains { $0.category == .tracking }
            || analysis.unwrappedFrom != nil
            || analysis.strippedPathSegment != nil
        let isCompletelyClean = presentation.removedTotalCount == 0

        Card {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 12) {
                    if isCompletelyClean {
                        Image(systemName: hasTracking ? "info.circle.fill" : "checkmark.seal.fill")
                            .font(.title2)
                            .foregroundStyle(hasTracking ? Color.accentColor : Color.kept)
                            .frame(width: 36, height: 36)
                            .background(
                                (hasTracking ? Color.accentColor : Color.kept).opacity(0.14),
                                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                            )
                    } else {
                        let isCategoryHero = !presentation.groups.isEmpty
                        let heroCount = isCategoryHero ? presentation.groups.count : presentation.removedTotalCount
                        VStack(alignment: .leading, spacing: 0) {
                            Text("\(heroCount)")
                                .font(.system(size: 48, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [Color.brand, Color.brandBright],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .contentTransition(.numericText())
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)

                            Text(
                                isCategoryHero
                                    ? L10n.text("summary.categories")
                                    : L10n.format("summary.removedShort", presentation.removedTotalCount)
                            )
                            .font(.headline)
                        }
                    }

                    Spacer(minLength: 8)

                    VStack(alignment: .trailing, spacing: 6) {
                        platformLabel(analysis)

                        if analysis.unwrappedFrom != nil {
                            statusTag(L10n.text("summary.unwrappedBadge"), color: .brand)
                        }
                        if analysis.strippedPathSegment != nil {
                            statusTag(L10n.text("summary.pathCleanedBadge"), color: .brand)
                        }
                    }
                    .padding(.top, 4)
                }

                if isCompletelyClean {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(hasTracking ? L10n.text("summary.allKept") : L10n.text("summary.none"))
                            .font(.headline)

                        Text(summaryText(analysis, presentation: presentation))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    Text(summaryText(analysis, presentation: presentation))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                twoToneRatioBar(presentation: presentation)

                if ShortLinkExpander.isShortLink(analysis.url) {
                    shortLinkExpandSection(for: analysis.url)
                }
            }
        }
    }

    @ViewBuilder
    private func shortLinkExpandSection(for url: URL) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Divider()

            Button {
                expandShortLink(url)
            } label: {
                HStack(spacing: 8) {
                    if expandingShortLink {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Image(systemName: "arrow.up.forward.app")
                            .font(.subheadline.weight(.semibold))
                    }

                    Text(expandingShortLink ? L10n.text("shortLink.expanding") : L10n.text("shortLink.expand"))
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)

                    Spacer()
                }
                .foregroundStyle(Color.accentColor)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    Color.accentColor.opacity(0.10),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )
            }
            .buttonStyle(.plain)
            .disabled(expandingShortLink)

            if let shortLinkError, !shortLinkError.isEmpty {
                Label(shortLinkError, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(Color.brand)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func statusTag(_ title: String, color: Color) -> some View {
        Text(title)
            .font(.caption2.weight(.medium))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.12), in: Capsule(style: .continuous))
    }

    private func platformLabel(_ analysis: LinkAnalysis) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(Color.accentColor)
                .frame(width: 6, height: 6)

            Text(analysis.platformName.map { L10n.text($0) } ?? L10n.text("summary.generic"))
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
    }

    private func twoToneRatioBar(presentation: AnalysisPresentation) -> some View {
        let removedCount = presentation.removedTotalCount
        let keptCount = presentation.keptTotalCount
        let total = max(1, removedCount + keptCount)
        let removedRatio = CGFloat(removedCount) / CGFloat(total)

        return VStack(spacing: 8) {
            GeometryReader { proxy in
                let gap: CGFloat = (removedCount > 0 && keptCount > 0) ? 3 : 0
                let available = max(0, proxy.size.width - gap)
                let removedWidth = removedCount > 0 ? max(8, available * removedRatio) : 0
                let keptWidth = keptCount > 0 ? max(8, available - removedWidth) : 0

                HStack(spacing: gap) {
                    if removedCount > 0 {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.brand, Color.brandBright],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: removedWidth)
                    }

                    if keptCount > 0 {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(Color.kept.opacity(0.85))
                            .frame(width: keptWidth)
                    }
                }
            }
            .frame(height: 8)

            HStack {
                HStack(spacing: 5) {
                    Circle().fill(Color.brand).frame(width: 6, height: 6)
                    Text(L10n.format("summary.removedShort", removedCount))
                        .contentTransition(.numericText())
                }
                .foregroundStyle(removedCount > 0 ? Color.brand : Color.secondary)

                Spacer()

                HStack(spacing: 5) {
                    Circle().fill(Color.kept).frame(width: 6, height: 6)
                    Text(L10n.format("summary.keptShort", keptCount))
                        .contentTransition(.numericText())
                }
                .foregroundStyle(Color.kept)
            }
            .font(.caption.weight(.medium).monospacedDigit())
        }
        .animation(standardSpring, value: removedCount)
    }

    private func cleanCard(_ analysis: LinkAnalysis, presentation: AnalysisPresentation) -> some View {
        let cleaned = presentation.cleaned
        let cleanedURLString = analysis.cleanedURL(removing: removed)
        let openableURL: URL? = {
            guard let url = URL(string: cleanedURLString),
                  let scheme = url.scheme?.lowercased(),
                  scheme == "http" || scheme == "https" else {
                return nil
            }
            return url
        }()
        let originalCount = (analysis.hasSurroundingText && preserveTitleOnClean)
            ? analysis.input.trimmingCharacters(in: .whitespacesAndNewlines).count
            : analysis.original.count
        let cleanedCount = cleaned.count
        let saved = originalCount > 0 && originalCount > cleanedCount
            ? Int((Double(originalCount - cleanedCount) / Double(originalCount) * 100).rounded())
            : 0

        return Card {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 8) {
                    Text(L10n.text("clean.header"))
                        .font(.subheadline.weight(.semibold))
                        .accessibilityIdentifier("cleanHeader")

                    Spacer()

                    if analysis.hasSurroundingText {
                        preserveTitlePill
                    }
                }

                Text(cleaned)
                    .font(.footnote.monospaced())
                    .textSelection(.enabled)
                    .lineLimit(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(
                        Color.platformTertiaryFill,
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                    )

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(L10n.text("diff.inlineDiffTitle"))
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        HStack(spacing: 10) {
                            legendDot(color: .kept, title: L10n.text("diff.legendKept"))
                            legendDot(color: .brand, title: L10n.text("diff.legendRemoved"))
                        }
                    }

                    Text(inlineDiffString(for: analysis))
                        .font(.caption.monospaced())
                        .lineLimit(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .background(
                            Color.platformTertiaryFill.opacity(0.6),
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                        )
                }

                HStack {
                    Text(L10n.format("clean.length", originalCount, cleanedCount))
                        .contentTransition(.numericText())
                    Spacer()
                    if saved > 0 {
                        Text(L10n.format("clean.saved", saved))
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .foregroundStyle(Color.accentColor)
                            .contentTransition(.numericText())
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)

                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 8),
                        GridItem(.flexible(), spacing: 8),
                    ],
                    spacing: 8
                ) {
                    Button {
                        copy(cleaned)
                    } label: {
                        Label(
                            copied ? L10n.text("clean.copied") : L10n.text("clean.copy"),
                            systemImage: copied ? "checkmark" : "doc.on.doc"
                        )
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .padding(.horizontal, 10)
                        .contentTransition(.symbolEffect(.replace))
                    }
                    .buttonStyle(GradientButtonStyle())

                    Button {
                        if let openableURL {
                            openURL(openableURL)
                        }
                    } label: {
                        Label(L10n.text("clean.openBrowser"), systemImage: "safari")
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .padding(.horizontal, 10)
                    }
                    .buttonStyle(GlassSecondaryButtonStyle())
                    .disabled(openableURL == nil)

                    ShareLink(item: cleaned) {
                        Label(L10n.text("clean.share"), systemImage: "square.and.arrow.up")
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .padding(.horizontal, 10)
                    }
                    .buttonStyle(GlassSecondaryButtonStyle())

                    Button {
                        showCleanQR = true
                    } label: {
                        Label(L10n.text("qr.button"), systemImage: "qrcode")
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .padding(.horizontal, 10)
                    }
                    .buttonStyle(GlassSecondaryButtonStyle())
                }
                .animation(snappySpring, value: copied)

                Text(L10n.text("clean.footer"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var preserveTitlePill: some View {
        Button {
            withAnimation(snappySpring) {
                preserveTitleOnClean.toggle()
                copied = false
                toggleCount += 1
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: preserveTitleOnClean ? "checkmark.circle.fill" : "text.quote")
                    .font(.caption.weight(.semibold))
                Text(L10n.text("preserveTitle.toggle"))
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(preserveTitleOnClean ? Color.kept : .secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                preserveTitleOnClean ? Color.kept.opacity(0.14) : Color.platformTertiaryFill,
                in: Capsule(style: .continuous)
            )
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(
                        preserveTitleOnClean ? Color.kept.opacity(0.45) : Color.platformSeparator.opacity(0.35),
                        lineWidth: 0.75
                    )
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(preserveTitleOnClean ? .isSelected : [])
    }

    private func legendDot(color: Color, title: String) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private func inlineDiffString(for analysis: LinkAnalysis) -> AttributedString {
        var result = AttributedString()

        func appendSegment(_ text: String, style: DiffSegmentStyle) {
            guard !text.isEmpty else { return }
            var attr = AttributedString(text)
            switch style {
            case .keptCore:
                attr.foregroundColor = Color.kept
                attr.font = .caption.monospaced().weight(.semibold)
            case .keptParam:
                attr.foregroundColor = Color.kept
            case .removed:
                attr.foregroundColor = Color.brand
                attr.strikethroughStyle = .single
            case .neutral:
                attr.foregroundColor = .secondary
            }
            result.append(attr)
        }

        if let unwrap = analysis.unwrappedFrom {
            appendSegment("https://\(unwrap.wrapperHost)/?\(unwrap.paramName)=", style: .removed)
        }

        appendSegment(analysis.cleanBaseURL, style: .keptCore)

        if let stripped = analysis.strippedPathSegment {
            appendSegment(stripped.raw, style: .removed)
        }

        let queryParams = analysis.params.filter { $0.location == .query }
        for (idx, param) in queryParams.enumerated() {
            appendSegment(idx == 0 ? "?" : "&", style: .neutral)
            appendSegment(param.raw, style: removed.contains(param.id) ? .removed : .keptParam)
        }

        if let prefix = analysis.fragmentPrefix {
            appendSegment("#" + prefix, style: .keptCore)
            let fragParams = analysis.params.filter { $0.location == .fragmentQuery }
            for (idx, param) in fragParams.enumerated() {
                appendSegment(idx == 0 ? "?" : "&", style: .neutral)
                appendSegment(param.raw, style: removed.contains(param.id) ? .removed : .keptParam)
            }
        } else if let plain = analysis.plainFragment {
            appendSegment("#" + plain, style: .keptCore)
        }

        return result
    }

    private enum DiffSegmentStyle {
        case keptCore
        case keptParam
        case removed
        case neutral
    }

    private func diffBreakdownCard(_ analysis: LinkAnalysis, presentation: AnalysisPresentation) -> some View {
        let showKept = diffFilter == .all || diffFilter == .kept
        let showRemoved = diffFilter == .all || diffFilter == .removed

        return Card {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline) {
                    Text(L10n.text("diff.header"))
                        .font(.subheadline.weight(.semibold))

                    Spacer()

                    if removed != analysis.defaultRemoved {
                        Button(L10n.text("diff.reset")) {
                            withAnimation(snappySpring) {
                                removed = analysis.defaultRemoved
                                copied = false
                                toggleCount += 1
                            }
                        }
                        .font(.caption.weight(.medium))
                    }
                }

                diffFilterPicker(
                    removedCount: presentation.removedTotalCount,
                    keptCount: presentation.keptTotalCount
                )

                if showKept {
                    VStack(alignment: .leading, spacing: 0) {
                        sectionBadge(
                            title: L10n.format("diff.keptSection", presentation.keptTotalCount),
                            systemImage: "checkmark.circle.fill",
                            color: .kept
                        )
                        .padding(.bottom, 6)

                        coreAddressRow(analysis)

                        ForEach(presentation.keptParams) { param in
                            Divider()
                            DiffParamRow(
                                param: param,
                                isRemoved: false,
                                onToggle: { toggle(param.id) }
                            )
                        }

                        if presentation.keptParams.isEmpty && diffFilter == .kept {
                            Text(L10n.text("diff.emptyKept"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.top, 8)
                        }
                    }
                }

                if showKept && showRemoved {
                    Divider()
                        .padding(.vertical, 2)
                }

                if showRemoved {
                    VStack(alignment: .leading, spacing: 0) {
                        sectionBadge(
                            title: L10n.format("diff.removedSection", presentation.removedTotalCount),
                            systemImage: "scissors",
                            color: .brand
                        )
                        .padding(.bottom, 6)

                        if presentation.removedTotalCount == 0 {
                            Text(L10n.text("diff.emptyRemoved"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.vertical, 6)
                        } else {
                            if let unwrap = analysis.unwrappedFrom {
                                structuralRemovedRow(
                                    name: unwrap.wrapperHost,
                                    badge: L10n.text("diff.redirectTitle"),
                                    value: "?\(unwrap.paramName)=... · " + L10n.text("diff.redirectDetail")
                                )
                                if analysis.strippedPathSegment != nil || !presentation.removedParams.isEmpty {
                                    Divider()
                                }
                            }

                            if let pathSeg = analysis.strippedPathSegment {
                                structuralRemovedRow(
                                    name: pathSeg.raw,
                                    badge: L10n.text("diff.pathTrackTitle"),
                                    value: pathSeg.detail
                                )
                                if !presentation.removedParams.isEmpty {
                                    Divider()
                                }
                            }

                            ForEach(presentation.removedParams) { param in
                                if param.id != presentation.removedParams.first?.id {
                                    Divider()
                                }
                                DiffParamRow(
                                    param: param,
                                    isRemoved: true,
                                    onToggle: { toggle(param.id) }
                                )
                            }
                        }
                    }
                }

                Text(L10n.text("params.footer"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func diffFilterPicker(removedCount: Int, keptCount: Int) -> some View {
        HStack(spacing: 4) {
            ForEach(DiffFilter.allCases) { filter in
                let isSelected = diffFilter == filter
                let title: String = switch filter {
                case .all: L10n.text("diff.filter.all")
                case .removed: L10n.format("diff.filter.removed", removedCount)
                case .kept: L10n.format("diff.filter.kept", keptCount)
                }

                Button {
                    withAnimation(snappySpring) {
                        diffFilter = filter
                    }
                } label: {
                    Text(title)
                        .font(.caption.weight(isSelected ? .semibold : .medium).monospacedDigit())
                        .foregroundStyle(isSelected ? Color.primary : Color.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background {
                            if isSelected {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(Color.platformSecondaryGroupedBackground)
                                    .shadow(color: .black.opacity(0.06), radius: 2, y: 1)
                                    .matchedGeometryEffect(id: "diffFilterPill", in: animationNS)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(Color.platformTertiaryFill, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func sectionBadge(title: String, systemImage: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(.caption.weight(.semibold))
            Text(title)
                .font(.caption.weight(.semibold).monospacedDigit())
        }
        .foregroundStyle(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(color.opacity(0.12), in: Capsule(style: .continuous))
    }

    private func coreAddressRow(_ analysis: LinkAnalysis) -> some View {
        HStack(alignment: .center, spacing: 10) {
            Circle()
                .fill(Color.kept)
                .frame(width: 7, height: 7)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(L10n.text("diff.coreAddress"))
                        .font(.subheadline.weight(.medium))

                    Text(L10n.text("diff.coreReason"))
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(Color.kept)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.kept.opacity(0.12), in: Capsule(style: .continuous))
                }

                Text(analysis.coreDisplayAddress)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer(minLength: 8)

            Image(systemName: "lock.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.kept.opacity(0.85))
                .frame(width: 28, height: 28)
                .background(Color.kept.opacity(0.10), in: Circle())
        }
        .padding(.vertical, 9)
    }

    private func structuralRemovedRow(name: String, badge: String, value: String) -> some View {
        HStack(alignment: .center, spacing: 10) {
            Circle()
                .fill(Color.brand)
                .frame(width: 7, height: 7)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(name)
                        .font(.subheadline.monospaced())
                        .strikethrough(true, color: Color.brand)
                        .foregroundStyle(.secondary)

                    Text(badge)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(Color.brand)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.brand.opacity(0.12), in: Capsule(style: .continuous))
                }

                Text(value)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 8)

            Image(systemName: "scissors")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.brand)
                .frame(width: 28, height: 28)
                .background(Color.brand.opacity(0.12), in: Circle())
        }
        .padding(.vertical, 9)
    }

    private func revealsCard(groups: [RevealGroup]) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 16) {
                cardHeader(L10n.text("reveals.header"))

                ForEach(groups) { group in
                    if group.id != groups.first?.id {
                        Divider()
                    }
                    RevealGroupRow(group: group)
                }

                Text(L10n.text("reveals.footer"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var emptyCard: some View {
        Card {
            VStack(spacing: 16) {
                Image(systemName: "link.badge.plus")
                    .font(.system(size: 30, weight: .light))
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 64, height: 64)
                    .background(
                        LinearGradient(
                            colors: [
                                Color.accentColor.opacity(0.18),
                                Color.accentColor.opacity(0.04)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                    )

                VStack(spacing: 6) {
                    Text(L10n.text("empty.title"))
                        .font(.title3.weight(.semibold))

                    Text(L10n.text("empty.description"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button {
                    selectSample(LinkAnalyzer.sample)
                } label: {
                    Text(L10n.text("empty.action"))
                        .font(.headline)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 14)
                }
                .buttonStyle(GradientButtonStyle())
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28)
        }
    }

    private var safariExtensionCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: "safari")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 34, height: 34)
                        .background(
                            Color.accentColor.opacity(0.12),
                            in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                        )

                    Text(L10n.text("safari.card.title"))
                        .font(.headline)

                    Spacer()

                    #if os(macOS)
                    if let enabled = safariExtensionEnabled {
                        HStack(spacing: 5) {
                            Circle()
                                .fill(enabled ? Color.kept : Color.brand)
                                .frame(width: 6, height: 6)
                            Text(L10n.text(enabled ? "safari.mac.statusEnabled" : "safari.mac.statusDisabled"))
                        }
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(enabled ? Color.kept : Color.brand)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            (enabled ? Color.kept : Color.brand).opacity(0.12),
                            in: Capsule(style: .continuous)
                        )
                    }
                    #endif
                }

                Text(L10n.text("safari.card.body"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                #if os(macOS)
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.text("safari.mac.step1"))
                    Text(L10n.text("safari.mac.step2"))
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                #endif

                HStack(spacing: 10) {
                    Button {
                        showRules = true
                    } label: {
                        Text(L10n.text("safari.card.setup"))
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(GlassSecondaryButtonStyle())

                    Button {
                        PlatformSafari.openSafariExtensionSettings()
                    } label: {
                        #if os(iOS)
                        Text(L10n.text("safari.card.settings"))
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                        #else
                        Text(L10n.text("safari.mac.openButton"))
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                        #endif
                    }
                    .buttonStyle(GlassSecondaryButtonStyle())
                }
            }
        }
    }

    private func cardHeader(_ title: String, trailing: String? = nil) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.subheadline.weight(.semibold))

            Spacer()

            if let trailing {
                Text(trailing)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func summaryText(_ analysis: LinkAnalysis, presentation: AnalysisPresentation) -> String {
        if presentation.groups.isEmpty {
            if presentation.removedTotalCount > 0 {
                return L10n.format("summary.removedShort", presentation.removedTotalCount)
            }
            if analysis.params.contains(where: { $0.category == .tracking }) {
                return L10n.text("summary.allKeptBody")
            }
            return L10n.text("summary.noneBody")
        }
        let separator = L10n.text("summary.separator")
        let kinds = presentation.groups.map(\.kind.title).joined(separator: separator)
        return L10n.format("summary.kinds", kinds)
    }

    private func selectSample(_ url: String) {
        withAnimation(standardSpring) {
            input = url
            inputFocused = false
            diffFilter = .all
        }
    }

    @discardableResult
    private func refresh(_ text: String, force: Bool = false) -> LinkAnalysis? {
        if !force, let existing = analysis, existing.input == text {
            return existing
        }
        if !force {
            shortLinkTask?.cancel()
            shortLinkTask = nil
            expandingShortLink = false
            shortLinkError = nil
        }

        let newBatch = LinkAnalyzer.analyzeBatch(text)
        batchAnalysis = newBatch
        let newAnalysis = LinkAnalyzer.analyze(text)
        analysis = newAnalysis
        removed = newAnalysis?.defaultRemoved ?? []
        copied = false

        if !force {
            if let newBatch {
                if newBatch.totalRemovedCount > 0 && lastRecordedURL != newBatch.originalText {
                    lastRecordedURL = newBatch.originalText
                    for item in newBatch.items {
                        let a = item.analysis
                        let strippedCount = a.defaultRemoved.count
                            + (a.unwrappedFrom != nil ? 1 : 0)
                            + (a.strippedPathSegment != nil ? 1 : 0)
                        if strippedCount > 0 {
                            PrivacyStatsStore.shared.record(removedCount: strippedCount)
                        }
                    }
                }
            } else if let newAnalysis {
                let strippedCount = newAnalysis.defaultRemoved.count
                    + (newAnalysis.unwrappedFrom != nil ? 1 : 0)
                    + (newAnalysis.strippedPathSegment != nil ? 1 : 0)
                if strippedCount > 0 && lastRecordedURL != newAnalysis.original {
                    #if DEBUG
                    let demoLink = UserDefaults.standard.string(forKey: "demoLink")
                    let isDemo = demoLink != nil && demoLink == text
                    #else
                    let isDemo = false
                    #endif
                    if !isDemo {
                        lastRecordedURL = newAnalysis.original
                        PrivacyStatsStore.shared.record(removedCount: strippedCount)
                    }
                }
            }
        }

        return newAnalysis
    }

    private func expandShortLink(_ url: URL) {
        guard !expandingShortLink else { return }
        shortLinkTask?.cancel()
        shortLinkError = nil
        expandingShortLink = true
        let targetInput = input
        shortLinkTask = Task { @MainActor in
            defer {
                expandingShortLink = false
                shortLinkTask = nil
            }
            do {
                let expandedURL = try await ShortLinkExpander.expand(url)
                guard !Task.isCancelled, input == targetInput else { return }
                input = expandedURL.absoluteString
                showToast(L10n.text("shortLink.expandedToast"))
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled, input == targetInput else { return }
                shortLinkError = error.localizedDescription
            }
        }
    }

    private func toggle(_ id: Int) {
        withAnimation(snappySpring) {
            if removed.contains(id) {
                removed.remove(id)
            } else {
                removed.insert(id)
            }
            copied = false
            toggleCount += 1
        }
    }

    private func copy(_ string: String) {
        PlatformPasteboard.setString(string)
        copied = true
        copyCount += 1
        copyResetTask?.cancel()
        copyResetTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled else { return }
            copied = false
        }
    }

    private func showAutoCleanToast() {
        showToast(L10n.text("clipboard.autoCleaned"))
    }

    private func showToast(_ message: String) {
        toastMessage = message
        withAnimation(snappySpring) {
            autoCleanToast = true
        }
        toastResetTask?.cancel()
        toastResetTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.2))
            guard !Task.isCancelled else { return }
            withAnimation(snappySpring) {
                autoCleanToast = false
            }
        }
    }

    private func handleLaunchIfNeeded() {
        guard !didHandleLaunch else { return }
        didHandleLaunch = true
        applyDemoIfNeeded()
        checkOnboardingOnLaunch()
    }

    private func checkOnboardingOnLaunch() {
        #if DEBUG
        let defaults = UserDefaults.standard
        if defaults.bool(forKey: "showOnboarding") {
            showOnboarding = true
            return
        }
        let hasDebugOverride = defaults.string(forKey: "demoLink") != nil
            || defaults.string(forKey: "clipboardText") != nil
            || defaults.bool(forKey: "showRules")
            || defaults.bool(forKey: "showSettings")
            || defaults.bool(forKey: "showCustomRules")
            || defaults.bool(forKey: "showProPaywall")
            || defaults.bool(forKey: "showAppIcons")
        if hasDebugOverride {
            return
        }
        #endif
        let isRunningTests = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        if !didOnboard && !isRunningTests {
            showOnboarding = true
        }
    }

    private func applyDemoIfNeeded() {
        #if DEBUG
        let defaults = UserDefaults.standard
        if defaults.bool(forKey: "showSettings")
            || defaults.bool(forKey: "showCustomRules")
            || defaults.bool(forKey: "showAppIcons") {
            showSettings = true
        } else if defaults.bool(forKey: "showProPaywall") {
            showPaywall = true
        } else if defaults.bool(forKey: "showRules") {
            showRules = true
        }
        if let filter = defaults.string(forKey: "demoFilter"),
           let parsed = DiffFilter(rawValue: filter) {
            diffFilter = parsed
        }
        guard input.isEmpty,
              let demo = defaults.string(forKey: "demoLink"),
              !demo.isEmpty else { return }
        input = demo
        refresh(demo)
        #endif
    }

    private func handleDebugScroll(proxy: ScrollViewProxy) {
        #if DEBUG
        guard let target = UserDefaults.standard.string(forKey: "demoScrollTo"), !target.isEmpty else {
            return
        }
        let anchorID = target == "reveals" ? "revealsSection" : "diffSection"
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(250))
            withAnimation(.easeInOut(duration: 0.2)) {
                proxy.scrollTo(anchorID, anchor: .top)
            }
        }
        #endif
    }

    private func readClipboardIfNeeded() {
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }
        guard autoCleanClipboard else { return }
        guard !UserDefaults.standard.bool(forKey: "disableAutoPaste") else { return }
        guard !showOnboarding, !showSettings, !showRules, !showPaywall, !inputFocused else { return }
        guard UserDefaults.standard.string(forKey: "demoLink") == nil else { return }

        #if DEBUG
        if let injected = UserDefaults.standard.string(forKey: "clipboardText"), !injected.isEmpty {
            processClipboardText(injected, clipboardText: injected)
            return
        }
        #endif

        let changeCount = PlatformPasteboard.changeCount
        guard changeCount != lastPasteboardChangeCount else { return }
        lastPasteboardChangeCount = changeCount
        guard let text = PlatformPasteboard.string, !text.isEmpty else { return }
        processClipboardText(text, clipboardText: text)
    }

    private func processClipboardText(_ text: String, clipboardText: String) {
        guard let extracted = LinkAnalyzer.extractURL(from: text) else { return }
        input = extracted
        inputFocused = false
        guard let newAnalysis = refresh(extracted) else { return }
        let cleaned = newAnalysis.cleanedURL(removing: newAnalysis.defaultRemoved)
        if clipboardText != cleaned {
            copy(cleaned)
            showAutoCleanToast()
        }
    }
}

private struct Card<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Color.platformSecondaryGroupedBackground,
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.platformSeparator.opacity(0.45), lineWidth: 0.5)
            }
    }
}

private struct GlassCard<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    @ViewBuilder
    var body: some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            content
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        } else {
            Card { content }
        }
    }
}

private struct GradientButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.white)
            .background(
                LinearGradient(
                    colors: [Color.brand, Color.brandBright],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
            .shadow(color: Color.brand.opacity(0.18), radius: 8, y: 3)
    }
}

private struct GlassSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Group {
            if #available(iOS 26.0, macOS 26.0, *) {
                configuration.label
                    .foregroundStyle(.primary)
                    .glassEffect(
                        .regular.interactive(),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
            } else {
                configuration.label
                    .foregroundStyle(.primary)
                    .background(
                        Color.platformTertiaryFill,
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
            }
        }
        .scaleEffect(configuration.isPressed ? 0.97 : 1)
        .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}

private struct ShakeEffect: GeometryEffect {
    var amount: CGFloat = 6
    var shakesPerUnit: CGFloat = 3
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(
            CGAffineTransform(
                translationX: amount * sin(animatableData * .pi * shakesPerUnit),
                y: 0
            )
        )
    }
}

private struct RevealGroupRow: View {
    let group: RevealGroup
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: group.kind.symbol)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 30, height: 30)
                    .background(
                        Color.accentColor.opacity(colorScheme == .dark ? 0.22 : 0.12),
                        in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                    )

                Text(group.kind.title)
                    .font(.headline)

                Spacer()

                Text("\(group.items.count)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            Text(group.kind.explanation)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            ForEach(group.items) { item in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(item.name)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 72, alignment: .leading)

                    Text(item.value)
                        .font(.caption.monospaced())
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .textSelection(.enabled)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

private struct DiffParamRow: View {
    let param: LinkParam
    let isRemoved: Bool
    let onToggle: () -> Void

    private var badgeText: String {
        if let info = param.info {
            if param.category == .tracking && !isRemoved {
                return L10n.text("diff.manualKept")
            }
            return L10n.paramTitle(info)
        }
        if isRemoved {
            return L10n.text("diff.manualRemoved")
        }
        return L10n.text("diff.unknownKept")
    }

    private var badgeColor: Color {
        isRemoved ? .brand : .kept
    }

    private var formattedValue: String? {
        guard let rawValue = param.value, !rawValue.isEmpty else { return nil }
        if let kind = param.info?.kind {
            return LinkAnalyzer.displayValue(name: param.name, value: rawValue, kind: kind)
        }
        return rawValue
    }

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Circle()
                .fill(badgeColor)
                .frame(width: 7, height: 7)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(param.name)
                        .font(.subheadline.monospaced())
                        .strikethrough(isRemoved, color: Color.brand)
                        .foregroundStyle(isRemoved ? Color.secondary : Color.primary)
                        .lineLimit(1)

                    Text(badgeText)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(badgeColor)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(badgeColor.opacity(0.12), in: Capsule(style: .continuous))
                        .lineLimit(1)
                }

                if let value = formattedValue {
                    Text(value)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }

            Spacer(minLength: 8)

            Button(action: onToggle) {
                Image(systemName: isRemoved ? "arrow.uturn.backward" : "minus")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isRemoved ? Color.accentColor : Color.secondary)
                    .frame(width: 28, height: 28)
                    .background(
                        isRemoved
                            ? Color.accentColor.opacity(0.12)
                            : Color.platformTertiaryFill,
                        in: Circle()
                    )
                    .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                isRemoved
                    ? L10n.format("params.keep", param.name)
                    : L10n.format("params.remove", param.name)
            )
        }
        .padding(.vertical, 9)
    }
}

extension Color {
    static let brand = Color(red: 194.0 / 255.0, green: 65.0 / 255.0, blue: 12.0 / 255.0)
    static let brandBright = Color(red: 234.0 / 255.0, green: 88.0 / 255.0, blue: 12.0 / 255.0)
    static let kept = Color.adaptiveRGB(
        light: (21.0 / 255.0, 128.0 / 255.0, 61.0 / 255.0),
        dark: (52.0 / 255.0, 211.0 / 255.0, 153.0 / 255.0)
    )
}
