// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — legacy-build compatibility shims (iOS 16-25).
//
// The current build (iOS 26+) uses the real system APIs and
// none of this file. The legacy build keeps the same screens,
// order and wording, substituting the closest older system
// behaviour where an API does not exist yet:
//   ContentUnavailableView  iOS 17+  -> same layout, hand-built
//   sensoryFeedback         iOS 17+  -> selection haptic
//   Liquid Glass plates     iOS 26+  -> flat system-colour plate
// Nothing here imitates Liquid Glass; the legacy build simply
// looks like a normal app of its OS generation.
import SwiftUI
import UIKit

#if LEGACY_OS

/// Stand-in for SwiftUI's ContentUnavailableView (iOS 17+),
/// matching its layout: large secondary symbol, headline,
/// secondary description, centered in the row.
struct ContentUnavailableView: View {
    private let title: String
    private let systemImage: String
    private let descriptionView: AnyView?

    init(_ title: String, systemImage: String, description: Text? = nil) {
        self.title = title
        self.systemImage = systemImage
        self.descriptionView = description.map { AnyView($0) }
    }

    static func search(text: String) -> ContentUnavailableView {
        ContentUnavailableView(
            L("結果がありません"),
            systemImage: "magnifyingglass",
            description: Text(L("「\(text)」の検索結果はありません。")))
    }

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: compatSymbol(systemImage))
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(title)
                .font(.headline)
                .multilineTextAlignment(.center)
            if let descriptionView {
                descriptionView
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }
}

enum LegacySensoryFeedback {
    case selection
}

extension View {
    /// Stand-in for sensoryFeedback(_:trigger:) (iOS 17+).
    func sensoryFeedback<T: Equatable>(_ feedback: LegacySensoryFeedback,
                                       trigger: T) -> some View {
        onChange(of: trigger) { _ in
            UISelectionFeedbackGenerator().selectionChanged()
        }
    }
}

#endif

extension View {
    /// Row-icon plate: real Liquid Glass on the current build,
    /// a flat system-colour rounded square on the legacy build.
    /// Same size and corner radius either way.
    #if LEGACY_OS
    func rowIconPlate(color: Color, cornerRadius: CGFloat) -> some View {
        background(color, in: RoundedRectangle(cornerRadius: cornerRadius,
                                              style: .continuous))
    }
    #else
    func rowIconPlate(color: Color, cornerRadius: CGFloat) -> some View {
        glassEffect(.regular.tint(color),
                    in: RoundedRectangle(cornerRadius: cornerRadius,
                                         style: .continuous))
    }
    #endif

    /// Accent-colour disc: glass circle on the current build,
    /// filled circle on the legacy build.
    #if LEGACY_OS
    func accentDisc(color: Color) -> some View {
        background(color, in: .circle)
    }
    #else
    func accentDisc(color: Color) -> some View {
        glassEffect(.regular.tint(color), in: .circle)
    }
    #endif

    /// Apply-bar buttons: glass styles on the current build,
    /// bordered capsule styles on the legacy build.
    #if LEGACY_OS
    func applyBarSecondary() -> some View { secondaryAction() }
    func applyBarPrimary() -> some View { primaryAction() }
    #else
    func applyBarSecondary() -> some View { buttonStyle(.glass) }
    func applyBarPrimary() -> some View { buttonStyle(.glassProminent) }
    #endif
}
