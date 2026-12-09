import SwiftUI
import UIKit

struct ShareExtensionView: View {
    let sharedText: String?
    var isLoading: Bool = false
    let onShare: (String) -> Void
    let onDismiss: () -> Void

    @State private var analysis: LinkAnalysis?
    @State private var removed: Set<Int> = []
    @State private var preserveTitle = false
    @State private var copied = false
    @State private var didRecordStats = false
    @State private var copyFeedbackTrigger = 0
    @State private var toggleFeedbackTrigger = 0
    @State private var copyResetTask: Task<Void, Never>?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    loadingState
                } else if let analysis {
                    contentView(for: analysis)
                } else {
                    emptyState
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemGroupedBackground))
            .navigationTitle(L10n.text("app.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.text("settings.done"), action: onDismiss)
                        .fontWeight(.semibold)
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if let analysis, !isLoading {
                    bottomActionBar(for: analysis)
                }
            }
        }
        .onAppear {
            analyzeInput()
        }
        .onChange(of: sharedText) { _, _ in
            analyzeInput()
        }
        .sensoryFeedback(.success, trigger: copyFeedbackTrigger)
        .sensoryFeedback(.selection, trigger: toggleFeedbackTrigger)
    }

    private var snappySpring: Animation? {
        reduceMotion ? nil : .snappy(duration: 0.24)
    }

    private var loadingState: some View {
        VStack(spacing: 12) {
            ProgressView()
                .controlSize(.regular)
            Text(L10n.text("shareExt.loading"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(24)
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label(L10n.text("shareExt.emptyTitle"), systemImage: "link.badge.plus")
        } description: {
            Text(L10n.text("shareExt.emptyBody"))
        }
        .padding(.horizontal, 24)
    }

    @ViewBuilder
    private func contentView(for analysis: LinkAnalysis) -> some View {
        let output = analysis.cleanedOutput(removing: removed, preserveTitle: preserveTitle)
        let structuralCount = (analysis.unwrappedFrom != nil ? 1 : 0) + (analysis.strippedPathSegment != nil ? 1 : 0)
        let removedTotalCount = removed.count + structuralCount
        let keptTotalCount = 1 + (analysis.params.count - removed.count)

        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                statusPillsRow(
                    analysis: analysis,
                    removedCount: removedTotalCount
                )

                cleanedPreviewCard(
                    analysis: analysis,
                    output: output
                )

                if !analysis.params.isEmpty || structuralCount > 0 {
                    parameterChipsCard(
                        analysis: analysis,
                        removedCount: removedTotalCount,
                        keptCount: keptTotalCount
                    )
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 20)
            .animation(snappySpring, value: removed)
            .animation(snappySpring, value: preserveTitle)
        }
    }

    private func statusPillsRow(analysis: LinkAnalysis, removedCount: Int) -> some View {
        HStack(spacing: 8) {
            platformPill(analysis)

            removedBadge(count: removedCount)

            Spacer(minLength: 4)

            if analysis.hasSurroundingText {
                keepTitlePill
            }
        }
    }

    private func platformPill(_ analysis: LinkAnalysis) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(Color.accentColor)
                .frame(width: 6, height: 6)

            Text(analysis.platformName.map { L10n.text($0) } ?? L10n.text("summary.generic"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .shareGlassCapsule()
    }

    private func removedBadge(count: Int) -> some View {
        let isClean = count == 0
        let tint: Color = isClean ? .shareKept : .shareRemoved

        return HStack(spacing: 4) {
            Image(systemName: isClean ? "checkmark.seal.fill" : "scissors")
                .font(.caption2.weight(.semibold))
            Text(isClean ? L10n.text("shareExt.cleanBadge") : "-\(count)")
                .font(.caption.weight(.semibold).monospacedDigit())
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(tint.opacity(0.14), in: Capsule(style: .continuous))
    }

    private var keepTitlePill: some View {
        Button {
            withAnimation(snappySpring) {
                preserveTitle.toggle()
                copied = false
                toggleFeedbackTrigger += 1
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: preserveTitle ? "checkmark.circle.fill" : "text.quote")
                    .font(.caption.weight(.semibold))
                Text(L10n.text("shareExt.keepTitle"))
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(preserveTitle ? Color.shareKept : .secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                preserveTitle ? Color.shareKept.opacity(0.14) : Color(.tertiarySystemFill),
                in: Capsule(style: .continuous)
            )
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(
                        preserveTitle ? Color.shareKept.opacity(0.45) : Color(.separator).opacity(0.35),
                        lineWidth: 0.75
                    )
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(preserveTitle ? .isSelected : [])
    }

    private func cleanedPreviewCard(analysis: LinkAnalysis, output: String) -> some View {
        let baselineLength = preserveTitle
            ? analysis.input.trimmingCharacters(in: .whitespacesAndNewlines).count
            : analysis.original.count
        let outputLength = output.count
        let savedPercent = baselineLength > 0 && baselineLength > outputLength
            ? Int((Double(baselineLength - outputLength) / Double(baselineLength) * 100).rounded())
            : 0

        return ShareSectionCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text(L10n.text("clean.header"))
                        .font(.subheadline.weight(.semibold))

                    Spacer()

                    if savedPercent > 0 {
                        Text(L10n.format("clean.saved", savedPercent))
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .foregroundStyle(Color.shareRemoved)
                    }
                }

                Text(output)
                    .font(.footnote.monospaced())
                    .foregroundStyle(.primary)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(
                        Color(.tertiarySystemFill),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )

                Text(L10n.format("clean.length", baselineLength, outputLength))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func parameterChipsCard(
        analysis: LinkAnalysis,
        removedCount: Int,
        keptCount: Int
    ) -> some View {
        ShareSectionCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Text(L10n.text("diff.header"))
                        .font(.subheadline.weight(.semibold))

                    Spacer()

                    if removed != analysis.defaultRemoved {
                        Button(L10n.text("diff.reset")) {
                            withAnimation(snappySpring) {
                                removed = analysis.defaultRemoved
                                copied = false
                                toggleFeedbackTrigger += 1
                            }
                        }
                        .font(.caption.weight(.semibold))
                    }
                }

                HStack(spacing: 12) {
                    legendBadge(
                        color: .shareRemoved,
                        text: L10n.format("diff.removedSection", removedCount)
                    )
                    legendBadge(
                        color: .shareKept,
                        text: L10n.format("diff.keptSection", keptCount)
                    )
                }

                ChipFlowLayout(horizontalSpacing: 8, verticalSpacing: 8) {
                    if let unwrap = analysis.unwrappedFrom {
                        structuralRemovedChip(
                            title: unwrap.wrapperHost,
                            badge: L10n.text("diff.redirectTitle")
                        )
                    }

                    if let stripped = analysis.strippedPathSegment {
                        structuralRemovedChip(
                            title: stripped.raw,
                            badge: L10n.text("diff.pathTrackTitle")
                        )
                    }

                    ForEach(analysis.params) { param in
                        parameterChip(for: param)
                    }
                }

                if !analysis.params.isEmpty {
                    Text(L10n.text("shareExt.parametersHint"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func legendBadge(color: Color, text: String) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text(text)
                .font(.caption.weight(.medium).monospacedDigit())
                .foregroundStyle(color)
        }
    }

    private func structuralRemovedChip(title: String, badge: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: "scissors")
                .font(.caption2.weight(.semibold))
            Text(title)
                .font(.caption.monospaced())
                .strikethrough(true, color: .shareRemoved)
                .lineLimit(1)
            Text(badge)
                .font(.caption2.weight(.medium))
                .opacity(0.85)
                .lineLimit(1)
        }
        .foregroundStyle(Color.shareRemoved)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.shareRemoved.opacity(0.12), in: Capsule(style: .continuous))
        .overlay {
            Capsule(style: .continuous)
                .strokeBorder(Color.shareRemoved.opacity(0.32), lineWidth: 0.75)
        }
    }

    private func parameterChip(for param: LinkParam) -> some View {
        let isRemoved = removed.contains(param.id)
        let tint: Color = isRemoved ? .shareRemoved : .shareKept
        let label = chipSubtitle(for: param, isRemoved: isRemoved)

        return Button {
            withAnimation(snappySpring) {
                if isRemoved {
                    removed.remove(param.id)
                } else {
                    removed.insert(param.id)
                }
                copied = false
                toggleFeedbackTrigger += 1
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: isRemoved ? "minus.circle.fill" : "checkmark.circle.fill")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(tint)

                Text(param.name)
                    .font(.caption.monospaced().weight(.medium))
                    .strikethrough(isRemoved, color: .shareRemoved)
                    .foregroundStyle(isRemoved ? Color.secondary : Color.primary)
                    .lineLimit(1)

                if let label {
                    Text(label)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(tint)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(tint.opacity(0.12), in: Capsule(style: .continuous))
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(tint.opacity(0.38), lineWidth: 0.75)
            }
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(
            isRemoved
                ? L10n.format("params.keep", param.name)
                : L10n.format("params.remove", param.name)
        )
    }

    private func chipSubtitle(for param: LinkParam, isRemoved: Bool) -> String? {
        if let info = param.info {
            if param.category == .tracking && !isRemoved {
                return L10n.text("diff.manualKept")
            }
            return L10n.paramTitle(info)
        }
        if isRemoved {
            return L10n.text("diff.manualRemoved")
        }
        return nil
    }

    private func bottomActionBar(for analysis: LinkAnalysis) -> some View {
        let output = analysis.cleanedOutput(removing: removed, preserveTitle: preserveTitle)
        let structuralCount = (analysis.unwrappedFrom != nil ? 1 : 0) + (analysis.strippedPathSegment != nil ? 1 : 0)
        let removedTotalCount = removed.count + structuralCount

        return VStack(spacing: 0) {
            Divider()
                .opacity(0.35)

            HStack(spacing: 10) {
                Button {
                    copyCleanLink(output, removedCount: removedTotalCount)
                } label: {
                    Label(
                        copied ? L10n.text("clean.copied") : L10n.text("shareExt.copyCleanLink"),
                        systemImage: copied ? "checkmark" : "doc.on.doc"
                    )
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(SharePrimaryButtonStyle())

                Button {
                    recordStatsIfNeeded(removedCount: removedTotalCount)
                    onShare(output)
                } label: {
                    Label(L10n.text("shareExt.forwardShare"), systemImage: "square.and.arrow.up")
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                }
                .buttonStyle(ShareSecondaryButtonStyle())
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 12)
        }
        .background(.bar)
    }

    private func analyzeInput() {
        copyResetTask?.cancel()
        copied = false
        didRecordStats = false
        preserveTitle = false

        guard let sharedText, !sharedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            analysis = nil
            removed = []
            return
        }

        let parsed = LinkAnalyzer.analyze(sharedText)
        analysis = parsed
        removed = parsed?.defaultRemoved ?? []
    }

    private func copyCleanLink(_ output: String, removedCount: Int) {
        UIPasteboard.general.string = output
        recordStatsIfNeeded(removedCount: removedCount)
        copyFeedbackTrigger += 1
        withAnimation(snappySpring) {
            copied = true
        }
        copyResetTask?.cancel()
        copyResetTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.6))
            guard !Task.isCancelled else { return }
            withAnimation(snappySpring) {
                copied = false
            }
        }
    }

    private func recordStatsIfNeeded(removedCount: Int) {
        guard !didRecordStats else { return }
        SharedDefaults.recordCleanedStats(removedCount: removedCount)
        didRecordStats = true
    }
}

private struct ShareSectionCard<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    @ViewBuilder
    var body: some View {
        if #available(iOS 26.0, *) {
            content
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        } else {
            content
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Color(.separator).opacity(0.4), lineWidth: 0.5)
                }
        }
    }
}

private struct SharePrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.white)
            .background(
                LinearGradient(
                    colors: [Color.shareRemoved, Color.shareBrandBright],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
            .shadow(color: Color.shareRemoved.opacity(0.22), radius: 8, y: 3)
    }
}

private struct ShareSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Group {
            if #available(iOS 26.0, *) {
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
                        Color(.tertiarySystemFill),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
            }
        }
        .scaleEffect(configuration.isPressed ? 0.97 : 1)
        .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}

private extension View {
    @ViewBuilder
    func shareGlassCapsule() -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: Capsule(style: .continuous))
        } else {
            self
                .background(Color(.secondarySystemGroupedBackground), in: Capsule(style: .continuous))
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(Color(.separator).opacity(0.35), lineWidth: 0.5)
                }
        }
    }
}

private struct ChipFlowLayout: Layout {
    var horizontalSpacing: CGFloat = 8
    var verticalSpacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        let rows = arrangeRows(maxWidth: maxWidth, subviews: subviews)
        guard !rows.isEmpty else { return .zero }

        let totalHeight = rows.reduce(CGFloat(0)) { $0 + $1.height }
            + CGFloat(max(0, rows.count - 1)) * verticalSpacing
        let totalWidth = proposal.width ?? rows.map(\.width).max() ?? 0
        return CGSize(width: totalWidth, height: totalHeight)
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        let rows = arrangeRows(maxWidth: bounds.width, subviews: subviews)
        var y = bounds.minY

        for row in rows {
            var x = bounds.minX
            for item in row.items {
                let size = item.size
                item.subview.place(
                    at: CGPoint(x: x, y: y + (row.height - size.height) / 2),
                    proposal: ProposedViewSize(width: size.width, height: size.height)
                )
                x += size.width + horizontalSpacing
            }
            y += row.height + verticalSpacing
        }
    }

    private struct RowItem {
        let subview: LayoutSubview
        let size: CGSize
    }

    private struct Row {
        var items: [RowItem] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrangeRows(maxWidth: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = []
        var current = Row()

        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: maxWidth, height: nil))
            let projectedWidth = current.items.isEmpty
                ? size.width
                : current.width + horizontalSpacing + size.width

            if !current.items.isEmpty && projectedWidth > maxWidth {
                rows.append(current)
                current = Row(
                    items: [RowItem(subview: subview, size: size)],
                    width: size.width,
                    height: size.height
                )
            } else {
                current.items.append(RowItem(subview: subview, size: size))
                current.width = projectedWidth
                current.height = max(current.height, size.height)
            }
        }

        if !current.items.isEmpty {
            rows.append(current)
        }
        return rows
    }
}

private extension Color {
    static let shareKept = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 52.0 / 255.0, green: 211.0 / 255.0, blue: 153.0 / 255.0, alpha: 1)
                : UIColor(red: 21.0 / 255.0, green: 128.0 / 255.0, blue: 61.0 / 255.0, alpha: 1)
        }
    )

    static let shareRemoved = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 251.0 / 255.0, green: 146.0 / 255.0, blue: 60.0 / 255.0, alpha: 1)
                : UIColor(red: 194.0 / 255.0, green: 65.0 / 255.0, blue: 12.0 / 255.0, alpha: 1)
        }
    )

    static let shareBrandBright = Color(red: 234.0 / 255.0, green: 88.0 / 255.0, blue: 12.0 / 255.0)
}
