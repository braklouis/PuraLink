import SwiftUI
import UIKit
import UniformTypeIdentifiers

@objc(ShareViewController)
final class ShareViewController: UIViewController {
    private var hostingController: UIHostingController<ShareExtensionView>?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGroupedBackground

        let rootView = makeRootView(sharedText: nil, isLoading: true)
        let host = UIHostingController(rootView: rootView)
        hostingController = host
        embedHostingController(host)

        Task { @MainActor [weak self] in
            guard let self else { return }
            let extracted = await self.extractSharedText(from: self.extensionContext)
            self.hostingController?.rootView = self.makeRootView(sharedText: extracted, isLoading: false)
        }
    }

    private func makeRootView(sharedText: String?, isLoading: Bool) -> ShareExtensionView {
        ShareExtensionView(
            sharedText: sharedText,
            isLoading: isLoading,
            onShare: { [weak self] text in
                self?.presentShareSheet(for: text)
            },
            onDismiss: { [weak self] in
                self?.dismissExtension()
            }
        )
    }

    private func embedHostingController(_ child: UIHostingController<ShareExtensionView>) {
        child.willMove(toParent: self)
        addChild(child)
        child.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(child.view)
        NSLayoutConstraint.activate([
            child.view.topAnchor.constraint(equalTo: view.topAnchor),
            child.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            child.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            child.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        child.didMove(toParent: self)
    }

    private func presentShareSheet(for text: String) {
        let activityController = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        if let popover = activityController.popoverPresentationController {
            popover.sourceView = view
            popover.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.maxY - 60, width: 1, height: 1)
            popover.permittedArrowDirections = [.down]
        }
        present(activityController, animated: true)
    }

    private func dismissExtension() {
        extensionContext?.completeRequest(returningItems: nil, completionHandler: nil)
    }

    private func extractSharedText(from context: NSExtensionContext?) async -> String? {
        guard let items = context?.inputItems as? [NSExtensionItem], !items.isEmpty else {
            return nil
        }

        var candidateTexts: [String] = []
        var candidateURLs: [URL] = []

        for item in items {
            if let contentText = item.attributedContentText?.string,
               !contentText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                candidateTexts.append(contentText)
            }

            guard let attachments = item.attachments else { continue }
            for provider in attachments {
                if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier),
                   let text = await loadText(from: provider) {
                    candidateTexts.append(text)
                }
                if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier),
                   let url = await loadURL(from: provider) {
                    candidateURLs.append(url)
                }
            }
        }

        if let textWithURL = candidateTexts.first(where: { LinkAnalyzer.extractURL(from: $0) != nil }) {
            return textWithURL
        }
        if let url = candidateURLs.first {
            return url.absoluteString
        }
        if let plainText = candidateTexts.first(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
            return plainText
        }
        return nil
    }

    private func loadURL(from provider: NSItemProvider) async -> URL? {
        guard let item = try? await provider.loadItem(forTypeIdentifier: UTType.url.identifier, options: nil) else {
            return nil
        }
        if let url = item as? URL {
            return url
        }
        if let text = item as? String {
            return URL(string: text.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        if let data = item as? Data,
           let text = String(data: data, encoding: .utf8) {
            return URL(string: text.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        return nil
    }

    private func loadText(from provider: NSItemProvider) async -> String? {
        guard let item = try? await provider.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) else {
            return nil
        }
        if let text = item as? String {
            return text
        }
        if let url = item as? URL {
            return url.absoluteString
        }
        if let data = item as? Data {
            return String(data: data, encoding: .utf8)
        }
        return nil
    }
}
