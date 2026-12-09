import SwiftUI

/// Five-page interactive walkthrough introducing CleanLink's core cleaning capabilities.
struct OnboardingView: View {
    let onFinish: () -> Void

    @State private var page = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif

    private let count = 5

    var body: some View {
        ZStack {
            AmbientBackground()

            #if os(iOS)
            if horizontalSizeClass == .regular {
                wideContent
            } else {
                compactContent
            }
            #else
            wideContent
            #endif
        }
        #if DEBUG
        .onAppear {
            let requested = UserDefaults.standard.integer(forKey: "demoOnboardingPage")
            page = min(max(0, requested), count - 1)
        }
        #endif
    }

    #if os(iOS)
    private var compactContent: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                skipButton
            }
            .padding(.horizontal, 20)
            .frame(height: 44)

            TabView(selection: $page) {
                ForEach(0..<count, id: \.self) { index in
                    let item = pageTitlesAndBodies[index]
                    OnboardingPage(title: item.title, text: item.body) {
                        pageArt(for: index)
                    }
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            pageIndicator
                .padding(.bottom, 18)

            ctaButton
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
        }
    }
    #endif

    @ViewBuilder
    private var wideContent: some View {
        #if os(iOS)
        if #available(iOS 27.1, *) {
            ArrangementView {
                wideLeftPane
                    .splitArrangementLayoutRatio(0.5)
            } secondary: {
                wideRightPane
            }
            .arrangementViewStyle(.split.axes([.horizontal, .vertical]))
        } else {
            HStack(spacing: 0) {
                wideLeftPane
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                wideRightPane
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        #else
        HStack(spacing: 0) {
            wideLeftPane
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            wideRightPane
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        #endif
    }

    private var wideLeftPane: some View {
        GeometryReader { geometry in
            let targetWidth = min(320, max(240, geometry.size.width - 32))
            let scale = targetWidth / 280.0

            #if os(iOS)
            TabView(selection: $page) {
                ForEach(0..<count, id: \.self) { index in
                    pageArt(for: index)
                        .scaleEffect(scale)
                        .frame(width: 280 * scale, height: 220 * scale)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            #else
            pageArt(for: page)
                .scaleEffect(scale)
                .frame(width: 280 * scale, height: 220 * scale)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .id(page)
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.96)))
                .animation(reduceMotion ? nil : .snappy(duration: 0.28), value: page)
            #endif
        }
    }

    private var wideRightPane: some View {
        let current = pageTitlesAndBodies[min(max(0, page), count - 1)]

        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Spacer()
                skipButton
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .frame(height: 52)

            GeometryReader { geometry in
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Text(current.title)
                            .font(.title.weight(.bold))
                            .fixedSize(horizontal: false, vertical: true)

                        Text(current.body)
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: 460, alignment: .leading)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 16)
                    .frame(maxWidth: .infinity, minHeight: geometry.size.height, alignment: .leading)
                    .id(page)
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 6)))
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .animation(reduceMotion ? nil : .snappy(duration: 0.26), value: page)

            VStack(alignment: .leading, spacing: 18) {
                #if os(macOS)
                HStack(spacing: 10) {
                    macStepButton(systemImage: "chevron.left", disabled: page == 0) {
                        setPage(page - 1)
                    }
                    .keyboardShortcut(.leftArrow, modifiers: [])

                    pageIndicator

                    macStepButton(systemImage: "chevron.right", disabled: page >= count - 1) {
                        setPage(page + 1)
                    }
                    .keyboardShortcut(.rightArrow, modifiers: [])
                }
                #else
                pageIndicator
                #endif
                ctaButton
            }
            .frame(maxWidth: 460, alignment: .leading)
            .padding(.horizontal, 28)
            .padding(.bottom, 24)
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var skipButton: some View {
        Button(L10n.text("onboarding.skip"), action: onFinish)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.primary)
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .modifier(LiquidGlassPillModifier(interactive: true))
            .opacity(page < count - 1 ? 1 : 0)
            .disabled(page == count - 1)
            .accessibilityHidden(page == count - 1)
            .animation(reduceMotion ? nil : .snappy(duration: 0.22), value: page)
    }

    private var pageIndicator: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(index == page ? Color.brand : Color.secondary.opacity(0.35))
                    .frame(width: index == page ? 20 : 7, height: 7)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .modifier(LiquidGlassPillModifier(interactive: false))
        .animation(reduceMotion ? nil : .snappy(duration: 0.26), value: page)
        .accessibilityHidden(true)
    }

    private var ctaButton: some View {
        Button(action: advanceOrFinish) {
            Text(page < count - 1 ? L10n.text("onboarding.continue") : L10n.text("onboarding.start"))
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
        }
        .buttonStyle(OnboardingCTAStyle(reduceMotion: reduceMotion))
    }

    private var pageTitlesAndBodies: [(title: String, body: String)] {
        [
            (L10n.text("onboarding.page1.title"), L10n.text("onboarding.page1.body")),
            (L10n.text("onboarding.page2.title"), L10n.text("onboarding.page2.body")),
            (L10n.text("onboarding.page3.title"), L10n.text("onboarding.page3.body")),
            (L10n.text("onboarding.page4.title"), L10n.text("onboarding.page4.body")),
            (L10n.text("onboarding.page5.title"), L10n.text("onboarding.page5.body"))
        ]
    }

    @ViewBuilder
    private func pageArt(for index: Int) -> some View {
        switch index {
        case 0: ExtractTrimArt(active: page == 0)
        case 1: DiffGlanceArt(active: page == 1)
        case 2: DeepCleanArt(active: page == 2)
        case 3: ClipboardAutoArt(active: page == 3)
        default: SafariExtensionArt(active: page == 4)
        }
    }

    #if os(macOS)
    private func macStepButton(systemImage: String, disabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
                .frame(width: 28, height: 28)
                .modifier(LiquidGlassPillModifier(interactive: true))
        }
        .buttonStyle(.plain)
        .opacity(disabled ? 0.35 : 1)
        .disabled(disabled)
    }
    #endif

    private func setPage(_ target: Int) {
        let clamped = min(max(0, target), count - 1)
        guard clamped != page else { return }
        if reduceMotion {
            page = clamped
        } else {
            withAnimation(.snappy(duration: 0.3)) {
                page = clamped
            }
        }
    }

    private func advanceOrFinish() {
        guard page < count - 1 else {
            onFinish()
            return
        }
        setPage(page + 1)
    }
}

// MARK: - Ambient Background & Glass Chrome

private struct AmbientBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let isDark = colorScheme == .dark
        ZStack {
            Color.platformGroupedBackground

            RadialGradient(
                colors: [
                    Color.brandBright.opacity(isDark ? 0.16 : 0.10),
                    Color.brand.opacity(isDark ? 0.06 : 0.03),
                    .clear
                ],
                center: UnitPoint(x: 0.2, y: 0.14),
                startRadius: 20,
                endRadius: 360
            )

            RadialGradient(
                colors: [
                    Color.kept.opacity(isDark ? 0.11 : 0.07),
                    .clear
                ],
                center: UnitPoint(x: 0.85, y: 0.62),
                startRadius: 10,
                endRadius: 300
            )
        }
        .ignoresSafeArea()
    }
}

private struct LiquidGlassPillModifier: ViewModifier {
    let interactive: Bool

    func body(content: Content) -> some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            content
                .glassEffect(interactive ? .regular.interactive() : .regular, in: Capsule())
        } else {
            content
                .background(.ultraThinMaterial, in: Capsule())
                .overlay {
                    Capsule()
                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
                }
        }
    }
}

private struct OnboardingCTAStyle: ButtonStyle {
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.white)
            .background(
                LinearGradient(
                    colors: [Color.brand, Color.brandBright],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .scaleEffect(!reduceMotion && configuration.isPressed ? 0.97 : 1)
            .animation(reduceMotion ? nil : .snappy(duration: 0.18), value: configuration.isPressed)
            .shadow(color: Color.brand.opacity(0.22), radius: 10, y: 4)
    }
}

// MARK: - Page Layout

private struct OnboardingPage<Art: View>: View {
    let title: String
    let text: String
    @ViewBuilder let art: Art

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 28) {
                    art.frame(width: 280, height: 220)

                    VStack(spacing: 12) {
                        Text(title)
                            .font(.title2.weight(.bold))
                            .fixedSize(horizontal: false, vertical: true)

                        Text(text)
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 480)
                    .padding(.horizontal, 32)
                }
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity)
                .frame(minHeight: geometry.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }
}

// MARK: - Shared Art Primitives

/// The 280×220 Liquid Glass container shared by all five walkthrough illustrations.
private struct ArtCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
        Group {
            if #available(iOS 26.0, macOS 26.0, *) {
                content
                    .padding(14)
                    .frame(width: 280, height: 220)
                    .glassEffect(.regular, in: shape)
            } else {
                content
                    .padding(14)
                    .frame(width: 280, height: 220)
                    .background(.ultraThinMaterial, in: shape)
                    .overlay {
                        shape.strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
                    }
            }
        }
        .shadow(color: .black.opacity(0.06), radius: 14, y: 6)
    }
}

private struct ArtInnerBox<Content: View>: View {
    var cornerRadius: CGFloat = 14
    @ViewBuilder let content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .background(Color.platformSecondaryGroupedBackground.opacity(0.92), in: shape)
            .overlay {
                shape.strokeBorder(Color.platformSeparator.opacity(0.35), lineWidth: 0.5)
            }
    }
}

// MARK: - Page 1: Extract & Trim URL

/// Noisy tracking share link trimming down to a clean emerald URL.
private struct ExtractTrimArt: View {
    let active: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var trimmed = false
    @State private var resultShown = false

    var body: some View {
        ArtCard {
            VStack(spacing: 12) {
                ArtInnerBox {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Image(systemName: "link")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(Color.brand)
                            Text("b23.tv / bilibili.com")
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(.secondary)
                            Spacer()
                            Image(systemName: "scissors")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(trimmed ? Color.brand : .secondary)
                        }

                        Text(noisyURLAttributed)
                            .font(.system(size: 11, weight: .regular, design: .monospaced))
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(11)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                Image(systemName: "arrow.down")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 26, height: 26)
                    .background(
                        LinearGradient(
                            colors: [Color.brand, Color.brandBright],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: Circle()
                    )
                    .scaleEffect(trimmed ? 1 : 0.85)
                    .opacity(trimmed ? 1 : 0.5)

                ArtInnerBox {
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Color.kept)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("bilibili.com/video/BV1xx")
                                .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(Color.kept)
                                .lineLimit(1)

                            Text("-68%")
                                .font(.caption2.weight(.semibold).monospacedDigit())
                                .foregroundStyle(Color.brand)
                        }

                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 11)
                }
                .opacity(resultShown ? 1 : 0)
                .offset(y: resultShown ? 0 : 10)
            }
            .frame(maxHeight: .infinity, alignment: .center)
        }
        .onChange(of: active, initial: true) { _, on in
            if reduceMotion {
                trimmed = true
                resultShown = true
                return
            }
            trimmed = false
            resultShown = false
            guard on else { return }
            withAnimation(.easeOut(duration: 0.35).delay(0.22)) {
                trimmed = true
            }
            withAnimation(.spring(response: 0.48, dampingFraction: 0.84).delay(0.45)) {
                resultShown = true
            }
        }
    }

    private var noisyURLAttributed: AttributedString {
        var result = AttributedString()

        var clean = AttributedString("https://bilibili.com/video/BV1xx")
        clean.foregroundColor = trimmed ? Color.kept : Color.primary
        result.append(clean)

        var tracker = AttributedString("?spm_id_from=333&vd_source=9a8f")
        tracker.foregroundColor = trimmed ? Color.brand : Color.secondary
        if trimmed {
            tracker.strikethroughStyle = .single
        }
        result.append(tracker)
        return result
    }
}

// MARK: - Page 2: Kept vs. Removed Diff

/// Two-tone ratio bar plus emerald kept chips vs. orange strikethrough trackers.
private struct DiffGlanceArt: View {
    let active: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var barProgress: CGFloat = 0
    @State private var rowsShown = 0

    private struct DiffDemoItem {
        let key: String
        let kept: Bool
        let symbol: String
    }

    private static let items: [DiffDemoItem] = [
        DiffDemoItem(key: "p=1", kept: true, symbol: "lock.fill"),
        DiffDemoItem(key: "xsec_token", kept: true, symbol: "checkmark.circle.fill"),
        DiffDemoItem(key: "spm_id_from", kept: false, symbol: "scissors"),
        DiffDemoItem(key: "utm_source", kept: false, symbol: "scissors")
    ]

    var body: some View {
        ArtCard {
            VStack(spacing: 12) {
                VStack(spacing: 7) {
                    GeometryReader { geo in
                        let gap: CGFloat = 3
                        let usable = max(0, geo.size.width - gap)
                        let removedW = usable * 0.56 * barProgress
                        let keptW = usable * 0.44 * barProgress

                        HStack(spacing: gap) {
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [Color.brand, Color.brandBright],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: max(0, removedW))

                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color.kept.opacity(0.88))
                                .frame(width: max(0, keptW))

                            Spacer(minLength: 0)
                        }
                    }
                    .frame(height: 8)

                    HStack {
                        legendItem(color: .brand, label: L10n.text("diff.legendRemoved"))
                        Spacer()
                        legendItem(color: .kept, label: L10n.text("diff.legendKept"))
                    }
                }
                .padding(.horizontal, 4)

                ArtInnerBox {
                    VStack(spacing: 0) {
                        ForEach(Array(Self.items.enumerated()), id: \.offset) { index, item in
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(item.kept ? Color.kept : Color.brand)
                                    .frame(width: 6, height: 6)

                                Text(item.key)
                                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                                    .strikethrough(!item.kept, color: Color.brand)
                                    .foregroundStyle(item.kept ? Color.kept : Color.secondary)
                                    .lineLimit(1)

                                Spacer()

                                Image(systemName: item.symbol)
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(item.kept ? Color.kept : Color.brand)
                                    .frame(width: 22, height: 22)
                                    .background(
                                        (item.kept ? Color.kept : Color.brand).opacity(0.12),
                                        in: Circle()
                                    )
                            }
                            .padding(.horizontal, 12)
                            .frame(height: 35)
                            .overlay(alignment: .bottom) {
                                if index < Self.items.count - 1 {
                                    Divider().padding(.leading, 12)
                                }
                            }
                            .opacity(index < rowsShown ? 1 : 0)
                            .offset(y: index < rowsShown ? 0 : 6)
                        }
                    }
                }
            }
            .frame(maxHeight: .infinity, alignment: .center)
        }
        .onChange(of: active, initial: true) { _, on in
            if reduceMotion {
                barProgress = 1
                rowsShown = Self.items.count
                return
            }
            barProgress = 0
            rowsShown = 0
            guard on else { return }
            withAnimation(.easeOut(duration: 0.55).delay(0.12)) {
                barProgress = 1
            }
            for index in Self.items.indices {
                withAnimation(.easeOut(duration: 0.3).delay(0.18 + Double(index) * 0.11)) {
                    rowsShown = index + 1
                }
            }
        }
    }

    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text(label)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}

// MARK: - Page 3: Redirect Unwrap, Hash Route & Path Stripping

/// Three structural cleaners: Zhihu redirect unwrapping, #/song hash routes, and Amazon /ref= stripping.
private struct DeepCleanArt: View {
    let active: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var cleanedSteps = 0

    private struct RuleDemo {
        let symbol: String
        let noisyPrefix: String
        let cleanPart: String
        let noisySuffix: String
    }

    private static let demos: [RuleDemo] = [
        RuleDemo(
            symbol: "arrow.uturn.right",
            noisyPrefix: "link.zhihu.com/?target=",
            cleanPart: "zhihu.com/question/42",
            noisySuffix: ""
        ),
        RuleDemo(
            symbol: "number",
            noisyPrefix: "",
            cleanPart: "#/song?id=186016",
            noisySuffix: "&uct=a91c"
        ),
        RuleDemo(
            symbol: "scissors",
            noisyPrefix: "",
            cleanPart: "/dp/B09V3KXJPB",
            noisySuffix: "/ref=sr_1_1"
        )
    ]

    var body: some View {
        ArtCard {
            ArtInnerBox {
                VStack(spacing: 0) {
                    ForEach(Array(Self.demos.enumerated()), id: \.offset) { index, demo in
                        let isCleaned = index < cleanedSteps
                        HStack(spacing: 10) {
                            Image(systemName: demo.symbol)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(isCleaned ? Color.kept : Color.brand)
                                .frame(width: 28, height: 28)
                                .background(
                                    (isCleaned ? Color.kept : Color.brand).opacity(0.12),
                                    in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                                )

                            Text(attributedLine(demo, cleaned: isCleaned))
                                .font(.system(size: 11, weight: .medium, design: .monospaced))
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)

                            Spacer(minLength: 0)

                            Image(systemName: isCleaned ? "checkmark.circle.fill" : "circle.dotted")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(isCleaned ? Color.kept : .secondary)
                        }
                        .padding(.horizontal, 12)
                        .frame(maxHeight: .infinity)
                        .overlay(alignment: .bottom) {
                            if index < Self.demos.count - 1 {
                                Divider().padding(.leading, 50)
                            }
                        }
                    }
                }
            }
        }
        .onChange(of: active, initial: true) { _, on in
            if reduceMotion {
                cleanedSteps = Self.demos.count
                return
            }
            cleanedSteps = 0
            guard on else { return }
            for index in Self.demos.indices {
                withAnimation(.spring(response: 0.42, dampingFraction: 0.85).delay(0.2 + Double(index) * 0.2)) {
                    cleanedSteps = index + 1
                }
            }
        }
    }

    private func attributedLine(_ demo: RuleDemo, cleaned: Bool) -> AttributedString {
        var result = AttributedString()
        if !demo.noisyPrefix.isEmpty {
            var prefix = AttributedString(demo.noisyPrefix)
            prefix.foregroundColor = cleaned ? Color.brand : Color.secondary
            if cleaned {
                prefix.strikethroughStyle = .single
            }
            result.append(prefix)
        }

        var clean = AttributedString(demo.cleanPart)
        clean.foregroundColor = cleaned ? Color.kept : Color.primary
        result.append(clean)

        if !demo.noisySuffix.isEmpty {
            var suffix = AttributedString(demo.noisySuffix)
            suffix.foregroundColor = cleaned ? Color.brand : Color.secondary
            if cleaned {
                suffix.strikethroughStyle = .single
            }
            result.append(suffix)
        }
        return result
    }
}

// MARK: - Page 4: Optional Auto-Clipboard Cleaning

/// Clipboard pill -> CleanLink glass badge -> emerald checkmark confirmation.
private struct ClipboardAutoArt: View {
    let active: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = 0

    var body: some View {
        ArtCard {
            VStack(spacing: 14) {
                HStack(spacing: 8) {
                    Image(systemName: "doc.on.clipboard.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.brand)

                    Text("...?utm_medium=social")
                        .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    Capsule()
                        .fill(Color.kept.opacity(0.9))
                        .frame(width: 28, height: 17)
                        .overlay(alignment: .trailing) {
                            Circle()
                                .fill(.white)
                                .frame(width: 13, height: 13)
                                .padding(2)
                        }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(Color.platformSecondaryGroupedBackground.opacity(0.95), in: Capsule())
                .overlay {
                    Capsule().strokeBorder(Color.platformSeparator.opacity(0.35), lineWidth: 0.5)
                }
                .opacity(stage >= 1 ? 1 : 0.45)

                Image(systemName: "sparkles")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(
                        LinearGradient(
                            colors: [Color.brand, Color.brandBright],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
                    .shadow(color: Color.brand.opacity(stage >= 2 ? 0.28 : 0.08), radius: 10, y: 4)
                    .scaleEffect(stage >= 2 ? 1.0 : 0.86)

                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)

                    Text(L10n.text("clipboard.autoCleaned"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color.kept, in: Capsule())
                .shadow(color: Color.kept.opacity(0.28), radius: 8, y: 4)
                .opacity(stage >= 3 ? 1 : 0)
                .scaleEffect(stage >= 3 ? 1 : 0.9)
                .offset(y: stage >= 3 ? 0 : 8)
            }
            .frame(maxHeight: .infinity, alignment: .center)
        }
        .onChange(of: active, initial: true) { _, on in
            if reduceMotion {
                stage = 3
                return
            }
            stage = 0
            guard on else { return }
            withAnimation(.easeOut(duration: 0.3).delay(0.15)) { stage = 1 }
            withAnimation(.spring(response: 0.42, dampingFraction: 0.78).delay(0.38)) { stage = 2 }
            withAnimation(.spring(response: 0.46, dampingFraction: 0.82).delay(0.64)) { stage = 3 }
        }
    }
}

// MARK: - Page 5: Safari Web Extension

/// Stylized Safari view with pre-request stripping and CleanLink toolbar badge.
private struct SafariExtensionArt: View {
    let active: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shielded = false

    var body: some View {
        ArtCard {
            VStack(spacing: 12) {
                ArtInnerBox(cornerRadius: 16) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: shielded ? "checkmark.shield.fill" : "safari")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(shielded ? Color.kept : Color.brand)

                            Text("example.com/article")
                                .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(shielded ? Color.kept : .primary)
                                .lineLimit(1)

                            Spacer()
                        }

                        HStack(spacing: 6) {
                            tokenPill("fbclid=IwAR...", removed: true)
                            tokenPill("id=42", removed: false)
                            Spacer(minLength: 0)
                        }

                        VStack(alignment: .leading, spacing: 5) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color.platformTertiaryFill)
                                .frame(height: 7)
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color.platformTertiaryFill)
                                .frame(width: 155, height: 7)
                        }
                    }
                    .padding(12)
                }

                HStack(spacing: 10) {
                    Image(systemName: "puzzlepiece.extension.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(
                            LinearGradient(
                                colors: [Color.brand, Color.brandBright],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            in: Circle()
                        )
                        .scaleEffect(shielded ? 1.06 : 0.9)
                        .shadow(color: Color.brand.opacity(shielded ? 0.35 : 0), radius: 6, y: 2)

                    HStack(spacing: 5) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(Color.kept)
                        Text("example.com")
                            .font(.caption.weight(.medium))
                            .lineLimit(1)
                    }

                    Spacer()

                    Image(systemName: "arrow.clockwise")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(Color.platformSecondaryGroupedBackground.opacity(0.95), in: Capsule())
                .overlay {
                    Capsule().strokeBorder(Color.platformSeparator.opacity(0.4), lineWidth: 0.5)
                }
                .offset(y: shielded ? 0 : 6)
                .opacity(shielded ? 1 : 0.65)
            }
            .frame(maxHeight: .infinity, alignment: .center)
        }
        .onChange(of: active, initial: true) { _, on in
            if reduceMotion {
                shielded = true
                return
            }
            shielded = false
            guard on else { return }
            withAnimation(.spring(response: 0.48, dampingFraction: 0.82).delay(0.28)) {
                shielded = true
            }
        }
    }

    private func tokenPill(_ text: String, removed: Bool) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .medium, design: .monospaced))
            .strikethrough(removed && shielded, color: Color.brand)
            .foregroundStyle(removed ? Color.brand : Color.kept)
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(
                (removed ? Color.brand : Color.kept).opacity(0.12),
                in: Capsule()
            )
            .lineLimit(1)
    }
}
