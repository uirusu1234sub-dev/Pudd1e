// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — tab and tool routing.
import SwiftUI

enum ToolRoute: String, Hashable, CaseIterable {
    case presetCode, feedback, keys, files, apps, profiles, backups, history, diff
    case battery, fps, health, wallpaper
    case diagnostics, appearance, log
    case daemonPlan, poster, refresh, spoof, island
}

@MainActor
final class Router: ObservableObject {
    @Published var tab = 0
    @Published var presetQuery = ""
    @Published var fieldQuery = ""
    @Published var toolsPath: [ToolRoute] = []

    func openPreset(_ preset: Preset) {
        presetQuery = preset.title
        tab = 1
    }
    func openKey(_ key: String) {
        fieldQuery = key
        toolsPath = [.keys]
        tab = 2
    }
    func openTool(_ route: ToolRoute) {
        toolsPath = [route]
        tab = 2
    }
    func openTab(_ index: Int) { tab = index }
}
