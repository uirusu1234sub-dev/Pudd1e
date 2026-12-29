// SPDX-License-Identifier: GPL-3.0-only
// Small settings-row components adapted from ErabiKit
// (https://github.com/rryam/ErabiKit, MIT License, rryam):
// SettingsRow / SettingsActionRow / AppVersionRow patterns —
// icon, title, optional detail, trailing value or chevron.
// Adapted to poth0le's Japanese UI, Dynamic Type and VoiceOver.
import SwiftUI

/// ErabiKit-style settings row: colored icon, title, detail,
/// trailing value text. Used for version / license / status rows.
struct SettingsValueRow: View {
    let title: String
    var detail: String? = nil
    var symbol: String? = nil
    var color: Color = .accentColor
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
            .layoutPriority(1)
            Text(value).foregroundStyle(.secondary)
                .lineLimit(1).truncationMode(.tail)
                .multilineTextAlignment(.trailing)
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
    var color: Color = .accentColor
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
