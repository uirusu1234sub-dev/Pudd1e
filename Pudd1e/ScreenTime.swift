// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — Screen Time disabling, Samae-style: the two
// ScreenTimeAgent preference plists are moved aside to
// ".bak" so Screen Time cannot load them after a restart.
// Restoring moves the ".bak" files back, falling back to
// the copy kept inside this app when a ".bak" is missing.
// Both directions are idempotent: running either one again
// when the files are already in that state changes nothing.
import Foundation
import SwiftUI

enum ScreenTimeDisable {
    static let directory = "/private/var/mobile/Library/Preferences"
    static let fileNames = [
        "ScreenTimeAgent.plist",
        "com.apple.ScreenTimeAgent.plist",
    ]
    static var paths: [String] {
        fileNames.map { directory + "/" + $0 }
    }
    static var backupPaths: [String] {
        paths.map { $0 + ".bak" }
    }
    /// Every file this feature touches, for the pre-change
    /// backup kept inside the app.
    static var allPaths: [String] { paths + backupPaths }

    /// What the files on the device say right now. A file
    /// that exists but cannot be read is never reported as
    /// absent: the state is `.unreadable` and both actions
    /// stay disabled until it can be read.
    enum State: Equatable {
        /// At least one plist is in place and none is moved
        /// aside: Screen Time can load.
        case enabled
        /// No plist is in place and at least one ".bak"
        /// remains: disabled by moving the files aside.
        case disabled
        /// Some plists are in place and some are moved
        /// aside, or a plist and its ".bak" both exist.
        case partial
        /// Neither the plists nor their ".bak" files exist.
        case missing
        /// The files could not be read, so the state is
        /// unknown rather than guessed.
        case unreadable
    }

    /// Pure state judgement from per-file presence, kept
    /// apart from the file work so the automatic tests can
    /// confirm every combination without touching the
    /// device. `present[i]` is the plist, `moved[i]` its
    /// ".bak".
    static func state(present: [Bool], moved: [Bool]) -> State {
        let anyPresent = present.contains(true)
        let anyMoved = moved.contains(true)
        switch (anyPresent, anyMoved) {
        case (true, false): return .enabled
        case (false, true): return .disabled
        case (true, true): return .partial
        case (false, false): return .missing
        }
    }

    private static func error(_ ja: String, _ en: String,
                              _ zh: String, _ es: String) -> NSError {
        MoreFiles.error(ja, en, zh, es)
    }

    /// One file as it is now: absent, or its contents. A
    /// file that exists but whose contents cannot be read
    /// throws instead of looking absent.
    private static func snapshot(store: Store,
                                 path: String) throws -> Data? {
        PreferencesCache.flush(path: path)
        return try store.withAccessPath(directory) {
            guard FileManager.default.fileExists(atPath: path)
            else { return nil }
            guard let data = FileManager.default
                .contents(atPath: path) else {
                throw error(
                    "スクリーンタイムの設定ファイルが読み取れなかったため、何も変更していません。",
                    "The Screen Time settings file could not be read, so nothing was changed.",
                    "无法读取屏幕使用时间设置文件，因此未做任何更改。",
                    "No se pudo leer el archivo de ajustes de Tiempo de uso, así que no se cambió nada.")
            }
            return data
        }
    }

    private static func snapshots(store: Store)
        throws -> [String: Data?] {
        var result: [String: Data?] = [:]
        for path in allPaths {
            // .some(nil) records "did not exist"; assigning
            // nil would drop the key.
            result[path] = .some(try snapshot(store: store,
                                              path: path))
        }
        return result
    }

    static func currentState(store: Store) throws -> State {
        let files = try snapshots(store: store)
        return state(
            present: paths.map { files[$0] ?? nil != nil },
            moved: backupPaths.map { files[$0] ?? nil != nil })
    }

    /// Puts every touched file back exactly as the snapshot
    /// had it, and confirms the result by reading again.
    private static func rollBack(store: Store,
                                 to snapshot: [String: Data?]) -> Bool {
        do {
            try store.withAccessPath(directory) {
                for path in allPaths {
                    PreferencesCache.flush(path: path)
                    if let data = snapshot[path] ?? nil {
                        try data.write(to: URL(fileURLWithPath: path))
                    } else if FileManager.default
                        .fileExists(atPath: path) {
                        try FileManager.default.removeItem(atPath: path)
                    }
                    PreferencesCache.flush(path: path)
                }
            }
            let now = try snapshots(store: store)
            return allPaths.allSatisfy {
                (now[$0] ?? nil) == (snapshot[$0] ?? nil)
            }
        } catch {
            return false
        }
    }

    private static func failure(restored: Bool) -> NSError {
        restored
            ? error(
                "スクリーンタイムの設定ファイルを変更できなかったため、元の状態に戻しました。",
                "The Screen Time settings file could not be changed, so the previous state has been restored.",
                "无法更改屏幕使用时间设置文件，因此已恢复原状。",
                "No se pudo cambiar el archivo de ajustes de Tiempo de uso, así que se restauró el estado anterior.")
            : error(
                "スクリーンタイムの設定ファイルを変更できず、元の状態にも戻せませんでした。アプリ内に控えたバックアップから戻してください。",
                "The Screen Time settings file could not be changed, and the previous state could not be restored either. Restore from the backup kept inside the app.",
                "无法更改屏幕使用时间设置文件，也无法恢复原状。请从应用内保存的备份恢复。",
                "No se pudo cambiar el archivo de ajustes de Tiempo de uso ni restaurar el estado anterior. Restaura desde la copia guardada en la app.")
    }

    /// Moves both plists to ".bak". The state from before
    /// the change is first kept inside the app and
    /// verified; if that copy cannot be kept, nothing is
    /// moved. Files already moved aside are left as they
    /// are, so running this again is safe.
    static func disable(store: Store) throws {
        let before = try snapshots(store: store)
        guard paths.contains(where: { before[$0] ?? nil != nil })
        else {
            if backupPaths.contains(where: {
                before[$0] ?? nil != nil
            }) {
                return // Already disabled.
            }
            throw error(
                "スクリーンタイムの設定ファイルが見つからなかったため、無効化できませんでした。",
                "No Screen Time settings file was found, so it could not be disabled.",
                "未找到屏幕使用时间设置文件，因此无法禁用。",
                "No se encontró el archivo de ajustes de Tiempo de uso, así que no se pudo desactivar.")
        }
        _ = try MoreFiles.backup(store: store,
                                 feature: MoreFeature.screenTime.rawValue,
                                 paths: allPaths)
        do {
            try store.withAccessPath(directory) {
                for (path, backupPath) in zip(paths, backupPaths) {
                    guard let data = before[path] ?? nil else {
                        continue
                    }
                    PreferencesCache.flush(path: path)
                    // An older ".bak" is replaced by the file
                    // being moved now; both were kept in the
                    // in-app backup above first.
                    if FileManager.default
                        .fileExists(atPath: backupPath) {
                        try FileManager.default
                            .removeItem(atPath: backupPath)
                    }
                    try FileManager.default.moveItem(
                        atPath: path, toPath: backupPath)
                    PreferencesCache.flush(path: path)
                    guard !FileManager.default
                            .fileExists(atPath: path),
                          FileManager.default
                            .contents(atPath: backupPath) == data
                    else {
                        throw failure(restored: false)
                    }
                }
            }
        } catch {
            throw failure(restored: rollBack(store: store, to: before))
        }
    }

    /// Moves the ".bak" files back. When a ".bak" is
    /// missing, the copy kept inside the app by the
    /// disabling change is written back instead. Files
    /// already back in place are left as they are.
    static func restore(store: Store) throws {
        let before = try snapshots(store: store)
        // The in-app copy from the disabling change, read
        // before anything here overwrites the records.
        let kept = MoreFiles.records(
            feature: MoreFeature.screenTime.rawValue)
            .first(where: { !$0.safety })
        func keptData(for path: String) -> Data? {
            guard let kept,
                  let entry = kept.entries.first(where: {
                      $0.path == path && $0.existed
                  }),
                  let name = entry.fileName else { return nil }
            return try? Data(contentsOf: kept.directory
                .appendingPathComponent(name))
        }
        let hasMoved = backupPaths.contains {
            before[$0] ?? nil != nil
        }
        let hasKept = paths.contains { keptData(for: $0) != nil }
        guard hasMoved || hasKept else {
            if paths.contains(where: { before[$0] ?? nil != nil }) {
                return // Already restored.
            }
            throw error(
                "戻せるスクリーンタイムの設定がまだありません。",
                "There is no Screen Time setting to restore yet.",
                "尚无可恢复的屏幕使用时间设置。",
                "Aún no hay ajustes de Tiempo de uso para restaurar.")
        }
        // Keep the state from before this restore too, as a
        // safety record that does not replace the in-app
        // copy above.
        _ = try MoreFiles.backup(store: store,
                                 feature: MoreFeature.screenTime.rawValue,
                                 paths: allPaths, safety: true)
        do {
            try store.withAccessPath(directory) {
                for (path, backupPath) in zip(paths, backupPaths) {
                    PreferencesCache.flush(path: path)
                    if let data = before[backupPath] ?? nil {
                        if FileManager.default
                            .fileExists(atPath: path) {
                            try FileManager.default
                                .removeItem(atPath: path)
                        }
                        try FileManager.default.moveItem(
                            atPath: backupPath, toPath: path)
                        PreferencesCache.flush(path: path)
                        guard FileManager.default
                                .contents(atPath: path) == data,
                              !FileManager.default
                                .fileExists(atPath: backupPath)
                        else {
                            throw failure(restored: false)
                        }
                    } else if before[path] ?? nil == nil,
                              let data = keptData(for: path) {
                        try data.write(to: URL(fileURLWithPath: path))
                        PreferencesCache.flush(path: path)
                        guard FileManager.default
                                .contents(atPath: path) == data
                        else {
                            throw failure(restored: false)
                        }
                    }
                }
            }
        } catch {
            throw failure(restored: rollBack(store: store, to: before))
        }
    }
}

struct ScreenTimeView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = MoreRunner()
    @State private var state: ScreenTimeDisable.State?
    @State private var confirmingDisable = false
    @State private var confirmingRestore = false

    private var locked: Bool { !store.dangerousEditingEnabled }

    private var stateText: String {
        switch state {
        case .enabled:
            return CL("有効です", "Enabled", "已启用", "Activado")
        case .disabled:
            return CL("無効化されています", "Disabled",
                      "已禁用", "Desactivado")
        case .partial:
            return CL("一部だけ無効化されています",
                      "Partly disabled", "仅部分禁用",
                      "Desactivado en parte")
        case .missing:
            return CL("設定ファイルがありません",
                      "No settings file", "没有设置文件",
                      "Sin archivo de ajustes")
        case .unreadable:
            return CL("状態を読み取れませんでした",
                      "The state could not be read",
                      "无法读取状态",
                      "No se pudo leer el estado")
        case nil:
            return CL("確認中…", "Checking…", "确认中…",
                      "Comprobando…")
        }
    }

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            Section {
                LabeledContent(
                    CL("現在の状態", "Current State",
                       "当前状态", "Estado actual"),
                    value: stateText)
                if state == .unreadable {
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
                Text(CL("スクリーンタイムの設定ファイル2つを別の名前に移し、再起動後に読み込めなくします。変更する前に元のファイルはアプリ内にも控えます。無効化も元に戻す場合も、反映には端末の再起動が必要です。",
                        "Moves the two Screen Time settings files aside so they cannot be loaded after a restart. The original files are also kept inside the app before changing. A restart is needed for either disabling or restoring to take effect.",
                        "将两个屏幕使用时间设置文件改名移开，使其在重启后无法加载。更改前也会在应用内保存原文件。无论禁用还是恢复，都需要重启设备才能生效。",
                        "Mueve los dos archivos de ajustes de Tiempo de uso para que no se carguen tras reiniciar. Los archivos originales también se guardan en la app antes del cambio. Tanto desactivar como restaurar requiere reiniciar el dispositivo."))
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
                primaryTitle: CL("無効化", "Disable",
                                 "禁用", "Desactivar"),
                primarySymbol: "hourglass",
                destructive: true,
                disabled: locked || state == nil
                    || state == .disabled || state == .missing
                    || state == .unreadable,
                busy: runner.busy,
                onPrimary: { confirmingDisable = true },
                secondaryTitle: CL("元に戻す", "Restore",
                                   "恢复", "Restaurar"),
                secondarySymbol: "arrow.uturn.backward",
                secondaryDisabled: locked || state == nil
                    || state == .enabled || state == .missing
                    || state == .unreadable,
                onSecondary: { confirmingRestore = true })
        }
        .onAppear { refresh() }
        .onChange(of: runner.busy) { busy in
            if !busy { refresh() }
        }
        .confirmationDialog(
            CL("スクリーンタイムを無効化しますか？",
               "Disable Screen Time?",
               "要禁用屏幕使用时间吗？",
               "¿Desactivar Tiempo de uso?"),
            isPresented: $confirmingDisable,
            titleVisibility: .visible) {
            Button(CL("無効化", "Disable", "禁用", "Desactivar"),
                   role: .destructive) {
                runner.run(store: store, feature: .screenTime,
                           success: CL("無効化しました。端末を再起動してください。",
                                       "Disabled. Restart the device.",
                                       "已禁用。请重启设备。",
                                       "Desactivado. Reinicia el dispositivo.")) { store in
                    try ScreenTimeDisable.disable(store: store)
                    return nil
                }
            }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
        } message: {
            Text(CL("設定ファイルは別の名前に移され、元のファイルはアプリ内にも控えます。反映には端末の再起動が必要です。",
                    "The settings files are moved aside and the originals are also kept inside the app. A restart is needed for it to take effect.",
                    "设置文件会被改名移开，原文件也会保存在应用内。需要重启设备才能生效。",
                    "Los archivos de ajustes se mueven y los originales también se guardan en la app. Se necesita reiniciar para que surta efecto."))
        }
        .confirmationDialog(
            CL("スクリーンタイムを元に戻しますか？",
               "Restore Screen Time?",
               "要恢复屏幕使用时间吗？",
               "¿Restaurar Tiempo de uso?"),
            isPresented: $confirmingRestore,
            titleVisibility: .visible) {
            Button(CL("元に戻す", "Restore", "恢复", "Restaurar")) {
                runner.run(store: store, feature: .screenTime,
                           success: CL("元に戻しました。端末を再起動してください。",
                                       "Restored. Restart the device.",
                                       "已恢复。请重启设备。",
                                       "Restaurado. Reinicia el dispositivo.")) { store in
                    try ScreenTimeDisable.restore(store: store)
                    return nil
                }
            }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
        } message: {
            Text(CL("移しておいた設定ファイルを元の場所に戻します。反映には端末の再起動が必要です。",
                    "Moves the settings files back to their original place. A restart is needed for it to take effect.",
                    "将移开的设置文件放回原处。需要重启设备才能生效。",
                    "Devuelve los archivos de ajustes a su sitio original. Se necesita reiniciar para que surta efecto."))
        }
    }

    private func refresh() {
        let store = self.store
        Task.detached(priority: .userInitiated) {
            let result = (try? ScreenTimeDisable
                .currentState(store: store)) ?? .unreadable
            await MainActor.run { state = result }
        }
    }
}
