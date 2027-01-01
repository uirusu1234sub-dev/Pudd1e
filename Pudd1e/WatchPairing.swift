// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — Apple Watch pairing compatibility relaxing,
// Facet-style: the compatibility bounds that
// NRPairingCompatibilityVersionInfo reads from the mobile
// CFPreferences domain com.apple.NanoRegistry are widened
// in Library/Preferences/com.apple.NanoRegistry.plist, so
// a newer watchOS can be paired without updating iOS and
// retired Apple Watch models can be paired on newer iOS.
// This is not the deleted Watch face feature and never
// touches paired Watch data; only the five bound keys in
// that one file change, every other key is kept, and the
// state from before the first change is kept inside the
// app so it can be put back exactly. Pairing itself can
// still fail or behave badly when the protocol generations
// are far apart, so this stays behind the dangerous-item
// lock with a strong warning.
import Foundation
import SwiftUI

enum WatchPairing {
    static let directory = "/private/var/mobile/Library/Preferences"
    static let fileName = "com.apple.NanoRegistry.plist"
    static var path: String { directory + "/" + fileName }

    static let maxVersionKey = "maxPairingCompatibilityVersion"
    static let minVersionKey = "minPairingCompatibilityVersion"
    static let minChipVersionKey =
        "minPairingCompatibilityVersionWithChipID"
    static let minQuickSwitchKey =
        "minQuickSwitchCompatibilityVersion"
    static let eolChipIDsKey =
        "IOS_PAIRING_EOL_MIN_PAIRING_COMPATIBILITY_VERSION_CHIPIDS"
    static let keys = [maxVersionKey, minVersionKey,
                       minChipVersionKey, minQuickSwitchKey,
                       eolChipIDsKey]

    /// The newest watchOS pairing version this screen can
    /// ask for, and the value Facet writes by default.
    static let maxVersionRange = 28...99
    static let defaultMaxVersion = 37

    /// What the file on the device says right now. A file
    /// that exists but cannot be read, or that is not a
    /// dictionary plist, is never reported as absent.
    enum Current: Equatable {
        /// The bound values present in the file. A value is
        /// nil when its key is absent (the system default).
        case values(max: Int?, min: Int?, minChip: Int?,
                    minQuickSwitch: Int?, eolCleared: Bool)
        /// The file does not exist: the system defaults.
        case missing
        /// The file could not be read.
        case unreadable

        var newerUnlocked: Bool {
            if case .values(let max, _, _, _, _) = self {
                return (max ?? 0) >= WatchPairing
                    .maxVersionRange.lowerBound
            }
            return false
        }
        var legacyUnlocked: Bool {
            if case .values(_, let min, let minChip,
                            let minQuick, let eol) = self {
                return min == 1 && minChip == 1
                    && minQuick == 1 && eol
            }
            return false
        }
    }

    private static func error(_ ja: String, _ en: String,
                              _ zh: String, _ es: String) -> NSError {
        MoreFiles.error(ja, en, zh, es)
    }

    /// The bound values inside plist data, kept apart from
    /// the file work so the automatic tests can confirm the
    /// parsing without touching the device. Returns nil
    /// when the data is not a dictionary plist.
    static func parse(_ data: Data) -> Current? {
        guard let object = try? PropertyListSerialization
            .propertyList(from: data, format: nil),
              let dict = object as? [String: Any] else {
            return nil
        }
        func intValue(_ key: String) -> Int? {
            (dict[key] as? NSNumber)?.intValue
        }
        return .values(
            max: intValue(maxVersionKey),
            min: intValue(minVersionKey),
            minChip: intValue(minChipVersionKey),
            minQuickSwitch: intValue(minQuickSwitchKey),
            eolCleared: (dict[eolChipIDsKey] as? String) == "")
    }

    /// Plist data with the bounds set as chosen, preserving
    /// every other key of the existing file when there is
    /// one. Turning a side off removes its keys so the
    /// system default returns. An existing file that cannot
    /// be understood is never overwritten: this throws
    /// instead. Pure, for the automatic tests.
    static func makeData(newer: Bool, maxVersion: Int,
                         legacy: Bool,
                         existing: Data?) throws -> Data {
        guard !newer || maxVersionRange.contains(maxVersion)
        else {
            throw error(
                "対応上限は28から99の間で選んでください。",
                "Choose a maximum compatibility version between 28 and 99.",
                "请选择 28 到 99 之间的兼容上限。",
                "Elige una versión máxima de compatibilidad entre 28 y 99.")
        }
        var dict: [String: Any] = [:]
        if let existing {
            guard let object = try? PropertyListSerialization
                .propertyList(from: existing, format: nil),
                  let parsed = object as? [String: Any] else {
                throw error(
                    "Apple Watchのペアリング設定ファイルを読み取れなかったため、何も変更していません。",
                    "The Apple Watch pairing settings file could not be read, so nothing was changed.",
                    "无法读取 Apple Watch 配对设置文件，因此未做任何更改。",
                    "No se pudo leer el archivo de ajustes de enlace del Apple Watch, así que no se cambió nada.")
            }
            dict = parsed
        }
        if newer {
            dict[maxVersionKey] = maxVersion
        } else {
            dict.removeValue(forKey: maxVersionKey)
        }
        if legacy {
            dict[minVersionKey] = 1
            dict[minChipVersionKey] = 1
            dict[minQuickSwitchKey] = 1
            dict[eolChipIDsKey] = ""
        } else {
            dict.removeValue(forKey: minVersionKey)
            dict.removeValue(forKey: minChipVersionKey)
            dict.removeValue(forKey: minQuickSwitchKey)
            dict.removeValue(forKey: eolChipIDsKey)
        }
        return try PropertyListSerialization.data(
            fromPropertyList: dict, format: .binary, options: 0)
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
                throw error(
                    "Apple Watchのペアリング設定ファイルを読み取れなかったため、何も変更していません。",
                    "The Apple Watch pairing settings file could not be read, so nothing was changed.",
                    "无法读取 Apple Watch 配对设置文件，因此未做任何更改。",
                    "No se pudo leer el archivo de ajustes de enlace del Apple Watch, así que no se cambió nada.")
            }
            return data
        }
    }

    static func current(store: Store) -> Current {
        do {
            guard let data = try snapshot(store: store) else {
                return .missing
            }
            guard let values = parse(data) else {
                return .unreadable
            }
            return values
        } catch {
            return .unreadable
        }
    }

    /// Whether an in-app copy of the state from before the
    /// first change is kept, so Restore can put it back.
    static var hasKeptOriginal: Bool {
        !MoreFiles.records(
            feature: MoreFeature.watchPairing.rawValue)
            .filter { !$0.safety }.isEmpty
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
            ? error(
                "Apple Watchのペアリング互換を変更できなかったため、元の状態に戻しました。",
                "The Apple Watch pairing compatibility could not be changed, so the previous state has been restored.",
                "无法更改 Apple Watch 配对兼容性，因此已恢复原状。",
                "No se pudo cambiar la compatibilidad de enlace del Apple Watch, así que se restauró el estado anterior.")
            : error(
                "Apple Watchのペアリング互換を変更できず、元の状態にも戻せませんでした。アプリ内に控えたバックアップから戻してください。",
                "The Apple Watch pairing compatibility could not be changed, and the previous state could not be restored either. Restore from the backup kept inside the app.",
                "无法更改 Apple Watch 配对兼容性，也无法恢复原状。请从应用内保存的备份恢复。",
                "No se pudo cambiar la compatibilidad de enlace del Apple Watch ni restaurar el estado anterior. Restaura desde la copia guardada en la app.")
    }

    /// Writes the chosen bounds. The state from before the
    /// change is first kept inside the app and verified; if
    /// that copy cannot be kept, nothing is written. The
    /// written file is read back and checked.
    static func apply(store: Store, newer: Bool,
                      maxVersion: Int, legacy: Bool) throws {
        let before = try snapshot(store: store)
        let data = try makeData(newer: newer,
                                maxVersion: maxVersion,
                                legacy: legacy, existing: before)
        _ = try MoreFiles.backup(
            store: store,
            feature: MoreFeature.watchPairing.rawValue,
            paths: [path])
        do {
            try store.withAccessPath(directory) {
                PreferencesCache.flush(path: path)
                try data.write(to: URL(fileURLWithPath: path))
                PreferencesCache.flush(path: path)
                guard let written = FileManager.default
                        .contents(atPath: path),
                      parse(written) == parse(data) else {
                    throw failure(restored: false)
                }
            }
        } catch {
            throw failure(restored: rollBack(store: store,
                                             to: before))
        }
    }

    /// Puts back the state from before the first change
    /// made here, exactly as it was: the previous file, or
    /// no file when there was none. When no such copy is
    /// kept but a file with widened bounds exists (changed
    /// elsewhere), only the five bound keys are removed so
    /// the system defaults return, after keeping the
    /// current state as a safety record.
    static func restore(store: Store) throws {
        let before = try snapshot(store: store)
        let original = MoreFiles.records(
            feature: MoreFeature.watchPairing.rawValue)
            .filter { !$0.safety }.last
        let target: Data?
        if let original,
           let entry = original.entries.first(where: {
               $0.path == path
           }) {
            if entry.existed {
                guard let name = entry.fileName else {
                    throw error(
                        "アプリ内に控えたバックアップを確認できなかったため、何も変更していません。",
                        "The backup kept inside the app could not be verified, so nothing was changed.",
                        "无法验证应用内保存的备份，因此未做任何更改。",
                        "No se pudo verificar la copia guardada en la app, así que no se cambió nada.")
                }
                target = try Data(contentsOf: original.directory
                    .appendingPathComponent(name))
            } else {
                target = nil
            }
        } else if let before, let values = parse(before),
                  values.newerUnlocked || values.legacyUnlocked {
            target = try makeData(newer: false,
                                  maxVersion: defaultMaxVersion,
                                  legacy: false, existing: before)
        } else {
            throw error(
                "戻せるApple Watchのペアリング設定がまだありません。",
                "There is no Apple Watch pairing setting to restore yet.",
                "尚无可恢复的 Apple Watch 配对设置。",
                "Aún no hay ajustes de enlace del Apple Watch para restaurar.")
        }
        if target == before { return } // Already restored.
        _ = try MoreFiles.backup(
            store: store,
            feature: MoreFeature.watchPairing.rawValue,
            paths: [path], safety: true)
        do {
            try store.withAccessPath(directory) {
                PreferencesCache.flush(path: path)
                if let target {
                    try target.write(
                        to: URL(fileURLWithPath: path))
                } else if FileManager.default
                    .fileExists(atPath: path) {
                    try FileManager.default.removeItem(atPath: path)
                }
                PreferencesCache.flush(path: path)
                let now = FileManager.default.fileExists(atPath: path)
                    ? FileManager.default.contents(atPath: path)
                    : nil
                guard now == target else {
                    throw failure(restored: false)
                }
            }
        } catch {
            throw failure(restored: rollBack(store: store,
                                             to: before))
        }
    }
}

struct WatchPairingView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = MoreRunner()
    @State private var current: WatchPairing.Current?
    @State private var hasOriginal = false
    @State private var newer = false
    @State private var maxVersion = WatchPairing.defaultMaxVersion
    @State private var legacy = false
    @State private var confirmingApply = false
    @State private var confirmingRestore = false

    private var locked: Bool { !store.dangerousEditingEnabled }

    private var stateText: String {
        switch current {
        case .values:
            if current?.newerUnlocked == true
                || current?.legacyUnlocked == true {
                return CL("互換を緩和しています",
                          "Compatibility relaxed",
                          "已放宽兼容性",
                          "Compatibilidad ampliada")
            }
            return CL("標準の制限です", "Standard limits",
                      "标准限制", "Límites estándar")
        case .missing:
            return CL("標準（設定ファイルなし）",
                      "Default (no settings file)",
                      "默认（无设置文件）",
                      "Predeterminada (sin archivo de ajustes)")
        case .unreadable:
            return CL("読み取れませんでした",
                      "Could not be read", "无法读取",
                      "No se pudo leer")
        case nil:
            return CL("確認中…", "Checking…", "确认中…",
                      "Comprobando…")
        }
    }

    private func valueText(_ value: Int?) -> String {
        value.map(String.init)
            ?? CL("標準", "Default", "默认", "Predeterminado")
    }

    private var changed: Bool {
        guard let current, current != .unreadable else {
            return false
        }
        if newer != current.newerUnlocked
            || legacy != current.legacyUnlocked {
            return true
        }
        if newer, case .values(let max, _, _, _, _) = current {
            return max != maxVersion
        }
        return false
    }

    private var canRestore: Bool {
        !locked && current != nil && current != .unreadable
            && (hasOriginal
                || current?.newerUnlocked == true
                || current?.legacyUnlocked == true)
    }

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            Section {
                LabeledContent(
                    CL("現在の状態", "Current State",
                       "当前状态", "Estado actual"),
                    value: stateText)
                if case .values(let max, let min, let minChip,
                                let minQuick, let eol) = current {
                    LabeledContent(
                        CL("対応上限", "Maximum Compatibility",
                           "兼容上限", "Compatibilidad máxima"),
                        value: valueText(max))
                    LabeledContent(
                        CL("対応下限", "Minimum Compatibility",
                           "兼容下限", "Compatibilidad mínima"),
                        value: valueText(min))
                    LabeledContent(
                        CL("チップID付き対応下限",
                           "Minimum with Chip ID",
                           "带芯片 ID 的兼容下限",
                           "Mínima con ID de chip"),
                        value: valueText(minChip))
                    LabeledContent(
                        CL("切り替え対応下限",
                           "Minimum Quick Switch",
                           "快速切换兼容下限",
                           "Mínima de cambio rápido"),
                        value: valueText(minQuick))
                    LabeledContent(
                        CL("終了機種の制限",
                           "Retired Model Restriction",
                           "停产机型限制",
                           "Restricción de modelos retirados"),
                        value: eol
                            ? CL("解除されています", "Cleared",
                                 "已解除", "Eliminada")
                            : CL("標準", "Default", "默认",
                                 "Predeterminada"))
                }
                if current == .unreadable {
                    Text(CL("設定ファイルを読み取れないため、状態を確認できません。変更も行いません。",
                            "The settings file cannot be read, so the state cannot be confirmed and nothing will be changed.",
                            "无法读取设置文件，因此无法确认状态，也不会做任何更改。",
                            "No se puede leer el archivo de ajustes, así que no se puede confirmar el estado y no se cambiará nada."))
                        .font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } header: {
                Text(CL("状態", "State", "状态", "Estado"))
            } footer: {
                Text(CL("警告：ペアリングが失敗したり、既存のペアリングが壊れたりする恐れがあります。世代が大きく離れたwatchOSとは、制限を緩めても通信の仕組み自体が合わず、使えない場合があります。変更する前に元のファイルはアプリ内にも控え、この画面から元に戻せます。既にペアリング済みのApple Watchのデータには触れません。",
                        "Warning: pairing may fail, or an existing pairing may break. With watchOS generations far apart, the communication itself may not match even after relaxing the limits, and it may not work. The original file is kept inside the app before changing and can be restored from this screen. Data of an already paired Apple Watch is not touched.",
                        "警告：配对可能失败，或现有配对可能损坏。与世代相差很大的 watchOS 之间，即使放宽限制，通信方式本身也可能不匹配而无法使用。更改前会在应用内保存原文件，可在此画面恢复。不会触碰已配对 Apple Watch 的数据。",
                        "Advertencia: el enlace puede fallar o un enlace existente puede romperse. Con generaciones de watchOS muy alejadas, la comunicación en sí puede no coincidir aunque se amplíen los límites, y puede no funcionar. El archivo original se guarda en la app antes del cambio y se puede restaurar desde esta pantalla. No se tocan los datos de un Apple Watch ya enlazado."))
            }
            Section {
                Toggle(isOn: $newer) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(CL("新しいwatchOSとペアリングする",
                                "Pair a Newer watchOS",
                                "与更新的 watchOS 配对",
                                "Enlazar un watchOS más nuevo"))
                        Text(CL("対応上限を引き上げ、iOSを更新しなくても新しいwatchOSのApple Watchとペアリングを試せるようにします。",
                                "Raises the maximum compatibility version so pairing a newer watchOS can be tried without updating iOS.",
                                "提高兼容上限，使不更新 iOS 也能尝试与更新的 watchOS 配对。",
                                "Sube la versión máxima de compatibilidad para intentar enlazar un watchOS más nuevo sin actualizar iOS."))
                            .font(.caption).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .disabled(locked || current == nil
                          || current == .unreadable)
                if newer {
                    Stepper(value: $maxVersion,
                            in: WatchPairing.maxVersionRange) {
                        HStack {
                            Text(CL("対応上限",
                                    "Maximum Compatibility",
                                    "兼容上限",
                                    "Compatibilidad máxima"))
                            Spacer()
                            Text("\(maxVersion)")
                                .font(.body.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    .disabled(locked)
                }
            } header: {
                Text(CL("新しいwatchOS", "Newer watchOS",
                        "更新的 watchOS", "watchOS más nuevo"))
            }
            Section {
                Toggle(isOn: $legacy) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(CL("古いApple Watchとペアリングする",
                                "Pair an Older Apple Watch",
                                "与旧款 Apple Watch 配对",
                                "Enlazar un Apple Watch antiguo"))
                        Text(CL("対応下限を1まで下げ、終了機種の制限を解除して、古いApple Watchとのペアリングを試せるようにします。",
                                "Lowers the minimum compatibility versions to 1 and clears the retired-model restriction so pairing an older Apple Watch can be tried.",
                                "将兼容下限降到 1 并解除停产机型限制，使能尝试与旧款 Apple Watch 配对。",
                                "Baja las versiones mínimas de compatibilidad a 1 y elimina la restricción de modelos retirados para intentar enlazar un Apple Watch antiguo."))
                            .font(.caption).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .disabled(locked || current == nil
                          || current == .unreadable)
            } header: {
                Text(CL("古いApple Watch", "Older Apple Watch",
                        "旧款 Apple Watch", "Apple Watch antiguo"))
            } footer: {
                Text(CL("適用したあとはWatchアプリを開き直してください。反映されない場合は端末を再起動してください。",
                        "After applying, reopen the Watch app. If it does not take effect, restart the device.",
                        "应用后请重新打开 Watch 应用。如未生效，请重启设备。",
                        "Después de aplicar, vuelve a abrir la app Watch. Si no surte efecto, reinicia el dispositivo."))
            }
            Section {
                if runner.busy {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("処理中…", "Working…",
                                "处理中…", "Procesando…"))
                            .foregroundStyle(.secondary)
                    }
                }
                if let message = runner.message {
                    Text(message).font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } footer: {
                MoreNotice()
            }
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                status: stateText,
                primaryTitle: CL("適用する", "Apply",
                                 "应用", "Aplicar"),
                primarySymbol: "applewatch",
                destructive: true,
                disabled: locked || !changed,
                busy: runner.busy,
                onPrimary: { confirmingApply = true },
                secondaryTitle: CL("元に戻す", "Restore",
                                   "恢复", "Restaurar"),
                secondarySymbol: "arrow.uturn.backward",
                secondaryDisabled: !canRestore,
                onSecondary: { confirmingRestore = true })
        }
        .onAppear { refresh() }
        .onChange(of: runner.busy) { busy in
            if !busy { refresh() }
        }
        .confirmationDialog(
            CL("Apple Watchのペアリング互換を変更しますか？",
               "Change Apple Watch Pairing Compatibility?",
               "要更改 Apple Watch 配对兼容性吗？",
               "¿Cambiar la compatibilidad de enlace del Apple Watch?"),
            isPresented: $confirmingApply,
            titleVisibility: .visible) {
            Button(CL("適用する", "Apply", "应用", "Aplicar"),
                   role: .destructive) {
                let newer = self.newer
                let maxVersion = self.maxVersion
                let legacy = self.legacy
                runner.run(store: store, feature: .watchPairing,
                           success: CL("適用しました。Watchアプリを開き直してください。反映されない場合は端末を再起動してください。",
                                       "Applied. Reopen the Watch app. If it does not take effect, restart the device.",
                                       "已应用。请重新打开 Watch 应用。如未生效，请重启设备。",
                                       "Aplicado. Vuelve a abrir la app Watch. Si no surte efecto, reinicia el dispositivo.")) { store in
                    try WatchPairing.apply(
                        store: store, newer: newer,
                        maxVersion: maxVersion, legacy: legacy)
                    return nil
                }
            }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
        } message: {
            Text(CL("ペアリングが失敗したり、既存のペアリングが壊れたりする恐れがあります。元のファイルはアプリ内にも控え、この画面から元に戻せます。",
                    "Pairing may fail, or an existing pairing may break. The original file is also kept inside the app and can be restored from this screen.",
                    "配对可能失败，或现有配对可能损坏。原文件也会保存在应用内，可在此画面恢复。",
                    "El enlace puede fallar o un enlace existente puede romperse. El archivo original también se guarda en la app y se puede restaurar desde esta pantalla."))
        }
        .confirmationDialog(
            CL("Apple Watchのペアリング互換を元に戻しますか？",
               "Restore Apple Watch Pairing Compatibility?",
               "要恢复 Apple Watch 配对兼容性吗？",
               "¿Restaurar la compatibilidad de enlace del Apple Watch?"),
            isPresented: $confirmingRestore,
            titleVisibility: .visible) {
            Button(CL("元に戻す", "Restore", "恢复", "Restaurar")) {
                runner.run(store: store, feature: .watchPairing,
                           success: CL("元に戻しました。Watchアプリを開き直してください。反映されない場合は端末を再起動してください。",
                                       "Restored. Reopen the Watch app. If it does not take effect, restart the device.",
                                       "已恢复。请重新打开 Watch 应用。如未生效，请重启设备。",
                                       "Restaurado. Vuelve a abrir la app Watch. Si no surte efecto, reinicia el dispositivo.")) { store in
                    try WatchPairing.restore(store: store)
                    return nil
                }
            }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
        } message: {
            Text(CL("変更前の状態に戻します。反映にはWatchアプリの開き直しや端末の再起動が必要な場合があります。",
                    "Returns to the state from before the change. Reopening the Watch app or restarting the device may be needed for it to take effect.",
                    "恢复到更改前的状态。可能需要重新打开 Watch 应用或重启设备才能生效。",
                    "Vuelve al estado anterior al cambio. Puede hacer falta volver a abrir la app Watch o reiniciar el dispositivo para que surta efecto."))
        }
    }

    private func refresh() {
        let store = self.store
        Task.detached(priority: .userInitiated) {
            let result = WatchPairing.current(store: store)
            let kept = WatchPairing.hasKeptOriginal
            await MainActor.run {
                current = result
                hasOriginal = kept
                newer = result.newerUnlocked
                if case .values(let max, _, _, _, _) = result,
                   let max,
                   WatchPairing.maxVersionRange.contains(max) {
                    maxVersion = max
                }
                legacy = result.legacyUnlocked
            }
        }
    }
}
