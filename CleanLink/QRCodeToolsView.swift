import SwiftUI
import CoreImage.CIFilterBuiltins
import PhotosUI
import UniformTypeIdentifiers
#if canImport(VisionKit)
import VisionKit
#endif
#if canImport(UIKit)
import UIKit
#endif
#if canImport(AppKit)
import AppKit
#endif

// MARK: - Clean QR Code Sheet

struct CleanQRCodeSheet: View {
    let cleanURL: String
    let removedCount: Int
    let platformName: String?

    @Environment(\.dismiss) private var dismiss
    @State private var copiedImage = false
    @State private var copyCount = 0
    @State private var copyResetTask: Task<Void, Never>?

    private let qrCGImage: CGImage?
    private let pngData: Data?

    init(cleanURL: String, removedCount: Int, platformName: String? = nil) {
        self.cleanURL = cleanURL
        self.removedCount = removedCount
        self.platformName = platformName
        let rendered = QRCodeImageRenderer.renderCGImage(for: cleanURL)
        self.qrCGImage = rendered
        self.pngData = rendered.flatMap { QRCodeImageRenderer.pngData(from: $0) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    statusPills

                    qrFrame

                    VStack(spacing: 6) {
                        Text(cleanURL)
                            .font(.caption.monospaced())
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.center)
                            .lineLimit(3)
                            .truncationMode(.middle)
                            .textSelection(.enabled)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .frame(maxWidth: .infinity)
                            .background(
                                Color.platformTertiaryFill,
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                            )

                        Text(L10n.text("qr.subtitle"))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }

                    actionButtons
                }
                .padding(20)
                .frame(maxWidth: 420)
                .frame(maxWidth: .infinity)
            }
            .background(Color.platformGroupedBackground)
            .navigationTitle(L10n.text("qr.title"))
            .platformInlineTitle()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.text("qr.done")) {
                        dismiss()
                    }
                }
            }
        }
        .sensoryFeedback(.success, trigger: copyCount)
    }

    private var statusPills: some View {
        HStack(spacing: 8) {
            if let platformName, !platformName.isEmpty {
                HStack(spacing: 5) {
                    Circle()
                        .fill(Color.accentColor)
                        .frame(width: 6, height: 6)
                    Text(L10n.text(platformName))
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(.primary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Color.platformSecondaryGroupedBackground,
                    in: Capsule(style: .continuous)
                )
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(Color.platformSeparator.opacity(0.45), lineWidth: 0.5)
                }
            }

            if removedCount > 0 {
                Label(L10n.format("qr.removedBadge", removedCount), systemImage: "sparkles")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(Color.brand)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.brand.opacity(0.12), in: Capsule(style: .continuous))
            } else {
                Label(L10n.text("qr.cleanBadge"), systemImage: "checkmark.seal.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.kept)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.kept.opacity(0.12), in: Capsule(style: .continuous))
            }
        }
    }

    private var qrFrame: some View {
        Group {
            if let qrCGImage {
                Image(decorative: qrCGImage, scale: 1.0)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 220, height: 220)
            } else {
                Image(systemName: "qrcode")
                    .font(.system(size: 84))
                    .foregroundStyle(.secondary)
                    .frame(width: 220, height: 220)
            }
        }
        .padding(18)
        .background(
            Color.white,
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(Color.platformSeparator.opacity(0.4), lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.08), radius: 14, y: 6)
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
        if let pngData, let qrCGImage {
            let previewImage = Image(decorative: qrCGImage, scale: 1.0)
            ShareLink(
                item: QRCodePNGTransfer(data: pngData),
                preview: SharePreview(L10n.text("qr.title"), image: previewImage)
            ) {
                Label(L10n.text("qr.share"), systemImage: "square.and.arrow.up")
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .padding(.horizontal, 12)
            }
            .buttonStyle(QRGradientButtonStyle())
        }
    }

    private var copyImageButton: some View {
        Button {
            copyQRImageToPasteboard()
        } label: {
            Label(
                copiedImage ? L10n.text("qr.copiedImage") : L10n.text("qr.copyImage"),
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
        .buttonStyle(QRSecondaryButtonStyle())
        .disabled(qrCGImage == nil)
    }

    private func copyQRImageToPasteboard() {
        guard let qrCGImage else { return }
        #if os(iOS)
        UIPasteboard.general.image = UIImage(cgImage: qrCGImage)
        #elseif os(macOS)
        let nsImage = NSImage(
            cgImage: qrCGImage,
            size: NSSize(width: qrCGImage.width, height: qrCGImage.height)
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

// MARK: - QR Scanner Sheet

struct QRScannerSheet: View {
    let onScanned: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var errorMessage: String?
    @State private var isDecodingPhoto = false

    init(onScanned: @escaping (String) -> Void) {
        self.onScanned = onScanned
    }

    var body: some View {
        NavigationStack {
            Group {
                #if os(iOS) && canImport(VisionKit)
                if DataScannerViewController.isSupported && DataScannerViewController.isAvailable {
                    liveCameraScannerView
                } else {
                    photoOnlyScannerView
                }
                #else
                photoOnlyScannerView
                #endif
            }
            .navigationTitle(L10n.text("qr.scanner.title"))
            .platformInlineTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.text("qr.scanner.cancel")) {
                        dismiss()
                    }
                }
            }
            .onChange(of: selectedPhotoItem) { _, newItem in
                guard let newItem else { return }
                decodePhotoItem(newItem)
            }
        }
    }

    #if os(iOS) && canImport(VisionKit)
    private var liveCameraScannerView: some View {
        ZStack(alignment: .bottom) {
            QRDataScannerRepresentable { payload in
                onScanned(payload)
                dismiss()
            }
            .ignoresSafeArea(edges: .bottom)

            VStack(spacing: 10) {
                if let errorMessage {
                    Text(errorMessage)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.brand.opacity(0.92), in: Capsule(style: .continuous))
                }

                VStack(spacing: 12) {
                    Text(L10n.text("qr.scanner.hint"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)

                    photoPickerButton
                }
                .padding(16)
                .frame(maxWidth: .infinity)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.22), lineWidth: 0.5)
                }
            }
            .padding(16)
        }
    }
    #endif

    private var photoOnlyScannerView: some View {
        VStack(spacing: 20) {
            Spacer()

            VStack(spacing: 14) {
                Image(systemName: "qrcode.viewfinder")
                    .font(.system(size: 52, weight: .medium))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.brand, Color.brandBright],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 88, height: 88)
                    .background(
                        Color.brand.opacity(0.10),
                        in: RoundedRectangle(cornerRadius: 22, style: .continuous)
                    )

                Text(L10n.text("qr.scanner.photoTitle"))
                    .font(.title3.weight(.semibold))

                Text(L10n.text("qr.scanner.photoSubtitle"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                if let errorMessage {
                    Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color.brand)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            Color.brand.opacity(0.12),
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                        )
                }

                photoPickerButton
                    .padding(.top, 4)
            }
            .padding(24)
            .frame(maxWidth: 420)
            .background(
                Color.platformSecondaryGroupedBackground,
                in: RoundedRectangle(cornerRadius: 20, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Color.platformSeparator.opacity(0.45), lineWidth: 0.5)
            }

            Spacer()
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.platformGroupedBackground)
    }

    private var photoPickerButton: some View {
        PhotosPicker(selection: $selectedPhotoItem, matching: .images, photoLibrary: .shared()) {
            HStack(spacing: 8) {
                if isDecodingPhoto {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Image(systemName: "photo.on.rectangle")
                }
                Text(L10n.text("qr.scanner.fromPhoto"))
            }
            .font(.subheadline.weight(.semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .padding(.horizontal, 14)
        }
        .buttonStyle(QRGradientButtonStyle())
        .disabled(isDecodingPhoto)
    }

    private func decodePhotoItem(_ item: PhotosPickerItem) {
        isDecodingPhoto = true
        errorMessage = nil
        Task {
            defer {
                isDecodingPhoto = false
                selectedPhotoItem = nil
            }
            guard let data = try? await item.loadTransferable(type: Data.self) else {
                errorMessage = L10n.text("qr.scanner.loadError")
                return
            }
            let decoded = await Task.detached(priority: .userInitiated) {
                QRCodeImageRenderer.decodeQRCode(from: data)
            }.value

            if let decoded, !decoded.isEmpty {
                onScanned(decoded)
                dismiss()
            } else {
                errorMessage = L10n.text("qr.scanner.notFound")
            }
        }
    }
}

// MARK: - VisionKit Live Camera Representable (iOS)

#if os(iOS) && canImport(VisionKit)
private final class QRScannerContainerViewController: UIViewController {
    let scanner: DataScannerViewController

    init(scanner: DataScannerViewController) {
        self.scanner = scanner
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        addChild(scanner)
        scanner.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scanner.view)
        NSLayoutConstraint.activate([
            scanner.view.topAnchor.constraint(equalTo: view.topAnchor),
            scanner.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scanner.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scanner.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        scanner.didMove(toParent: self)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if !scanner.isScanning {
            try? scanner.startScanning()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if scanner.isScanning {
            scanner.stopScanning()
        }
    }
}

private struct QRDataScannerRepresentable: UIViewControllerRepresentable {
    let onDetected: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onDetected: onDetected)
    }

    func makeUIViewController(context: Context) -> QRScannerContainerViewController {
        let controller = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: [.qr])],
            qualityLevel: .balanced,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false,
            isPinchToZoomEnabled: true,
            isGuidanceEnabled: true,
            isHighlightingEnabled: true
        )
        controller.delegate = context.coordinator
        return QRScannerContainerViewController(scanner: controller)
    }

    func updateUIViewController(_ uiViewController: QRScannerContainerViewController, context: Context) {
        if uiViewController.viewIfLoaded?.window != nil && !uiViewController.scanner.isScanning {
            try? uiViewController.scanner.startScanning()
        }
    }

    static func dismantleUIViewController(_ uiViewController: QRScannerContainerViewController, coordinator: Coordinator) {
        uiViewController.scanner.stopScanning()
    }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        private let onDetected: (String) -> Void
        private var didDeliver = false

        init(onDetected: @escaping (String) -> Void) {
            self.onDetected = onDetected
        }

        func dataScanner(
            _ dataScanner: DataScannerViewController,
            didAdd addedItems: [RecognizedItem],
            allItems: [RecognizedItem]
        ) {
            deliverFirstPayload(from: addedItems)
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didTapOn item: RecognizedItem) {
            deliverFirstPayload(from: [item])
        }

        private func deliverFirstPayload(from items: [RecognizedItem]) {
            guard !didDeliver else { return }
            for item in items {
                if case .barcode(let barcode) = item,
                   let payload = barcode.payloadStringValue,
                   !payload.isEmpty {
                    didDeliver = true
                    onDetected(payload)
                    return
                }
            }
        }
    }
}
#endif

// MARK: - CoreImage QR Helpers

private enum QRCodeImageRenderer {
    private static let ciContext = CIContext()

    static func renderCGImage(
        for text: String,
        moduleScale: Int = 12,
        quietZoneModules: Int = 2
    ) -> CGImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"

        guard let outputImage = filter.outputImage,
              let rawCG = ciContext.createCGImage(outputImage, from: outputImage.extent) else {
            return nil
        }

        let moduleWidth = rawCG.width
        let moduleHeight = rawCG.height
        let totalWidth = (moduleWidth + quietZoneModules * 2) * moduleScale
        let totalHeight = (moduleHeight + quietZoneModules * 2) * moduleScale
        guard totalWidth > 0, totalHeight > 0 else { return nil }

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let cgContext = CGContext(
            data: nil,
            width: totalWidth,
            height: totalHeight,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }

        cgContext.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        cgContext.fill(CGRect(x: 0, y: 0, width: totalWidth, height: totalHeight))
        cgContext.interpolationQuality = .none

        let drawRect = CGRect(
            x: quietZoneModules * moduleScale,
            y: quietZoneModules * moduleScale,
            width: moduleWidth * moduleScale,
            height: moduleHeight * moduleScale
        )
        cgContext.draw(rawCG, in: drawRect)
        return cgContext.makeImage()
    }

    static func pngData(from cgImage: CGImage) -> Data? {
        #if os(iOS)
        return UIImage(cgImage: cgImage).pngData()
        #elseif os(macOS)
        let rep = NSBitmapImageRep(cgImage: cgImage)
        return rep.representation(using: .png, properties: [:])
        #else
        return nil
        #endif
    }

    nonisolated static func decodeQRCode(from data: Data) -> String? {
        guard let ciImage = CIImage(data: data, options: [.applyOrientationProperty: true]) ?? CIImage(data: data) else {
            return nil
        }
        let detector = CIDetector(
            ofType: CIDetectorTypeQRCode,
            context: nil,
            options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]
        )
        let features = detector?.features(in: ciImage) ?? []
        for feature in features {
            if let qr = feature as? CIQRCodeFeature,
               let message = qr.messageString,
               !message.isEmpty {
                return message
            }
        }
        return nil
    }
}

private struct QRCodePNGTransfer: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { item in
            item.data
        }
    }
}

private struct QRGradientButtonStyle: ButtonStyle {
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

private struct QRSecondaryButtonStyle: ButtonStyle {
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
