// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — alert and sharing behaviour switches: the
// "No SIM Card Installed" alert, notification banners
// while screen sharing, and App Switcher snapshots are
// controlled by boolean keys in .GlobalPreferences.plist.
// Key names and the target file follow Facet's catalogue
// (GPL-3.0); on iOS 27 Facet writes this file only, since
// com.apple.springboard.plist is not writable from a
// sandboxed app there. The unlock icon fly-in switch from
// the same group already lives in Hidden Settings, so it
// is not repeated here. Every write first keeps a
// verified in-app backup of the previous file (or of its
// absence), is read back and checked, and rolls back on
// failure. A respring or restart applies the change.
import Foundation
import SwiftUI

enum AlertBehavior {
    static let directory = "/private/var/mobile/Library/Preferences"
    static let fileName = ".GlobalPreferences.plist"
    static var path: String { directory + "/" + fileName }

    struct Item: Identifiable {
        let key: String
        let title: String
        let detail: String
        let symbol: String
        var id: String { key }
    }

    /// On means the key is present and true; off means the
    /// key is removed, which is the system default.
    static var items: [Item] {
        [
            Item(key: "SBSuppressNoSimAlert",
                 title: CL("SIMカード未挿入の警告を隠す",
                           "Hide the No SIM Card Alert",
                           "隐藏未插入 SIM 卡警告",
                           "Ocultar el aviso de sin SIM"),
                 detail: CL("「SIMカードが挿入されていません」の表示を出しません",
                            "Does not show the “No SIM Card Installed” alert",
                            "不显示“未安装 SIM 卡”提示",
                            "No muestra el aviso «No hay tarjeta SIM instalada»"),
                 symbol: "simcard.fill"),
            Item(key: "SBAllowNotificationsDuringScreenSharing",
                 title: CL("画面共有中も通知バナーを表示する",
                           "Show Notification Banners While Screen Sharing",
                           "屏幕共享时也显示通知横幅",
                           "Mostrar banners durante la pantalla compartida"),
                 detail: CL("画面収録やAirPlayミラーリング中も通知バナーを出し続けます",
                            "Keeps showing notification banners during screen recording or AirPlay mirroring",
                            "屏幕录制或 AirPlay 镜像时也继续显示通知横幅",
                            "Sigue mostrando banners durante la grabación de pantalla o la duplicación AirPlay"),
                 symbol: "bell.badge.fill"),
            Item(key: "SBDisableSnapshots",
                 title: CL("App Switcherのスナップショットを止める",
                           "Disable App Switcher Snapshots",
                           "停用 App 切换器快照",
                           "Desactivar las instantáneas del selector de apps"),
                 detail: CL("アプリを離れるときにプレビュー画像を撮らなくなります",
                            "Stops capturing app preview images when leaving an app",
                            "离开应用时不再截取预览图",
                            "Deja de capturar imágenes previas al salir de una app"),
                 symbol: "eye.slash.fill"),
        ]
    }

    static var keys: [String] { items.map(\.key) }

    /// What the file on the device says right now. A file
    /// that exists but cannot be read is never reported
    /// as all switches off.
    enum Current: Equatable {
        case states([String: Bool])
        case unreadable
    }

    private static func error(_ ja: String, _ en: String,
                              _ zh: String, _ es: String) -> NSError {
        MoreFiles.error(ja, en, zh, es)
    }

    private static func unreadableError() -> NSError {
        error("設定ファイルを読み取れなかったため、何も変更していません。",
              "The settings file could not be read, so nothing was changed.",
              "无法读取设置文件，因此未做任何更改。",
              "No se pudo leer el archivo de ajustes, así que no se cambió nada.")
    }

    /// Switch states inside plist data, kept apart from
    /// the file work so the automatic tests can confirm
    /// the parsing without touching the device. Returns
    /// nil when the data is not a dictionary plist.
    static func parse(_ data: Data) -> [String: Bool]? {
        guard let object = try? PropertyListSerialization
            .propertyList(from: data, format: nil),
              let dict = object as? [String: Any] else {
            return nil
        }
        return states(in: dict)
    }

    static func states(in dict: [String: Any]) -> [String: Bool] {
        Dictionary(uniqueKeysWithValues: keys.map {
            ($0, (dict[$0] as? NSNumber)?.boolValue ?? false)
        })
    }

    /// A dictionary with the switches applied: on writes
    /// true, off removes the key. Every other key is
    /// kept. Pure, for the automatic tests.
    static func edited(_ dict: [String: Any],
                       states: [String: Bool]) -> [String: Any] {
        var result = dict
        for key in keys {
            if states[key] == true {
                result[key] = NSNumber(value: true)
            } else {
                result.removeValue(forKey: key)
            }
        }
        return result
    }

    /// Plist data for `states`, preserving every other
    /// key of the existing file when there is one. An
    /// existing file that cannot be understood is never
    /// overwritten: this throws instead.
    static func makeData(states: [String: Bool],
                         existing: Data?) throws -> Data {
        var dict: [String: Any] = [:]
        if let existing {
            guard let object = try? PropertyListSerialization
                .propertyList(from: existing, format: nil),
                  let parsed = object as? [String: Any] else {
                throw unreadableError()
            }
            dict = parsed
        }
        return try PropertyListSerialization.data(
            fromPropertyList: edited(dict, states: states),
            format: .binary, options: 0)
    }

    /// The file as it is now: absent, or its contents. A
    /// file that exists but cannot be read throws instead
    /// of looking absent.
    private static func snapshot(store: Store) throws -> Data? {
        PreferencesCache.flush(path: path)
        return try store.withAccessPath(directory) {
            guard FileManager.default.fileExists(atPath: path)
            else { return nil }
            guard let data = FileManager.default
                .contents(atPath: path) else {
                throw unreadableError()
            }
            return data
        }
    }

    static func current(store: Store) -> Current {
        do {
            guard let data = try snapshot(store: store) else {
                return .states(states(in: [:]))
            }
            guard let parsed = parse(data) else {
                return .unreadable
            }
            return .states(parsed)
        } catch {
            return .unreadable
        }
    }

    /// Puts the file back exactly as the snapshot had it
    /// (including deleting it when it did not exist), and
    /// confirms the result by reading again.
    private static func rollBack(store: Store,
                                 to snapshot: Data?) -> Bool {
        do {
            try store.withAccessPath(directory) {
                PreferencesCache.flush(path: path)
                if let snapshot {
                    try snapshot.write(
                        to: URL(fileURLWithPath: path))
                } else if FileManager.default
                    .fileExists(atPath: path) {
                    try FileManager.default.removeItem(atPath: path)
                }
                PreferencesCache.flush(path: path)
            }
            return try self.snapshot(store: store) == snapshot
        } catch {
            return false
        }
    }

    private static func failure(restored: Bool) -> NSError {
        restored
            ? error("項目を変更できなかったため、元の状態に戻しました。",
                    "The items could not be changed, so the previous state has been restored.",
                    "无法更改项目，因此已恢复原状。",
                    "No se pudieron cambiar los elementos, así que se restauró el estado anterior.")
            : error("項目を変更できず、元の状態にも戻せませんでした。下の「変更前の状態に戻す」を試してください。",
                    "The items could not be changed, and the previous state could not be restored either. Try “Restore the Previous State” below.",
                    "无法更改项目，也无法恢复原状。请尝试下方的“恢复更改前的状态”。",
                    "No se pudieron cambiar los elementos ni restaurar el estado anterior. Prueba «Restaurar el estado anterior» abajo.")
    }

    /// Writes the chosen switch states. The state from
    /// before the change is first kept inside the app and
    /// verified; if that copy cannot be kept, nothing is
    /// written. The written file is read back and checked
    /// switch by switch.
    static func apply(store: Store,
                      states: [String: Bool]) throws {
        let before = try snapshot(store: store)
        let data = try makeData(states: states, existing: before)
        _ = try MoreFiles.backup(
            store: store,
            feature: MoreFeature.alertBehavior.rawValue,
            paths: [path])
        do {
            try store.withAccessPath(directory) {
                PreferencesCache.flush(path: path)
                try data.write(to: URL(fileURLWithPath: path))
                PreferencesCache.flush(path: path)
                guard let written = FileManager.default
                        .contents(atPath: path),
                      parse(written) == AlertBehavior.states(in: edited(
                        [:], states: states)) else {
                    throw failure(restored: false)
                }
            }
        } catch {
            throw failure(restored: rollBack(store: store,
                                             to: before))
        }
    }
}

struct AlertBehaviorView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = MoreRunner()
    @State private var states: [String: Bool] = [:]
    @State private var appliedStates: [String: Bool] = [:]
    @State private var loading = true
    @State private var unreadable = false
    @State private var loadGeneration = 0
    @State private var awaitingApply = false

    private var locked: Bool { !store.dangerousEditingEnabled }
    private var changeCount: Int {
        AlertBehavior.items.filter {
            (states[$0.key] ?? false)
                != (appliedStates[$0.key] ?? false)
        }.count
    }

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            Section {
                if loading {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("項目を読み込んでいます…",
                                "Loading items…",
                                "正在读取项目…",
                                "Cargando elementos…"))
                            .foregroundStyle(.secondary)
                    }
                }
                if unreadable {
                    Text(CL("設定ファイルを読み取れないため、現在の状態を確認できません。変更も行いません。",
                            "The settings file cannot be read, so the current state cannot be confirmed and nothing will be changed.",
                            "无法读取设置文件，因此无法确认当前状态，也不会做任何更改。",
                            "No se puede leer el archivo de ajustes, así que no se puede confirmar el estado actual y no se cambiará nada."))
                        .font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                ForEach(AlertBehavior.items) { item in
                    CandidateToggleRow(
                        title: item.title, detail: item.detail,
                        symbol: item.symbol, color: .red,
                        caution: true,
                        disabled: locked || loading || unreadable
                            || runner.busy,
                        isOn: Binding(
                            get: { states[item.key] ?? false },
                            set: { set(item, on: $0) }))
                }
            } header: {
                Text(CL("警告と共有", "Alerts and Sharing",
                        "警告与共享", "Avisos y uso compartido"))
            } footer: {
                Text(CL("トグルを選んで、下の「適用する」を押してください。適用する前に変更前のバックアップを作成します。オフに戻すと項目自体が消えて、標準の挙動に戻ります。反映にはリスプリングや端末の再起動が必要な場合があります。",
                        "Choose switches, then tap Apply below. A pre-change backup is created before applying. Turning a switch off removes the item itself and returns to the standard behaviour. A respring or restart may be needed for it to take effect.",
                        "请选择开关，然后点按下方“应用”。应用前会创建更改前的备份。关闭后该项目本身会被删除，恢复标准行为。可能需要注销或重启才能生效。",
                        "Elige interruptores y toca Aplicar abajo. Se crea una copia previa antes de aplicar. Al desactivar, el elemento desaparece y vuelve el comportamiento estándar. Puede hacer falta un respring o reinicio para que surta efecto."))
            }
            MoreRestoreSection(runner: runner,
                               feature: .alertBehavior)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                CandidateBarMessage(message: runner.message)
                ToggleApplyBar(changeCount: changeCount,
                               busy: runner.busy,
                               onClear: { states = appliedStates },
                               onApply: apply)
            }
        }
        .onAppear { if loading || changeCount == 0 { load() } }
        .onChange(of: runner.busy) { if !$0 { finished() } }
    }

    /// After a verified apply, the staged selection is the
    /// applied state; reloading from disk could only make
    /// a switch look as if it returned on its own. A
    /// restore reloads the real state instead. A failed
    /// apply keeps the staged selection on screen, with
    /// the error shown in the bar, so Apply can simply be
    /// tapped again.
    private func finished() {
        if awaitingApply && runner.lastSucceeded {
            appliedStates = states
        } else if !awaitingApply {
            load()
        }
        awaitingApply = false
    }

    private func load() {
        loadGeneration += 1
        let generation = loadGeneration
        let store = self.store
        Task.detached(priority: .userInitiated) {
            let result = AlertBehavior.current(store: store)
            await MainActor.run {
                guard generation == loadGeneration else { return }
                switch result {
                case .states(let current):
                    states = current
                    appliedStates = current
                    unreadable = false
                case .unreadable:
                    unreadable = true
                }
                loading = false
            }
        }
    }

    /// Switches only stage a selection; nothing is
    /// written until Apply in the bar below is tapped.
    private func set(_ item: AlertBehavior.Item, on: Bool) {
        guard !runner.busy, !loading, !unreadable else { return }
        states[item.key] = on
    }

    private func apply() {
        guard changeCount > 0 else { return }
        let selection = states
        awaitingApply = true
        runner.run(store: store, feature: .alertBehavior,
                   success: CL("項目を変更しました。リスプリングや端末の再起動で反映される場合があります。",
                               "Items changed. A respring or restart may apply them.",
                               "已更改项目。注销或重启后可能生效。",
                               "Elementos cambiados. Un respring o reinicio puede aplicarlos.")) { store in
            try AlertBehavior.apply(store: store,
                                    states: selection)
            return nil
        }
    }
}
