#if os(macOS)
import AppKit
import SwiftUI

struct MenuBarView: View {
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openURL) private var openURL
    @AppStorage("preserveTitleOnClean") private var preserveTitleOnClean = false

    @State private var status: MenuBarClipboardStatus = .empty
    @State private var lastCleanedInput: String?

    init() {}

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            headerSection

            cleanNowButton

            statusCard

            Divider()

            Toggle(isOn: $preserveTitleOnClean) {
                Text(L10n.text("menubar.preserveTitle"))
                    .font(.subheadline)
            }
            .toggleStyle(.switch)
            .controlSize(.small)

            Divider()

            footerActions
        }
        .padding(14)
        .frame(width: 320)
        .onAppear {
            refreshPreviewFromPasteboard()
        }
        .onChange(of: preserveTitleOnClean) { _, _ in
            if case .preview = status {
                refreshPreviewFromPasteboard()
            }
        }
    }

    private var headerSection: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.brand, Color.brandBright],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 30, height: 30)

                Image(systemName: "link")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text(L10n.text("menubar.title"))
                    .font(.headline)

                Text(
                    L10n.format(
                        "menubar.statsSummary",
                        PrivacyStatsStore.shared.totalLinksCleaned,
                        PrivacyStatsStore.shared.totalParamsRemoved
                    )
                )
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }

            Spacer(minLength: 4)

            Button {
                refreshPreviewFromPasteboard()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 24, height: 24)
                    .background(Color.platformTertiaryFill, in: Circle())
            }
            .buttonStyle(.plain)
        }
    }

    private var cleanNowButton: some View {
        Button {
            cleanClipboardNow()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .font(.subheadline.weight(.semibold))

                Text(L10n.text("menubar.cleanNow"))
                    .font(.subheadline.weight(.semibold))

                Spacer()

                Text(L10n.text("menubar.shortcutHint"))
                    .font(.caption2.monospaced().weight(.semibold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.white.opacity(0.22), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(
                LinearGradient(
                    colors: [Color.brand, Color.brandBright],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 11, style: .continuous)
            )
            .shadow(color: Color.brand.opacity(0.18), radius: 6, y: 2)
        }
        .buttonStyle(.plain)
        .keyboardShortcut("k", modifiers: [.command, .shift])
    }

    @ViewBuilder
    private var statusCard: some View {
        switch status {
        case .preview(let summary):
            summaryCardView(summary, isCleanedResult: false)
        case .cleaned(let summary):
            summaryCardView(summary, isCleanedResult: true)
        case .empty:
            HStack(spacing: 8) {
                Image(systemName: "clipboard")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(L10n.text("menubar.emptyClipboard"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Color.platformTertiaryFill,
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
        case .noLinkFound:
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.circle")
                    .font(.subheadline)
                    .foregroundStyle(Color.brand)
                Text(L10n.text("menubar.noLinkFound"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Color.brand.opacity(0.08),
                in: RoundedRectangle(cornerRadius: 10, style: .continuous)
            )
        }
    }

    private func summaryCardView(_ summary: MenuBarSummary, isCleanedResult: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: isCleanedResult ? "checkmark.circle.fill" : "doc.text.magnifyingglass")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(isCleanedResult ? Color.kept : Color.accentColor)

                Text(isCleanedResult ? L10n.text("menubar.cleanedResult") : L10n.text("menubar.clipboardPreview"))
                    .font(.caption.weight(.semibold))

                Spacer()

                Text(summary.sourceLabel)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Text(summary.cleanedPreview)
                .font(.caption2.monospaced())
                .foregroundStyle(.primary)
                .lineLimit(2)
                .truncationMode(.middle)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(8)
                .background(
                    Color.platformTertiaryFill,
                    in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                )

            twoToneMiniBar(removedCount: summary.removedCount, keptCount: summary.keptCount)

            HStack {
                HStack(spacing: 4) {
                    Circle()
                        .fill(summary.removedCount > 0 ? Color.brand : Color.kept)
                        .frame(width: 6, height: 6)
                    Text(
                        summary.removedCount > 0
                            ? L10n.format("menubar.removedCount", summary.removedCount)
                            : L10n.text("menubar.alreadyClean")
                    )
                    .foregroundStyle(summary.removedCount > 0 ? Color.brand : Color.kept)
                }

                Spacer()

                HStack(spacing: 4) {
                    Circle()
                        .fill(Color.kept)
                        .frame(width: 6, height: 6)
                    Text(L10n.format("menubar.keptCount", summary.keptCount))
                        .foregroundStyle(Color.kept)
                }
            }
            .font(.caption2.weight(.semibold).monospacedDigit())

            if let url = summary.openableURL {
                Button {
                    openURL(url)
                } label: {
                    Label(L10n.text("clean.openBrowser"), systemImage: "safari")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color.platformSecondaryGroupedBackground,
            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.platformSeparator.opacity(0.45), lineWidth: 0.5)
        }
    }

    private func twoToneMiniBar(removedCount: Int, keptCount: Int) -> some View {
        let total = max(1, removedCount + keptCount)
        let removedRatio = CGFloat(removedCount) / CGFloat(total)

        return GeometryReader { proxy in
            let gap: CGFloat = (removedCount > 0 && keptCount > 0) ? 2 : 0
            let available = max(0, proxy.size.width - gap)
            let removedWidth = removedCount > 0 ? max(6, available * removedRatio) : 0
            let keptWidth = keptCount > 0 ? max(6, available - removedWidth) : 0

            HStack(spacing: gap) {
                if removedCount > 0 {
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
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
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(Color.kept.opacity(0.85))
                        .frame(width: keptWidth)
                }
            }
        }
        .frame(height: 6)
    }

    private var footerActions: some View {
        HStack {
            Button {
                openWindow(id: "main")
                NSApp.activate()
            } label: {
                Label(L10n.text("menubar.openApp"), systemImage: "macwindow")
                    .font(.subheadline.weight(.medium))
            }
            .buttonStyle(.bordered)
            .controlSize(.small)

            Spacer()

            Button(L10n.text("menubar.quit")) {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.plain)
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
    }

    private func refreshPreviewFromPasteboard() {
        guard let text = PlatformPasteboard.string?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else {
            status = .empty
            return
        }
        if let summary = analyzeClipboardText(text)?.summary {
            status = .preview(summary)
        } else {
            status = .empty
        }
    }

    private func cleanClipboardNow() {
        guard let rawText = PlatformPasteboard.string,
              !rawText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            status = .noLinkFound
            return
        }

        guard let result = analyzeClipboardText(rawText) else {
            status = .noLinkFound
            return
        }

        PlatformPasteboard.setString(result.output)

        if result.output != rawText && lastCleanedInput != rawText {
            for itemCount in result.perItemRemovedCounts where itemCount > 0 {
                PrivacyStatsStore.shared.record(removedCount: itemCount)
            }
            lastCleanedInput = result.output
        }

        status = .cleaned(result.summary)
    }

    private func analyzeClipboardText(_ text: String) -> (output: String, perItemRemovedCounts: [Int], summary: MenuBarSummary)? {
        if let batch = LinkAnalyzer.analyzeBatch(text) {
            let output = preserveTitleOnClean ? batch.cleanedText : batch.cleanedLinksOnly
            let perItemCounts = batch.items.map { item in
                let a = item.analysis
                return a.defaultRemoved.count + (a.unwrappedFrom != nil ? 1 : 0) + (a.strippedPathSegment != nil ? 1 : 0)
            }
            let keptCount = batch.items.reduce(0) { sum, item in
                let a = item.analysis
                return sum + 1 + a.params.filter { !a.defaultRemoved.contains($0.id) }.count
            }
            let summary = MenuBarSummary(
                sourceLabel: L10n.format("menubar.batchCount", batch.items.count),
                cleanedPreview: batch.cleanedLinksOnly,
                openableURL: batch.items.first.flatMap { httpURL(from: $0.cleanedURL) },
                removedCount: batch.totalRemovedCount,
                keptCount: keptCount
            )
            return (output, perItemCounts, summary)
        }

        if let analysis = LinkAnalyzer.analyze(text) {
            let output = analysis.cleanedOutput(removing: analysis.defaultRemoved, preserveTitle: preserveTitleOnClean)
            let cleanedURLString = analysis.cleanedURL(removing: analysis.defaultRemoved)
            let removedCount = analysis.defaultRemoved.count
                + (analysis.unwrappedFrom != nil ? 1 : 0)
                + (analysis.strippedPathSegment != nil ? 1 : 0)
            let keptCount = 1 + analysis.params.filter { !analysis.defaultRemoved.contains($0.id) }.count
            let source = analysis.platformName.map { L10n.text($0) } ?? analysis.host
            let summary = MenuBarSummary(
                sourceLabel: source,
                cleanedPreview: cleanedURLString,
                openableURL: httpURL(from: cleanedURLString),
                removedCount: removedCount,
                keptCount: keptCount
            )
            return (output, removedCount > 0 ? [removedCount] : [], summary)
        }

        return nil
    }

    private func httpURL(from string: String) -> URL? {
        guard let url = URL(string: string),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https" else {
            return nil
        }
        return url
    }
}

private enum MenuBarClipboardStatus {
    case empty
    case noLinkFound
    case preview(MenuBarSummary)
    case cleaned(MenuBarSummary)
}

private struct MenuBarSummary {
    let sourceLabel: String
    let cleanedPreview: String
    let openableURL: URL?
    let removedCount: Int
    let keptCount: Int
}
#endif
