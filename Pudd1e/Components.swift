// SPDX-License-Identifier: GPL-3.0-only
// Small settings-row components adapted from ErabiKit
// (https://github.com/rryam/ErabiKit, MIT License, rryam):
// SettingsRow / SettingsActionRow / AppVersionRow patterns —
// icon, title, optional detail, trailing value or chevron.
// Adapted to Pudd1e's Japanese UI, Dynamic Type and VoiceOver.
import SwiftUI

/// One design system for every screen, so lengths, text positions
/// and corner radii match everywhere like Apple's own apps:
/// 29pt row icons (Settings), 12pt icon-to-text, 2pt title-to-detail,
/// 44pt tap targets, 16pt image corners, capsule buttons.
enum DS {
    static let rowIcon: CGFloat = 29
    static let rowIconRadiusRatio: CGFloat = 0.24
    static let rowSpacing: CGFloat = 12
    static let textSpacing: CGFloat = 2
    static let tapTarget: CGFloat = 44
    /// Info-button tap width: the full 44pt tap target.
    static let infoWidth: CGFloat = 44
    static let imageRadius: CGFloat = 16
    static let emblem: CGFloat = 64
}

extension View {
    /// The one primary-action look: prominent capsule. Standalone
    /// calls add .controlSize(.large); in-row calls stay regular,
    /// matching Apple's button sizes in each context.
    func primaryAction() -> some View {
        buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
    }
    /// The one secondary-action look: bordered capsule, regular.
    func secondaryAction() -> some View {
        buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .controlSize(.regular)
    }
}

/// ErabiKit-style settings row: colored icon, title, detail,
/// trailing value text. Used for version / license / status rows.
struct SettingsValueRow: View {
    let title: String
    var detail: String? = nil
    var symbol: String? = nil
    var color: IconColor = .cyan
    let value: String

    var body: some View {
        HStack(spacing: 12) {
            if let symbol { RowIcon(symbol: symbol, color: color) }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).lineLimit(1).truncationMode(.tail)
                if let detail {
                    Text(detail).font(.footnote).foregroundStyle(.secondary)
                        .lineLimit(1).truncationMode(.tail)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(value).foregroundStyle(.secondary)
                .lineLimit(1).truncationMode(.tail)
                .multilineTextAlignment(.trailing)
                .fixedSize(horizontal: true, vertical: false)
                .layoutPriority(1)
        }
        .accessibilityElement(children: .combine)
    }
}

/// ErabiKit-style action row: whole row is the button, with an
/// optional disclosure chevron, like Settings action rows.
struct SettingsActionRow: View {
    let title: String
    var detail: String? = nil
    var symbol: String? = nil
    var color: IconColor = .cyan
    var role: ButtonRole? = nil
    var showChevron = false
    let action: () -> Void

    var body: some View {
        Button(role: role, action: action) {
            HStack(spacing: 12) {
                if let symbol { RowIcon(symbol: symbol, color: color) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .foregroundStyle(role == .destructive ? Color.red : Color.primary)
                        .lineLimit(1).truncationMode(.tail)
                    if let detail {
                        Text(detail).font(.footnote).foregroundStyle(.secondary)
                            .lineLimit(1).truncationMode(.tail)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .layoutPriority(1)
                if showChevron {
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

extension View {
    /// Row-icon plate: a flat coloured rounded square, the same
    /// size and corner radius for every row, like the Settings
    /// app. Liquid Glass belongs to the floating bars and
    /// controls; a glass surface on every scrolling row made
    /// scrolling and tab switching stutter and ghost on device.
    func rowIconPlate(color: Color, cornerRadius: CGFloat) -> some View {
        background(color,
                   in: RoundedRectangle(cornerRadius: cornerRadius,
                                        style: .continuous))
    }

    /// Accent-colour disc.
    func accentDisc(color: Color) -> some View {
        background(color, in: .circle)
    }

    /// Apply-bar buttons: glass styles.
    func applyBarSecondary() -> some View { buttonStyle(.glass) }
    func applyBarPrimary() -> some View { buttonStyle(.glassProminent) }
}
