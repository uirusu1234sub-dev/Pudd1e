// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — iPad display adjustments: confirmed iPad-only
// SpringBoard and UIKit preference keys, written to the
// managed-preference plists the same way GoldenNugget
// writes them. Turning an item off removes its key, which
// returns that item to the system default. Nothing here
// has an effect on iPhone, so the screen says so and the
// switches stay disabled there.
import Foundation
import SwiftUI
import UIKit

enum IPadDisplay {
    static let directory =
        "/private/var/mobile/Managed Preferences/mobile"
    static let springBoardPath =
        directory + "/com.apple.springboard.plist"
    static let uiKitPath =
        directory + "/com.apple.UIKit.plist"
    static var paths: [String] { [springBoardPath, uiKitPath] }

    struct Item: Identifiable {
        let path: String
        let key: String
        /// The value that means this item is on. Most items
        /// are on with `true`; hiding something whose key
        /// names the feature itself is on with `false`.
        let onValue: Bool
        let section: String
        let title: String
        let detail: String
        let symbol: String
        var id: String { path + "|" + key }
    }

    static var sections: [String] {
        [CL("表示", "Display", "显示", "Pantalla"),
         "Stage Manager",
         "Dock",
         CL("ウィンドウ", "Windows", "窗口", "Ventanas")]
    }

    static var items: [Item] {
        let display = sections[0]
        let stageManager = sections[1]
        let dock = sections[2]
        let windows = sections[3]
        return [
            Item(path: uiKitPath, key: "UseFloatingTabBar",
                 onValue: false, section: display,
                 title: CL("フローティングタブバーを固定する",
                           "Use the Fixed Tab Bar",
                           "使用固定标签栏",
                           "Usar la barra de pestañas fija"),
                 detail: CL("アプリ内の浮いたタブバーを、従来の固定タブバーに変えます",
                            "Replaces the floating tab bar in apps with the traditional fixed one",
                            "将应用内的浮动标签栏换成传统的固定标签栏",
                            "Sustituye la barra de pestañas flotante de las apps por la fija tradicional"),
                 symbol: "rectangle.topthird.inset.filled"),
            Item(path: springBoardPath,
                 key: "SBHomeSidebarIsPinned",
                 onValue: true, section: display,
                 title: CL("ホーム画面のサイドバーを開いたままにする",
                           "Keep the Home Screen Sidebar Open",
                           "保持主屏幕侧边栏打开",
                           "Mantener abierta la barra lateral de inicio"),
                 detail: CL("ホーム画面のサイドバーを常に表示します",
                            "Keeps the Home Screen sidebar always shown",
                            "始终显示主屏幕侧边栏",
                            "Muestra siempre la barra lateral de la pantalla de inicio"),
                 symbol: "sidebar.left"),
            Item(path: springBoardPath,
                 key: "SBExtendedDisplayOverrideSupportForAirPlayAndDontFileRadars",
                 onValue: true, section: stageManager,
                 title: CL("AirPlayでStage Managerを使う",
                           "Stage Manager over AirPlay",
                           "通过 AirPlay 使用台前调度",
                           "Organizador visual por AirPlay"),
                 detail: CL("ワイヤレスのAirPlayディスプレイでもStage Managerを使えるようにします",
                            "Enables Stage Manager on a wireless AirPlay display, where supported",
                            "在支持的无线 AirPlay 显示器上启用台前调度",
                            "Activa el Organizador visual en una pantalla AirPlay inalámbrica, donde sea compatible"),
                 symbol: "airplayvideo"),
            Item(path: springBoardPath,
                 key: "SBChamoisWindowingEnabled",
                 onValue: true, section: stageManager,
                 title: CL("iPadウィンドウモードを有効化",
                           "Enable iPad Window Mode",
                           "启用 iPad 窗口模式",
                           "Activar el modo de ventanas del iPad"),
                 detail: CL("隠れたウィンドウ管理モードを有効にします",
                            "Enables the hidden window-management mode",
                            "启用隐藏的窗口管理模式",
                            "Activa el modo oculto de gestión de ventanas"),
                 symbol: "macwindow"),
            Item(path: springBoardPath,
                 key: "SBChamoisHideDock",
                 onValue: true, section: stageManager,
                 title: CL("Stage ManagerでDockを隠す",
                           "Hide the Dock in Stage Manager",
                           "在台前调度中隐藏程序坞",
                           "Ocultar el Dock en el Organizador visual"),
                 detail: CL("Stage Manager使用中にDockを表示しません",
                            "Does not show the Dock while using Stage Manager",
                            "使用台前调度时不显示程序坞",
                            "No muestra el Dock al usar el Organizador visual"),
                 symbol: "dock.rectangle"),
            Item(path: springBoardPath,
                 key: "SBChamoisHideStrips",
                 onValue: true, section: stageManager,
                 title: CL("Stage Managerで最近のウィンドウを隠す",
                           "Hide Recent Windows in Stage Manager",
                           "在台前调度中隐藏最近窗口",
                           "Ocultar ventanas recientes en el Organizador visual"),
                 detail: CL("Stage Managerの最近使ったウィンドウ一覧を表示しません",
                            "Does not show the recent-window list in Stage Manager",
                            "不显示台前调度的最近窗口列表",
                            "No muestra la lista de ventanas recientes del Organizador visual"),
                 symbol: "rectangle.stack"),
            Item(path: springBoardPath,
                 key: "SBChamoisHideDockExternal",
                 onValue: true, section: stageManager,
                 title: CL("外部ディスプレイでDockを隠す",
                           "Hide the Dock on an External Display",
                           "在外接显示器上隐藏程序坞",
                           "Ocultar el Dock en una pantalla externa"),
                 detail: CL("接続した外部ディスプレイでDockを表示しません",
                            "Does not show the Dock on a connected external display",
                            "在连接的外接显示器上不显示程序坞",
                            "No muestra el Dock en una pantalla externa conectada"),
                 symbol: "display"),
            Item(path: springBoardPath,
                 key: "SBChamoisHideStripsExternal",
                 onValue: true, section: stageManager,
                 title: CL("外部ディスプレイで最近のウィンドウを隠す",
                           "Hide Recent Windows on an External Display",
                           "在外接显示器上隐藏最近窗口",
                           "Ocultar ventanas recientes en una pantalla externa"),
                 detail: CL("接続した外部ディスプレイで最近使ったウィンドウ一覧を表示しません",
                            "Does not show the recent-window list on a connected external display",
                            "在连接的外接显示器上不显示最近窗口列表",
                            "No muestra la lista de ventanas recientes en una pantalla externa conectada"),
                 symbol: "display.2"),
            Item(path: springBoardPath,
                 key: "SBAppLibraryInDockEnabled",
                 onValue: false, section: dock,
                 title: CL("DockのAppライブラリを隠す",
                           "Hide App Library in the Dock",
                           "隐藏程序坞中的 App 资源库",
                           "Ocultar la biblioteca de apps en el Dock"),
                 detail: CL("DockのAppライブラリへのショートカットを表示しません",
                            "Does not show the App Library shortcut in the Dock",
                            "不显示程序坞中的 App 资源库快捷方式",
                            "No muestra el acceso a la biblioteca de apps en el Dock"),
                 symbol: "square.grid.2x2"),
            Item(path: springBoardPath,
                 key: "SBRecentsEnabled",
                 onValue: false, section: dock,
                 title: CL("Dockの最近使ったアプリを隠す",
                           "Hide Recent Apps in the Dock",
                           "隐藏程序坞中的最近应用",
                           "Ocultar apps recientes en el Dock"),
                 detail: CL("Dockの最近使ったアプリやおすすめを表示しません",
                            "Does not show recent or suggested apps in the Dock",
                            "不显示程序坞中的最近或建议应用",
                            "No muestra apps recientes ni sugeridas en el Dock"),
                 symbol: "clock.arrow.circlepath"),
            Item(path: springBoardPath,
                 key: "SBForceAllPhoneAppsToBeResizableOnPad",
                 onValue: true, section: windows,
                 title: CL("iPhone用アプリのサイズを変えられるようにする",
                           "Resize iPhone Apps on iPad",
                           "在 iPad 上调整 iPhone 应用大小",
                           "Redimensionar apps de iPhone en el iPad"),
                 detail: CL("iPhone専用アプリのウィンドウサイズを変更できるようにします",
                            "Lets iPhone-only apps resize on iPad",
                            "让仅限 iPhone 的应用可在 iPad 上调整大小",
                            "Permite redimensionar en el iPad las apps solo para iPhone"),
                 symbol: "arrow.up.left.and.arrow.down.right"),
            Item(path: springBoardPath,
                 key: "SBForceMedusaAdoption",
                 onValue: true, section: windows,
                 title: CL("より多くのアプリでマルチタスクを使う",
                           "Multitasking in More Apps",
                           "在更多应用中使用多任务",
                           "Multitarea en más apps"),
                 detail: CL("通常は対応していないアプリでもマルチタスクを使えるようにします",
                            "Allows multitasking in apps that do not normally support it",
                            "让通常不支持多任务的应用也能使用多任务",
                            "Permite la multitarea en apps que normalmente no la admiten"),
                 symbol: "rectangle.split.2x1"),
            Item(path: springBoardPath,
                 key: "SBWantsManyForegroundWindows",
                 onValue: true, section: windows,
                 title: CL("同時に開けるウィンドウを増やす",
                           "Allow More Active Windows",
                           "允许更多活动窗口",
                           "Permitir más ventanas activas"),
                 detail: CL("同時に開けるウィンドウ数を増やすよう要求します。上限が上がる保証はありません",
                            "Requests more active windows. A higher limit is not guaranteed",
                            "请求更多活动窗口。不保证上限会提高",
                            "Solicita más ventanas activas. No se garantiza un límite mayor"),
                 symbol: "square.on.square"),
        ]
    }

    /// Whether the item is on in this dictionary. A missing
    /// key is the system default, which is off for every
    /// item here; a key holding the opposite value is off
    /// too.
    static func isOn(_ item: Item,
                     in dict: [String: Any]) -> Bool {
        (dict[item.key] as? NSNumber)?.boolValue == item.onValue
    }

    /// The dictionary with the item switched on or off.
    /// Off removes the key instead of writing the opposite
    /// value, so the item returns to the system default.
    /// Other keys are kept as they are.
    static func edited(_ dict: [String: Any], item: Item,
                       on: Bool) -> [String: Any] {
        var result = dict
        if on {
            result[item.key] = NSNumber(value: item.onValue)
        } else {
            result.removeValue(forKey: item.key)
        }
        return result
    }

    private static func error(_ ja: String, _ en: String,
                              _ zh: String,
                              _ es: String) -> NSError {
        MoreFiles.error(ja, en, zh, es)
    }

    /// One settings file as it is now. A file that does not
    /// exist reads as an empty dictionary; a file that
    /// exists but cannot be read or parsed throws, so it is
    /// never mistaken for "everything off" and never
    /// overwritten.
    private static func readDict(store: Store,
                                 path: String) throws
        -> [String: Any] {
        PreferencesCache.flush(path: path)
        let data: Data? = try store.withAccessPath(directory) {
            guard FileManager.default.fileExists(atPath: path)
            else { return nil }
            guard let contents = FileManager.default
                .contents(atPath: path) else {
                throw error(
                    "iPad向け表示調整の設定ファイルが読み取れなかったため、何も変更していません。",
                    "The iPad display settings file could not be read, so nothing was changed.",
                    "无法读取 iPad 显示设置文件，因此未做任何更改。",
                    "No se pudo leer el archivo de ajustes de pantalla del iPad, así que no se cambió nada.")
            }
            return contents
        }
        guard let data else { return [:] }
        guard let object = try? PropertyListSerialization
                .propertyList(from: data, options: [],
                              format: nil),
              let dict = object as? [String: Any] else {
            throw error(
                "iPad向け表示調整の設定ファイルが読み取れなかったため、何も変更していません。",
                "The iPad display settings file could not be read, so nothing was changed.",
                "无法读取 iPad 显示设置文件，因此未做任何更改。",
                "No se pudo leer el archivo de ajustes de pantalla del iPad, así que no se cambió nada.")
        }
        return dict
    }

    /// The current on/off state of every item, read from
    /// the real files.
    static func currentStates(store: Store) throws
        -> [String: Bool] {
        var dicts: [String: [String: Any]] = [:]
        for path in paths {
            dicts[path] = try readDict(store: store, path: path)
        }
        var result: [String: Bool] = [:]
        for item in items {
            result[item.id] = isOn(item,
                                   in: dicts[item.path] ?? [:])
        }
        return result
    }

    /// Applies the staged selection for the changed items
    /// only. Both files are read and serialised first, then
    /// written under one pre-change backup with read-back
    /// verification; a failure rolls every file back
    /// together.
    static func apply(store: Store,
                      selection: [String: Bool],
                      changed: [Item]) throws {
        guard !changed.isEmpty else { return }
        var files: [(String, Data?)] = []
        for path in paths where changed.contains(
            where: { $0.path == path }) {
            var dict = try readDict(store: store, path: path)
            for item in changed where item.path == path {
                dict = edited(dict, item: item,
                              on: selection[item.id] ?? false)
            }
            guard PropertyListSerialization.propertyList(
                    dict, isValidFor: .binary) else {
                throw error(
                    "編集後の内容が正しいplistにならなかったため、書き込んでいません。",
                    "The edited content was not a valid plist, so it was not written.",
                    "编辑后的内容不是有效的 plist，因此未写入。",
                    "El contenido editado no era un plist válido, así que no se escribió.")
            }
            do {
                files.append((path, try PropertyListSerialization
                    .data(fromPropertyList: dict,
                          format: .binary, options: 0)))
            } catch {
                throw MoreFiles.localizedFailure(
                    error, restored: true)
            }
        }
        try MoreFiles.writeMany(
            store: store,
            feature: MoreFeature.ipadDisplay.rawValue,
            files: files)
        // Read everything back; if the written state is not
        // what was staged, restore the pre-change backup
        // instead of reporting success.
        let now = try? currentStates(store: store)
        let verified = changed.allSatisfy {
            now?[$0.id] == (selection[$0.id] ?? false)
        }
        guard verified else {
            do {
                _ = try MoreFiles.restoreLatest(
                    store: store,
                    feature: MoreFeature.ipadDisplay.rawValue)
            } catch {
                throw IPadDisplay.error(
                    "設定を書き込んだあとに確認できず、元の状態への復元もできませんでした。下の「変更前の状態に戻す」を試してください。",
                    "The setting could not be confirmed after writing, and restoring the previous state also failed. Try “Restore the Previous State” below.",
                    "写入后无法确认设置，恢复原状也失败。请尝试下方的“恢复更改前的状态”。",
                    "No se pudo confirmar el ajuste tras escribirlo y tampoco se pudo restaurar. Prueba «Restaurar el estado anterior» abajo.")
            }
            throw IPadDisplay.error(
                "設定を書き込んだあとに確認できませんでした。元の状態に戻しました。",
                "The setting could not be confirmed after writing. The previous state has been restored.",
                "写入后无法确认设置。已恢复原状。",
                "No se pudo confirmar el ajuste tras escribirlo. Se restauró el estado anterior.")
        }
    }
}

struct IPadDisplayView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = MoreRunner()
    @State private var query = ""
    @State private var states: [String: Bool] = [:]
    @State private var appliedStates: [String: Bool] = [:]
    @State private var loading = true
    @State private var unreadable = false
    @State private var loadGeneration = 0
    @State private var awaitingApply = false
    @State private var reloading = false

    private var locked: Bool { !store.dangerousEditingEnabled }
    private var isPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }
    private var changeCount: Int {
        IPadDisplay.items.filter {
            (states[$0.id] ?? false)
                != (appliedStates[$0.id] ?? false)
        }.count
    }
    private var switchesDisabled: Bool {
        locked || !isPad || loading || reloading
            || unreadable || runner.busy
    }

    private func shown(_ section: String) -> [IPadDisplay.Item] {
        IPadDisplay.items.filter {
            $0.section == section
                && (query.isEmpty
                    || $0.title.localizedCaseInsensitiveContains(
                        query)
                    || $0.detail.localizedCaseInsensitiveContains(
                        query)
                    || $0.key.localizedCaseInsensitiveContains(
                        query))
        }
    }

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            if !isPad {
                Section {
                    HStack(spacing: DS.rowSpacing) {
                        Image(systemName: "ipad")
                            .foregroundStyle(.secondary)
                        Text(CL("この項目はiPad専用です。iPhoneでは表示が変わらないため、スイッチは変更できません。iPadで開いてください。",
                                "These items are for iPad only. They do not change anything on iPhone, so the switches cannot be changed here. Open this screen on an iPad.",
                                "这些项目仅适用于 iPad。在 iPhone 上不会改变任何显示，因此无法在此更改开关。请在 iPad 上打开。",
                                "Estos elementos son solo para iPad. No cambian nada en el iPhone, así que los interruptores no se pueden cambiar aquí. Abre esta pantalla en un iPad."))
                            .fixedSize(horizontal: false,
                                       vertical: true)
                    }
                } header: {
                    Text(CL("iPad専用", "iPad Only",
                            "仅限 iPad", "Solo iPad"))
                }
            }
            Section {
                TextField(CL("項目を検索", "Search Items",
                             "搜索项目", "Buscar elementos"),
                          text: $query)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            } header: {
                Text(CL("検索", "Search", "搜索", "Buscar"))
            }
            if loading {
                Section {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("項目を読み込んでいます…",
                                "Loading items…",
                                "正在读取项目…",
                                "Cargando elementos…"))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            if unreadable {
                Section {
                    Text(CL("設定ファイルを読み取れないため、現在の状態を確認できません。変更も行いません。",
                            "The settings file cannot be read, so the current state cannot be confirmed and nothing will be changed.",
                            "无法读取设置文件，因此无法确认当前状态，也不会做任何更改。",
                            "No se puede leer el archivo de ajustes, así que no se puede confirmar el estado actual y no se cambiará nada."))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false,
                                   vertical: true)
                }
            }
            ForEach(IPadDisplay.sections, id: \.self) { section in
                let sectionItems = shown(section)
                if !sectionItems.isEmpty {
                    Section {
                        ForEach(sectionItems) { item in
                            CandidateToggleRow(
                                title: item.title,
                                detail: item.detail,
                                symbol: item.symbol,
                                color: .indigo,
                                caution: true,
                                disabled: switchesDisabled,
                                isOn: Binding(
                                    get: {
                                        states[item.id] ?? false
                                    },
                                    set: { set(item, on: $0) }))
                        }
                    } header: {
                        Text(section)
                    } footer: {
                        if section == IPadDisplay.sections.last {
                            Text(CL("トグルを選んで、下の「適用する」を押してください。オフにすると項目はシステムの標準に戻ります。反映にはリスプリングや再起動が必要な場合があります。",
                                    "Choose switches, then tap Apply below. Turning an item off returns it to the system default. A respring or restart may be needed for changes to take effect.",
                                    "请选择开关，然后点按下方“应用”。关闭后项目会恢复系统默认。可能需要注销或重启才能生效。",
                                    "Elige interruptores y toca Aplicar abajo. Al desactivar un elemento vuelve al valor predeterminado del sistema. Puede hacer falta un respring o reinicio para que surta efecto."))
                        }
                    }
                }
            }
            MoreRestoreSection(runner: runner,
                               feature: .ipadDisplay,
                               disabled: !isPad || unreadable)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            ToggleApplyBar(changeCount: changeCount,
                           busy: runner.busy,
                           onClear: { states = appliedStates },
                           onApply: apply)
        }
        .onAppear { if loading || changeCount == 0 { load() } }
        .onChange(of: runner.busy) { if !$0 { finished() } }
    }

    /// After a verified apply, the staged selection is the
    /// applied state; a restore reloads the real state. A
    /// failed apply keeps the staged selection on screen
    /// instead of silently turning switches back.
    private func finished() {
        if awaitingApply && runner.lastSucceeded {
            appliedStates = states
        } else if !awaitingApply {
            load()
        }
        awaitingApply = false
    }

    private func load() {
        reloading = true
        loadGeneration += 1
        let generation = loadGeneration
        let store = self.store
        Task.detached(priority: .userInitiated) {
            let result = try? IPadDisplay.currentStates(
                store: store)
            await MainActor.run {
                guard generation == loadGeneration else { return }
                if let result {
                    states = result
                    appliedStates = result
                    unreadable = false
                } else {
                    unreadable = true
                }
                loading = false
                reloading = false
            }
        }
    }

    /// Switches only stage a selection; nothing is written
    /// until Apply in the bar below is tapped.
    private func set(_ item: IPadDisplay.Item, on: Bool) {
        guard !switchesDisabled else { return }
        states[item.id] = on
    }

    private func apply() {
        let changed = IPadDisplay.items.filter {
            (states[$0.id] ?? false)
                != (appliedStates[$0.id] ?? false)
        }
        guard !changed.isEmpty else { return }
        let selection = states
        awaitingApply = true
        runner.run(store: store, feature: .ipadDisplay,
                   success: CL("項目を変更しました。リスプリングや再起動で反映される場合があります。",
                               "Items changed. A respring or restart may apply them.",
                               "已更改项目。注销或重启后可能生效。",
                               "Elementos cambiados. Un respring o reinicio puede aplicarlos.")) { store in
            try IPadDisplay.apply(store: store,
                                  selection: selection,
                                  changed: changed)
            return nil
        }
    }
}
