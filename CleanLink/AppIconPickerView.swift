import SwiftUI

enum AppIconOption: String, CaseIterable, Identifiable {
    case classic
    case obsidian
    case emerald
    case indigo
    case glass
    case paper
    case sunset
    case mono
    case pride

    var id: String { rawValue }

    private var assetSuffix: String {
        switch self {
        case .classic: return "Classic"
        case .obsidian: return "Obsidian"
        case .emerald: return "Emerald"
        case .indigo: return "Indigo"
        case .glass: return "Glass"
        case .paper: return "Paper"
        case .sunset: return "Sunset"
        case .mono: return "Mono"
        case .pride: return "Pride"
        }
    }

    var alternateName: String? {
        self == .classic ? nil : "AppIcon-\(assetSuffix)"
    }

    var previewImageName: String {
        "IconPreview-\(assetSuffix)"
    }

    var isProOnly: Bool {
        self != .classic
    }

    var title: String {
        L10n.text("icon.\(rawValue).title")
    }

    var subtitle: String {
        L10n.text("icon.\(rawValue).sub")
    }

    @MainActor
    static var current: AppIconOption {
        let name = PlatformAppIcon.currentAlternateIconName
        return allCases.first { $0.alternateName == name } ?? .classic
    }

    @MainActor
    static var currentTitle: String {
        current.title
    }
}

struct AppIconPickerView: View {
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif

    @State private var currentIconName: String? = PlatformAppIcon.currentAlternateIconName
    @State private var showPaywall = false
    @State private var isUpdating = false

    private var columnsCount: Int {
        #if os(iOS)
        horizontalSizeClass == .regular ? 3 : 2
        #else
        3
        #endif
    }

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 14), count: columnsCount)
    }

    init() {}

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(AppIconOption.allCases) { option in
                        let isSelected = currentIconName == option.alternateName
                        let isLocked = option.isProOnly && !ProStore.shared.isPro

                        Button {
                            select(option, isLocked: isLocked)
                        } label: {
                            AppIconCard(
                                option: option,
                                isSelected: isSelected,
                                isLocked: isLocked
                            )
                        }
                        .buttonStyle(IconCardButtonStyle())
                        .disabled(isUpdating)
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)

                Text(L10n.text("icon.pickerFooter"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
            }
            #if os(iOS)
            .frame(maxWidth: horizontalSizeClass == .regular ? 760 : .infinity)
            #else
            .frame(maxWidth: 760)
            #endif
            .frame(maxWidth: .infinity)
        }
        #if os(iOS)
        .background(Color.platformGroupedBackground.ignoresSafeArea())
        .navigationTitle(L10n.text("icon.pickerTitle"))
        .platformInlineTitle()
        #else
        .background(Color.platformGroupedBackground)
        #endif
        .onAppear {
            currentIconName = PlatformAppIcon.currentAlternateIconName
        }
        .sensoryFeedback(.selection, trigger: currentIconName)
        .sheet(isPresented: $showPaywall) {
            ProPaywallView()
                .platformSheetFrame()
        }
    }

    private func select(_ option: AppIconOption, isLocked: Bool) {
        if isLocked {
            showPaywall = true
            return
        }

        let targetName = option.alternateName
        guard currentIconName != targetName,
              PlatformAppIcon.supportsAlternateIcons else {
            return
        }

        isUpdating = true
        Task { @MainActor in
            defer { isUpdating = false }
            do {
                try await PlatformAppIcon.setAlternateIconName(
                    targetName,
                    previewAssetName: option.previewImageName
                )
                currentIconName = PlatformAppIcon.currentAlternateIconName ?? targetName
            } catch {
                currentIconName = PlatformAppIcon.currentAlternateIconName
                #if DEBUG
                print("Failed to set alternate icon (\(targetName ?? "Classic")): \(error)")
                #endif
            }
        }
    }
}

private struct AppIconCard: View {
    let option: AppIconOption
    let isSelected: Bool
    let isLocked: Bool

    var body: some View {
        let content = VStack(spacing: 12) {
            HStack {
                Spacer()
                badgeView
            }
            .frame(height: 24)

            Image(option.previewImageName)
                .resizable()
                .scaledToFill()
                .frame(width: 68, height: 68)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
                }
                .shadow(color: .black.opacity(0.10), radius: 6, y: 3)

            VStack(spacing: 3) {
                Text(option.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text(option.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
            }
            .frame(minHeight: 34, alignment: .top)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity)

        if #available(iOS 26.0, macOS 26.0, *) {
            content
                .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(Color.kept, lineWidth: 2)
                    }
                }
        } else {
            content
                .background(
                    Color.platformSecondaryGroupedBackground,
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(
                            isSelected ? Color.kept : Color.platformSeparator.opacity(0.45),
                            lineWidth: isSelected ? 2 : 0.5
                        )
                }
        }
    }

    @ViewBuilder
    private var badgeView: some View {
        if isSelected {
            Image(systemName: "checkmark.circle.fill")
                .font(.title3)
                .foregroundStyle(Color.kept)
        } else if isLocked {
            Text(L10n.text("pro.badge"))
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.brand, in: Capsule(style: .continuous))
        } else if !option.isProOnly {
            Text(L10n.text("icon.freeBadge"))
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Color.kept)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.kept.opacity(0.14), in: Capsule(style: .continuous))
        } else {
            Circle()
                .strokeBorder(Color.secondary.opacity(0.45), lineWidth: 1.5)
                .frame(width: 20, height: 20)
        }
    }
}

private struct IconCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.18), value: configuration.isPressed)
    }
}
