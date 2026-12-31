// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — tab and tool routing.
import SwiftUI

enum ToolRoute: String, Hashable, CaseIterable {
    case profilesAndCode, feedback, languageFeedback, betaAutoTest, betaEffectPlayback, betaPhotoReadTest, individualSettings, files, apps, backups, history
    case wallpaper
    case diagnostics, appearance, log
    case spoof, candidates, moreFeatures, workshops
    case splashAds, ringtones
}

/// Destinations below the presets tab. The key editor lives at
/// the bottom of Presets; individual settings live in Tools.
enum PresetRoute: String, Hashable, CaseIterable {
    case keys
}

@MainActor
final class Router: ObservableObject {
    @Published var tab = 0
    @Published var presetQuery = ""
    @Published var fieldQuery = ""
    @Published var toolsPath: [ToolRoute] = []
    @Published var presetsPath: [PresetRoute] = []

    func openPreset(_ preset: Preset) {
        presetQuery = preset.title
        tab = 1
    }
    func openKey(_ key: String) {
        fieldQuery = key
        presetsPath = [.keys]
        tab = 1
    }
    func openTool(_ route: ToolRoute) {
        toolsPath = [route]
        tab = 2
    }
    func openTab(_ index: Int) { tab = index }
}
