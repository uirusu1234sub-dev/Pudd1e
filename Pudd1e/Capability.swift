// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — which build this is, which access routes exist, and
// which menus are usable on this OS with the selected route.
//
// Two IPAs share this code base:
//   current  iOS 26+   real Liquid Glass, widget extension
//   legacy   iOS 16-25 same tabs / order / wording, system
//                      materials of the older OS, widget extension
// Menus that cannot work here stay visible but greyed out, with
// a short reason, so the layout never changes between builds —
// only availability does. Routes that are not implemented in
// this app are listed the same way: visible, greyed, explained,
// and never silently substituted with another route.
import Foundation
import SwiftUI
import UIKit

// MARK: - OS version

struct OSVersion: Comparable, Equatable {
    var major: Int
    var minor: Int
    var patch: Int

    init(_ major: Int, _ minor: Int = 0, _ patch: Int = 0) {
        self.major = major
        self.minor = minor
        self.patch = patch
    }

    static var current: OSVersion {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        return OSVersion(v.majorVersion, v.minorVersion, v.patchVersion)
    }

    var text: String {
        patch == 0 ? "\(major).\(minor)" : "\(major).\(minor).\(patch)"
    }

    static func < (lhs: OSVersion, rhs: OSVersion) -> Bool {
        (lhs.major, lhs.minor, lhs.patch) < (rhs.major, rhs.minor, rhs.patch)
    }
}

// MARK: - Build variant

enum AppVariant: String {
    case current
    case legacy

    static var thisBuild: AppVariant {
        #if LEGACY_OS
        return .legacy
        #else
        return .current
        #endif
    }

    /// The variant a device on `os` should install.
    static func forOS(_ os: OSVersion) -> AppVariant {
        os >= OSVersion(26) ? .current : .legacy
    }

    var label: String {
        switch self {
        case .current: return L("現行版（iOS 26以降）")
        case .legacy: return L("旧OS版（iOS 16〜25）")
        }
    }

    var supportedRangeText: String {
        switch self {
        case .current: return L("iOS 26以降")
        case .legacy: return L("iOS 16.0〜25.x")
        }
    }

    /// IPA file name for a version, e.g. Pudd1e-2.13.0.ipa /
    /// Pudd1e-2.13.0-legacy.ipa. The two never share a name, so
    /// downloads and update checks cannot mix them up.
    func ipaFileName(version: String) -> String {
        switch self {
        case .current: return "Pudd1e-\(version).ipa"
        case .legacy: return "Pudd1e-\(version)-legacy.ipa"
        }
    }
}

// MARK: - Access routes

/// Mirrors GXAccessRoute in GXHotd0gAccess.h. Values 3...7 are
/// catalogue entries only: this app does not implement them, so
/// they are shown greyed out and selecting one (for example a
/// value stored by another build) stops safely instead of
/// falling back to a different route.
enum AccessRouteOption: Int, CaseIterable, Identifiable {
    case auto = 0
    case hotd0g = 1
    case worseQuery = 2
    case badQuery = 3
    case sparseRestore = 4
    case bookRestore = 5
    case macDirtyCow = 6
    case kfd = 7

    var id: Int { rawValue }

    var name: String {
        switch self {
        case .auto: return L("自動")
        case .hotd0g: return "hotd0g"
        case .worseQuery: return "worse_query"
        case .badQuery: return "bad_query"
        case .sparseRestore: return "SparseRestore"
        case .bookRestore: return "BookRestore"
        case .macDirtyCow: return "MacDirtyCow"
        case .kfd: return "KFD"
        }
    }

    /// OS range the route is documented for. Shown next to the
    /// name so it is obvious which build / OS it belongs to.
    var rangeText: String {
        switch self {
        case .auto: return L("この端末に合わせて選択")
        case .hotd0g: return "iOS 15.0〜27.3"
        case .worseQuery: return L("iOS 27.2まで")
        case .badQuery: return "iOS 26.0〜26.6.1"
        case .sparseRestore: return "iOS 17.0〜18.1.1"
        case .bookRestore: return "iOS 18.2〜26.1"
        case .macDirtyCow: return "iOS 16.0〜16.1.2"
        case .kfd: return "iOS 16.0〜16.5"
        }
    }

    var isImplemented: Bool {
        switch self {
        case .auto, .hotd0g, .worseQuery: return true
        default: return false
        }
    }

    /// Whether the route can be selected on `os`, and if not, why.
    func availability(on os: OSVersion) -> Gate {
        switch self {
        case .auto, .hotd0g:
            return .enabled
        case .worseQuery:
            if os >= OSVersion(27, 3) {
                return .disabled(L("iOS 27.3以降では使えません。自動かhotd0gを選んでください。"))
            }
            return .enabled
        default:
            return .disabled(rangeText + L("向けの経路です。このIPAでは使えません。"))
        }
    }
}

// MARK: - Feature gates

/// A menu / preset is either usable, or greyed out with the
/// reason shown in place of (or under) its detail text.
struct Gate: Equatable {
    var enabled: Bool
    var reason: String?

    static let enabled = Gate(enabled: true, reason: nil)
    static func disabled(_ reason: String) -> Gate {
        Gate(enabled: false, reason: reason)
    }
}

enum Capability {
    /// Gate for a Tools menu item.
    static func toolGate(_ route: ToolRoute,
                         os: OSVersion = .current,
                         selectedRoute: Int) -> Gate {
        switch route {
        case .island:
            // Live Activities (and the widget extension in both
            // IPAs) need iOS 16.1. On iOS 16.0 the menu stays,
            // greyed, instead of disappearing.
            if os < OSVersion(16, 1) {
                return .disabled(L("iOS 16.1以降で使えます。"))
            }
            return .enabled
        case .keys, .files, .apps, .spoof:
            // These read or write through the access layer, so a
            // route that cannot run on this OS greys them out.
            // Diagnostics stays enabled so the route can be fixed.
            return accessGate(os: os, selectedRoute: selectedRoute)
        default:
            return .enabled
        }
    }

    /// Gate for anything that needs the access layer to work.
    static func accessGate(os: OSVersion = .current,
                           selectedRoute: Int) -> Gate {
        guard let option = AccessRouteOption(rawValue: selectedRoute) else {
            return .disabled(L("選択中の経路はこのOSでは使えません。「診断と設定」で自動に戻してください。"))
        }
        let gate = option.availability(on: os)
        if gate.enabled { return .enabled }
        return .disabled(L("選択中の経路はこのOSでは使えません。「診断と設定」で自動に戻してください。"))
    }

    /// Gate for a preset toggle. Only clear OS floors are gated;
    /// hardware-dependent presets stay selectable and explain
    /// themselves in their info sheet, as before.
    static func presetGate(_ preset: Preset,
                           os: OSVersion = .current,
                           selectedRoute: Int) -> Gate {
        let access = accessGate(os: os, selectedRoute: selectedRoute)
        if !access.enabled { return access }
        switch preset.id {
        case "liquidGlass":
            if os < OSVersion(26) {
                return .disabled(L("iOS 26以降で使えます。旧OS版では使えません。"))
            }
        case "ai", "generative", "siriAIMode", "packAI":
            if os < OSVersion(18, 1) {
                return .disabled(L("iOS 18.1以降で使えます。"))
            }
        case "cameraControl":
            if os < OSVersion(18) {
                return .disabled(L("iOS 18以降で使えます。"))
            }
        case "actionButton":
            if os < OSVersion(17) {
                return .disabled(L("iOS 17以降で使えます。"))
            }
        default:
            break
        }
        return .enabled
    }
}

// MARK: - Route selection UI (Settings + Diagnostics)

/// The one route list, shared by the settings sheet and
/// Diagnostics so both places look and behave the same.
/// Unusable routes are greyed out with their reason and cannot
/// be selected; the current selection keeps its checkmark even
/// if it has become unusable, so the state is never hidden.
struct AccessRouteSection: View {
    @EnvironmentObject var store: Store

    var body: some View {
        Section {
            ForEach(AccessRouteOption.allCases) { option in
                let gate = option.availability(on: .current)
                Button {
                    store.accessRoute = option.rawValue
                } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(option.name)
                                .foregroundStyle(gate.enabled ? Color.primary : Color.secondary)
                            Text(gate.reason ?? option.rangeText)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .layoutPriority(1)
                        if store.accessRoute == option.rawValue {
                            Image(systemName: "checkmark")
                                .fontWeight(.semibold)
                                .foregroundStyle(gate.enabled ? Color.accentColor : Color.secondary)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(!gate.enabled)
                .opacity(gate.enabled ? 1 : 0.45)
                .accessibilityLabel(option.name)
                .accessibilityHint(gate.reason ?? option.rangeText)
            }
        } header: {
            Text(L("アクセス経路"))
        } footer: {
            Text(L("使えない経路はグレーで表示されます。迷ったら自動のままにしてください。"))
        }
    }
}

// MARK: - SF Symbol compatibility

/// SF Symbols added after iOS 16 render as blank space on the
/// legacy build. Resolve every row symbol through here so an
/// unknown glyph falls back to a close older one instead of an
/// empty plate. On the current build every name resolves as-is.
func compatSymbol(_ name: String) -> String {
    if UIImage(systemName: name) != nil { return name }
    switch name {
    case "brain.head.profile": return "brain"
    case "button.programmable": return "button.horizontal"
    case "camera.aperture": return "camera.fill"
    case "capsule.portrait.fill": return "capsule.fill"
    case "circle.dashed.inset.fill": return "circle.dashed"
    case "circle.dotted": return "circle.dashed"
    case "gauge.with.dots.needle.33percent",
         "gauge.with.dots.needle.67percent": return "gauge"
    case "globe.americas.fill", "globe.asia.australia.fill": return "globe"
    case "iphone.gen3": return "iphone"
    case "list.bullet.clipboard.fill": return "list.bullet.clipboard"
    case "square.3.layers.3d.top.filled": return "square.3.layers.3d"
    case "sun.max.trianglebadge.exclamationmark.fill":
        return "exclamationmark.triangle.fill"
    case "terminal.fill": return "terminal"
    case "wand.and.stars": return "sparkles"
    default: return "circle.fill"
    }
}
