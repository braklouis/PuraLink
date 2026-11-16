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
            List {
                inputSection

                if let analysis {
                    summarySection(analysis)
                    if !currentGroups.isEmpty {
                        revealsSection
                    }
                    if !analysis.params.isEmpty {
                        paramsSection(analysis)
                    }
                    cleanSection(analysis)
                } else {
                    emptySection
                }
            }
            .listStyle(.insetGrouped)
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

    private var inputSection: some View {
        Section {
            TextField(L10n.text("input.placeholder"), text: $input, axis: .vertical)
                .lineLimit(1...4)
                .font(.body.monospaced())
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .focused($inputFocused)
                .accessibilityIdentifier("linkField")

            HStack(spacing: 12) {
                PasteButton(payloadType: String.self) { strings in
                    guard let text = strings.first, !text.isEmpty else { return }
                    input = text
                    inputFocused = false
                }
                .labelStyle(.titleAndIcon)
                .buttonBorderShape(.roundedRectangle(radius: 8))
                .controlSize(.small)

                Spacer()

                if input.isEmpty {
                    Button(L10n.text("input.sample")) {
                        input = LinkAnalyzer.sample
                        inputFocused = false
                    }
                    .font(.footnote)
                } else {
                    Button(L10n.text("input.clear")) {
                        input = ""
                        inputFocused = false
                    }
                    .font(.footnote)
                }
            }
        } header: {
            Text(L10n.text("input.title"))
        } footer: {
            Text(L10n.text("input.footer"))
        }
    }

    @ViewBuilder
    private func summarySection(_ analysis: LinkAnalysis) -> some View {
        Section {
            VStack(alignment: .leading, spacing: 10) {
                if currentGroups.isEmpty {
                    if analysis.params.contains(where: { $0.category == .tracking }) {
                        Label(L10n.text("summary.allKept"), systemImage: "info.circle")
                            .font(.headline)
                    } else {
                        Label(L10n.text("summary.none"), systemImage: "checkmark.seal")
                            .font(.headline)
                    }
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(currentGroups.count)")
                            .font(.system(.largeTitle, design: .rounded).weight(.semibold))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                        Text(L10n.text("summary.categories"))
                            .font(.headline)
                        Spacer()
                        Text(analysis.platformName.map { L10n.text($0) } ?? L10n.text("summary.generic"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Text(summaryText(analysis))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                if !removed.isEmpty {
                    Text(L10n.format("summary.removedCount", removed.count))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
        } header: {
            Text(L10n.text("summary.header"))
        }
    }

    private var revealsSection: some View {
        Section {
            ForEach(currentGroups) { group in
                RevealGroupRow(group: group)
            }
        } header: {
            Text(L10n.text("reveals.header"))
        } footer: {
            Text(L10n.text("reveals.footer"))
        }
    }

    private func paramsSection(_ analysis: LinkAnalysis) -> some View {
        Section {
            ForEach(analysis.params) { param in
                ParamRow(
                    param: param,
                    isRemoved: removed.contains(param.id),
                    onToggle: { toggle(param.id) }
                )
            }
        } header: {
            HStack {
                Text(L10n.text("params.header"))
                Spacer()
                Text(L10n.format("params.count", removed.count, analysis.params.count))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } footer: {
            Text(L10n.text("params.footer"))
        }
    }

    private func cleanSection(_ analysis: LinkAnalysis) -> some View {
        let cleaned = analysis.cleanedURL(removing: removed)
        let originalCount = analysis.original.count
        let cleanedCount = cleaned.count
        let saved = originalCount > 0
            ? Int((Double(originalCount - cleanedCount) / Double(originalCount) * 100).rounded())
            : 0

        return Section {
            Text(cleaned)
                .font(.footnote.monospaced())
                .textSelection(.enabled)
                .lineLimit(12)
                .padding(.vertical, 2)

            HStack {
                Text(L10n.format("clean.length", originalCount, cleanedCount))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if saved > 0 {
                    Text(L10n.format("clean.saved", saved))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 12) {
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
                .controlSize(.large)

                ShareLink(item: cleaned) {
                    Label(L10n.text("clean.share"), systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }
            .padding(.vertical, 2)
        } header: {
            Text(L10n.text("clean.header"))
        } footer: {
            Text(L10n.text("clean.footer"))
        }
    }

    private var emptySection: some View {
        Section {
            ContentUnavailableView {
                Label(L10n.text("empty.title"), systemImage: "link.badge.plus")
            } description: {
                Text(L10n.text("empty.description"))
            } actions: {
                Button(L10n.text("empty.action")) {
                    input = LinkAnalyzer.sample
                    inputFocused = false
                }
                .buttonStyle(.bordered)
            }
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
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

private struct RevealGroupRow: View {
    let group: RevealGroup
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: group.kind.symbol)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 28, height: 28)
                    .background(
                        Color.accentColor.opacity(colorScheme == .dark ? 0.22 : 0.12),
                        in: RoundedRectangle(cornerRadius: 7, style: .continuous)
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
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(param.name)
                        .font(.subheadline.monospaced())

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
                Image(systemName: isRemoved ? "arrow.uturn.backward.circle" : "minus.circle")
                    .font(.title3)
                    .foregroundStyle(isRemoved ? Color.accentColor : Color.secondary)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(
                isRemoved
                    ? L10n.format("params.keep", param.name)
                    : L10n.format("params.remove", param.name)
            )
        }
    }
}
