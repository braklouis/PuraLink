import AppIntents
import Foundation

struct CleanLinkIntent: AppIntent {
    static var title: LocalizedStringResource = "PuraLink"
    static var description = IntentDescription("Strip tracking parameters from a link or share text locally on device.")
    static var openAppWhenRun: Bool = false

    @Parameter(title: "Link or Share Text")
    var input: String

    @Parameter(title: "Keep Title Text", default: false)
    var preserveTitle: Bool

    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        if let batch = LinkAnalyzer.analyzeBatch(input) {
            let output = preserveTitle ? batch.cleanedText : batch.cleanedLinksOnly
            let removedCount = batch.totalRemovedCount
            SharedDefaults.recordCleanedStats(removedCount: removedCount)
            let dialogText = removedCount > 0
                ? L10n.format("shortcuts.dialog.batchCleaned", batch.items.count, removedCount)
                : L10n.format("shortcuts.dialog.batchClean", batch.items.count)
            return .result(value: output, dialog: IntentDialog(stringLiteral: dialogText))
        }

        guard let analysis = LinkAnalyzer.analyze(input) else {
            throw CleanLinkIntentError.noValidLink
        }

        let output = analysis.cleanedOutput(removing: analysis.defaultRemoved, preserveTitle: preserveTitle)
        let removedCount = analysis.defaultRemoved.count
            + (analysis.unwrappedFrom != nil ? 1 : 0)
            + (analysis.strippedPathSegment != nil ? 1 : 0)
        SharedDefaults.recordCleanedStats(removedCount: removedCount)

        let dialogText = removedCount > 0
            ? L10n.format("shortcuts.dialog.cleaned", removedCount)
            : L10n.text("shortcuts.dialog.clean")
        return .result(value: output, dialog: IntentDialog(stringLiteral: dialogText))
    }
}

struct CleanLinkShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: CleanLinkIntent(),
            phrases: [
                "Clean a link with \(.applicationName)",
                "Remove tracking parameters with \(.applicationName)"
            ],
            shortTitle: "PuraLink",
            systemImageName: "link"
        )
    }
}

private enum CleanLinkIntentError: Error, CustomLocalizedStringResourceConvertible {
    case noValidLink

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .noValidLink:
            return LocalizedStringResource(stringLiteral: L10n.text("shortcuts.error.noValidLink"))
        }
    }
}
