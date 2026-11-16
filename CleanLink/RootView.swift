import SwiftUI
import UIKit

struct RootView: View {
    @State private var input = ""
    @State private var analysis: LinkAnalysis?
    @State private var removed: Set<Int> = []
    @State private var copied = false
    @State private var copyCount = 0
    @State private var toggleCount = 0
    @State private var showRules = false
    @FocusState private var inputFocused: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    VStack(spacing: 6) {
                        inputCard

                        Text(L10n.text("input.footer"))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 4)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if let analysis {
                        summaryCard(analysis)
                        cleanCard(analysis)

                        if !currentGroups.isEmpty {
                            revealsCard
                        }

                        if !analysis.params.isEmpty {
                            paramsCard(analysis)
                        }
                    } else {
                        emptyCard
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color(.systemGroupedBackground))
            .navigationTitle(L10n.text("app.title"))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showRules = true
                    } label: {
                        Image(systemName: "info.circle")
                    }
                    .accessibilityLabel(L10n.text("nav.rules"))
                }
            }
            .sheet(isPresented: $showRules) {
                RulesView()
            }
            .onChange(of: input) { _, newValue in
                refresh(newValue)
            }
            .onAppear(perform: applyDemoIfNeeded)
            .sensoryFeedback(.success, trigger: copyCount)
            .sensoryFeedback(.selection, trigger: toggleCount)
        }
    }

    private var currentGroups: [RevealGroup] {
        guard let analysis else { return [] }
        return analysis.groups.compactMap { group in
            let items = group.items.filter { removed.contains($0.id) }
            guard !items.isEmpty else { return nil }
            return RevealGroup(kind: group.kind, items: items)
        }
    }

    private var inputCard: some View {
        Card {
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
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(.URL)
                        .focused($inputFocused)
                        .accessibilityIdentifier("linkField")

                    if !input.isEmpty {
                        Button {
                            input = ""
                            inputFocused = false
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

                HStack(spacing: 12) {
                    PasteButton(payloadType: String.self) { strings in
                        guard let text = strings.first, !text.isEmpty else { return }
                        input = text
                        inputFocused = false
                    }
                    .labelStyle(.titleAndIcon)
                    .buttonBorderShape(.roundedRectangle(radius: 10))
                    .controlSize(.small)

                    Spacer()

                    Button(L10n.text("input.sample")) {
                        input = LinkAnalyzer.sample
                        inputFocused = false
                    }
                    .font(.footnote.weight(.medium))
                }
            }
        }
    }

    @ViewBuilder
    private func summaryCard(_ analysis: LinkAnalysis) -> some View {
        let hasTracking = analysis.params.contains { $0.category == .tracking }

        Card {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top, spacing: 12) {
                    if currentGroups.isEmpty {
                        Image(systemName: hasTracking ? "info.circle.fill" : "checkmark.seal.fill")
                            .font(.title2)
                            .foregroundStyle(Color.accentColor)
                            .frame(width: 32, height: 32)
                            .background(
                                Color.accentColor.opacity(0.12),
                                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                            )
                    } else {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("\(currentGroups.count)")
                                .font(.system(size: 52, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(Color.accentColor)
                                .contentTransition(.numericText())
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)

                            Text(L10n.text("summary.categories"))
                                .font(.headline)
                        }
                    }

                    Spacer(minLength: 8)

                    platformLabel(analysis)
                        .padding(.top, 6)
                }

                if currentGroups.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(hasTracking ? L10n.text("summary.allKept") : L10n.text("summary.none"))
                            .font(.headline)

                        Text(summaryText(analysis))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    Text(summaryText(analysis))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    ratioBar(analysis)
                }
            }
        }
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

    private func ratioBar(_ analysis: LinkAnalysis) -> some View {
        let total = analysis.params.count
        let removedCount = removed.count
        let ratio = total > 0 ? CGFloat(removedCount) / CGFloat(total) : 0

        return VStack(spacing: 8) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(Color(.tertiarySystemFill))

                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(Color.accentColor)
                        .frame(width: max(0, proxy.size.width * ratio))
                }
            }
            .frame(height: 6)

            HStack {
                Text(L10n.format("params.count", removedCount, total))
                Spacer()
                Text(L10n.format("summary.keptCount", total - removedCount))
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }

    private func cleanCard(_ analysis: LinkAnalysis) -> some View {
        let cleaned = analysis.cleanedURL(removing: removed)
        let originalCount = analysis.original.count
        let cleanedCount = cleaned.count
        let saved = originalCount > 0
            ? Int((Double(originalCount - cleanedCount) / Double(originalCount) * 100).rounded())
            : 0

        return Card {
            VStack(alignment: .leading, spacing: 14) {
                cardHeader(L10n.text("clean.header"))

                Text(cleaned)
                    .font(.footnote.monospaced())
                    .textSelection(.enabled)
                    .lineLimit(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(
                        Color(.tertiarySystemFill),
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                    )

                HStack {
                    Text(L10n.format("clean.length", originalCount, cleanedCount))
                    Spacer()
                    if saved > 0 {
                        Text(L10n.format("clean.saved", saved))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(Color.accentColor)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)

                HStack(spacing: 10) {
                    Button {
                        copy(cleaned)
                    } label: {
                        Label(
                            copied ? L10n.text("clean.copied") : L10n.text("clean.copy"),
                            systemImage: copied ? "checkmark" : "doc.on.doc"
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.brand)
                    .buttonBorderShape(.roundedRectangle(radius: 12))
                    .controlSize(.large)

                    ShareLink(item: cleaned) {
                        Label(L10n.text("clean.share"), systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.roundedRectangle(radius: 12))
                    .controlSize(.large)
                }

                Text(L10n.text("clean.footer"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var revealsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 16) {
                cardHeader(L10n.text("reveals.header"))

                ForEach(currentGroups) { group in
                    if group.id != currentGroups.first?.id {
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

    private func paramsCard(_ analysis: LinkAnalysis) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 0) {
                cardHeader(
                    L10n.text("params.header"),
                    trailing: L10n.format("params.count", removed.count, analysis.params.count)
                )
                .padding(.bottom, 4)

                ForEach(analysis.params) { param in
                    if param.id != analysis.params.first?.id {
                        Divider()
                    }
                    ParamRow(
                        param: param,
                        isRemoved: removed.contains(param.id),
                        onToggle: { toggle(param.id) }
                    )
                }

                Text(L10n.text("params.footer"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.top, 12)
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
                        Color.accentColor.opacity(0.12),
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

                Button(L10n.text("empty.action")) {
                    input = LinkAnalyzer.sample
                    inputFocused = false
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.brand)
                .buttonBorderShape(.roundedRectangle(radius: 12))
                .controlSize(.large)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28)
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

    private func summaryText(_ analysis: LinkAnalysis) -> String {
        if currentGroups.isEmpty {
            if analysis.params.contains(where: { $0.category == .tracking }) {
                return L10n.text("summary.allKeptBody")
            }
            return L10n.text("summary.noneBody")
        }
        let separator = L10n.text("summary.separator")
        let kinds = currentGroups.map(\.kind.title).joined(separator: separator)
        return L10n.format("summary.kinds", kinds)
    }

    private func refresh(_ text: String) {
        let newAnalysis = LinkAnalyzer.analyze(text)
        analysis = newAnalysis
        removed = newAnalysis?.defaultRemoved ?? []
        copied = false
    }

    private func toggle(_ id: Int) {
        if removed.contains(id) {
            removed.remove(id)
        } else {
            removed.insert(id)
        }
        copied = false
        toggleCount += 1
    }

    private func copy(_ string: String) {
        UIPasteboard.general.string = string
        copied = true
        copyCount += 1
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.5))
            copied = false
        }
    }

    private func applyDemoIfNeeded() {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "showRules") {
            showRules = true
        }
        guard input.isEmpty,
              let demo = UserDefaults.standard.string(forKey: "demoLink"),
              !demo.isEmpty else { return }
        input = demo
        refresh(demo)
        #endif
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
                Color(.secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color(.separator).opacity(0.45), lineWidth: 0.5)
            }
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

private struct ParamRow: View {
    let param: LinkParam
    let isRemoved: Bool
    let onToggle: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(param.name)
                        .font(.subheadline.monospaced())
                        .strikethrough(isRemoved)
                        .foregroundStyle(isRemoved ? Color.secondary : Color.primary)

                    if let info = param.info {
                        Text(info.kind.title)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    } else if param.category == .unknown {
                        Text(L10n.text("params.unknown"))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }

                if let value = param.value, !value.isEmpty {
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
                            : Color(.tertiarySystemFill),
                        in: Circle()
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                isRemoved
                    ? L10n.format("params.keep", param.name)
                    : L10n.format("params.remove", param.name)
            )
        }
        .padding(.vertical, 10)
    }
}

private extension Color {
    static let brand = Color(red: 194.0 / 255.0, green: 65.0 / 255.0, blue: 12.0 / 255.0)
}
