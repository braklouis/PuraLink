import SwiftUI

struct PrivacyPolicySheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    headerCard

                    policyCard(
                        icon: "cpu.fill",
                        tint: Color.kept,
                        title: L10n.text("privacy.section.local.title"),
                        body: L10n.text("privacy.section.local.body")
                    )

                    policyCard(
                        icon: "network.slash",
                        tint: Color.brand,
                        title: L10n.text("privacy.section.network.title"),
                        body: L10n.text("privacy.section.network.body")
                    )

                    policyCard(
                        icon: "camera.viewfinder",
                        tint: Color.brandBright,
                        title: L10n.text("privacy.section.camera.title"),
                        body: L10n.text("privacy.section.camera.body")
                    )

                    policyCard(
                        icon: "externaldrive.badge.checkmark",
                        tint: Color.kept,
                        title: L10n.text("privacy.section.storage.title"),
                        body: L10n.text("privacy.section.storage.body")
                    )
                }
                .padding(16)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
            }
            .background(Color.platformGroupedBackground)
            .navigationTitle(L10n.text("privacy.title"))
            .platformInlineTitle()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.text("settings.done")) {
                        dismiss()
                    }
                }
            }
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Label(L10n.text("privacy.badge"), systemImage: "hand.raised.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.kept)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.kept.opacity(0.14), in: Capsule(style: .continuous))

                Spacer()
            }

            Text(L10n.text("privacy.summary"))
                .font(.subheadline)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.platformSecondaryGroupedBackground, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.platformSeparator.opacity(0.45), lineWidth: 0.5)
        }
    }

    private func policyCard(icon: String, tint: Color, title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(tint)
                    .frame(width: 30, height: 30)
                    .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)
            }

            Text(body)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.platformSecondaryGroupedBackground, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.platformSeparator.opacity(0.45), lineWidth: 0.5)
        }
    }
}
