// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — access route selection (Settings + Diagnostics).
// Selectable routes are Auto / hotd0g / worse_query.
import Foundation
import SwiftUI

/// Mirrors GXAccessRoute in GXHotd0gAccess.h.
enum AccessRouteOption: Int, CaseIterable, Identifiable {
    case auto = 0
    case hotd0g = 1
    case worseQuery = 2

    var id: Int { rawValue }

    var name: String {
        switch self {
        case .auto: return L("自動")
        case .hotd0g: return "hotd0g"
        case .worseQuery: return "worse_query"
        }
    }

    var detailText: String {
        switch self {
        case .auto: return L("この端末に合わせて選択")
        case .hotd0g: return "iOS 15.0〜27.3"
        case .worseQuery: return L("iOS 27.2まで")
        }
    }
}

/// The one route list, shared by the settings sheet and
/// Diagnostics so both places look and behave the same.
struct AccessRouteSection: View {
    @EnvironmentObject var store: Store

    var body: some View {
        Section {
            ForEach(AccessRouteOption.allCases) { option in
                Button {
                    store.accessRoute = option.rawValue
                } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(option.name)
                                .foregroundStyle(Color.primary)
                            Text(option.detailText)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .layoutPriority(1)
                        if store.accessRoute == option.rawValue {
                            Image(systemName: "checkmark")
                                .fontWeight(.semibold)
                                .foregroundStyle(Color.accentColor)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(option.name)
                .accessibilityHint(option.detailText)
            }
        } header: {
            Text(L("アクセス経路"))
        } footer: {
            Text(L("迷ったら自動のままにしてください。"))
        }
    }
}
