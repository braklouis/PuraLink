import SwiftUI

struct BatchCleanView: View {
    let batch: BatchLinkAnalysis

    @State private var expandedItemIDs: Set<Int> = []
    @State private var copiedLinks = false
    @State private var copiedText = false
    @State private var copiedItemID: Int?
    @State private var copyCount = 0
    @State private var copyResetTask: Task<Void, Never>?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(batch: BatchLinkAnalysis) {
        self.batch = batch
    }

    private var snappySpring: Animation? {
        reduceMotion ? nil : .snappy(duration: 0.24)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            heroSummaryCard

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(L10n.text("batch.header"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Spacer()

                    Text(L10n.format("batch.summaryLinks", batch.items.count))
                        .font(.caption.weight(.medium).monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 4)

                ForEach(batch.items) { item in
                    BatchItemCard(
                        item: item,
                        isExpanded: expandedItemIDs.contains(item.id),
                        isCopied: copiedItemID == item.id,
                        onToggleExpand: {
                            toggleExpand(for: item.id)
                        },
                        onCopyItem: {
                            copySingleItem(item)
                        }
                    )
                }
            }
        }
        .animation(snappySpring, value: expandedItemIDs)
        .animation(snappySpring, value: copiedLinks)
        .animation(snappySpring, value: copiedText)
        .animation(snappySpring, value: copiedItemID)
        .sensoryFeedback(.success, trigger: copyCount)
    }

    private var heroSummaryCard: some View {
        BatchCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 12) {
                    if batch.totalRemovedCount == 0 {
                        HStack(spacing: 12) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.title2)
                                .foregroundStyle(Color.kept)
                                .frame(width: 40, height: 40)
                                .background(
                                    Color.kept.opacity(0.14),
                                    in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                                )

                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.text("batch.summaryClean"))
                                    .font(.headline)
                                Text(L10n.format("batch.summaryLinks", batch.items.count))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(batch.totalRemovedCount)")
                                .font(.system(size: 44, weight: .semibold, design: .rounded))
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
                                .minimumScaleFactor(0.75)

                            Text(L10n.format("batch.summaryRemoved", batch.totalRemovedCount))
                                .font(.headline)
                        }
                    }

                    Spacer(minLength: 8)

                    HStack(spacing: 5) {
                        Image(systemName: "link")
                            .font(.caption2.weight(.semibold))
                        Text(L10n.format("batch.summaryLinks", batch.items.count))
                            .font(.caption.weight(.semibold).monospacedDigit())
                    }
                    .foregroundStyle(Color.accentColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.accentColor.opacity(0.12), in: Capsule(style: .continuous))
                }

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 10) {
                        copyLinksButton
                        copyTextButton
                    }

                    VStack(spacing: 10) {
                        copyLinksButton
                        copyTextButton
                    }
                }
            }
        }
    }

    private var copyLinksButton: some View {
        Button {
            copyBatchOutput(batch.cleanedLinksOnly, isLinksOnly: true)
        } label: {
            Label(
                copiedLinks ? L10n.text("batch.copied") : L10n.text("batch.copyAllLinks"),
                systemImage: copiedLinks ? "checkmark" : "doc.on.doc"
            )
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .padding(.horizontal, 12)
            .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(BatchGradientButtonStyle())
    }

    private var copyTextButton: some View {
        Button {
            copyBatchOutput(batch.cleanedText, isLinksOnly: false)
        } label: {
            Label(
                copiedText ? L10n.text("batch.copied") : L10n.text("batch.copyFullText"),
                systemImage: copiedText ? "checkmark" : "text.alignleft"
            )
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .padding(.horizontal, 12)
            .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(BatchSecondaryButtonStyle())
    }

    private func toggleExpand(for id: Int) {
        withAnimation(snappySpring) {
            if expandedItemIDs.contains(id) {
                expandedItemIDs.remove(id)
            } else {
                expandedItemIDs.insert(id)
            }
        }
    }

    private func copyBatchOutput(_ text: String, isLinksOnly: Bool) {
        PlatformPasteboard.setString(text)
        copiedLinks = isLinksOnly
        copiedText = !isLinksOnly
        copiedItemID = nil
        copyCount += 1
        scheduleReset()
    }

    private func copySingleItem(_ item: BatchLinkItem) {
        PlatformPasteboard.setString(item.cleanedURL)
        copiedItemID = item.id
        copiedLinks = false
        copiedText = false
        copyCount += 1
        scheduleReset()
    }

    private func scheduleReset() {
        copyResetTask?.cancel()
        copyResetTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled else { return }
            copiedLinks = false
            copiedText = false
            copiedItemID = nil
        }
    }
}

private struct BatchItemCard: View {
    let item: BatchLinkItem
    let isExpanded: Bool
    let isCopied: Bool
    let onToggleExpand: () -> Void
    let onCopyItem: () -> Void

    @Environment(\.openURL) private var openURL

    private var openableURL: URL? {
        guard let url = URL(string: item.cleanedURL),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https" else {
            return nil
        }
        return url
    }

    private var removedParams: [LinkParam] {
        item.analysis.params.filter { item.analysis.defaultRemoved.contains($0.id) }
    }

    private var removedCount: Int {
        removedParams.count
            + (item.analysis.unwrappedFrom != nil ? 1 : 0)
            + (item.analysis.strippedPathSegment != nil ? 1 : 0)
    }

    private var platformDisplay: String {
        if let platformName = item.analysis.platformName {
            return L10n.text(platformName)
        }
        return item.analysis.host
    }

    private var canExpand: Bool {
        removedCount > 0
    }

    var body: some View {
        BatchCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Button {
                        if canExpand {
                            onToggleExpand()
                        }
                    } label: {
                        HStack(spacing: 8) {
                            HStack(spacing: 5) {
                                Circle()
                                    .fill(Color.accentColor)
                                    .frame(width: 6, height: 6)
                                Text(platformDisplay)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.platformTertiaryFill, in: Capsule(style: .continuous))

                            if item.analysis.platformName != nil {
                                Text(item.analysis.host)
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }

                            Spacer(minLength: 4)

                            if removedCount > 0 {
                                Text(L10n.format("batch.itemRemoved", removedCount))
                                    .font(.caption.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(Color.brand)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Color.brand.opacity(0.12), in: Capsule(style: .continuous))
                            } else {
                                Text(L10n.text("batch.itemClean"))
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Color.kept)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Color.kept.opacity(0.12), in: Capsule(style: .continuous))
                            }

                            if canExpand {
                                Image(systemName: "chevron.down")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                    .rotationEffect(.degrees(isExpanded ? 180 : 0))
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(!canExpand)
                }

                HStack(alignment: .center, spacing: 8) {
                    Text(item.cleanedURL)
                        .font(.caption.monospaced())
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .truncationMode(.middle)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if let openableURL {
                        Button {
                            openURL(openableURL)
                        } label: {
                            Image(systemName: "safari")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .frame(width: 28, height: 28)
                                .background(
                                    Color.platformTertiaryFill,
                                    in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L10n.text("clean.openBrowser"))
                        .help(L10n.text("clean.openBrowser"))
                    }

                    Button(action: onCopyItem) {
                        Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(isCopied ? Color.kept : Color.secondary)
                            .frame(width: 28, height: 28)
                            .background(
                                isCopied ? Color.kept.opacity(0.14) : Color.platformTertiaryFill,
                                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                            )
                            .contentTransition(.symbolEffect(.replace))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L10n.text("batch.copySingle"))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(
                    Color.platformTertiaryFill.opacity(0.75),
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                )

                if isExpanded && canExpand {
                    Divider()

                    VStack(alignment: .leading, spacing: 6) {
                        Text(L10n.text("batch.removedParamsTitle"))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)

                        BatchFlowLayout(spacing: 6) {
                            if let unwrap = item.analysis.unwrappedFrom {
                                removedPill(
                                    name: unwrap.wrapperHost,
                                    detail: L10n.text("batch.unwrappedBadge")
                                )
                            }

                            if let stripped = item.analysis.strippedPathSegment {
                                removedPill(
                                    name: stripped.raw,
                                    detail: L10n.text("batch.pathStrippedBadge")
                                )
                            }

                            ForEach(removedParams) { param in
                                removedPill(
                                    name: param.name,
                                    detail: param.info.map { L10n.paramTitle($0) }
                                )
                            }
                        }
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
        }
    }

    private func removedPill(name: String, detail: String?) -> some View {
        HStack(spacing: 4) {
            Text(name)
                .font(.caption2.monospaced().weight(.medium))
                .strikethrough(true, color: Color.brand)

            if let detail, !detail.isEmpty {
                Text("· \(detail)")
                    .font(.caption2)
                    .opacity(0.85)
            }
        }
        .foregroundStyle(Color.brand)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.brand.opacity(0.11), in: Capsule(style: .continuous))
    }
}

private struct BatchFlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var rowHeight: CGFloat = 0
        var totalWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX > 0 && currentX + size.width > maxWidth {
                totalWidth = max(totalWidth, currentX - spacing)
                currentX = 0
                currentY += rowHeight + spacing
                rowHeight = 0
            }
            currentX += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }

        if currentX > 0 {
            totalWidth = max(totalWidth, currentX - spacing)
        }
        let finalWidth = maxWidth.isFinite ? maxWidth : totalWidth
        return CGSize(width: finalWidth, height: currentY + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var currentX = bounds.minX
        var currentY = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX > bounds.minX && currentX + size.width > bounds.maxX {
                currentX = bounds.minX
                currentY += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(at: CGPoint(x: currentX, y: currentY), proposal: ProposedViewSize(size))
            currentX += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

private struct BatchCard<Content: View>: View {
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

private struct BatchGradientButtonStyle: ButtonStyle {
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

private struct BatchSecondaryButtonStyle: ButtonStyle {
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
