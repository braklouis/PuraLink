import SwiftUI
import CoreImage.CIFilterBuiltins
import UniformTypeIdentifiers
#if canImport(UIKit)
import UIKit
#endif
#if canImport(AppKit)
import AppKit
#endif

struct PrivacyShareCardSheet: View {
    let linksCleaned: Int
    let paramsRemoved: Int

    @Environment(\.dismiss) private var dismiss
    @State private var selectedTheme: PosterTheme = .obsidian
    @State private var renderedCGImage: CGImage?
    @State private var renderedPNGData: Data?
    @State private var copiedImage = false
    @State private var copyCount = 0
    @State private var copyResetTask: Task<Void, Never>?

    init(linksCleaned: Int, paramsRemoved: Int) {
        self.linksCleaned = linksCleaned
        self.paramsRemoved = paramsRemoved
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    themePicker

                    PrivacyPosterCanvas(
                        theme: selectedTheme,
                        linksCleaned: linksCleaned,
                        paramsRemoved: paramsRemoved
                    )
                    .aspectRatio(3.0 / 4.0, contentMode: .fit)
                    .frame(maxWidth: 340)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .shadow(color: selectedTheme.shadowColor, radius: 22, y: 10)

                    actionButtons
                        .frame(maxWidth: 340)
                }
                .padding(20)
                .frame(maxWidth: .infinity)
            }
            .background(Color.platformGroupedBackground)
            .navigationTitle(L10n.text("poster.title"))
            .platformInlineTitle()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.text("poster.done")) {
                        dismiss()
                    }
                }
            }
            .onAppear {
                renderPosterImage()
            }
            .onChange(of: selectedTheme) { _, _ in
                renderPosterImage()
            }
        }
        .sensoryFeedback(.success, trigger: copyCount)
    }

    private var themePicker: some View {
        HStack(spacing: 8) {
            ForEach(PosterTheme.allCases) { theme in
                let isSelected = theme == selectedTheme
                Button {
                    withAnimation(.snappy(duration: 0.22)) {
                        selectedTheme = theme
                    }
                } label: {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(theme.swatchGradient)
                            .frame(width: 14, height: 14)
                            .overlay {
                                Circle()
                                    .strokeBorder(Color.white.opacity(0.45), lineWidth: 0.75)
                            }

                        Text(theme.title)
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                    }
                    .foregroundStyle(isSelected ? Color.primary : Color.secondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        isSelected ? Color.platformSecondaryGroupedBackground : Color.platformTertiaryFill,
                        in: Capsule(style: .continuous)
                    )
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(
                                isSelected ? theme.accentColor : Color.platformSeparator.opacity(0.35),
                                lineWidth: isSelected ? 1.5 : 0.5
                            )
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var actionButtons: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) {
                shareButton
                copyImageButton
            }
            VStack(spacing: 10) {
                shareButton
                copyImageButton
            }
        }
        .animation(.snappy(duration: 0.22), value: copiedImage)
    }

    @ViewBuilder
    private var shareButton: some View {
        if let renderedPNGData, let renderedCGImage {
            let previewImage = Image(decorative: renderedCGImage, scale: 1.0)
            ShareLink(
                item: PosterPNGTransfer(data: renderedPNGData),
                preview: SharePreview(L10n.text("poster.title"), image: previewImage)
            ) {
                Label(L10n.text("poster.share"), systemImage: "square.and.arrow.up")
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .padding(.horizontal, 12)
            }
            .buttonStyle(PosterGradientButtonStyle())
        }
    }

    private var copyImageButton: some View {
        Button {
            copyPosterToPasteboard()
        } label: {
            Label(
                copiedImage ? L10n.text("poster.copiedImage") : L10n.text("poster.copyImage"),
                systemImage: copiedImage ? "checkmark" : "doc.on.doc"
            )
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .padding(.horizontal, 12)
            .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(PosterSecondaryButtonStyle())
        .disabled(renderedCGImage == nil)
    }

    @MainActor
    private func renderPosterImage() {
        let poster = PrivacyPosterCanvas(
            theme: selectedTheme,
            linksCleaned: linksCleaned,
            paramsRemoved: paramsRemoved
        )
        .frame(width: 360, height: 480)

        let renderer = ImageRenderer(content: poster)
        renderer.scale = 3.0
        renderer.isOpaque = true

        guard let cgImage = renderer.cgImage else {
            renderedCGImage = nil
            renderedPNGData = nil
            return
        }
        renderedCGImage = cgImage
        renderedPNGData = posterPNGData(from: cgImage)
    }

    private func posterPNGData(from cgImage: CGImage) -> Data? {
        #if os(iOS)
        return UIImage(cgImage: cgImage).pngData()
        #elseif os(macOS)
        return NSBitmapImageRep(cgImage: cgImage).representation(using: .png, properties: [:])
        #else
        return nil
        #endif
    }

    private func copyPosterToPasteboard() {
        guard let cgImage = renderedCGImage else { return }
        #if os(iOS)
        UIPasteboard.general.image = UIImage(cgImage: cgImage)
        #elseif os(macOS)
        let nsImage = NSImage(
            cgImage: cgImage,
            size: NSSize(width: cgImage.width, height: cgImage.height)
        )
        NSPasteboard.general.clearContents()
        NSPasteboard.general.writeObjects([nsImage])
        #endif

        copiedImage = true
        copyCount += 1
        copyResetTask?.cancel()
        copyResetTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled else { return }
            copiedImage = false
        }
    }
}

// MARK: - Themes & Poster Canvas

private enum PosterTheme: String, CaseIterable, Identifiable {
    case obsidian
    case burntAmber
    case emerald

    var id: String { rawValue }

    var title: String {
        switch self {
        case .obsidian: return L10n.text("poster.theme.obsidian")
        case .burntAmber: return L10n.text("poster.theme.burntAmber")
        case .emerald: return L10n.text("poster.theme.emerald")
        }
    }

    var backgroundGradient: LinearGradient {
        switch self {
        case .obsidian:
            return LinearGradient(
                colors: [
                    Color(red: 0.06, green: 0.07, blue: 0.10),
                    Color(red: 0.10, green: 0.12, blue: 0.17),
                    Color(red: 0.05, green: 0.06, blue: 0.09)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .burntAmber:
            return LinearGradient(
                colors: [
                    Color(red: 0.16, green: 0.06, blue: 0.02),
                    Color(red: 0.42, green: 0.14, blue: 0.04),
                    Color(red: 0.22, green: 0.07, blue: 0.02)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .emerald:
            return LinearGradient(
                colors: [
                    Color(red: 0.02, green: 0.15, blue: 0.10),
                    Color(red: 0.04, green: 0.28, blue: 0.20),
                    Color(red: 0.02, green: 0.13, blue: 0.09)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    var accentColor: Color {
        switch self {
        case .obsidian: return Color.brandBright
        case .burntAmber: return Color(red: 0.98, green: 0.62, blue: 0.28)
        case .emerald: return Color(red: 0.20, green: 0.83, blue: 0.60)
        }
    }

    var secondaryAccentColor: Color {
        switch self {
        case .obsidian: return Color(red: 0.20, green: 0.83, blue: 0.60)
        case .burntAmber: return Color(red: 0.99, green: 0.80, blue: 0.54)
        case .emerald: return Color(red: 0.55, green: 0.95, blue: 0.78)
        }
    }

    var swatchGradient: LinearGradient {
        LinearGradient(
            colors: [accentColor, secondaryAccentColor],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var shadowColor: Color {
        switch self {
        case .obsidian: return Color.black.opacity(0.28)
        case .burntAmber: return Color.brand.opacity(0.32)
        case .emerald: return Color(red: 0.04, green: 0.35, blue: 0.22).opacity(0.32)
        }
    }
}

private struct PrivacyPosterCanvas: View {
    let theme: PosterTheme
    let linksCleaned: Int
    let paramsRemoved: Int

    private static let watermarkQR: CGImage? = {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data("https://github.com/zhuziming/CleanLink".utf8)
        filter.correctionLevel = "L"
        guard let output = filter.outputImage else { return nil }
        return CIContext().createCGImage(output, from: output.extent)
    }()

    var body: some View {
        ZStack {
            theme.backgroundGradient

            Circle()
                .fill(theme.accentColor.opacity(0.24))
                .frame(width: 240, height: 240)
                .blur(radius: 65)
                .offset(x: 90, y: -150)

            Circle()
                .fill(theme.secondaryAccentColor.opacity(0.16))
                .frame(width: 220, height: 220)
                .blur(radius: 60)
                .offset(x: -95, y: 155)

            VStack(alignment: .leading, spacing: 0) {
                headerRow

                Spacer(minLength: 16)

                metricsSection

                Spacer(minLength: 16)

                privacySealBanner

                Spacer(minLength: 14)

                footerRow
            }
            .padding(24)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
        }
    }

    private var headerRow: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.brand, Color.brandBright],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 40, height: 40)

                Image(systemName: "link")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
            }
            .shadow(color: Color.brand.opacity(0.35), radius: 8, y: 3)

            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.text("poster.footerBrand"))
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.white)

                Text(L10n.text("poster.tagline"))
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(1.1)
                    .foregroundStyle(Color.white.opacity(0.66))
            }

            Spacer()

            Image(systemName: "checkmark.shield.fill")
                .font(.title3)
                .foregroundStyle(theme.secondaryAccentColor)
        }
    }

    private var metricsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            metricBlock(
                value: paramsRemoved,
                label: L10n.text("poster.paramsRemoved"),
                accent: theme.accentColor,
                isHero: true
            )

            metricBlock(
                value: linksCleaned,
                label: L10n.text("poster.linksCleaned"),
                accent: theme.secondaryAccentColor,
                isHero: false
            )
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color.white.opacity(0.07),
            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.75)
        }
    }

    private func metricBlock(value: Int, label: String, accent: Color, isHero: Bool) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("\(value)")
                .font(.system(size: isHero ? 50 : 34, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(isHero ? AnyShapeStyle(LinearGradient(colors: [.white, accent], startPoint: .topLeading, endPoint: .bottomTrailing)) : AnyShapeStyle(Color.white))
                .lineLimit(1)
                .minimumScaleFactor(0.65)

            HStack(spacing: 6) {
                Circle()
                    .fill(accent)
                    .frame(width: 6, height: 6)
                Text(label)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color.white.opacity(0.78))
            }
        }
    }

    private var privacySealBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "lock.shield.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(theme.secondaryAccentColor)

            Text(L10n.text("poster.seal"))
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Color.white.opacity(0.9))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color.white.opacity(0.08),
            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(theme.secondaryAccentColor.opacity(0.32), lineWidth: 0.75)
        }
    }

    private var footerRow: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(L10n.text("poster.footerBrand"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.white.opacity(0.88))

                Text(L10n.text("poster.footerNote"))
                    .font(.caption2)
                    .foregroundStyle(Color.white.opacity(0.55))
            }

            Spacer()

            if let qrCG = Self.watermarkQR {
                Image(decorative: qrCG, scale: 1.0)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 34, height: 34)
                    .padding(4)
                    .background(
                        Color.white.opacity(0.92),
                        in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                    )
                    .opacity(0.86)
            }
        }
    }
}

private struct PosterPNGTransfer: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { item in
            item.data
        }
    }
}

private struct PosterGradientButtonStyle: ButtonStyle {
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

private struct PosterSecondaryButtonStyle: ButtonStyle {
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
