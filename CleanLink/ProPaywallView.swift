import StoreKit
import SwiftUI

struct ProPaywallView: View {
    var embedded: Bool = false

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif
    @State private var store = ProStore.shared
    @State private var selectedPlan: ProPlanKind = .lifetime
    @State private var showPrivacyPolicy = false
    #if os(iOS)
    @State private var showManageSubscriptions = false
    #else
    @Environment(\.openURL) private var openURL
    #endif

    private static let appleStandardEULAURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!

    init(embedded: Bool = false) {
        self.embedded = embedded
    }

    private var yearlyPriceText: String {
        store.products[ProStore.yearlyID]?.displayPrice ?? "$0.99"
    }

    private var lifetimePriceText: String {
        store.products[ProStore.lifetimeID]?.displayPrice ?? "$2.99"
    }

    private var welcomeLifetimePriceText: String {
        store.products[ProStore.welcomeLifetimeID]?.displayPrice ?? "$1.99"
    }

    private func selectedProductID(at now: Date) -> String {
        selectedPlan == .lifetime ? store.activeLifetimeProductID(at: now) : ProStore.yearlyID
    }

    private func selectedCTAText(at now: Date) -> String {
        switch selectedPlan {
        case .lifetime:
            let price = store.isWelcomeOfferActive(at: now) ? welcomeLifetimePriceText : lifetimePriceText
            return L10n.format("pro.cta.lifetime", price)
        case .yearly:
            return L10n.format("pro.cta.yearly", yearlyPriceText)
        }
    }

    private var isBusy: Bool {
        store.purchasingID != nil || store.restoring
    }

    var body: some View {
        if embedded {
            paywallContent
        } else {
            NavigationStack {
                paywallContent
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(L10n.text("pro.close")) {
                                dismiss()
                            }
                        }
                    }
            }
        }
    }

    private var paywallContent: some View {
        ZStack {
            PaywallAmbientBackground()

            #if os(iOS)
            if horizontalSizeClass == .regular {
                regularLayout
            } else {
                compactLayout
            }
            #else
            regularLayout
            #endif
        }
        .platformInlineTitle()
        .task {
            await store.loadProducts()
            await store.refreshEntitlements()
        }
        #if os(iOS)
        .manageSubscriptionsSheet(
            isPresented: $showManageSubscriptions,
            subscriptionGroupID: ProStore.subscriptionGroupID
        )
        #endif
        .alert(L10n.text("pro.thankTitle"), isPresented: $store.purchasedSuccessfully) {
            Button(L10n.text("pro.ok")) {
                if !embedded { dismiss() }
            }
        } message: {
            Text(L10n.text("pro.thankBody"))
        }
        .alert(
            store.hasActiveEntitlement ? L10n.text("pro.activeTitle") : L10n.text("pro.errorTitle"),
            isPresented: Binding(
                get: { store.statusMessage != nil },
                set: { if !$0 { store.statusMessage = nil } }
            )
        ) {
            Button(L10n.text("pro.ok")) {}
        } message: {
            Text(store.statusMessage ?? "")
        }
        .sheet(isPresented: $showPrivacyPolicy) {
            PrivacyPolicySheet()
                .platformSheetFrame(detentsLargeOnly: true, cornerRadius: 28)
        }
    }

    // MARK: - Layouts

    private var compactLayout: some View {
        ScrollView {
            VStack(spacing: 18) {
                heroHeader

                if store.isPro {
                    activeStatusCard
                }

                featuresCard

                if !store.isPro {
                    planAndCTASection
                }

                restoreSection
                legalLinksRow
                legalFooterText
            }
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
    }

    @ViewBuilder
    private var regularLayout: some View {
        #if os(iOS)
        if #available(iOS 27.1, *) {
            ArrangementView {
                leftPane
                    .splitArrangementLayoutRatio(0.46)
            } secondary: {
                rightPane
            }
            .arrangementViewStyle(.split.axes([.horizontal, .vertical]))
        } else {
            HStack(alignment: .top, spacing: 20) {
                leftPane
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                rightPane
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(.horizontal, 8)
        }
        #else
        HStack(alignment: .top, spacing: 20) {
            leftPane
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            rightPane
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.horizontal, 8)
        #endif
    }

    private var leftPane: some View {
        ScrollView {
            VStack(spacing: 18) {
                heroHeader
                featuresCard
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
    }

    private var rightPane: some View {
        ScrollView {
            VStack(spacing: 16) {
                if store.isPro {
                    activeStatusCard
                } else {
                    planAndCTASection
                }

                restoreSection
                legalLinksRow
                legalFooterText
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
    }

    private var legalLinksRow: some View {
        HStack(spacing: 12) {
            Button {
                showPrivacyPolicy = true
            } label: {
                Text(L10n.text("legal.privacyPolicy"))
            }
            .buttonStyle(.plain)

            Text("·")
                .foregroundStyle(.tertiary)

            Link(L10n.text("legal.termsOfUse"), destination: Self.appleStandardEULAURL)
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(Color.brand)
    }

    private var legalFooterText: some View {
        Text(L10n.text("pro.legalFooter"))
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 8)
            .padding(.top, 2)
    }

    // MARK: - Sections

    private var heroHeader: some View {
        VStack(spacing: 12) {
            ZStack(alignment: .topTrailing) {
                heroIcon
                    .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .shadow(color: Color.brand.opacity(0.22), radius: 12, y: 5)

                Text(L10n.text("pro.badge"))
                    .font(.caption2.weight(.heavy))
                    .tracking(0.6)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(
                        LinearGradient(
                            colors: [Color.brand, Color.brandBright],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: Capsule()
                    )
                    .overlay {
                        Capsule()
                            .strokeBorder(Color.platformBackground, lineWidth: 1.5)
                    }
                    .offset(x: 10, y: -6)
            }
            .padding(.top, 4)

            VStack(spacing: 6) {
                Text(L10n.text("pro.title"))
                    .font(.title2.weight(.bold))
                    .multilineTextAlignment(.center)

                Text(L10n.text("pro.subtitle"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 2)
    }

    private var heroIcon: some View {
        Image("IconPreview-Classic")
            .resizable()
            .scaledToFill()
    }

    private var activeStatusCard: some View {
        PaywallGlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.title2)
                        .foregroundStyle(Color.kept)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.text("pro.activeTitle"))
                            .font(.headline)

                        Text(
                            store.activePlan == .yearly
                                ? L10n.text("pro.activeYearly")
                                : L10n.text("pro.activeLifetime")
                        )
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    }
                }

                if store.activePlan == .yearly {
                    Button {
                        #if os(iOS)
                        showManageSubscriptions = true
                        #else
                        if let url = URL(string: "https://apps.apple.com/account/subscriptions") {
                            openURL(url)
                        }
                        #endif
                    } label: {
                        Label(L10n.text("pro.manageSubscription"), systemImage: "creditcard")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.bordered)
                    .tint(Color.brand)
                }
            }
        }
    }

    private var featuresCard: some View {
        PaywallGlassCard {
            VStack(alignment: .leading, spacing: 12) {
                featureRow(
                    icon: "square.grid.2x2.fill",
                    tint: Color.brand,
                    title: L10n.text("pro.feature.icons.title"),
                    detail: L10n.text("pro.feature.icons.body")
                )
                Divider()
                featureRow(
                    icon: "slider.horizontal.3",
                    tint: Color.brandBright,
                    title: L10n.text("pro.feature.rules.title"),
                    detail: L10n.text("pro.feature.rules.body")
                )
                Divider()
                featureRow(
                    icon: "safari",
                    tint: Color.kept,
                    title: L10n.text("pro.feature.safari.title"),
                    detail: L10n.text("pro.feature.safari.body")
                )
                Divider()
                featureRow(
                    icon: "chart.bar.fill",
                    tint: Color.kept,
                    title: L10n.text("pro.feature.stats.title"),
                    detail: L10n.text("pro.feature.stats.body")
                )
            }
        }
    }

    private func featureRow(icon: String, tint: Color, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 32, height: 32)
                .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))

                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder
    private var planAndCTASection: some View {
        if store.isWelcomeOfferActive() {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                planAndCTABody(at: context.date)
            }
        } else {
            planAndCTABody(at: Date())
        }
    }

    private func planAndCTABody(at now: Date) -> some View {
        let isWelcome = store.isWelcomeOfferActive(at: now)
        let remaining = store.welcomeOfferRemaining(at: now)
        return VStack(spacing: 14) {
            if isWelcome {
                welcomeOfferBanner(remaining: remaining)
            }

            planSelectionSection(isWelcome: isWelcome)
            ctaSection(at: now)
        }
    }

    private func welcomeOfferBanner(remaining: TimeInterval) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "clock.badge.checkmark.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.brand)

            Text(L10n.text("pro.welcome.bannerTitle"))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.primary)

            Spacer(minLength: 6)

            Text(L10n.format("pro.welcome.countdown", ProStore.formatCountdown(remaining)))
                .font(.caption.monospacedDigit().weight(.bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(
                    LinearGradient(
                        colors: [Color.brand, Color.brandBright],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    in: Capsule(style: .continuous)
                )
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            Color.brand.opacity(0.10),
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.brand.opacity(0.32), lineWidth: 1)
        }
    }

    private func planSelectionSection(isWelcome: Bool) -> some View {
        VStack(spacing: 10) {
            planCard(
                kind: .lifetime,
                title: L10n.text("pro.plan.lifetime.title"),
                badge: isWelcome ? L10n.text("pro.welcome.badge") : L10n.text("pro.plan.lifetime.badge"),
                detail: isWelcome ? L10n.text("pro.welcome.detail") : L10n.text("pro.plan.lifetime.detail"),
                price: isWelcome ? welcomeLifetimePriceText : lifetimePriceText,
                originalPrice: isWelcome ? lifetimePriceText : nil,
                period: nil
            )

            planCard(
                kind: .yearly,
                title: L10n.text("pro.plan.yearly.title"),
                badge: nil,
                detail: L10n.text("pro.plan.yearly.detail"),
                price: yearlyPriceText,
                originalPrice: nil,
                period: L10n.text("pro.plan.yearly.period")
            )
        }
    }

    private func planCard(
        kind: ProPlanKind,
        title: String,
        badge: String?,
        detail: String,
        price: String,
        originalPrice: String?,
        period: String?
    ) -> some View {
        let isSelected = selectedPlan == kind
        return Button {
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                selectedPlan = kind
            }
        } label: {
            PaywallSelectableCard(isSelected: isSelected) {
                HStack(alignment: .center, spacing: 12) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(isSelected ? Color.brand : Color.secondary.opacity(0.45))

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(title)
                                .font(.headline)
                                .foregroundStyle(.primary)

                            if let badge {
                                Text(badge)
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(
                                        LinearGradient(
                                            colors: [Color.brand, Color.brandBright],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        ),
                                        in: Capsule()
                                    )
                            }
                        }

                        Text(detail)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 8)

                    VStack(alignment: .trailing, spacing: 2) {
                        if let originalPrice {
                            Text(originalPrice)
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                                .strikethrough(true, color: .secondary)
                        }

                        Text(price)
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(.primary)

                        if let period {
                            Text(period)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    private func ctaSection(at now: Date) -> some View {
        let targetID = selectedProductID(at: now)
        return Button {
            Task { await store.purchase(targetID) }
        } label: {
            Group {
                if store.purchasingID == targetID {
                    ProgressView()
                        .tint(.white)
                } else {
                    Text(selectedCTAText(at: now))
                        .font(.headline)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
        }
        .buttonStyle(PaywallPrimaryButtonStyle(reduceMotion: reduceMotion))
        .disabled(isBusy)
    }

    private var restoreSection: some View {
        Button {
            Task { await store.restorePurchases() }
        } label: {
            HStack(spacing: 6) {
                if store.restoring {
                    ProgressView()
                        .controlSize(.small)
                }
                Text(L10n.text("pro.restore"))
                    .font(.subheadline.weight(.medium))
            }
            .foregroundStyle(Color.brand)
            .padding(.vertical, 6)
        }
        .disabled(isBusy)
    }
}

// MARK: - Ambient Background & Glass Styling

private struct PaywallAmbientBackground: View {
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
                center: UnitPoint(x: 0.25, y: 0.10),
                startRadius: 20,
                endRadius: 360
            )

            RadialGradient(
                colors: [
                    Color.kept.opacity(isDark ? 0.10 : 0.06),
                    .clear
                ],
                center: UnitPoint(x: 0.85, y: 0.55),
                startRadius: 10,
                endRadius: 280
            )
        }
        .ignoresSafeArea()
    }
}

private struct PaywallGlassCard<Content: View>: View {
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
}

private struct PaywallSelectableCard<Content: View>: View {
    let isSelected: Bool
    private let content: Content

    init(isSelected: Bool, @ViewBuilder content: () -> Content) {
        self.isSelected = isSelected
        self.content = content()
    }

    @ViewBuilder
    var body: some View {
        if #available(iOS 26.0, macOS 26.0, *) {
            content
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    isSelected ? Color.brand.opacity(0.06) : Color.clear,
                    in: RoundedRectangle(cornerRadius: 20, style: .continuous)
                )
                .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(
                            isSelected ? Color.brand : Color.platformSeparator.opacity(0.35),
                            lineWidth: isSelected ? 2 : 0.5
                        )
                }
        } else {
            content
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    Color.platformSecondaryGroupedBackground,
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(isSelected ? Color.brand.opacity(0.05) : Color.clear)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(
                            isSelected ? Color.brand : Color.platformSeparator.opacity(0.45),
                            lineWidth: isSelected ? 2 : 0.5
                        )
                }
        }
    }
}

private struct PaywallPrimaryButtonStyle: ButtonStyle {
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
            .shadow(color: Color.brand.opacity(0.24), radius: 10, y: 4)
    }
}
