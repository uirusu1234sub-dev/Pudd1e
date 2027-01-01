// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — additional non-jailbreak customization tools.
//
// The feature catalogue and several file locations were
// cross-checked against GestaltMoon (GPL-3.0,
// https://github.com/eliyaabouei-cloud/GestaltMoon) and
// Facet (GPL-3.0, https://github.com/huami1314/Facet). No
// source code from either project is copied here; the implementation
// below is original and uses Pudd1e's existing hotd0g /
// worse_query access layer. Every change first keeps the
// previous file (or records that it did not exist) inside this
// app's container, verifies the write by reading it back, and
// can be restored from the same screen.
import Darwin
import Foundation
import PhotosUI
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Four-language string for the screens in this file. Japanese
/// is the source language; English, Simplified Chinese and
/// Spanish are complete here rather than in the segment tables,
/// so no screen can mix languages or leave a segment behind.
func CL(_ ja: String, _ en: String, _ zh: String, _ es: String) -> String {
    switch L10n.resolved {
    case "en": return en
    case "zh": return zh
    case "es": return es
    default: return ja
    }
}

// MARK: - Feature catalogue

enum CandidateFeature: String, CaseIterable, Identifiable {
    case statusBar
    case badges
    case wallet
    case keypadTheme
    case iconTheme
    case hiddenSettings
    case airDrop
    case carPlayWallpaper
    case installedWallpaper
    case appArtwork
    case profileSwitches
    case shortcuts
    case liquidGlassApps

    var id: String { rawValue }

    var title: String {
        switch self {
        case .statusBar:
            return CL("ステータスバー編集", "Status Bar", "状态栏编辑", "Barra de estado")
        case .badges:
            return CL("アプリのバッジ編集", "App Badges", "应用角标编辑", "Insignias de apps")
        case .wallet:
            return CL("Walletカードの絵柄変更", "Wallet Card Artwork", "Wallet 卡片图案", "Diseño de tarjetas de Wallet")
        case .keypadTheme:
            return CL("パスコード・ダイヤル画面のテーマ", "Passcode and Dialer Themes", "密码与拨号键盘主题", "Temas de código y marcador")
        case .iconTheme:
            return CL("アイコンテーマとホーム画面レイアウト", "Icon Themes and Home Screen Layout", "图标主题与主屏幕布局", "Temas de iconos y pantalla de inicio")
        case .hiddenSettings:
            return CL("隠し設定のトグル集", "Hidden Settings", "隐藏设置开关", "Ajustes ocultos")
        case .airDrop:
            return CL("AirDrop「すべての人」を常時有効に", "AirDrop Everyone, Always", "AirDrop 始终允许所有人", "AirDrop para todos, siempre")
        case .carPlayWallpaper:
            return CL("CarPlay壁紙", "CarPlay Wallpaper", "CarPlay 壁纸", "Fondo de CarPlay")
        case .installedWallpaper:
            return CL("今の壁紙の取り出し", "Installed Wallpaper", "导出当前壁纸", "Fondo instalado")
        case .appArtwork:
            return CL("アプリの起動画面・効果音の差し替え", "App Launch Images and Sounds", "应用启动图与音效", "Imágenes de inicio y sonidos")
        case .profileSwitches:
            return CL("構成プロファイル項目とOTAアップデート停止", "Configuration Profiles and OTA Updates", "配置描述文件与 OTA 更新", "Perfiles de configuración y OTA")
        case .shortcuts:
            return CL("ショートカットのバナー消し・隠しシステムアプリ", "Shortcuts and Hidden System Apps", "快捷指令横幅与隐藏系统应用", "Atajos y apps del sistema ocultas")
        case .liquidGlassApps:
            return CL("Liquid Glassの調整", "Liquid Glass Settings", "Liquid Glass 调整", "Ajustes de Liquid Glass")
        }
    }

    var detail: String {
        switch self {
        case .statusBar:
            return CL("キャリア名、時計、表示アイコン", "Carrier, clock and system icons", "运营商、时钟和系统图标", "Operador, reloj e iconos")
        case .badges:
            return CL("赤いバッジの数字や文字", "Number or text on red badges", "红色角标的数字或文字", "Número o texto en insignias rojas")
        case .wallet:
            return CL("カードやパスの絵を写真に変更", "Replace card and pass artwork", "将卡片或通行证图案换成照片", "Cambiar el diseño de tarjetas y pases")
        case .keypadTheme:
            return CL("数字ボタンの絵を変更", "Replace number-key artwork", "更换数字按键图案", "Cambiar las teclas numéricas")
        case .iconTheme:
            return CL("アイコン差し替えと並びの保存", "Replace icons and save the layout", "更换图标并保存布局", "Cambiar iconos y guardar la disposición")
        case .hiddenSettings:
            return CL("設定ファイル側の隠し項目", "Hidden preference switches", "偏好设置中的隐藏项目", "Interruptores ocultos de preferencias")
        case .airDrop:
            return CL("10分で戻る制限を外します", "Remove the 10-minute timeout", "取消 10 分钟后自动恢复的限制", "Quitar el límite de 10 minutos")
        case .carPlayWallpaper:
            return CL("壁紙ファイルの確認とバックアップ", "Review and back up wallpaper files", "查看并备份壁纸文件", "Revisar y copiar los archivos de fondo")
        case .installedWallpaper:
            return CL("元画像と見た目を保存・共有", "Save and share the originals", "保存并分享原图", "Guardar y compartir los originales")
        case .appArtwork:
            return CL("アプリごとの絵と音を変更", "Replace per-app artwork and sounds", "更换每个应用的图案与声音", "Cambiar imagen y sonido por app")
        case .profileSwitches:
            return CL("制限項目とアップデートの停止", "Restrictions and update blocking", "限制项目与停止更新", "Restricciones y bloqueo de actualizaciones")
        case .shortcuts:
            return CL("通知バナーと隠れたアプリ", "Banners and hidden apps", "通知横幅与隐藏应用", "Banners y apps ocultas")
        case .liquidGlassApps:
            return CL("反射や無効化、他社アプリへの適用", "Highlights, disabling and other apps", "反光、停用与其他应用", "Reflejos, desactivación y otras apps")
        }
    }

    var symbol: String {
        switch self {
        case .statusBar: return "antenna.radiowaves.left.and.right"
        case .badges: return "app.badge.fill"
        case .wallet: return "wallet.pass.fill"
        case .keypadTheme: return "circle.grid.3x3.fill"
        case .iconTheme: return "square.grid.3x3.fill"
        case .hiddenSettings: return "switch.2"
        case .airDrop: return "dot.radiowaves.left.and.right"
        case .carPlayWallpaper: return "car.fill"
        case .installedWallpaper: return "photo.on.rectangle.angled"
        case .appArtwork: return "play.rectangle.fill"
        case .profileSwitches: return "doc.badge.gearshape.fill"
        case .shortcuts: return "bolt.square.fill"
        case .liquidGlassApps: return "drop.fill"
        }
    }

    var color: IconColor {
        switch self {
        case .statusBar, .airDrop, .liquidGlassApps: return .blue
        case .badges, .iconTheme: return .indigo
        case .wallet, .carPlayWallpaper: return .green
        case .keypadTheme, .shortcuts: return .orange
        case .hiddenSettings, .profileSwitches: return .red
        case .installedWallpaper, .appArtwork: return .cyan
        }
    }

    /// Dangerous items stay behind the same lock and red
    /// warning as dangerous Gestalt editing.
    var dangerous: Bool {
        switch self {
        case .hiddenSettings, .profileSwitches, .iconTheme,
             .keypadTheme, .appArtwork, .liquidGlassApps:
            return true
        default:
            return false
        }
    }

    var section: String {
        switch self {
        case .statusBar, .badges, .wallet, .keypadTheme,
             .iconTheme, .carPlayWallpaper, .installedWallpaper,
             .appArtwork, .liquidGlassApps:
            return CL("見た目", "Appearance", "外观", "Apariencia")
        case .hiddenSettings, .airDrop, .profileSwitches, .shortcuts:
            return CL("システム", "System", "系统", "Sistema")
        }
    }
}

// MARK: - Backup-first file engine

struct CandidateBackupEntry: Codable {
    var path: String
    var existed: Bool
    var fileName: String?
}

struct CandidateBackupRecord: Codable, Identifiable {
    var id: String { directory.lastPathComponent }
    var feature: String
    var date: Date
    var safety: Bool
    var entries: [CandidateBackupEntry]
    /// Filled in when listed from disk; not stored in the manifest.
    var directory: URL = URL(fileURLWithPath: "/")

    private enum CodingKeys: String, CodingKey {
        case feature, date, safety, entries
    }
}

enum CandidateFiles {
    static var root: URL {
        Store.supportDirectory.appendingPathComponent(
            "CandidateBackups", isDirectory: true)
    }

    static func error(_ ja: String, _ en: String,
                      _ zh: String, _ es: String) -> NSError {
        NSError(domain: "Pudd1e", code: -40,
                userInfo: [NSLocalizedDescriptionKey: CL(ja, en, zh, es)])
    }

    /// Foundation file errors arrive as English system
    /// sentences ("You don't have permission to save the
    /// file ..."). Never show those raw: keep our own
    /// already-localised errors, and turn anything else
    /// into a plain sentence in the selected language.
    static func localizedFailure(_ error: Error,
                                 restored: Bool) -> Error {
        if (error as NSError).domain == "Pudd1e" { return error }
        if restored {
            return self.error(
                "設定ファイルに書き込めなかったため、変更を適用できませんでした。元の状態に戻しました。",
                "The settings file could not be written, so the change was not applied. The previous state has been restored.",
                "无法写入设置文件，因此未应用更改。已恢复原状。",
                "No se pudo escribir el archivo de ajustes, así que no se aplicó el cambio. Se restauró el estado anterior.")
        }
        return self.error(
            "設定ファイルに書き込めなかったため、元に戻せませんでした。下の「変更前の状態に戻す」を試してください。",
            "The settings file could not be written, so it could not be restored. Try “Restore the Previous State” below.",
            "无法写入设置文件，因此未能恢复。请尝试下方的“恢复更改前的状态”。",
            "No se pudo escribir el archivo de ajustes, así que no se pudo restaurar. Prueba «Restaurar el estado anterior» abajo.")
    }

    static func checkPath(_ path: String) throws {
        guard path.hasPrefix("/private/var/mobile/")
                || path.hasPrefix("/private/var/containers/")
                || path.hasPrefix("/private/var/preferences/")
        else {
            throw CandidateFiles.error("対象の場所が確認できないため、何も変更していません。",
                        "The target location could not be confirmed, so nothing was changed.",
                        "无法确认目标位置，因此未做任何更改。",
                        "No se pudo confirmar la ubicación, así que no se cambió nada.")
        }
    }

    /// Reads a target file, telling "not there" apart from
    /// "there but unreadable". contents(atPath:) returns nil
    /// for both, and treating an unreadable existing file as
    /// absent would record existed:false, overwrite the real
    /// file, and make restore delete it. A directory or other
    /// non-regular file at the target is likewise refused
    /// before anything changes, so restore can never
    /// recursively delete a tree that was recorded as absent.
    static func existingData(atPath path: String) throws -> Data? {
        var info = stat()
        if lstat(path, &info) != 0 {
            if errno == ENOENT { return nil }
            throw CandidateFiles.error("対象のファイルを確認できなかったため、何も変更していません。",
                        "The target file could not be checked, so nothing was changed.",
                        "无法确认目标文件，因此未做任何更改。",
                        "No se pudo comprobar el archivo de destino, así que no se cambió nada.")
        }
        guard (info.st_mode & S_IFMT) == S_IFREG else {
            throw CandidateFiles.error("対象が通常のファイルではないため、何も変更していません。",
                        "The target is not a regular file, so nothing was changed.",
                        "目标不是普通文件，因此未做任何更改。",
                        "El destino no es un archivo normal, así que no se cambió nada.")
        }
        guard let data = FileManager.default.contents(atPath: path)
        else {
            throw CandidateFiles.error("対象のファイルを読み取れなかったため、何も変更していません。",
                        "The target file could not be read, so nothing was changed.",
                        "无法读取目标文件，因此未做任何更改。",
                        "No se pudo leer el archivo de destino, así que no se cambió nada.")
        }
        return data
    }

    /// Removes a target only when it is a regular file (or
    /// already absent), never a directory tree.
    static func removeRegularFile(atPath path: String) throws {
        var info = stat()
        if lstat(path, &info) != 0 {
            if errno == ENOENT { return }
            throw CandidateFiles.error("対象のファイルを確認できなかったため、何も変更していません。",
                        "The target file could not be checked, so nothing was changed.",
                        "无法确认目标文件，因此未做任何更改。",
                        "No se pudo comprobar el archivo de destino, así que no se cambió nada.")
        }
        guard (info.st_mode & S_IFMT) == S_IFREG else {
            throw CandidateFiles.error("対象が通常のファイルではないため、何も変更していません。",
                        "The target is not a regular file, so nothing was changed.",
                        "目标不是普通文件，因此未做任何更改。",
                        "El destino no es un archivo normal, así que no se cambió nada.")
        }
        try FileManager.default.removeItem(atPath: path)
    }

    /// Keeps the current bytes of every path (or records its
    /// absence) inside this app's container and verifies the
    /// copies by reading them back. Throws before any change
    /// when a backup cannot be kept.
    @discardableResult
    static func backup(store: Store, feature: CandidateFeature,
                       paths: [String], safety: Bool = false) throws
        -> CandidateBackupRecord {
        let unique = Array(Set(paths)).sorted()
        for path in unique { try checkPath(path) }
        let stamp = ISO8601DateFormatter().string(from: Date())
            .replacingOccurrences(of: ":", with: "-")
        let directory = root.appendingPathComponent(feature.rawValue)
            .appendingPathComponent(
                stamp + "-" + String(UUID().uuidString.prefix(8)),
                isDirectory: true)
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true)
        var entries: [CandidateBackupEntry] = []
        do {
            for (index, path) in unique.enumerated() {
                let parent = (path as NSString).deletingLastPathComponent
                PreferencesCache.flush(path: path)
                let data: Data? = try store.withAccessPath(parent) {
                    try existingData(atPath: path)
                }
                if let data {
                    let name = "\(index).bin"
                    let url = directory.appendingPathComponent(name)
                    try data.write(to: url, options: .atomic)
                    guard try Data(contentsOf: url) == data else {
                        throw CandidateFiles.error("変更前のバックアップを確認できなかったため、何も変更していません。",
                                    "The pre-change backup could not be verified, so nothing was changed.",
                                    "无法验证更改前的备份，因此未做任何更改。",
                                    "No se pudo verificar la copia previa, así que no se cambió nada.")
                    }
                    entries.append(CandidateBackupEntry(
                        path: path, existed: true, fileName: name))
                } else {
                    entries.append(CandidateBackupEntry(
                        path: path, existed: false, fileName: nil))
                }
            }
            var record = CandidateBackupRecord(
                feature: feature.rawValue, date: Date(),
                safety: safety, entries: entries)
            record.directory = directory
            let manifest = try JSONEncoder().encode(record)
            try manifest.write(
                to: directory.appendingPathComponent("manifest.json"),
                options: .atomic)
            return record
        } catch {
            try? FileManager.default.removeItem(at: directory)
            throw CandidateFiles.error("変更前のバックアップを作成できなかったため、何も変更していません。",
                        "The pre-change backup could not be created, so nothing was changed.",
                        "无法创建更改前的备份，因此未做任何更改。",
                        "No se pudo crear la copia previa, así que no se cambió nada.")
        }
    }

    static func records(feature: CandidateFeature) -> [CandidateBackupRecord] {
        let directory = root.appendingPathComponent(feature.rawValue)
        let children = (try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: nil)) ?? []
        var decoded: [CandidateBackupRecord] = []
        let lock = NSLock()
        DispatchQueue.concurrentPerform(iterations: children.count) { index in
            let child = children[index]
            guard let data = try? Data(contentsOf:
                    child.appendingPathComponent("manifest.json")),
                  var record = try? JSONDecoder().decode(
                    CandidateBackupRecord.self, from: data)
            else { return }
            record.directory = child
            lock.lock(); decoded.append(record); lock.unlock()
        }
        return decoded.sorted { $0.date > $1.date }
    }

    /// Restores the newest change record. The state from before
    /// the restore is kept as a safety record first, and if the
    /// restore itself fails part-way, that safety state is put
    /// back so the device is not left half-restored.
    @discardableResult
    static func restoreLatest(store: Store,
                              feature: CandidateFeature) throws -> Int {
        guard let record = records(feature: feature)
            .first(where: { !$0.safety }) else {
            throw CandidateFiles.error("戻せるバックアップがまだありません。",
                        "There is no backup to restore yet.",
                        "尚无可恢复的备份。",
                        "Aún no hay una copia para restaurar.")
        }
        let safety = try backup(store: store, feature: feature,
                                paths: record.entries.map(\.path),
                                safety: true)
        do {
            try restoreEntries(store: store, record: record)
        } catch {
            let restored = (try? restoreEntries(
                store: store, record: safety)) != nil
            throw localizedFailure(error, restored: restored)
        }
        return record.entries.count
    }

    private static func restoreEntries(
        store: Store, record: CandidateBackupRecord) throws {
        for entry in record.entries {
            try checkPath(entry.path)
            let parent = (entry.path as NSString).deletingLastPathComponent
            PreferencesCache.flush(path: entry.path)
            try store.withAccessPath(parent) {
                if entry.existed {
                    guard let name = entry.fileName else {
                        throw CandidateFiles.error("バックアップの記録が読み取れなかったため、何も変更していません。",
                                    "The backup record could not be read, so nothing was changed.",
                                    "无法读取备份记录，因此未做任何更改。",
                                    "No se pudo leer el registro de la copia, así que no se cambió nada.")
                    }
                    let data = try Data(contentsOf:
                        record.directory.appendingPathComponent(name))
                    try FileManager.default.createDirectory(
                        atPath: parent, withIntermediateDirectories: true)
                    try data.write(to: URL(fileURLWithPath: entry.path))
                    PreferencesCache.flush(path: entry.path)
                    guard FileManager.default.contents(atPath: entry.path) == data
                    else {
                        throw CandidateFiles.error("復元後の確認ができませんでした。",
                                    "The restored file could not be verified.",
                                    "无法验证恢复后的文件。",
                                    "No se pudo verificar el archivo restaurado.")
                    }
                } else {
                    try removeRegularFile(atPath: entry.path)
                    PreferencesCache.flush(path: entry.path)
                }
            }
        }
    }

    /// Backup, write (or delete when data is nil), verify, and
    /// roll back from the in-memory original on failure.
    static func write(store: Store, feature: CandidateFeature,
                      path: String, data: Data?) throws {
        try writeMany(store: store, feature: feature,
                      files: [(path, data)])
    }

    static func writeMany(store: Store, feature: CandidateFeature,
                          files: [(String, Data?)]) throws {
        guard !files.isEmpty else { return }
        _ = try backup(store: store, feature: feature,
                       paths: files.map(\.0))
        var originals: [String: Data?] = [:]
        do {
            for (path, data) in files {
                let parent = (path as NSString).deletingLastPathComponent
                PreferencesCache.flush(path: path)
                try store.withAccessPath(parent) {
                    if !originals.keys.contains(path) {
                        // .some(nil) records "did not exist";
                        // assigning nil would remove the key and
                        // a repeated path would re-read the
                        // already-written file as its original.
                        originals[path] = .some(
                            try existingData(atPath: path))
                    }
                    if let data {
                        try FileManager.default.createDirectory(
                            atPath: parent,
                            withIntermediateDirectories: true)
                        try data.write(to: URL(fileURLWithPath: path))
                        PreferencesCache.flush(path: path)
                        guard FileManager.default
                            .contents(atPath: path) == data else {
                            throw CandidateFiles.error("書き込み後の確認ができませんでした。元の状態に戻します。",
                                        "The write could not be verified. Restoring the previous state.",
                                        "无法验证写入结果。正在恢复原状。",
                                        "No se pudo verificar la escritura. Restaurando el estado anterior.")
                        }
                    } else {
                        try removeRegularFile(atPath: path)
                        PreferencesCache.flush(path: path)
                    }
                }
            }
        } catch {
            // Roll back everything touched so far, and only
            // report "restored" when every rollback step and
            // its read-back verification actually succeeded.
            var restored = true
            for (path, original) in originals {
                let parent = (path as NSString).deletingLastPathComponent
                PreferencesCache.flush(path: path)
                let ok = (try? store.withAccessPath(parent) {
                    () -> Void in
                    if let original {
                        try FileManager.default.createDirectory(
                            atPath: parent,
                            withIntermediateDirectories: true)
                        try original.write(to: URL(fileURLWithPath: path))
                        guard FileManager.default
                            .contents(atPath: path) == original else {
                            throw CandidateFiles.error("元の状態に戻したあとの確認ができませんでした。",
                                        "The rollback could not be verified.",
                                        "无法验证回滚结果。",
                                        "No se pudo verificar la reversión.")
                        }
                    } else {
                        try removeRegularFile(atPath: path)
                    }
                    // The rollback write needs the same cache
                    // flush as the write it undoes, or cfprefsd
                    // can write the failed values back again.
                    PreferencesCache.flush(path: path)
                }) != nil
                if !ok { restored = false }
            }
            throw localizedFailure(error, restored: restored)
        }
    }

    static func read(store: Store, path: String) throws -> Data? {
        try checkPath(path)
        PreferencesCache.flush(path: path)
        let parent = (path as NSString).deletingLastPathComponent
        return try store.withAccessPath(parent) {
            try existingData(atPath: path)
        }
    }

    static func readPlist(store: Store, path: String) throws -> [String: Any] {
        guard let data = try read(store: store, path: path) else { return [:] }
        guard let object = try? PropertyListSerialization.propertyList(
                from: data, options: [], format: nil),
              let dict = object as? [String: Any] else {
            throw CandidateFiles.error("対象の設定ファイルが読み取れなかったため、何も変更していません。",
                        "The settings file could not be read, so nothing was changed.",
                        "无法读取设置文件，因此未做任何更改。",
                        "No se pudo leer el archivo de ajustes, así que no se cambió nada.")
        }
        return dict
    }

    /// Edits several plist dictionaries as one change: every
    /// file is read (with the preferences cache flushed) and
    /// serialised first, then all of them are written under a
    /// single backup, so a failure rolls every file back
    /// together instead of leaving earlier files changed.
    static func writePlistEdits(
        store: Store, feature: CandidateFeature, paths: [String],
        _ mutate: (String, inout [String: Any]) -> Bool) throws {
        var files: [(String, Data?)] = []
        for path in Array(Set(paths)).sorted() {
            var dict = try readPlist(store: store, path: path)
            guard mutate(path, &dict) else { continue }
            guard PropertyListSerialization.propertyList(
                    dict, isValidFor: .binary) else {
                throw CandidateFiles.error("編集後の内容が正しいplistにならなかったため、書き込んでいません。",
                            "The edited content was not a valid plist, so it was not written.",
                            "编辑后的内容不是有效的 plist，因此未写入。",
                            "El contenido editado no era un plist válido, así que no se escribió.")
            }
            do {
                files.append((path, try PropertyListSerialization.data(
                    fromPropertyList: dict, format: .binary, options: 0)))
            } catch {
                throw localizedFailure(error, restored: true)
            }
        }
        try writeMany(store: store, feature: feature, files: files)
    }

    /// Verifies a change by reading it back. When the check
    /// fails, the pre-change backup is restored before the
    /// error is reported, so the message never claims a
    /// rollback that did not happen.
    static func verifyOrRollback(store: Store,
                                 feature: CandidateFeature,
                                 _ check: () throws -> Bool) throws {
        if (try? check()) == true { return }
        do {
            _ = try restoreLatest(store: store, feature: feature)
        } catch {
            throw CandidateFiles.error("設定を書き込んだあとに確認できず、元の状態への復元もできませんでした。下の「変更前の状態に戻す」を試してください。",
                        "The setting could not be confirmed after writing, and restoring the previous state also failed. Try “Restore the Previous State” below.",
                        "写入后无法确认设置，恢复原状也失败。请尝试下方的“恢复更改前的状态”。",
                        "No se pudo confirmar el ajuste tras escribirlo y tampoco se pudo restaurar. Prueba «Restaurar el estado anterior».")
        }
        throw CandidateFiles.error("設定を書き込んだあとに確認できませんでした。元の状態に戻しました。",
                    "The setting could not be confirmed after writing. The previous state has been restored.",
                    "写入后无法确认设置。已恢复原状。",
                    "No se pudo confirmar el ajuste tras escribirlo. Se restauró el estado anterior.")
    }

    /// Bounded recursive listing under one granted root.
    /// One enumerator pass with prefetched directory flags,
    /// instead of a listing plus an existence check per entry.
    static func scan(store: Store, root: String, maxDepth: Int = 5,
                     limit: Int = 4000) throws -> [String] {
        try scanDetailed(store: store, root: root,
                         maxDepth: maxDepth, limit: limit).files
    }

    /// Like scan, but also reports whether the result is
    /// partial: the limit was reached, a subtree could not
    /// be read, or entries sat deeper than maxDepth.
    /// maxDepth counts directory levels below the root, so
    /// files inside a directory at that depth are included.
    static func scanDetailed(store: Store, root: String,
                             maxDepth: Int = 5, limit: Int = 4000)
        throws -> (files: [String], truncated: Bool) {
        try checkPath(root)
        return try store.withAccessPath(root) {
            var found: [String] = []
            var truncated = false
            found.reserveCapacity(min(limit, 1024))
            guard let walker = FileManager.default.enumerator(
                at: URL(fileURLWithPath: root),
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [], errorHandler: { _, _ in
                    truncated = true
                    return true
                })
            else { return (found, true) }
            for case let url as URL in walker {
                if found.count >= limit {
                    truncated = true
                    break
                }
                if (try? url.resourceValues(
                    forKeys: [.isDirectoryKey]))?.isDirectory == true {
                    if walker.level > maxDepth {
                        truncated = true
                        walker.skipDescendants()
                    }
                } else if walker.level <= maxDepth + 1 {
                    found.append(url.path)
                } else {
                    truncated = true
                }
            }
            return (found.sorted(), truncated)
        }
    }

    static func exists(store: Store, path: String) -> Bool {
        guard (try? checkPath(path)) != nil else { return false }
        let parent = (path as NSString).deletingLastPathComponent
        return (try? store.withAccessPath(parent) { () -> Bool in
            var info = stat()
            return lstat(path, &info) == 0
        }) ?? false
    }
}

// MARK: - Shared screen pieces

struct CandidateLockBanner: View {
    var body: some View {
        HStack(spacing: DS.rowSpacing) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
            Text(CL("危険な項目が有効化されていません。設定で「危険な項目の有効化」をオンにするまで、この項目は変更できません。",
                    "Dangerous items are not enabled. Turn on “Enable Dangerous Items” in Settings before changing this item.",
                    "尚未启用危险项目。在设置中打开“启用危险项目”后才能更改此项目。",
                    "Los elementos peligrosos no están activados. Activa «Activar elementos peligrosos» en Ajustes para cambiar este elemento."))
                .foregroundStyle(.red)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct CandidateNotice: View {
    let feature: CandidateFeature
    var body: some View {
        VStack(alignment: .leading, spacing: DS.textSpacing) {
            Text(CL("変更する前に自動でバックアップを作成し、この画面から元に戻せます。実機確認はまだのため、効かない場合があります。",
                    "A backup is created automatically before each change and can be restored from this screen. This has not yet been confirmed on a real device, so it may not work.",
                    "每次更改前都会自动创建备份，并可在此画面恢复。尚未在真机上确认，因此可能无效。",
                    "Se crea una copia automáticamente antes de cada cambio y se puede restaurar desde esta pantalla. Aún no se ha confirmado en un dispositivo real, por lo que puede no surtir efecto."))
                .font(.footnote).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(CL("機能の候補とファイルの場所はGestaltMoonとFacet（いずれもGPL-3.0）を参照しました。",
                    "Feature candidates and file locations were cross-checked against GestaltMoon and Facet (both GPL-3.0).",
                    "功能候选与文件位置参考了 GestaltMoon 与 Facet（均为 GPL-3.0）。",
                    "Las funciones candidatas y ubicaciones se contrastaron con GestaltMoon y Facet (ambos GPL-3.0)."))
                .font(.footnote).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Runs one candidate action off the main actor, records it in
/// history, and reports the outcome in plain language.
@MainActor
final class CandidateRunner: ObservableObject {
    @Published var busy = false
    @Published var message: String?
    /// Whether the last finished run succeeded. Toggle screens
    /// use this to keep their staged selection as the applied
    /// state after a verified write, instead of reloading from
    /// disk and risking a switch visibly returning.
    @Published var lastSucceeded = false

    func run(store: Store, feature: CandidateFeature,
             success: String,
             _ work: @escaping (Store) throws -> String?) {
        guard !busy else { return }
        busy = true
        message = nil
        lastSucceeded = false
        Task.detached(priority: .userInitiated) {
            do {
                let extra = try work(store)
                await MainActor.run {
                    self.lastSucceeded = true
                    self.message = extra ?? success
                    store.appendLog(feature.title + "：" + (extra ?? success))
                    store.recordHistory(title: feature.title,
                                        detail: extra ?? success)
                    store.refreshBackups()
                    self.busy = false
                }
            } catch {
                await MainActor.run {
                    self.lastSucceeded = false
                    self.message = localizedFailureText(error)
                    store.appendLog(feature.title + "：" + error.localizedDescription)
                    self.busy = false
                }
            }
        }
    }
}

/// Restore is always allowed, even while dangerous editing is
/// locked: locking must never trap the user in a changed state.
/// The button shows the newest backup's date, asks for
/// confirmation first, and is disabled when no backup exists.
struct CandidateRestoreSection: View {
    @EnvironmentObject var store: Store
    @ObservedObject var runner: CandidateRunner
    let feature: CandidateFeature
    @State private var latest: CandidateBackupRecord?
    @State private var confirming = false
    @State private var reloadGeneration = 0

    private var latestText: String {
        guard let latest else {
            return CL("戻せるバックアップはまだありません。",
                      "There is no backup to restore yet.",
                      "尚无可恢复的备份。",
                      "Aún no hay una copia para restaurar.")
        }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        switch L10n.resolved {
        case "en": formatter.locale = Locale(identifier: "en_US")
        case "zh": formatter.locale = Locale(identifier: "zh_Hans")
        case "es": formatter.locale = Locale(identifier: "es_ES")
        default: formatter.locale = Locale(identifier: "ja_JP")
        }
        let date = formatter.string(from: latest.date)
        return CL("最新のバックアップ：\(date)（\(latest.entries.count) 件のファイル）",
                  "Latest backup: \(date) (\(latest.entries.count) files)",
                  "最新备份：\(date)（\(latest.entries.count) 个文件）",
                  "Copia más reciente: \(date) (\(latest.entries.count) archivos)")
    }

    var body: some View {
        Section {
            Button { confirming = true } label: {
                Label(CL("変更前の状態に戻す", "Restore the Previous State",
                         "恢复更改前的状态", "Restaurar el estado anterior"),
                      systemImage: "arrow.uturn.backward")
            }
            .disabled(latest == nil || runner.busy)
            Text(latestText)
                .font(.footnote).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        } header: {
            Text(CL("元に戻す", "Restore", "恢复", "Restaurar"))
        } footer: {
            CandidateNotice(feature: feature)
        }
        .onAppear(perform: reload)
        .onChange(of: runner.busy) { if !$0 { reload() } }
        .confirmationDialog(
            CL("変更前の状態に戻しますか？",
               "Restore the previous state?",
               "要恢复更改前的状态吗？",
               "¿Restaurar el estado anterior?"),
            isPresented: $confirming, titleVisibility: .visible) {
            Button(CL("元に戻す", "Restore", "恢复", "Restaurar"),
                   role: .destructive) {
                runner.run(store: store, feature: feature,
                           success: CL("元に戻しました。反映にはリスプリングや再起動が必要な場合があります。",
                                       "Restored. A respring or restart may be needed for it to take effect.",
                                       "已恢复。可能需要注销或重启才能生效。",
                                       "Restaurado. Puede hacer falta un respring o reinicio para que surta efecto.")) { store in
                    _ = try CandidateFiles.restoreLatest(
                        store: store, feature: feature)
                    return nil
                }
            }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
        } message: {
            Text(latestText + "\n" + CL(
                "現在の状態も、戻す前に自動で退避されます。危険な項目がロック中でも復元できます。",
                "The current state is also kept automatically before restoring. Restoring works even while dangerous items are locked.",
                "恢复前也会自动保留当前状态。即使危险项目被锁定，也可以恢复。",
                "El estado actual también se conserva antes de restaurar. Restaurar funciona aunque los elementos peligrosos estén bloqueados."))
        }
    }

    private func reload() {
        // Manifest listing off the main thread, with a
        // generation check so a slower earlier listing
        // cannot overwrite a newer one.
        reloadGeneration += 1
        let generation = reloadGeneration
        let feature = self.feature
        Task.detached(priority: .utility) {
            let record = CandidateFiles.records(feature: feature)
                .first(where: { !$0.safety })
            await MainActor.run {
                guard generation == reloadGeneration else { return }
                latest = record
            }
        }
    }
}

/// Progress, result or next-step hint above the fixed bottom
/// bar, so feedback is visible without scrolling to the end of
/// the list. Real system Liquid Glass, like the apply bars.
/// A capsule's curved ends cut across the corners of a
/// multi-line text block, so the message uses a generously
/// rounded rectangle instead: short messages still read as a
/// pill, and long ones stay inside the glass at every line.
struct CandidateBarMessage: View {
    var message: String?
    var hint: String?

    var body: some View {
        Group {
            if let text = message ?? hint {
                Text(text)
                    .font(.footnote)
                    .foregroundStyle(message == nil
                                     ? Color.secondary : Color.primary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 14)
                    .glassEffect(
                        .regular,
                        in: RoundedRectangle(cornerRadius: 28,
                                             style: .continuous))
                    .padding(.horizontal, 16)
            }
        }
    }
}

/// Fixed bottom action bar for the screens that are not staged
/// toggles, in the same shape as ToggleApplyBar: the one main
/// action (and, where a screen has a second distinct action, a
/// secondary one) stays at the bottom of the screen instead of
/// inside the scrolling list, so there is exactly one place to
/// apply. Like the Gestalt apply bar, the main action only
/// appears once something is chosen or changed (`visible`);
/// a secondary action that needs no selection (removing all
/// overrides, applying a ZIP theme) stays reachable on its
/// own. The result message above the bar always shows.
/// Changes ask for confirmation first, with the same
/// automatic-backup note as the toggle bar; exports and
/// backups run straight away.
struct CandidateActionBar: View {
    var visible = true
    var busy = false
    var message: String?
    var hint: String?
    let primaryTitle: String
    let primarySymbol: String
    var primaryDisabled = false
    var primaryDestructive = false
    var primaryConfirm = true
    var secondaryTitle: String?
    var secondarySymbol: String?
    var secondaryDisabled = false
    var secondaryDestructive = false
    var secondaryConfirm = true
    let onPrimary: () -> Void
    var onSecondary: (() -> Void)?

    private enum Confirming { case primary, secondary }
    @State private var confirming: Confirming?

    private var showPrimary: Bool { visible || busy }
    private var showSecondary: Bool {
        secondaryTitle != nil && secondarySymbol != nil
            && (visible || busy || !secondaryDisabled)
    }

    var body: some View {
        VStack(spacing: 8) {
            CandidateBarMessage(
                message: message,
                hint: showPrimary && primaryDisabled ? hint : nil)
            if showPrimary || showSecondary {
                HStack(spacing: DS.rowSpacing) {
                    if showSecondary, let secondaryTitle,
                       let secondarySymbol {
                        Button {
                            if secondaryConfirm {
                                confirming = .secondary
                            } else {
                                onSecondary?()
                            }
                        } label: {
                            Label(secondaryTitle,
                                  systemImage: secondarySymbol)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .frame(maxWidth: .infinity)
                        }
                        .applyBarSecondary()
                        .foregroundStyle(secondaryDestructive
                                         ? Color.red : Color.primary)
                        .disabled(secondaryDisabled || busy)
                    }
                    if showPrimary {
                        Button {
                            if primaryConfirm {
                                confirming = .primary
                            } else {
                                onPrimary()
                            }
                        } label: {
                            if busy {
                                ProgressView()
                                    .frame(maxWidth: .infinity)
                            } else {
                                Label(primaryTitle, systemImage: primarySymbol)
                                    .font(.body.bold())
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        .applyBarPrimary()
                        .disabled(primaryDisabled || busy)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .glassEffect(.regular, in: .capsule)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
                .transition(.move(edge: .bottom)
                    .combined(with: .opacity))
            }
        }
        .animation(.snappy, value: visible)
        .confirmationDialog(
            CL("変更を適用しますか？", "Apply this change?",
               "要应用此更改吗？", "¿Aplicar este cambio?"),
            isPresented: Binding(
                get: { confirming != nil },
                set: { if !$0 { confirming = nil } }),
            titleVisibility: .visible) {
            Button(confirming == .secondary
                   ? (secondaryTitle ?? primaryTitle) : primaryTitle,
                   role: (confirming == .secondary
                          ? secondaryDestructive
                          : primaryDestructive)
                       ? ButtonRole.destructive : nil) {
                let action = confirming
                confirming = nil
                if action == .secondary {
                    onSecondary?()
                } else {
                    onPrimary()
                }
            }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) { confirming = nil }
        } message: {
            Text(CL("変更する前に、変更前の状態が自動でバックアップされます。元に戻すときは、この画面の「変更前の状態に戻す」を使ってください。",
                    "The previous state is backed up automatically before the change. To undo, use “Restore the Previous State” on this screen.",
                    "更改前会自动备份更改前的状态。需要撤销时，请使用此画面的“恢复更改前的状态”。",
                    "El estado anterior se copia automáticamente antes del cambio. Para deshacerlo, usa «Restaurar el estado anterior» en esta pantalla."))
        }
    }
}

/// One header for every candidate screen: the same icon plate
/// and colour as the hub row, the same explanation button, what
/// the screen can do, the automatic backup, how to restore,
/// and — for dangerous items —
/// a red warning plus the lock banner while locked.
struct CandidateHeaderSection: View {
    @EnvironmentObject var store: Store
    let feature: CandidateFeature
    let what: String

    private var locked: Bool {
        feature.dangerous && !store.dangerousEditingEnabled
    }

    var body: some View {
        Section {
            HStack(spacing: DS.rowSpacing) {
                RowLabel(title: feature.title, detail: feature.detail,
                         symbol: feature.symbol, color: feature.color)
                InfoButton(title: feature.title,
                           message: what + "\n\n" + (feature == .installedWallpaper
                            ? CL("壁紙自体は変更しないため、バックアップは作成しません。実機確認はまだのため、読めない場合があります。",
                                 "The wallpaper itself is not changed, so no backup is created. This has not yet been confirmed on a real device, so it may not be readable.",
                                 "不会更改壁纸本身，因此不创建备份。尚未在真机上确认，因此可能无法读取。",
                                 "El fondo no se cambia, así que no se crea ninguna copia. Aún no se ha confirmado en un dispositivo real, por lo que puede no poder leerse.")
                            : CL("変更する前に自動でバックアップを作成し、この画面の「変更前の状態に戻す」から元に戻せます。実機確認はまだのため、効かない場合があります。",
                                 "A backup is created automatically before each change and can be restored with “Restore the Previous State” on this screen. This has not yet been confirmed on a real device, so it may not work.",
                                 "每次更改前都会自动创建备份，并可通过此画面的“恢复更改前的状态”恢复。尚未在真机上确认，因此可能无效。",
                                 "Se crea una copia automáticamente antes de cada cambio y se puede restaurar con «Restaurar el estado anterior» en esta pantalla. Aún no se ha confirmado en un dispositivo real, por lo que puede no surtir efecto.")),
                           caution: feature.dangerous)
            }
            Text(what)
                .fixedSize(horizontal: false, vertical: true)
            Text(feature == .installedWallpaper
                 ? CL("壁紙自体は変更しません。保存したファイルは共有ボタンから送れます。実機確認はまだのため、読めない場合があります。",
                      "The wallpaper itself is not changed. Send the saved file with the share button. This has not yet been confirmed on a real device, so it may not be readable.",
                      "不会更改壁纸本身。保存的文件可通过分享按钮发送。尚未在真机上确认，因此可能无法读取。",
                      "El fondo no se cambia. Envía el archivo guardado con el botón de compartir. Aún no se ha confirmado en un dispositivo real, por lo que puede no poder leerse.")
                 : CL("変更する前に自動でバックアップを作成します。元に戻すときは、この画面下部の「変更前の状態に戻す」を使ってください。実機確認はまだのため、効かない場合があります。",
                      "A backup is created automatically before each change. To undo, use “Restore the Previous State” at the bottom of this screen. This has not yet been confirmed on a real device, so it may not work.",
                      "每次更改前都会自动创建备份。需要撤销时，请使用此画面底部的“恢复更改前的状态”。尚未在真机上确认，因此可能无效。",
                      "Se crea una copia automáticamente antes de cada cambio. Para deshacerlo, usa «Restaurar el estado anterior» al final de esta pantalla. Aún no se ha confirmado en un dispositivo real, por lo que puede no surtir efecto."))
                .font(.footnote).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if feature.dangerous {
                HStack(spacing: DS.rowSpacing) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                    Text(CL("危険な項目です。システムの動作や表示が崩れる場合があります。変更前のバックアップから戻せることを確認してから使ってください。",
                            "This is a dangerous item. System behaviour or layout may break. Make sure you can restore from the pre-change backup before using it.",
                            "这是危险项目。系统行为或显示可能异常。使用前请确认可以从更改前的备份恢复。",
                            "Este es un elemento peligroso. El comportamiento o la presentación del sistema pueden romperse. Comprueba que puedes restaurar la copia previa antes de usarlo."))
                        .foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if locked { CandidateLockBanner() }
        }
    }
}

/// Toggle row in the shared format: coloured SF Symbol plate,
/// title and one-line detail, explanation button, switch.
struct CandidateToggleRow: View {
    let title: String
    let detail: String
    let symbol: String
    let color: IconColor
    var caution = false
    var disabled = false
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: DS.rowSpacing) {
            RowLabel(title: title, detail: detail,
                     symbol: symbol, color: color)
            InfoButton(title: title, message: detail, caution: caution)
            Toggle(title, isOn: $isOn)
                .labelsHidden()
                .fixedSize()
                .disabled(disabled)
        }
    }
}

/// Photo chooser in the shared format, with a small preview.
struct CandidatePhotoRow: View {
    @Binding var photoData: Data?
    @State private var item: PhotosPickerItem?
    var disabled = false

    var body: some View {
        PhotosPicker(selection: $item, matching: .images) {
            HStack(spacing: DS.rowSpacing) {
                RowLabel(title: CL("写真を選ぶ", "Choose a Photo",
                                   "选择照片", "Elegir una foto"),
                         detail: photoData == nil
                            ? CL("未選択", "Not selected", "未选择", "Sin seleccionar")
                            : CL("選択済み", "Selected", "已选择", "Seleccionada"),
                         symbol: "photo.fill", color: .cyan)
                if let photoData, let image = UIImage(data: photoData) {
                    Image(uiImage: image)
                        .resizable().scaledToFill()
                        .frame(width: DS.tapTarget, height: DS.tapTarget)
                        .clipShape(RoundedRectangle(
                            cornerRadius: DS.rowIcon * DS.rowIconRadiusRatio,
                            style: .continuous))
                        .accessibilityHidden(true)
                }
            }
        }
        .disabled(disabled)
        .onChange(of: item) { newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(
                    type: Data.self) {
                    photoData = data
                }
            }
        }
    }
}

/// Selectable list of discovered target files. Only the file
/// name is shown as the title; the full path stays available
/// in the detail line so nothing is hidden.
struct CandidateTargetSection: View {
    let title: String
    let targets: [String]
    @Binding var selected: String?
    var loading = false
    var emptyText: String

    var body: some View {
        Section {
            if loading {
                HStack(spacing: DS.rowSpacing) {
                    ProgressView()
                    Text(CL("候補を探しています…", "Looking for candidates…",
                            "正在查找候选…", "Buscando candidatos…"))
                        .foregroundStyle(.secondary)
                }
            } else if targets.isEmpty {
                Text(emptyText).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(Array(targets.prefix(80)), id: \.self) { path in
                Button { selected = path } label: {
                    HStack(spacing: DS.rowSpacing) {
                        VStack(alignment: .leading,
                               spacing: DS.textSpacing) {
                            Text((path as NSString).lastPathComponent)
                                .foregroundStyle(.primary).lineLimit(1)
                            Text(path)
                                .font(.system(.caption,
                                              design: .monospaced))
                                .foregroundStyle(.secondary).lineLimit(1)
                                .truncationMode(.middle)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        if selected == path {
                            Image(systemName: "checkmark")
                                .foregroundStyle(Color.accentColor)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        } header: {
            Text(title)
        }
    }
}

enum CandidateImage {
    /// Renders the chosen photo as PNG at the original file's
    /// pixel size when that size can be read, so the replacement
    /// keeps the dimensions the system expects. Returns nil —
    /// and the caller changes nothing — when either image
    /// cannot be read.
    static func png(photo: Data, matching original: Data?) -> Data? {
        guard let image = UIImage(data: photo) else { return nil }
        var size = image.size
        if let original, let old = UIImage(data: original),
           let cg = old.cgImage {
            size = CGSize(width: cg.width, height: cg.height)
        }
        guard size.width > 0, size.height > 0,
              size.width <= 8192, size.height <= 8192 else { return nil }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let rendered = renderer.image { _ in
            let scale = max(size.width / image.size.width,
                            size.height / image.size.height)
            let drawn = CGSize(width: image.size.width * scale,
                               height: image.size.height * scale)
            image.draw(in: CGRect(
                x: (size.width - drawn.width) / 2,
                y: (size.height - drawn.height) / 2,
                width: drawn.width, height: drawn.height))
        }
        return rendered.pngData()
    }

    static func png(photo: Data, width: Int, height: Int) -> Data? {
        guard let image = UIImage(data: photo), width > 0, height > 0
        else { return nil }
        let size = CGSize(width: width, height: height)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format)
            .image { _ in
                let scale = max(size.width / image.size.width,
                                size.height / image.size.height)
                let drawn = CGSize(width: image.size.width * scale,
                                   height: image.size.height * scale)
                image.draw(in: CGRect(
                    x: (size.width - drawn.width) / 2,
                    y: (size.height - drawn.height) / 2,
                    width: drawn.width, height: drawn.height))
            }.pngData()
    }

    static func pdf(photo: Data, width: Int, height: Int) -> Data? {
        guard let image = UIImage(data: photo) else { return nil }
        let bounds = CGRect(x: 0, y: 0, width: width, height: height)
        return UIGraphicsPDFRenderer(bounds: bounds).pdfData { context in
            context.beginPage()
            let scale = max(bounds.width / image.size.width,
                            bounds.height / image.size.height)
            let drawn = CGSize(width: image.size.width * scale,
                               height: image.size.height * scale)
            image.draw(in: CGRect(
                x: (bounds.width - drawn.width) / 2,
                y: (bounds.height - drawn.height) / 2,
                width: drawn.width, height: drawn.height))
        }
    }

    static func notReadable() -> NSError {
        CandidateFiles.error(
            "画像として読み取れなかったため、何も変更していません。",
            "The image could not be read, so nothing was changed.",
            "无法读取该图像，因此未做任何更改。",
            "No se pudo leer la imagen, así que no se cambió nada.")
    }

    static func notFound() -> NSError {
        CandidateFiles.error(
            "対象のファイルが見つからなかったため、何も変更していません。",
            "The target file was not found, so nothing was changed.",
            "未找到目标文件，因此未做任何更改。",
            "No se encontró el archivo de destino, así que no se cambió nada.")
    }
}

// MARK: - Hub

struct CandidatesView: View {
    @State private var query = ""

    private var sections: [String] {
        [CL("見た目", "Appearance", "外观", "Apariencia"),
         CL("システム", "System", "系统", "Sistema")]
    }

    private func shown(_ section: String) -> [CandidateFeature] {
        CandidateFeature.allCases.filter {
            $0.section == section
                && (query.isEmpty
                    || $0.title.localizedCaseInsensitiveContains(query)
                    || $0.detail.localizedCaseInsensitiveContains(query))
        }
    }

    var body: some View {
        // Filter once per pass instead of once per section
        // check while scrolling.
        let shownBySection: [String: [CandidateFeature]] = Dictionary(
            uniqueKeysWithValues: sections.map { ($0, shown($0)) })
        List {
            if shownBySection.values.allSatisfy({ $0.isEmpty }) {
                SearchUnavailableView(query: query)
                    .listRowBackground(Color.clear)
            }
            ForEach(sections, id: \.self) { section in
                let items = shownBySection[section] ?? []
                if !items.isEmpty {
                    Section(section) {
                        ForEach(items) { feature in
                            NavigationLink {
                                CandidateDetailView(feature: feature)
                            } label: {
                                HStack(spacing: DS.rowSpacing) {
                                    RowLabel(title: feature.title,
                                             detail: feature.detail,
                                             symbol: feature.symbol,
                                             color: feature.color)
                                    InfoButton(title: feature.title,
                                               message: feature.detail + "\n\n"
                                                + CL("変更する前に自動でバックアップを作成し、各画面から元に戻せます。実機確認はまだのため、効かない場合があります。",
                                                     "A backup is created automatically before each change and can be restored from each screen. This has not yet been confirmed on a real device, so it may not work.",
                                                     "每次更改前都会自动创建备份，并可在各画面恢复。尚未在真机上确认，因此可能无效。",
                                                     "Se crea una copia automáticamente antes de cada cambio y se puede restaurar desde cada pantalla. Aún no se ha confirmado en un dispositivo real, por lo que puede no surtir efecto."),
                                               caution: feature.dangerous)
                                }
                            }
                            .accessibilityHint(feature.detail)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(CL("カスタマイズ", "Customization", "自定义", "Personalización"))
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query,
                    prompt: CL("カスタマイズを検索", "Search customization",
                               "搜索自定义", "Buscar personalización"))
    }
}

struct CandidateDetailView: View {
    let feature: CandidateFeature
    var body: some View {
        Group {
            switch feature {
            case .statusBar: StatusBarCandidateView()
            case .badges: BadgesCandidateView()
            case .wallet: WalletCandidateView()
            case .keypadTheme: KeypadThemeCandidateView()
            case .iconTheme: IconThemeCandidateView()
            case .hiddenSettings: HiddenSettingsCandidateView()
            case .airDrop: AirDropCandidateView()
            case .carPlayWallpaper: CarPlayCandidateView()
            case .installedWallpaper: InstalledWallpaperCandidateView()
            case .appArtwork: AppArtworkCandidateView()
            case .profileSwitches: ProfileSwitchesCandidateView()
            case .shortcuts: ShortcutsCandidateView()
            case .liquidGlassApps: LiquidGlassCandidateView()
            }
        }
        .navigationTitle(feature.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Plist helper for multi-file edits

enum CandidatePlist {
    static func data(_ dict: [String: Any]) throws -> Data {
        guard PropertyListSerialization.propertyList(dict, isValidFor: .binary)
        else {
            throw CandidateFiles.error(
                "編集後の内容が正しいplistにならなかったため、書き込んでいません。",
                "The edited content was not a valid plist, so it was not written.",
                "编辑后的内容不是有效的 plist，因此未写入。",
                "El contenido editado no era un plist válido, así que no se escribió.")
        }
        return try PropertyListSerialization.data(
            fromPropertyList: dict, format: .binary, options: 0)
    }
}

// MARK: - Status bar archive (iOS 27)

/// Original writer for the iOS 27 status-bar override archive.
/// The archive is an NSKeyedArchiver binary plist whose root
/// record carries an STStatusBarData object; class names and
/// entry keys were cross-checked against Facet (GPL-3.0).
enum StatusBarArchiveBuilder {
    struct Values {
        var carrier = ""
        var clock = ""
        var hideVPN = false
        var hideLocation = false
        var hideAlarm = false
        var hideFocus = false
    }

    static func data(_ values: Values) throws -> Data {
        let bar = SBData()
        if !values.carrier.isEmpty {
            bar.cellularEntry = SBCellular(
                string: String(values.carrier.prefix(64)))
        }
        if !values.clock.isEmpty {
            let entry = SBString(
                stringValue: String(values.clock.prefix(64)))
            bar.timeEntry = entry
            bar.shortTimeEntry = entry
        }
        if values.hideVPN { bar.vpnEntry = SBEntry() }
        if values.hideLocation { bar.locationEntry = SBLocation() }
        if values.hideAlarm { bar.alarmEntry = SBEntry() }
        if values.hideFocus { bar.quietModeEntry = SBQuietMode() }
        let record = SBRecord(statusBarData: bar)
        let data = try NSKeyedArchiver.archivedData(
            withRootObject: record, requiringSecureCoding: false)
        guard let object = try? PropertyListSerialization.propertyList(
                from: data, options: [], format: nil),
              let dict = object as? [String: Any],
              dict["$archiver"] as? String == "NSKeyedArchiver",
              let objects = dict["$objects"] as? [Any],
              objects.contains(where: {
                  ($0 as? [String: Any])?["$classname"] as? String
                      == "_SBSystemStatusStatusBarOverridesArchiveRecord"
              }) else {
            throw CandidateFiles.error(
                "ステータスバーの上書きを作成できなかったため、何も変更していません。",
                "The status bar override could not be created, so nothing was changed.",
                "无法创建状态栏覆盖，因此未做任何更改。",
                "No se pudo crear la sustitución de la barra de estado, así que no se cambió nada.")
        }
        return data
    }

    static func values(from data: Data) -> Values? {
        guard let object = try? PropertyListSerialization.propertyList(
                from: data, options: [], format: nil),
              let dict = object as? [String: Any],
              let objects = dict["$objects"] as? [Any] else { return nil }
        func resolve(_ value: Any?) -> Any? {
            if let uid = value as? [String: Any],
               let index = (uid["CF$UID"] as? NSNumber)?.intValue,
               objects.indices.contains(index) {
                return objects[index]
            }
            return value
        }
        func entry(_ key: String) -> [String: Any]? {
            for item in objects {
                guard let dict = item as? [String: Any],
                      let classInfo = resolve(dict["$class"]) as? [String: Any],
                      classInfo["$classname"] as? String == "STStatusBarData"
                else { continue }
                return resolve(dict[key]) as? [String: Any]
            }
            return nil
        }
        var values = Values()
        if let cellular = entry("cellularEntry") {
            values.carrier = resolve(cellular["string"]) as? String ?? ""
        }
        if let time = entry("timeEntry") {
            values.clock = resolve(time["stringValue"]) as? String ?? ""
        }
        values.hideVPN = entry("vpnEntry") != nil
        values.hideLocation = entry("locationEntry") != nil
        values.hideAlarm = entry("alarmEntry") != nil
        values.hideFocus = entry("quietModeEntry") != nil
        return values
    }
}

@objc(_SBSystemStatusStatusBarOverridesArchiveRecord)
private final class SBRecord: NSObject, NSCoding {
    let statusBarData: SBData
    init(statusBarData: SBData) { self.statusBarData = statusBarData }
    init?(coder: NSCoder) { return nil }
    func encode(with coder: NSCoder) {
        coder.encode(statusBarData, forKey: "statusBarData")
        coder.encode(NSSet(), forKey: "suppressedBackgroundActivityIdentifiers")
    }
}

@objc(STStatusBarData)
private final class SBData: NSObject, NSCoding {
    var cellularEntry: SBCellular?
    var timeEntry: SBString?
    var shortTimeEntry: SBString?
    var vpnEntry: SBEntry?
    var locationEntry: SBLocation?
    var alarmEntry: SBEntry?
    var quietModeEntry: SBQuietMode?
    init?(coder: NSCoder) { return nil }
    override init() {}
    func encode(with coder: NSCoder) {
        if let cellularEntry { coder.encode(cellularEntry, forKey: "cellularEntry") }
        if let timeEntry { coder.encode(timeEntry, forKey: "timeEntry") }
        if let shortTimeEntry { coder.encode(shortTimeEntry, forKey: "shortTimeEntry") }
        if let vpnEntry { coder.encode(vpnEntry, forKey: "vpnEntry") }
        if let locationEntry { coder.encode(locationEntry, forKey: "locationEntry") }
        if let alarmEntry { coder.encode(alarmEntry, forKey: "alarmEntry") }
        if let quietModeEntry { coder.encode(quietModeEntry, forKey: "quietModeEntry") }
    }
}

@objc(STStatusBarDataEntry)
private final class SBEntry: NSObject, NSCoding {
    init?(coder: NSCoder) { return nil }
    override init() {}
    func encode(with coder: NSCoder) {
        coder.encode(false, forKey: "enabled")
    }
}

@objc(STStatusBarDataCellularEntry)
private final class SBCellular: NSObject, NSCoding {
    let string: String
    init(string: String) { self.string = string }
    init?(coder: NSCoder) { return nil }
    func encode(with coder: NSCoder) {
        coder.encode(nil, forKey: "badgeString")
        coder.encode(false, forKey: "callForwardingEnabled")
        coder.encode(string, forKey: "crossfadeString")
        coder.encode(0, forKey: "displayRawValue")
        coder.encode(4, forKey: "displayValue")
        coder.encode(true, forKey: "enabled")
        coder.encode(false, forKey: "isBootstrapCellular")
        coder.encode(false, forKey: "lowDataModeActive")
        coder.encode(0, forKey: "numberSharingState")
        coder.encode(4, forKey: "rawValue")
        coder.encode(false, forKey: "showsSOSWhenDisabled")
        coder.encode(false, forKey: "sosAvailable")
        coder.encode(5, forKey: "status")
        coder.encode(string, forKey: "string")
        coder.encode(nil, forKey: "suffixString")
        coder.encode(0, forKey: "type")
        coder.encode(false, forKey: "wifiCallingEnabled")
    }
}

@objc(STStatusBarDataStringEntry)
private final class SBString: NSObject, NSCoding {
    let stringValue: String
    init(stringValue: String) { self.stringValue = stringValue }
    init?(coder: NSCoder) { return nil }
    func encode(with coder: NSCoder) {
        coder.encode(true, forKey: "enabled")
        coder.encode(stringValue, forKey: "stringValue")
    }
}

@objc(STStatusBarDataLocationEntry)
private final class SBLocation: NSObject, NSCoding {
    init?(coder: NSCoder) { return nil }
    override init() {}
    func encode(with coder: NSCoder) {
        coder.encode(false, forKey: "enabled")
        coder.encode(0, forKey: "type")
    }
}

@objc(STStatusBarDataQuietModeEntry)
private final class SBQuietMode: NSObject, NSCoding {
    init?(coder: NSCoder) { return nil }
    override init() {}
    func encode(with coder: NSCoder) {
        coder.encode(false, forKey: "boolValue")
        coder.encode(false, forKey: "enabled")
        coder.encode(nil, forKey: "focusName")
        coder.encode(nil, forKey: "imageName")
    }
}

// MARK: - 1. Status bar

struct StatusBarCandidateView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = CandidateRunner()
    @State private var carrier = ""
    @State private var clock = ""
    @State private var hideVPN = false
    @State private var hideLocation = false
    @State private var hideAlarm = false
    @State private var hideFocus = false

    private static let path =
        "/private/var/mobile/Library/SpringBoard/StatusBarOverrides.archive"

    var body: some View {
        List {
            CandidateHeaderSection(feature: .statusBar, what: CL(
                "ステータスバーのキャリア名と時計の文字を差し替え、VPN・位置情報・アラーム・集中モードのアイコンを隠せます。空欄の項目は上書きしません。",
                "Replace the carrier name and clock text in the status bar, and hide the VPN, Location, Alarm and Focus icons. Empty fields are not overridden.",
                "可替换状态栏的运营商名称与时钟文字，并隐藏 VPN、定位、闹钟与专注模式图标。空白项目不会被覆盖。",
                "Sustituye el operador y el reloj de la barra de estado y oculta los iconos de VPN, ubicación, alarma y concentración. Los campos vacíos no se sustituyen."))
            Section {
                TextField(CL("キャリア名", "Carrier Name", "运营商名称",
                             "Nombre del operador"), text: $carrier)
                    .textInputAutocapitalization(.never)
                TextField(CL("時計の文字", "Clock Text", "时钟文字",
                             "Texto del reloj"), text: $clock)
                    .textInputAutocapitalization(.never)
            } header: {
                Text(CL("文字の差し替え", "Text Replacement",
                        "文字替换", "Sustitución de texto"))
            }
            Section {
                CandidateToggleRow(
                    title: CL("VPNアイコンを隠す", "Hide the VPN Icon",
                              "隐藏 VPN 图标", "Ocultar el icono de VPN"),
                    detail: CL("ステータスバーのVPN表示を消します",
                               "Removes the VPN indicator from the status bar",
                               "移除状态栏的 VPN 指示",
                               "Quita el indicador de VPN de la barra de estado"),
                    symbol: "lock.shield.fill", color: .blue,
                    disabled: runner.busy, isOn: $hideVPN)
                CandidateToggleRow(
                    title: CL("位置情報アイコンを隠す", "Hide the Location Icon",
                              "隐藏定位图标", "Ocultar el icono de ubicación"),
                    detail: CL("ステータスバーの位置情報表示を消します",
                               "Removes the Location indicator from the status bar",
                               "移除状态栏的定位指示",
                               "Quita el indicador de ubicación de la barra de estado"),
                    symbol: "location.fill", color: .blue,
                    disabled: runner.busy, isOn: $hideLocation)
                CandidateToggleRow(
                    title: CL("アラームアイコンを隠す", "Hide the Alarm Icon",
                              "隐藏闹钟图标", "Ocultar el icono de alarma"),
                    detail: CL("ステータスバーのアラーム表示を消します",
                               "Removes the Alarm indicator from the status bar",
                               "移除状态栏的闹钟指示",
                               "Quita el indicador de alarma de la barra de estado"),
                    symbol: "alarm.fill", color: .orange,
                    disabled: runner.busy, isOn: $hideAlarm)
                CandidateToggleRow(
                    title: CL("集中モードアイコンを隠す", "Hide the Focus Icon",
                              "隐藏专注模式图标", "Ocultar el icono de concentración"),
                    detail: CL("ステータスバーの集中モード表示を消します",
                               "Removes the Focus indicator from the status bar",
                               "移除状态栏的专注模式指示",
                               "Quita el indicador de concentración de la barra de estado"),
                    symbol: "moon.fill", color: .indigo,
                    disabled: runner.busy, isOn: $hideFocus)
            } header: {
                Text(CL("アイコンを隠す", "Hide Icons", "隐藏图标",
                        "Ocultar iconos"))
            } footer: {
                Text(CL("選んだら、下の「適用する」を押してください。反映にはリスプリングや再起動が必要な場合があります。",
                        "When you have chosen, tap Apply below. A respring or restart may be needed for it to take effect.",
                        "选择后请点按下方“应用”。可能需要注销或重启才能生效。",
                        "Cuando hayas elegido, toca Aplicar abajo. Puede hacer falta un respring o reinicio para que surta efecto."))
            }
            CandidateRestoreSection(runner: runner, feature: .statusBar)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            CandidateActionBar(
                visible: !carrier.isEmpty || !clock.isEmpty
                    || hideVPN || hideLocation
                    || hideAlarm || hideFocus,
                busy: runner.busy, message: runner.message,
                hint: CL("文字を入力するか、隠すアイコンを選んでください。",
                         "Enter text or choose an icon to hide.",
                         "请输入文字，或选择要隐藏的图标。",
                         "Escribe un texto o elige un icono para ocultar."),
                primaryTitle: CL("適用する", "Apply", "应用", "Aplicar"),
                primarySymbol: "checkmark.circle.fill",
                primaryDisabled: carrier.isEmpty && clock.isEmpty
                    && !hideVPN && !hideLocation && !hideAlarm && !hideFocus,
                secondaryTitle: CL("上書きをすべて消す",
                                   "Remove All Overrides",
                                   "移除全部覆盖",
                                   "Quitar todas las sustituciones"),
                secondarySymbol: "trash",
                secondaryDestructive: true,
                onPrimary: apply, onSecondary: clear)
        }
        .onAppear(perform: load)
    }

    private func load() {
        let store = self.store
        Task.detached(priority: .userInitiated) {
            let data = (try? CandidateFiles.read(
                store: store, path: Self.path)) ?? nil
            let values = data.flatMap { StatusBarArchiveBuilder.values(from: $0) }
            await MainActor.run {
                carrier = values?.carrier ?? ""
                clock = values?.clock ?? ""
                hideVPN = values?.hideVPN ?? false
                hideLocation = values?.hideLocation ?? false
                hideAlarm = values?.hideAlarm ?? false
                hideFocus = values?.hideFocus ?? false
            }
        }
    }

    private func apply() {
        let values = StatusBarArchiveBuilder.Values(
            carrier: carrier, clock: clock, hideVPN: hideVPN,
            hideLocation: hideLocation, hideAlarm: hideAlarm,
            hideFocus: hideFocus)
        runner.run(store: store, feature: .statusBar, success: CL(
            "ステータスバーの上書きを保存しました。反映には再起動が必要な場合があります。",
            "Status bar overrides saved. A restart may be needed for them to take effect.",
            "已保存状态栏覆盖。可能需要重启才能生效。",
            "Sustituciones guardadas. Puede hacer falta reiniciar para que surtan efecto.")) { store in
            let data = try StatusBarArchiveBuilder.data(values)
            try CandidateFiles.write(store: store, feature: .statusBar,
                                     path: Self.path, data: data)
            return nil
        }
    }

    private func clear() {
        runner.run(store: store, feature: .statusBar, success: CL(
            "ステータスバーの上書きを消しました。反映には再起動が必要な場合があります。",
            "Status bar overrides removed. A restart may be needed for it to take effect.",
            "已移除状态栏覆盖。可能需要重启才能生效。",
            "Sustituciones eliminadas. Puede hacer falta reiniciar para que surta efecto.")) { store in
            try CandidateFiles.write(store: store, feature: .statusBar,
                                     path: Self.path, data: nil)
            return nil
        }
    }
}

// MARK: - 2. App badges

struct BadgesCandidateView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = CandidateRunner()
    @State private var selected: AppEntry?
    @State private var badgeText = ""
    @State private var hideBadge = false

    private static let databasePath =
        "/private/var/mobile/Library/FrontBoard/applicationState.db"

    var body: some View {
        List {
            CandidateHeaderSection(feature: .badges, what: CL(
                "選んだアプリの赤いバッジに好きな数字や文字を表示したり、バッジ自体を隠したりできます。すべてのアプリのバッジ上書きをまとめて消すこともできます。",
                "Show a number or text of your choice on the selected app's red badge, hide the badge itself, or remove every badge override at once.",
                "可在所选应用的红色角标上显示任意数字或文字，隐藏角标本身，或一次性移除全部角标覆盖。",
                "Muestra un número o texto en la insignia roja de la app elegida, oculta la insignia o quita todas las sustituciones a la vez."))
            MoreAppPicker(selected: $selected)
            Section {
                TextField(CL("バッジの数字や文字", "Badge Number or Text",
                             "角标数字或文字", "Número o texto de la insignia"),
                          text: $badgeText)
                    .textInputAutocapitalization(.never)
                CandidateToggleRow(
                    title: CL("このアプリのバッジを隠す", "Hide This App's Badge",
                              "隐藏此应用的角标", "Ocultar la insignia de esta app"),
                    detail: CL("ホーム画面でバッジを表示しません",
                               "Does not show the badge on the Home Screen",
                               "不在主屏幕显示角标",
                               "No muestra la insignia en la pantalla de inicio"),
                    symbol: "app.badge.fill", color: .indigo,
                    disabled: runner.busy, isOn: $hideBadge)
            } header: {
                Text(CL("バッジの編集", "Badge Editing", "角标编辑",
                        "Edición de insignias"))
            } footer: {
                Text(CL("アプリを選んだら、下の「適用する」を押してください。「このアプリのバッジを隠す」をオンにするとバッジの数字を0にして隠します。空欄で適用すると、そのアプリの文字の上書きだけを消します。反映にはリスプリングが必要な場合があります。",
                        "Choose an app, then tap Apply below. Turning on “Hide This App's Badge” sets the badge number to 0 to hide it. Applying with an empty field removes only that app's text override. A respring may be needed.",
                        "选择应用后请点按下方“应用”。打开“隐藏此应用的角标”会将角标数字设为 0 以隐藏。空白应用只会移除该应用的文字覆盖。可能需要注销才能生效。",
                        "Elige una app y toca Aplicar abajo. Activar «Ocultar la insignia de esta app» pone el número a 0 para ocultarla. Aplicar con el campo vacío quita solo la sustitución de esa app. Puede hacer falta un respring."))
            }
            CandidateRestoreSection(runner: runner, feature: .badges)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            CandidateActionBar(
                visible: selected != nil,
                busy: runner.busy, message: runner.message,
                hint: CL("アプリを選んでください。",
                         "Choose an app.",
                         "请选择应用。",
                         "Elige una app."),
                primaryTitle: CL("適用する", "Apply", "应用", "Aplicar"),
                primarySymbol: "checkmark.circle.fill",
                primaryDisabled: selected == nil,
                secondaryTitle: CL("すべての上書きを消す",
                                   "Remove All Overrides",
                                   "移除全部覆盖",
                                   "Quitar todas las sustituciones"),
                secondarySymbol: "trash",
                secondaryDestructive: true,
                onPrimary: apply, onSecondary: clearAll)
        }
    }

    private func apply() {
        guard let app = selected else { return }
        let text = badgeText.trimmingCharacters(in: .whitespacesAndNewlines)
        let hide = hideBadge
        runner.run(store: store, feature: .badges, success: CL(
            "バッジを変更しました。リスプリングすると反映される場合があります。",
            "Badge changed. A respring may apply it.",
            "已更改角标。注销后可能生效。",
            "Insignia cambiada. Un respring puede aplicarla.")) { store in
            try Self.update(store: store, identifier: app.identifier,
                            text: hide ? "0" : text)
            return nil
        }
    }

    private func clearAll() {
        runner.run(store: store, feature: .badges, success: CL(
            "すべてのバッジ上書きを消しました。",
            "All badge overrides removed.",
            "已移除全部角标覆盖。",
            "Todas las sustituciones de insignias eliminadas.")) { store in
            try Self.update(store: store, identifier: nil, text: "")
            return nil
        }
    }

    /// FrontBoard badge store (SBApplicationBadgeKey), cross-checked
    /// against Facet (GPL-3.0). The whole database and its sidecar
    /// files are backed up before any SQL runs.
    private static func update(store: Store, identifier: String?,
                               text: String) throws {
        let paths = [databasePath, databasePath + "-wal",
                     databasePath + "-shm"]
        _ = try CandidateFiles.backup(store: store, feature: .badges,
                                      paths: paths)
        func quoted(_ value: String) -> String {
            "'" + value.replacingOccurrences(of: "'", with: "''") + "'"
        }
        let statements: [String]
        if let identifier, !text.isEmpty {
            let value = Int64(text).map { String($0) } ?? quoted(text)
            statements = [
                "INSERT OR IGNORE INTO application_identifier_tab(application_identifier) VALUES (\(quoted(identifier)))",
                "INSERT OR IGNORE INTO key_tab(key) VALUES ('SBApplicationBadgeKey')",
                """
                UPDATE kvs SET value = \(value)
                WHERE application_identifier IN
                    (SELECT id FROM application_identifier_tab
                     WHERE application_identifier = \(quoted(identifier)))
                  AND key IN
                    (SELECT id FROM key_tab
                     WHERE key = 'SBApplicationBadgeKey')
                """,
                """
                INSERT INTO kvs(application_identifier, key, value)
                SELECT a.id, k.id, \(value)
                FROM application_identifier_tab a, key_tab k
                WHERE a.application_identifier = \(quoted(identifier))
                  AND k.key = 'SBApplicationBadgeKey'
                  AND NOT EXISTS (
                    SELECT 1 FROM kvs
                    WHERE application_identifier = a.id AND key = k.id)
                """,
            ]
        } else if let identifier {
            statements = ["""
                DELETE FROM kvs
                WHERE application_identifier IN
                    (SELECT id FROM application_identifier_tab
                     WHERE application_identifier = \(quoted(identifier)))
                  AND key IN
                    (SELECT id FROM key_tab
                     WHERE key = 'SBApplicationBadgeKey')
                """]
        } else {
            statements = ["""
                DELETE FROM kvs
                WHERE key IN
                    (SELECT id FROM key_tab
                     WHERE key = 'SBApplicationBadgeKey')
                """]
        }
        do {
            for sql in statements {
                _ = try MoreSQLite.query(store: store, path: databasePath,
                                         sql: sql, readOnly: false)
            }
            _ = try MoreSQLite.query(
                store: store, path: databasePath,
                sql: "PRAGMA wal_checkpoint(PASSIVE)", readOnly: false)
        } catch {
            // Statements run one by one; put the backed-up
            // database (and its sidecar files) back so a
            // failure part-way does not leave a half edit.
            _ = try? CandidateFiles.restoreLatest(
                store: store, feature: .badges)
            throw error
        }
    }
}

// MARK: - 3. Wallet card artwork

struct WalletCandidateView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = CandidateRunner()
    @State private var targets: [String] = []
    @State private var selected: String?
    @State private var photoData: Data?
    @State private var loading = true

    var body: some View {
        List {
            CandidateHeaderSection(feature: .wallet, what: CL(
                "Walletのカードやパスの絵柄ファイルを探し、選んだ1枚を選んだ写真に差し替えます。元の大きさに合わせて切り取ります。カードの番号や支払い情報は変更しません。",
                "Find Wallet card and pass artwork files and replace the selected one with a chosen photo, cropped to the original size. Card numbers and payment information are not changed.",
                "查找 Wallet 卡片与通行证的图案文件，并将所选一张换成所选照片，按原尺寸裁剪。不会更改卡号或支付信息。",
                "Busca los archivos de diseño de tarjetas y pases de Wallet y sustituye el elegido por una foto, recortada al tamaño original. No se cambian números ni datos de pago."))
            CandidateTargetSection(
                title: CL("カード・パスの絵柄", "Card and Pass Artwork",
                          "卡片与通行证图案", "Diseño de tarjetas y pases"),
                targets: targets, selected: $selected, loading: loading,
                emptyText: CL("絵柄ファイルが見つかりませんでした。Walletにカードやパスを追加してから開き直してください。",
                              "No artwork files were found. Add a card or pass to Wallet, then reopen this screen.",
                              "未找到图案文件。请先在 Wallet 中添加卡片或通行证，再重新打开此画面。",
                              "No se encontraron archivos de diseño. Añade una tarjeta o pase a Wallet y vuelve a abrir esta pantalla."))
            Section {
                CandidatePhotoRow(photoData: $photoData,
                                  disabled: runner.busy)
            } header: {
                Text(CL("差し替え", "Replacement", "替换", "Sustitución"))
            } footer: {
                Text(CL("絵柄と写真を選んだら、下のボタンを押してください。Walletを開き直すと反映される場合があります。",
                        "Choose the artwork and a photo, then tap the button below. Reopening Wallet may apply the change.",
                        "选择图案和照片后，请点按下方按钮。重新打开 Wallet 后可能生效。",
                        "Elige el diseño y una foto y toca el botón de abajo. Volver a abrir Wallet puede aplicar el cambio."))
            }
            CandidateRestoreSection(runner: runner, feature: .wallet)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            CandidateActionBar(
                visible: selected != nil || photoData != nil,
                busy: runner.busy, message: runner.message,
                hint: CL("絵柄と写真の両方を選んでください。",
                         "Choose both the artwork and a photo.",
                         "请选择图案和照片。",
                         "Elige el diseño y una foto."),
                primaryTitle: CL("選んだ絵柄を写真に差し替える",
                                 "Replace Artwork with Photo",
                                 "将所选图案换成照片",
                                 "Sustituir el diseño por la foto"),
                primarySymbol: "wallet.pass.fill",
                primaryDisabled: selected == nil || photoData == nil,
                onPrimary: apply)
        }
        .onAppear(perform: load)
    }

    private func load() {
        let store = self.store
        Task.detached(priority: .userInitiated) {
            var found: [String] = []
            for root in ["/private/var/mobile/Library/Passes/Cards"] {
                let files = (try? CandidateFiles.scan(
                    store: store, root: root, maxDepth: 4)) ?? []
                found += files.filter {
                    let name = ($0 as NSString).lastPathComponent.lowercased()
                    return name.hasPrefix("cardbackgroundcombined")
                        && (name.hasSuffix(".png") || name.hasSuffix(".pdf"))
                }
            }
            let result = Array(Set(found)).sorted()
            await MainActor.run { targets = result; loading = false }
        }
    }

    private func apply() {
        guard let path = selected, let photo = photoData else { return }
        runner.run(store: store, feature: .wallet, success: CL(
            "絵柄を差し替えました。Walletを開き直してください。",
            "Artwork replaced. Reopen Wallet.",
            "已替换图案。请重新打开 Wallet。",
            "Diseño sustituido. Vuelve a abrir Wallet.")) { store in
            let directory = (path as NSString).deletingLastPathComponent
            let names = ["cardBackgroundCombined@3x.png",
                         "cardBackgroundCombined@2x.png",
                         "cardBackgroundCombined.png",
                         "cardBackgroundCombined.pdf"]
            var files: [(String, Data?)] = []
            for name in names {
                let target = directory + "/" + name
                guard let original = try CandidateFiles.read(
                        store: store, path: target) else { continue }
                if name.hasSuffix(".pdf") {
                    guard let pdf = CandidateImage.pdf(
                            photo: photo, width: 1536, height: 969)
                    else { throw CandidateImage.notReadable() }
                    files.append((target, pdf))
                } else {
                    let size: (Int, Int) = name.contains("@3x")
                        ? (1536, 969) : name.contains("@2x")
                        ? (1024, 646) : (512, 323)
                    guard let png = CandidateImage.png(
                            photo: photo, width: size.0, height: size.1)
                    else { throw CandidateImage.notReadable() }
                    _ = original
                    files.append((target, png))
                }
            }
            guard !files.isEmpty else { throw CandidateImage.notFound() }
            // Clear Wallet's rendered cache for this pass so it rebuilds.
            let passName = (directory as NSString).lastPathComponent
            for cacheRoot in [
                "/private/var/mobile/Library/Caches/com.apple.Passbook/Cards",
                "/private/var/mobile/Library/Caches/com.apple.Passbook.pkcache/Cards",
            ] {
                for name in ["FrontFace", "PlaceHolder", "Preview"] {
                    let cache = cacheRoot + "/" + passName + "/" + name
                    if CandidateFiles.exists(store: store, path: cache) {
                        files.append((cache, nil))
                    }
                }
            }
            try CandidateFiles.writeMany(store: store, feature: .wallet,
                                         files: files)
            return nil
        }
    }
}

// MARK: - 4. Passcode and dialer themes

struct KeypadThemeCandidateView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = CandidateRunner()
    @State private var targets: [String] = []
    @State private var selected: String?
    @State private var photoData: Data?
    @State private var loading = true
    @State private var importing = false

    private var locked: Bool { !store.dangerousEditingEnabled }

    var body: some View {
        List {
            CandidateHeaderSection(feature: .keypadTheme, what: CL(
                "パスコード入力画面と電話のダイヤル画面の数字ボタン画像を探し、1枚ずつ写真に差し替えるか、0〜9の画像が入ったZIPテーマをまとめて適用できます。",
                "Find the number-key images for the passcode and dialer screens, replace them one at a time with a photo, or apply a ZIP theme containing the 0–9 images at once.",
                "查找密码输入画面与电话拨号画面的数字按键图像，可逐张换成照片，或一次性应用包含 0–9 图像的 ZIP 主题。",
                "Busca las imágenes de las teclas numéricas del código y del marcador, sustitúyelas una a una por una foto o aplica un tema ZIP con las imágenes del 0 al 9."))
            CandidateTargetSection(
                title: CL("数字ボタンの画像", "Number-Key Images",
                          "数字按键图像", "Imágenes de teclas numéricas"),
                targets: targets, selected: $selected, loading: loading,
                emptyText: CL("数字ボタンの画像が見つかりませんでした。パスコード画面やダイヤル画面を一度開いてから開き直してください。",
                              "No number-key images were found. Open the passcode or dialer screen once, then reopen this screen.",
                              "未找到数字按键图像。请先打开一次密码或拨号画面，再重新打开此画面。",
                              "No se encontraron imágenes de teclas. Abre una vez la pantalla del código o del marcador y vuelve a abrir esta pantalla."))
            Section {
                CandidatePhotoRow(photoData: $photoData,
                                  disabled: locked || runner.busy)
            } header: {
                Text(CL("テーマの適用", "Applying a Theme", "应用主题",
                        "Aplicar un tema"))
            } footer: {
                Text(CL("ZIPの中のファイル名に含まれる数字（0〜9）で、同じ数字のボタンに対応付けます。対応付けできない画像は変更しません。",
                        "Images in the ZIP are matched to keys by the digit (0–9) in their file names. Images that cannot be matched are not changed.",
                        "ZIP 中的图像按文件名中的数字（0–9）对应到按键。无法对应的图像不会更改。",
                        "Las imágenes del ZIP se asignan por el dígito (0–9) de su nombre. Las que no se puedan asignar no se cambian."))
            }
            CandidateRestoreSection(runner: runner, feature: .keypadTheme)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            CandidateActionBar(
                visible: selected != nil || photoData != nil,
                busy: runner.busy, message: runner.message,
                hint: locked
                    ? CL("危険な項目を有効化するまで差し替えできません。",
                         "Replacement is unavailable until dangerous items are enabled.",
                         "启用危险项目前无法替换。",
                         "No se puede sustituir hasta activar los elementos peligrosos.")
                    : CL("ボタンと写真の両方を選ぶか、ZIPテーマを選んでください。",
                         "Choose both a key and a photo, or choose a ZIP theme.",
                         "请选择按键和照片，或选择 ZIP 主题。",
                         "Elige una tecla y una foto, o un tema ZIP."),
                primaryTitle: CL("選んだボタンを写真に差し替える",
                                 "Replace Key with Photo",
                                 "将所选按键换成照片",
                                 "Sustituir la tecla por la foto"),
                primarySymbol: "circle.grid.3x3.fill",
                primaryDisabled: locked || selected == nil
                    || photoData == nil,
                secondaryTitle: CL("ZIPテーマを適用する",
                                   "Apply a ZIP Theme",
                                   "应用 ZIP 主题",
                                   "Aplicar un tema ZIP"),
                secondarySymbol: "shippingbox.fill",
                secondaryDisabled: locked || targets.isEmpty,
                secondaryConfirm: false,
                onPrimary: applyOne,
                onSecondary: { importing = true })
        }
        .onAppear(perform: load)
        .fileImporter(isPresented: $importing,
                      allowedContentTypes: [.zip]) { result in
            guard case .success(let url) = result else { return }
            applyZip(url)
        }
    }

    private func load() {
        let store = self.store
        Task.detached(priority: .userInitiated) {
            var found: [String] = []
            for root in ["/private/var/mobile/Library/Caches/TelephonyUI-10",
                         "/private/var/mobile/Library/Caches/TelephonyUI-9",
                         "/private/var/mobile/Library/Caches/TelephonyUI-8"] {
                let files = (try? CandidateFiles.scan(
                    store: store, root: root, maxDepth: 3)) ?? []
                found += files.filter {
                    $0.lowercased().hasSuffix(".png")
                }
            }
            let result = Array(Set(found)).sorted()
            await MainActor.run { targets = result; loading = false }
        }
    }

    private func applyOne() {
        guard let path = selected, let photo = photoData else { return }
        runner.run(store: store, feature: .keypadTheme, success: CL(
            "ボタンの画像を差し替えました。リスプリングすると反映される場合があります。",
            "Key image replaced. A respring may apply it.",
            "已替换按键图像。注销后可能生效。",
            "Imagen de tecla sustituida. Un respring puede aplicarla.")) { store in
            guard let original = try CandidateFiles.read(
                store: store, path: path),
                  UIImage(data: original) != nil,
                  let png = CandidateImage.png(photo: photo,
                                               matching: original)
            else { throw CandidateImage.notReadable() }
            try CandidateFiles.write(store: store, feature: .keypadTheme,
                                     path: path, data: png)
            return nil
        }
    }

    private func applyZip(_ url: URL) {
        let targets = self.targets
        runner.run(store: store, feature: .keypadTheme, success: CL(
            "ZIPテーマを適用しました。リスプリングすると反映される場合があります。",
            "ZIP theme applied. A respring may apply it.",
            "已应用 ZIP 主题。注销后可能生效。",
            "Tema ZIP aplicado. Un respring puede aplicarlo.")) { store in
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            let entries = try MoreZip.read(url: url)
            func digit(_ name: String) -> Character? {
                (name as NSString).lastPathComponent
                    .first(where: { $0.isNumber })
            }
            var files: [(String, Data?)] = []
            for entry in entries
            where entry.name.lowercased().hasSuffix(".png") {
                guard let number = digit(entry.name),
                      let target = targets.first(where: {
                          digit($0) == number
                      }),
                      let original = try CandidateFiles.read(
                        store: store, path: target),
                      UIImage(data: original) != nil,
                      let png = CandidateImage.png(photo: entry.data,
                                                   matching: original)
                else { continue }
                if !files.contains(where: { $0.0 == target }) {
                    files.append((target, png))
                }
            }
            guard !files.isEmpty else { throw CandidateImage.notFound() }
            try CandidateFiles.writeMany(store: store,
                                         feature: .keypadTheme,
                                         files: files)
            return CL("\(files.count) 個のボタンを差し替えました。リスプリングすると反映される場合があります。",
                      "Replaced \(files.count) keys. A respring may apply them.",
                      "已替换 \(files.count) 个按键。注销后可能生效。",
                      "Se sustituyeron \(files.count) teclas. Un respring puede aplicarlas.")
        }
    }
}

// MARK: - 5. Icon themes and Home Screen layout

struct IconThemeCandidateView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = CandidateRunner()
    @State private var selected: AppEntry?
    @State private var photoData: Data?
    @State private var layoutURL: URL?
    @State private var confirmingLayout = false

    private var locked: Bool { !store.dangerousEditingEnabled }
    private static let iconStatePath =
        "/private/var/mobile/Library/SpringBoard/IconState.plist"

    var body: some View {
        List {
            CandidateHeaderSection(feature: .iconTheme, what: CL(
                "選んだアプリのホーム画面アイコン画像を探して写真に差し替えたり、今のホーム画面の並びを保存して共有したり、保存した並びに戻したりできます。",
                "Find the selected app's Home Screen icon images and replace them with a photo, save and share the current Home Screen layout, or return to a saved layout.",
                "查找所选应用的主屏幕图标图像并换成照片，保存并分享当前主屏幕布局，或恢复到已保存的布局。",
                "Busca las imágenes del icono de la app elegida y sustitúyelas por una foto, guarda y comparte la disposición actual o vuelve a una guardada."))
            MoreAppPicker(selected: $selected)
            Section {
                CandidatePhotoRow(photoData: $photoData,
                                  disabled: locked || runner.busy)
            } header: {
                Text(CL("アイコンの差し替え", "Icon Replacement",
                        "图标替换", "Sustitución de iconos"))
            }
            Section {
                Button { saveLayout() } label: {
                    Label(CL("今の並びを保存する", "Save the Current Layout",
                             "保存当前布局", "Guardar la disposición actual"),
                          systemImage: "square.and.arrow.down")
                }
                .disabled(runner.busy)
                if let layoutURL {
                    ShareLink(item: layoutURL) {
                        Label(CL("保存した並びを共有する",
                                 "Share the Saved Layout",
                                 "分享已保存的布局",
                                 "Compartir la disposición guardada"),
                              systemImage: "square.and.arrow.up")
                    }
                }
                Button { confirmingLayout = true } label: {
                    Label(CL("保存した並びに戻す",
                             "Return to the Saved Layout",
                             "恢复到已保存的布局",
                             "Volver a la disposición guardada"),
                          systemImage: "arrow.uturn.backward")
                }
                .disabled(locked || layoutURL == nil || runner.busy)
            } header: {
                Text(CL("ホーム画面の並び", "Home Screen Layout",
                        "主屏幕布局", "Disposición de la pantalla de inicio"))
            } footer: {
                Text(CL("並びに戻す前に、今の並びも自動でバックアップされます。反映にはリスプリングが必要な場合があります。",
                        "The current layout is also backed up automatically before returning to a saved one. A respring may be needed.",
                        "恢复到已保存布局前，也会自动备份当前布局。可能需要注销才能生效。",
                        "La disposición actual también se copia antes de volver a una guardada. Puede hacer falta un respring."))
            }
            CandidateRestoreSection(runner: runner, feature: .iconTheme)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            CandidateActionBar(
                visible: selected != nil || photoData != nil,
                busy: runner.busy, message: runner.message,
                hint: locked
                    ? CL("危険な項目を有効化するまで差し替えできません。",
                         "Replacement is unavailable until dangerous items are enabled.",
                         "启用危险项目前无法替换。",
                         "No se puede sustituir hasta activar los elementos peligrosos.")
                    : CL("アプリと写真の両方を選んでください。",
                         "Choose both an app and a photo.",
                         "请选择应用和照片。",
                         "Elige una app y una foto."),
                primaryTitle: CL("アイコンを写真に差し替える",
                                 "Replace the Icon with the Photo",
                                 "将图标换成照片",
                                 "Sustituir el icono por la foto"),
                primarySymbol: "square.grid.3x3.fill",
                primaryDisabled: locked || selected == nil
                    || photoData == nil,
                onPrimary: applyIcon)
        }
        .onAppear(perform: reloadLayout)
        .onChange(of: runner.busy) { if !$0 { reloadLayout() } }
        .confirmationDialog(
            CL("保存した並びに戻しますか？",
               "Return to the saved layout?",
               "要恢复到已保存的布局吗？",
               "¿Volver a la disposición guardada?"),
            isPresented: $confirmingLayout, titleVisibility: .visible) {
            Button(CL("保存した並びに戻す",
                      "Return to the Saved Layout",
                      "恢复到已保存的布局",
                      "Volver a la disposición guardada")) {
                restoreLayout()
            }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
        } message: {
            Text(CL("今の並びも、戻す前に自動でバックアップされます。",
                    "The current layout is also backed up automatically before returning.",
                    "恢复前也会自动备份当前布局。",
                    "La disposición actual también se copia antes de volver."))
        }
    }

    private func reloadLayout() {
        let url = Self.layoutFile
        layoutURL = FileManager.default.fileExists(atPath: url.path)
            ? url : nil
    }

    private static var layoutFile: URL {
        Store.supportDirectory
            .appendingPathComponent("CandidateExports", isDirectory: true)
            .appendingPathComponent("IconState.plist")
    }

    private func applyIcon() {
        guard let app = selected, let photo = photoData else { return }
        runner.run(store: store, feature: .iconTheme, success: CL(
            "アイコンを差し替えました。リスプリングすると反映される場合があります。",
            "Icon replaced. A respring may apply it.",
            "已替换图标。注销后可能生效。",
            "Icono sustituido. Un respring puede aplicarlo.")) { store in
            guard let png = CandidateImage.png(photo: photo,
                                               width: 512, height: 512)
            else { throw CandidateImage.notReadable() }
            let webClips = "/private/var/mobile/Library/WebClips"
            let existing = (try? CandidateFiles.scan(
                store: store, root: webClips, maxDepth: 2)) ?? []
            var clipID: String?
            for path in existing where path.hasSuffix("/Info.plist") {
                let dict = (try? CandidateFiles.readPlist(
                    store: store, path: path)) ?? [:]
                if dict["ApplicationBundleIdentifier"] as? String
                    == app.identifier {
                    clipID = ((path as NSString)
                        .deletingLastPathComponent as NSString)
                        .lastPathComponent
                        .replacingOccurrences(of: ".webclip", with: "")
                    break
                }
            }
            let id = clipID ?? UUID().uuidString
                .replacingOccurrences(of: "-", with: "")
            let clipDir = webClips + "/" + id + ".webclip"
            let info: [String: Any] = [
                "ApplicationBundleIdentifier": app.identifier,
                "Title": app.name,
                "FullScreen": NSNumber(value: true),
                "ClassicMode": NSNumber(value: false),
                "IconIsPrecomposed": NSNumber(value: true),
                "IconIsScreenShotBased": NSNumber(value: false),
                "RemovalDisallowed": NSNumber(value: false),
                "URL": "",
            ]
            var files: [(String, Data?)] = [
                (clipDir + "/Info.plist", try CandidatePlist.data(info)),
                (clipDir + "/icon.png", png),
            ]
            func swapped(_ value: Any) -> Any {
                if let text = value as? String {
                    return text == app.identifier ? id : text
                }
                if let array = value as? [Any] {
                    return array.map(swapped)
                }
                if let dict = value as? [String: Any] {
                    return dict.mapValues(swapped)
                }
                return value
            }
            for path in [Self.iconStatePath,
                         "/private/var/mobile/Library/SpringBoard/DesiredIconState.plist"] {
                guard let data = try CandidateFiles.read(
                        store: store, path: path),
                      let object = try? PropertyListSerialization
                        .propertyList(from: data, options: [], format: nil),
                      let dict = object as? [String: Any],
                      dict["iconLists"] != nil else { continue }
                let changed = swapped(dict) as? [String: Any] ?? dict
                files.append((path, try CandidatePlist.data(changed)))
            }
            try CandidateFiles.writeMany(store: store,
                                         feature: .iconTheme,
                                         files: files)
            return nil
        }
    }

    private func saveLayout() {
        runner.run(store: store, feature: .iconTheme, success: CL(
            "今の並びを保存しました。",
            "Current layout saved.",
            "已保存当前布局。",
            "Disposición actual guardada.")) { store in
            guard let data = try CandidateFiles.read(
                store: store, path: Self.iconStatePath) else {
                throw CandidateImage.notFound()
            }
            let url = Self.layoutFile
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
            return nil
        }
    }

    private func restoreLayout() {
        guard let url = layoutURL else { return }
        runner.run(store: store, feature: .iconTheme, success: CL(
            "保存した並びに戻しました。リスプリングすると反映される場合があります。",
            "Returned to the saved layout. A respring may apply it.",
            "已恢复到已保存的布局。注销后可能生效。",
            "Se volvió a la disposición guardada. Un respring puede aplicarla.")) { store in
            let data = try Data(contentsOf: url)
            _ = try PropertyListSerialization.propertyList(
                from: data, options: [], format: nil)
            try CandidateFiles.write(store: store, feature: .iconTheme,
                                     path: Self.iconStatePath, data: data)
            return nil
        }
    }
}

// MARK: - 6. Hidden settings

struct HiddenSettingsCandidateView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = CandidateRunner()
    @State private var query = ""
    @State private var states: [String: Bool] = [:]
    @State private var appliedStates: [String: Bool] = [:]
    @State private var loading = true
    @State private var loadGeneration = 0
    @State private var awaitingApply = false
    @State private var reloading = false

    private var locked: Bool { !store.dangerousEditingEnabled }
    private var changeCount: Int {
        items.filter { (states[$0.id] ?? false) != (appliedStates[$0.id] ?? false) }.count
    }

    private struct Item: Identifiable {
        let path: String
        let key: String
        let title: String
        let detail: String
        let symbol: String
        var id: String { path + "|" + key }
    }

    private var items: [Item] {
        let prefs = "/private/var/mobile/Library/Preferences/"
        let springBoard = prefs + "com.apple.springboard.plist"
        let global = prefs + ".GlobalPreferences.plist"
        let camera = prefs + "com.apple.camera.plist"
        return [
            Item(path: springBoard, key: "SBHideLowPowerAlerts",
                 title: CL("低電力の警告を隠す", "Hide Low Power Alerts",
                           "隐藏低电量警告", "Ocultar avisos de batería baja"),
                 detail: CL("低電力モードの確認を表示しません",
                            "Does not show the Low Power Mode prompt",
                            "不显示低电量模式提示",
                            "No muestra el aviso de bajo consumo"),
                 symbol: "battery.25percent"),
            Item(path: springBoard, key: "SBNeverBreadcrumb",
                 title: CL("戻る表示を隠す", "Hide Breadcrumbs",
                           "隐藏返回指示", "Ocultar la ruta de vuelta"),
                 detail: CL("ステータスバーの戻る表示を消します",
                            "Removes the back breadcrumb in the status bar",
                            "移除状态栏的返回指示",
                            "Quita la ruta de vuelta de la barra de estado"),
                 symbol: "arrow.uturn.backward"),
            Item(path: springBoard, key: "SBDisableParallax",
                 title: CL("視差効果を止める", "Disable Parallax",
                           "关闭视差效果", "Desactivar el paralaje"),
                 detail: CL("ホーム画面の視差効果を止めます",
                            "Stops the Home Screen parallax effect",
                            "停止主屏幕视差效果",
                            "Detiene el paralaje de la pantalla de inicio"),
                 symbol: "square.3.layers.3d"),
            Item(path: springBoard, key: "SBDisableIconFlyInAnimation",
                 title: CL("アイコンの登場アニメーションを止める",
                           "Disable Icon Fly-In Animation",
                           "关闭图标飞入动画",
                           "Desactivar la animación de iconos"),
                 detail: CL("ホーム画面表示時の動きを止めます",
                            "Stops icons flying in on the Home Screen",
                            "停止主屏幕图标飞入",
                            "Detiene la entrada animada de iconos"),
                 symbol: "square.grid.3x3.fill"),
            Item(path: global, key: "UIStatusBarShowBuildVersion",
                 title: CL("ビルド番号を表示する", "Show the Build Version",
                           "显示内部版本号", "Mostrar la versión de compilación"),
                 detail: CL("ステータスバーにビルド番号を表示します",
                            "Shows the build version in the status bar",
                            "在状态栏显示内部版本号",
                            "Muestra la compilación en la barra de estado"),
                 symbol: "number"),
            Item(path: global, key: "MetalForceHudEnabled",
                 title: CL("Metalの情報表示", "Metal HUD",
                           "Metal 信息显示", "HUD de Metal"),
                 detail: CL("対応アプリで描画情報を表示します",
                            "Shows rendering information in supported apps",
                            "在受支持应用中显示渲染信息",
                            "Muestra información de renderizado en apps compatibles"),
                 symbol: "gauge.with.dots.needle.33percent"),
            Item(path: camera, key: "CAMUserPreferenceEnableHistogram",
                 title: CL("カメラのヒストグラム", "Camera Histogram",
                           "相机直方图", "Histograma de la cámara"),
                 detail: CL("カメラで明るさの分布を表示します",
                            "Shows the brightness distribution in Camera",
                            "在相机中显示亮度分布",
                            "Muestra la distribución de brillo en Cámara"),
                 symbol: "chart.bar.fill"),
            Item(path: camera, key: "CAMUserPreferenceEnableZoomPIP",
                 title: CL("ズームの小窓表示", "Zoom Picture-in-Picture",
                           "缩放画中画", "Zoom en imagen dentro de imagen"),
                 detail: CL("カメラのズーム位置を小窓で表示します",
                            "Shows the zoom position in a small window",
                            "在小窗口显示缩放位置",
                            "Muestra la posición del zoom en una ventana pequeña"),
                 symbol: "rectangle.inset.filled"),
            Item(path: camera,
                 key: "CAMFeatureDevelopmentFrontRearSimultaneousVideo",
                 title: CL("前後カメラ同時動画（実験）",
                           "Front and Rear Video Together (Experimental)",
                           "前后摄像头同时录像（实验）",
                           "Vídeo frontal y trasero a la vez (experimental)"),
                 detail: CL("機種により録画できない場合があります",
                            "Recording may not work on this model",
                            "此机型可能无法录制",
                            "Puede que la grabación no funcione en este modelo"),
                 symbol: "video.fill"),
            Item(path: prefs + "com.apple.mobilesafari.plist",
                 key: "DebugUnlimitedTabsEnabled",
                 title: CL("Safariのタブ上限を外す",
                           "Unlimited Safari Tabs",
                           "取消 Safari 标签上限",
                           "Pestañas ilimitadas en Safari"),
                 detail: CL("Safariのタブ数の制限を外します",
                            "Removes the Safari tab limit",
                            "取消 Safari 标签数量限制",
                            "Quita el límite de pestañas de Safari"),
                 symbol: "safari.fill"),
        ]
    }

    private var shown: [Item] {
        query.isEmpty ? items : items.filter {
            $0.title.localizedCaseInsensitiveContains(query)
                || $0.key.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        List {
            CandidateHeaderSection(feature: .hiddenSettings, what: CL(
                "設定アプリに表示されない、確認済みの隠し項目だけを切り替えます。項目ごとに効き方が違い、反映にはリスプリングやアプリの再起動が必要な場合があります。",
                "Switch only confirmed hidden items that the Settings app does not show. Each item behaves differently, and a respring or app relaunch may be needed.",
                "只切换已确认、设置应用不显示的隐藏项目。每项效果不同，可能需要注销或重新打开应用。",
                "Cambia solo elementos ocultos confirmados que Ajustes no muestra. Cada uno se comporta de forma distinta y puede hacer falta un respring o reabrir la app."))
            Section {
                TextField(CL("項目を検索", "Search Items",
                             "搜索项目", "Buscar elementos"),
                          text: $query)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            } header: {
                Text(CL("検索", "Search", "搜索", "Buscar"))
            }
            Section {
                if loading {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("項目を読み込んでいます…", "Loading items…",
                                "正在读取项目…", "Cargando elementos…"))
                            .foregroundStyle(.secondary)
                    }
                }
                ForEach(shown) { item in
                    CandidateToggleRow(
                        title: item.title, detail: item.detail,
                        symbol: item.symbol, color: .red, caution: true,
                        disabled: locked || loading || reloading
                            || runner.busy,
                        isOn: Binding(
                            get: { states[item.id] ?? false },
                            set: { set(item, on: $0) }))
                }
            } header: {
                Text(CL("隠し項目", "Hidden Items", "隐藏项目",
                        "Elementos ocultos"))
            } footer: {
                Text(CL("トグルを選んで、下の「適用する」を押してください。適用する前に変更前のバックアップを作成します。",
                        "Choose switches, then tap Apply below. A pre-change backup is created before applying.",
                        "请选择开关，然后点按下方“应用”。应用前会创建更改前的备份。",
                        "Elige interruptores y toca Aplicar abajo. Se crea una copia previa antes de aplicar."))
            }
            CandidateRestoreSection(runner: runner,
                                    feature: .hiddenSettings)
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
    /// applied state; reloading from disk could only make a
    /// switch look as if it returned on its own. A failed
    /// apply (or a restore) reloads the real state instead,
    /// with the result shown in the bar above.
    private func finished() {
        if awaitingApply && runner.lastSucceeded {
            appliedStates = states
        } else if !awaitingApply {
            load()
        }
        // A failed Apply keeps the staged selection on screen
        // instead of reloading from disk and silently turning
        // every switch back off; the error is shown in the bar
        // and Apply can simply be tapped again.
        awaitingApply = false
    }

    private func load() {
        reloading = true
        loadGeneration += 1
        let generation = loadGeneration
        let store = self.store
        let items = self.items
        Task.detached(priority: .userInitiated) {
            var result: [String: Bool] = [:]
            for item in items {
                let dict = (try? CandidateFiles.readPlist(
                    store: store, path: item.path)) ?? [:]
                result[item.id] = (dict[item.key] as? NSNumber)?
                    .boolValue ?? false
            }
            await MainActor.run {
                guard generation == loadGeneration else { return }
                states = result; appliedStates = result
                loading = false; reloading = false
            }
        }
    }

    /// Switches only stage a selection; nothing is written
    /// until Apply in the bar below is tapped.
    private func set(_ item: Item, on: Bool) {
        guard !runner.busy, !loading, !reloading else { return }
        states[item.id] = on
    }

    private func apply() {
        let changed = items.filter {
            (states[$0.id] ?? false) != (appliedStates[$0.id] ?? false)
        }
        guard !changed.isEmpty else { return }
        let selection = states
        awaitingApply = true
        runner.run(store: store, feature: .hiddenSettings, success: CL(
            "項目を変更しました。リスプリングやアプリの再起動で反映される場合があります。",
            "Items changed. A respring or app relaunch may apply them.",
            "已更改项目。注销或重新打开应用后可能生效。",
            "Elementos cambiados. Un respring o reabrir la app puede aplicarlos.")) { store in
            // All files under one backup: a failure rolls
            // every file back together.
            try CandidateFiles.writePlistEdits(
                store: store, feature: .hiddenSettings,
                paths: changed.map(\.path)) { path, dict in
                for item in changed where item.path == path {
                    if selection[item.id] ?? false {
                        dict[item.key] = NSNumber(value: true)
                    } else {
                        dict.removeValue(forKey: item.key)
                    }
                }
                return true
            }
            try CandidateFiles.verifyOrRollback(
                store: store, feature: .hiddenSettings) {
                for path in Set(changed.map(\.path)) {
                    let check = try CandidateFiles.readPlist(
                        store: store, path: path)
                    for item in changed where item.path == path {
                        guard ((check[item.key] as? NSNumber)?
                                .boolValue ?? false)
                                == (selection[item.id] ?? false)
                        else { return false }
                    }
                }
                return true
            }
            return nil
        }
    }
}

// MARK: - 7. AirDrop

struct AirDropCandidateView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = CandidateRunner()
    @State private var alwaysEveryone = false
    @State private var appliedAlwaysEveryone = false
    @State private var loading = true
    @State private var awaitingApply = false
    @State private var reloading = false

    private static let path =
        "/private/var/mobile/Library/Preferences/com.apple.sharingd.plist"

    var body: some View {
        List {
            CandidateHeaderSection(feature: .airDrop, what: CL(
                "AirDropの受信設定を「すべての人」にし、10分で戻る期限を取り除きます。誰からでもファイルを受け取れる状態になるため、必要なときだけ使ってください。",
                "Set AirDrop receiving to “Everyone” and remove the 10-minute timeout. Anyone nearby can then send you files, so use it only when needed.",
                "将 AirDrop 接收设为“所有人”，并取消 10 分钟后自动恢复的限制。附近任何人都能向你发送文件，请仅在需要时使用。",
                "Pon la recepción de AirDrop en «Todos» y quita el límite de 10 minutos. Cualquiera cerca podrá enviarte archivos; úsalo solo cuando haga falta."))
            Section {
                CandidateToggleRow(
                    title: CL("AirDrop「すべての人」を常時有効に",
                               "AirDrop Everyone, Always",
                               "AirDrop 始终允许所有人",
                               "AirDrop para todos, siempre"),
                    detail: CL("10分で戻る制限を外します",
                               "Remove the 10-minute timeout",
                               "取消 10 分钟后自动恢复的限制",
                               "Quitar el límite de 10 minutos"),
                    symbol: "dot.radiowaves.left.and.right", color: .blue,
                    disabled: loading || reloading || runner.busy,
                    isOn: Binding(get: { alwaysEveryone },
                                  set: { set($0) }))
            } header: {
                Text(CL("受信設定", "Receiving", "接收设置", "Recepción"))
            } footer: {
                Text(CL("トグルを選んで、下の「適用する」を押してください。オフにすると期限の制限だけを戻します。受信設定そのものは変更しません。知らない人からの受信では確認コードが求められる場合があります。",
                        "Choose the switch, then tap Apply below. Turning it off restores only the timeout; the receiving mode itself is left unchanged. A confirmation code may still be required for people you do not know.",
                        "请选择开关，然后点按下方“应用”。关闭后只恢复期限限制，不更改接收设置本身。陌生人发送时仍可能需要确认码。",
                        "Elige el interruptor y toca Aplicar abajo. Al desactivarlo solo vuelve el límite de tiempo; el modo de recepción no cambia. Puede seguir pidiéndose un código para personas desconocidas."))
            }
            CandidateRestoreSection(runner: runner, feature: .airDrop)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                CandidateBarMessage(message: runner.message)
                ToggleApplyBar(
                    changeCount: alwaysEveryone == appliedAlwaysEveryone
                        ? 0 : 1,
                    busy: runner.busy,
                    onClear: { alwaysEveryone = appliedAlwaysEveryone },
                    onApply: apply)
            }
        }
        .onAppear { if loading || alwaysEveryone == appliedAlwaysEveryone { load() } }
        .onChange(of: runner.busy) { if !$0 { finished() } }
    }

    private func finished() {
        if awaitingApply && runner.lastSucceeded {
            appliedAlwaysEveryone = alwaysEveryone
        } else if !awaitingApply {
            load()
        }
        // A failed Apply keeps the staged selection on screen
        // instead of reloading from disk and silently turning
        // every switch back off; the error is shown in the bar
        // and Apply can simply be tapped again.
        awaitingApply = false
    }

    private func load() {
        reloading = true
        let store = self.store
        Task.detached(priority: .userInitiated) {
            let dict = (try? CandidateFiles.readPlist(
                store: store, path: Self.path)) ?? [:]
            let on = (dict["OverrideTimeLimitEveryoneMode"] as? NSNumber)?
                .boolValue == true
            await MainActor.run {
                alwaysEveryone = on; appliedAlwaysEveryone = on
                loading = false; reloading = false
            }
        }
    }

    private func set(_ on: Bool) {
        guard !runner.busy, !loading, !reloading else { return }
        alwaysEveryone = on
    }

    private func apply() {
        let on = alwaysEveryone
        guard on != appliedAlwaysEveryone else { return }
        awaitingApply = true
        runner.run(store: store, feature: .airDrop, success: on ? CL(
            "AirDrop「すべての人」を常時有効にしました。",
            "AirDrop Everyone is now always on.",
            "已将 AirDrop 设为始终允许所有人。",
            "AirDrop para todos está siempre activado.") : CL(
            "AirDropの10分制限を戻しました。",
            "The AirDrop 10-minute timeout is back.",
            "已恢复 AirDrop 的 10 分钟限制。",
            "El límite de 10 minutos de AirDrop ha vuelto.")) { store in
            try CandidateFiles.writePlistEdits(
                store: store, feature: .airDrop,
                paths: [Self.path]) { _, dict in
                if on {
                    dict["OverrideTimeLimitEveryoneMode"] = NSNumber(value: true)
                    dict["DiscoverableMode"] = "Everyone"
                } else {
                    dict.removeValue(forKey: "OverrideTimeLimitEveryoneMode")
                }
                return true
            }
            try CandidateFiles.verifyOrRollback(
                store: store, feature: .airDrop) {
                let check = try CandidateFiles.readPlist(
                    store: store, path: Self.path)
                guard ((check["OverrideTimeLimitEveryoneMode"]
                        as? NSNumber)?.boolValue ?? false) == on
                else { return false }
                return !on
                    || check["DiscoverableMode"] as? String == "Everyone"
            }
            return nil
        }
    }
}

// MARK: - 8. CarPlay wallpaper

struct CarPlayCandidateView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = CandidateRunner()
    @State private var targets: [String] = []
    @State private var selected: String?
    @State private var loading = true

    var body: some View {
        List {
            CandidateHeaderSection(feature: .carPlayWallpaper, what: CL(
                "CarPlayのライトとダークの壁紙ファイルを確認し、元のファイルをバックアップできます。壁紙の形式を安全に作り直す方法が確認できていないため、写真への差し替えは行いません。",
                "Review the CarPlay light and dark wallpaper files and back up the originals. Replacing them with a photo is not performed, because no safe way to rebuild their format has been confirmed.",
                "可查看 CarPlay 的浅色与深色壁纸文件，并备份原文件。由于尚未确认安全重建其格式的方法，不会将其换成照片。",
                "Revisa los archivos de fondo claro y oscuro de CarPlay y copia los originales. No se sustituyen por una foto, porque no se ha confirmado una forma segura de reconstruir su formato."))
            CandidateTargetSection(
                title: CL("CarPlay壁紙", "CarPlay Wallpapers",
                          "CarPlay 壁纸", "Fondos de CarPlay"),
                targets: targets, selected: $selected, loading: loading,
                emptyText: CL("CarPlay壁紙が見つかりませんでした。CarPlayに一度接続して壁紙を選んでから開き直してください。",
                              "No CarPlay wallpapers were found. Connect to CarPlay once and choose a wallpaper, then reopen this screen.",
                              "未找到 CarPlay 壁纸。请先连接一次 CarPlay 并选择壁纸，再重新打开此画面。",
                              "No se encontraron fondos de CarPlay. Conéctate una vez a CarPlay, elige un fondo y vuelve a abrir esta pantalla."))
            Section {
                HStack(spacing: DS.rowSpacing) {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(.secondary)
                    Text(CL("現在、CarPlay壁紙を写真に差し替えることはできません。壁紙は変更せず、選んだ壁紙の元のファイルをバックアップすることだけを行います。",
                            "CarPlay wallpapers cannot be replaced with a photo at this time. The wallpaper is not changed; only a backup of the selected wallpaper's original file is created.",
                            "目前无法将 CarPlay 壁纸换成照片。不会更改壁纸，只会备份所选壁纸的原文件。",
                            "Por ahora no se puede sustituir el fondo de CarPlay por una foto. El fondo no se cambia; solo se crea una copia del archivo original elegido."))
                        .fixedSize(horizontal: false, vertical: true)
                }
            } header: {
                Text(CL("バックアップ", "Backup", "备份", "Copia"))
            } footer: {
                Text(CL("壁紙を選んだら、下のボタンを押してください。バックアップしても壁紙は変わりません。",
                        "Choose a wallpaper, then tap the button below. Backing it up does not change the wallpaper.",
                        "选择壁纸后请点按下方按钮。备份不会更改壁纸。",
                        "Elige un fondo y toca el botón de abajo. La copia no cambia el fondo."))
            }
            CandidateRestoreSection(runner: runner,
                                    feature: .carPlayWallpaper)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            CandidateActionBar(
                visible: selected != nil,
                busy: runner.busy, message: runner.message,
                hint: CL("壁紙を選んでください。",
                         "Choose a wallpaper.",
                         "请选择壁纸。",
                         "Elige un fondo."),
                primaryTitle: CL("選んだ壁紙をバックアップする",
                                 "Back Up the Selected Wallpaper",
                                 "备份所选壁纸",
                                 "Copiar el fondo elegido"),
                primarySymbol: "car.fill",
                primaryDisabled: selected == nil,
                primaryConfirm: false,
                onPrimary: backupSelected)
        }
        .onAppear(perform: load)
    }

    private func load() {
        let store = self.store
        Task.detached(priority: .userInitiated) {
            var found: [String] = []
            let files = (try? CandidateFiles.scan(
                store: store,
                root: "/private/var/mobile/Containers/Data/Application",
                maxDepth: 7, limit: 8000)) ?? []
            found = files.filter { path in
                path.contains("MappedImageCache/com.apple.CarPlayApp.wallpaper-images")
                    && (path as NSString).lastPathComponent
                        .hasPrefix("CARWallpaper")
                    && path.lowercased().hasSuffix(".cpbitmap")
            }
            let result = Array(Set(found)).sorted()
            await MainActor.run { targets = result; loading = false }
        }
    }

    /// Backup only, and labelled as such: there is no
    /// confirmed safe way to rebuild the .cpbitmap format, so
    /// this screen offers no replacement button at all rather
    /// than one that always fails after backing up.
    private func backupSelected() {
        guard let path = selected else { return }
        runner.run(store: store, feature: .carPlayWallpaper, success: CL(
            "元のファイルをバックアップしました。壁紙は変更していません。",
            "The original file was backed up. The wallpaper was not changed.",
            "已备份原文件。壁纸未更改。",
            "Se copió el archivo original. El fondo no se cambió.")) { store in
            _ = try CandidateFiles.backup(
                store: store, feature: .carPlayWallpaper, paths: [path])
            return nil
        }
    }
}

// MARK: - 9. Installed wallpaper

struct InstalledWallpaperCandidateView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = CandidateRunner()
    @State private var targets: [String] = []
    @State private var selected: String?
    @State private var loading = true
    @State private var exportURL: URL?
    @State private var preview: UIImage?

    var body: some View {
        List {
            CandidateHeaderSection(feature: .installedWallpaper, what: CL(
                "今使っているロック画面とホーム画面の壁紙ファイルを探し、元のファイルをそのまま保存して共有できます。壁紙自体は変更しません。",
                "Find the wallpaper files currently in use on the Lock Screen and Home Screen, and save and share the original files as they are. The wallpaper itself is not changed.",
                "查找当前锁定画面与主屏幕正在使用的壁纸文件，并原样保存和分享。不会更改壁纸本身。",
                "Busca los archivos de fondo en uso en la pantalla bloqueada y de inicio, y guarda y comparte los originales tal cual. El fondo no se cambia."))
            CandidateTargetSection(
                title: CL("今の壁紙", "Current Wallpapers",
                          "当前壁纸", "Fondos actuales"),
                targets: targets, selected: $selected, loading: loading,
                emptyText: CL("壁紙ファイルが見つかりませんでした。壁紙を設定し直してから開き直してください。",
                              "No wallpaper files were found. Set the wallpaper again, then reopen this screen.",
                              "未找到壁纸文件。请重新设置壁纸，再重新打开此画面。",
                              "No se encontraron archivos de fondo. Vuelve a establecer el fondo y abre de nuevo esta pantalla."))
            Section {
                if preview == nil && exportURL == nil {
                    Text(CL("壁紙を選ぶと、読み取れる形式ではプレビューが表示されます。保存した後は共有ボタンが表示されます。",
                            "Choose a wallpaper to see a preview when its format can be read. After saving, a share button appears here.",
                            "选择壁纸后，若格式可读取会显示预览。保存后这里会显示分享按钮。",
                            "Elige un fondo para ver una vista previa si su formato se puede leer. Tras guardarlo, aquí aparecerá el botón de compartir."))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let preview {
                    Image(uiImage: preview)
                        .resizable().scaledToFit()
                        .clipShape(RoundedRectangle(
                            cornerRadius: DS.imageRadius, style: .continuous))
                        .listRowInsets(EdgeInsets())
                        .accessibilityHidden(true)
                }
                if let exportURL {
                    ShareLink(item: exportURL) {
                        Label(CL("保存した壁紙を共有する",
                                 "Share the Saved Wallpaper",
                                 "分享已保存的壁纸",
                                 "Compartir el fondo guardado"),
                              systemImage: "square.and.arrow.up")
                    }
                }
            } header: {
                Text(CL("取り出し", "Export", "导出", "Exportar"))
            } footer: {
                Text(CL("壁紙を選んだら、下のボタンを押してください。元の形式のまま保存します。画像として読み取れない形式ではプレビューは表示されません。",
                        "Choose a wallpaper, then tap the button below. Saved in the original format. Formats that cannot be read as an image have no preview.",
                        "选择壁纸后请点按下方按钮。以原格式保存。无法作为图像读取的格式没有预览。",
                        "Elige un fondo y toca el botón de abajo. Se guarda en el formato original. Los formatos que no se puedan leer como imagen no tienen vista previa."))
            }
            // No restore section here: exporting changes
            // nothing, so there is never a backup to restore
            // and a permanently disabled button would only
            // confuse. The result still shows in the bar below.
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            CandidateActionBar(
                visible: selected != nil,
                busy: runner.busy, message: runner.message,
                hint: CL("壁紙を選んでください。",
                         "Choose a wallpaper.",
                         "请选择壁纸。",
                         "Elige un fondo."),
                primaryTitle: CL("選んだ壁紙を保存する",
                                 "Save the Selected Wallpaper",
                                 "保存所选壁纸",
                                 "Guardar el fondo elegido"),
                primarySymbol: "photo.on.rectangle.angled",
                primaryDisabled: selected == nil,
                primaryConfirm: false,
                onPrimary: export)
        }
        .onAppear(perform: load)
        .onChange(of: selected) { _ in loadPreview() }
        .onChange(of: runner.busy) { if !$0 { reloadExport() } }
    }

    private func load() {
        let store = self.store
        Task.detached(priority: .userInitiated) {
            var found: [String] = []
            for root in ["/private/var/mobile/Library/SpringBoard",
                         "/private/var/mobile/Library/Wallpaper",
                         "/private/var/mobile/Library/PosterBoard",
                         "/private/var/mobile/Containers/Data/Application"] {
                let files = (try? CandidateFiles.scan(
                    store: store, root: root,
                    maxDepth: root.contains("Containers") ? 10 : 5,
                    limit: 8000)) ?? []
                found += files.filter { path in
                    let name = (path as NSString).lastPathComponent
                    let lower = path.lowercased()
                    return name == "Original.heic"
                        || name == "portrait-layer_background.HEIC"
                        || (lower.contains("poster")
                            && (lower.hasSuffix(".png")
                                || lower.hasSuffix(".jpg")
                                || lower.hasSuffix(".jpeg")
                                || lower.hasSuffix(".heic")))
                }
            }
            let result = Array(Set(found)).sorted()
            await MainActor.run { targets = result; loading = false }
        }
    }

    private func loadPreview() {
        preview = nil
        guard let path = selected else { return }
        let store = self.store
        Task.detached(priority: .userInitiated) {
            let data = try? CandidateFiles.read(store: store, path: path)
            let image = data.flatMap { UIImage(data: $0) }
            await MainActor.run {
                if selected == path { preview = image }
            }
        }
    }

    private func reloadExport() {
        guard let path = selected else { return }
        let url = Store.supportDirectory
            .appendingPathComponent("CandidateExports", isDirectory: true)
            .appendingPathComponent((path as NSString).lastPathComponent)
        if FileManager.default.fileExists(atPath: url.path) {
            exportURL = url
        }
    }

    private func export() {
        guard let path = selected else { return }
        runner.run(store: store, feature: .installedWallpaper, success: CL(
            "壁紙を保存しました。共有ボタンから送れます。",
            "Wallpaper saved. Send it with the share button.",
            "已保存壁纸。可通过分享按钮发送。",
            "Fondo guardado. Envíalo con el botón de compartir.")) { store in
            guard let data = try CandidateFiles.read(
                store: store, path: path) else {
                throw CandidateImage.notFound()
            }
            let directory = Store.supportDirectory
                .appendingPathComponent("CandidateExports",
                                        isDirectory: true)
            try FileManager.default.createDirectory(
                at: directory, withIntermediateDirectories: true)
            let url = directory.appendingPathComponent(
                (path as NSString).lastPathComponent)
            try data.write(to: url, options: .atomic)
            return nil
        }
    }
}

// MARK: - 10. App launch images and sounds

struct AppArtworkCandidateView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = CandidateRunner()
    @State private var selectedApp: AppEntry?
    @State private var targets: [String] = []
    @State private var selected: String?
    @State private var photoData: Data?
    @State private var loading = false
    @State private var importingSound = false

    private var locked: Bool { !store.dangerousEditingEnabled }

    private var selectedIsSound: Bool {
        guard let selected else { return false }
        let lower = selected.lowercased()
        return lower.hasSuffix(".caf") || lower.hasSuffix(".wav")
            || lower.hasSuffix(".mp3") || lower.hasSuffix(".m4a")
            || lower.hasSuffix(".aiff")
    }

    var body: some View {
        List {
            CandidateHeaderSection(feature: .appArtwork, what: CL(
                "選んだアプリの起動画面の画像と効果音ファイルを探し、画像は写真に、効果音は選んだ音声ファイルに差し替えられます。対象のアプリは閉じてから実行してください。",
                "Find the selected app's launch image and sound files, replace the image with a photo and the sound with a chosen audio file. Close the target app before running this.",
                "查找所选应用的启动图与音效文件，可将图像换成照片、将音效换成所选音频文件。执行前请关闭目标应用。",
                "Busca la imagen de inicio y los sonidos de la app elegida, sustituye la imagen por una foto y el sonido por un audio elegido. Cierra la app antes de ejecutarlo."))
            MoreAppPicker(selected: $selectedApp)
            Section {
                Button { loadTargets() } label: {
                    Label(CL("起動画面と効果音を探す",
                             "Find Launch Images and Sounds",
                             "查找启动图与音效",
                             "Buscar imágenes de inicio y sonidos"),
                          systemImage: "magnifyingglass")
                }
                .disabled(selectedApp == nil || loading || runner.busy)
            }
            CandidateTargetSection(
                title: CL("起動画面・効果音", "Launch Images and Sounds",
                          "启动图与音效", "Imágenes de inicio y sonidos"),
                targets: targets, selected: $selected, loading: loading,
                emptyText: CL("まだ探していません。アプリを選んで「起動画面と効果音を探す」を押してください。",
                              "Not searched yet. Choose an app and tap “Find Launch Images and Sounds”.",
                              "尚未查找。请选择应用并点按“查找启动图与音效”。",
                              "Aún no se ha buscado. Elige una app y toca «Buscar imágenes de inicio y sonidos»."))
            Section {
                CandidatePhotoRow(photoData: $photoData,
                                  disabled: locked || runner.busy)
            } header: {
                Text(CL("差し替え", "Replacement", "替换", "Sustitución"))
            } footer: {
                Text(CL("対象を選んだら、下のボタンを押してください。起動画面を選んだときは写真に、効果音を選んだときは音声ファイルに差し替えます。画像として読み取れない起動画面は変更しません。効果音は元の形式と違う音声では鳴らない場合があります。",
                        "Choose a target, then tap the button below. A launch image is replaced with the photo; a sound is replaced with an audio file. Launch images that cannot be read as an image are not changed. A sound in a different format from the original may not play.",
                        "选择对象后请点按下方按钮。选择启动图时换成照片，选择音效时换成音频文件。无法作为图像读取的启动图不会更改。与原格式不同的音效可能无法播放。",
                        "Elige un destino y toca el botón de abajo. Una imagen de inicio se sustituye por la foto; un sonido, por un audio. Las imágenes que no se puedan leer no se cambian. Un sonido en otro formato puede no reproducirse."))
            }
            CandidateRestoreSection(runner: runner, feature: .appArtwork)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            CandidateActionBar(
                visible: selected != nil || photoData != nil,
                busy: runner.busy, message: runner.message,
                hint: locked
                    ? CL("危険な項目を有効化するまで差し替えできません。",
                         "Replacement is unavailable until dangerous items are enabled.",
                         "启用危险项目前无法替换。",
                         "No se puede sustituir hasta activar los elementos peligrosos.")
                    : selectedIsSound
                    ? CL("効果音を選んだら、下のボタンを押して音声ファイルを選んでください。",
                         "With a sound selected, tap the button below and choose an audio file.",
                         "选择音效后，请点按下方按钮并选择音频文件。",
                         "Con un sonido elegido, toca el botón de abajo y elige un audio.")
                    : CL("起動画面と写真の両方を選んでください。",
                         "Choose both a launch image and a photo.",
                         "请选择启动图和照片。",
                         "Elige una imagen de inicio y una foto."),
                primaryTitle: selectedIsSound
                    ? CL("選んだ効果音を音声ファイルに差し替える",
                         "Replace Sound with Audio File",
                         "将所选音效换成音频文件",
                         "Sustituir el sonido por un audio")
                    : CL("選んだ起動画面を写真に差し替える",
                         "Replace Launch Image with Photo",
                         "将所选启动图换成照片",
                         "Sustituir la imagen de inicio por la foto"),
                primarySymbol: selectedIsSound
                    ? "speaker.wave.2.fill" : "play.rectangle.fill",
                primaryDisabled: locked || selected == nil
                    || (!selectedIsSound && photoData == nil),
                primaryConfirm: !selectedIsSound,
                onPrimary: {
                    if selectedIsSound {
                        importingSound = true
                    } else {
                        applyImage()
                    }
                })
        }
        .onChange(of: selectedApp?.identifier) { _ in
            // Targets belong to the previously chosen app;
            // keeping them would let a replacement land in
            // that app while another app is shown as chosen.
            targets = []
            selected = nil
        }
        .fileImporter(isPresented: $importingSound,
                      allowedContentTypes: [.audio]) { result in
            guard case .success(let url) = result else { return }
            applySound(url)
        }
    }

    private func loadTargets() {
        guard let app = selectedApp else { return }
        loading = true
        targets = []
        selected = nil
        let store = self.store
        Task.detached(priority: .userInitiated) {
            var roots = [
                "/private/var/mobile/Library/SplashBoard/Snapshots/"
                    + app.identifier,
            ]
            if let container = GXCustomizationAccess.launchContainer(
                for: app.identifier) {
                roots.append(container + "/Library")
            }
            var found: [String] = []
            for root in roots {
                let files = (try? CandidateFiles.scan(
                    store: store, root: root, maxDepth: 4)) ?? []
                found += files.filter { path in
                    let lower = path.lowercased()
                    return lower.hasSuffix(".png")
                        || lower.hasSuffix(".jpg")
                        || lower.hasSuffix(".caf")
                        || lower.hasSuffix(".wav")
                        || lower.hasSuffix(".mp3")
                        || lower.hasSuffix(".m4a")
                        || lower.hasSuffix(".aiff")
                }
            }
            let result = Array(Set(found)).sorted()
            await MainActor.run {
                guard selectedApp?.identifier == app.identifier
                else { return }
                targets = result; loading = false
            }
        }
    }

    private func applyImage() {
        guard let path = selected, let photo = photoData else { return }
        runner.run(store: store, feature: .appArtwork, success: CL(
            "起動画面を差し替えました。アプリを開き直してください。",
            "Launch image replaced. Reopen the app.",
            "已替换启动图。请重新打开应用。",
            "Imagen de inicio sustituida. Vuelve a abrir la app.")) { store in
            guard let original = try CandidateFiles.read(
                store: store, path: path),
                  UIImage(data: original) != nil,
                  let png = CandidateImage.png(photo: photo,
                                               matching: original)
            else { throw CandidateImage.notReadable() }
            try CandidateFiles.write(store: store, feature: .appArtwork,
                                     path: path, data: png)
            return nil
        }
    }

    private func applySound(_ url: URL) {
        guard let path = selected else { return }
        runner.run(store: store, feature: .appArtwork, success: CL(
            "効果音を差し替えました。アプリを開き直してください。",
            "Sound replaced. Reopen the app.",
            "已替换音效。请重新打开应用。",
            "Sonido sustituido. Vuelve a abrir la app.")) { store in
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            let data = try Data(contentsOf: url)
            guard !data.isEmpty else { throw CandidateImage.notFound() }
            try CandidateFiles.write(store: store, feature: .appArtwork,
                                     path: path, data: data)
            return nil
        }
    }
}

// MARK: - 11. Configuration profiles and OTA updates

struct ProfileSwitchesCandidateView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = CandidateRunner()
    @State private var otaBlocked = false
    @State private var appliedOtaBlocked = false
    @State private var profiles: [String] = []
    @State private var loading = true
    @State private var awaitingApply = false
    @State private var reloading = false

    private var locked: Bool { !store.dangerousEditingEnabled }
    private static let managedDirectory =
        "/private/var/mobile/Managed Preferences/mobile"
    private static let mobileAssetPath =
        managedDirectory + "/com.apple.MobileAsset.plist"
    private static let payload: [String: Any] = [
        "MobileAssetAssetAudience": "0e718292-408a-463d-bcc5-8ffc4bdeaabf",
        "MobileAssetServerURL-com.apple.MobileAsset.MobileSoftwareUpdate.UpdateBrain":
            "https://mesu.apple.com/assets/tvOS17DeveloperSeed",
        "MobileAssetServerURL-com.apple.MobileAsset.RecoveryOSUpdate":
            "https://mesu.apple.com/assets/tvOS17DeveloperSeed",
        "MobileAssetServerURL-com.apple.MobileAsset.RecoveryOSUpdateBrain":
            "https://mesu.apple.com/assets/tvOS17DeveloperSeed",
        "MobileAssetServerURL-com.apple.MobileAsset.SoftwareUpdate":
            "https://mesu.apple.com/assets/tvOS17DeveloperSeed",
        "MobileAssetSUAllowOSVersionChange": NSNumber(value: false),
        "MobileAssetSUAllowSameVersionFullReplacement": NSNumber(value: false),
    ]

    var body: some View {
        List {
            CandidateHeaderSection(feature: .profileSwitches, what: CL(
                "管理設定の中の項目を確認し、ソフトウェアアップデートの取得先を変えてOTAアップデートを止められます。止めた後は、元の状態に戻すまで新しいiOSを受け取れない場合があります。",
                "Review managed preference items and stop OTA updates by changing where software updates are fetched from. Until restored, new iOS versions may not be received.",
                "可查看管理设置项目，并通过更改软件更新获取来源来停止 OTA 更新。恢复之前可能无法收到新版 iOS。",
                "Revisa los elementos gestionados y detén las actualizaciones OTA cambiando su origen. Hasta restaurarlo, puede que no lleguen nuevas versiones de iOS."))
            Section {
                if loading {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("項目を読み込んでいます…", "Loading items…",
                                "正在读取项目…", "Cargando elementos…"))
                            .foregroundStyle(.secondary)
                    }
                }
                CandidateToggleRow(
                    title: CL("OTAアップデートを止める",
                               "Stop OTA Updates",
                               "停止 OTA 更新",
                               "Detener actualizaciones OTA"),
                    detail: CL("ソフトウェアアップデートの取得先を変更します",
                               "Changes where software updates are fetched from",
                               "更改软件更新的获取来源",
                               "Cambia el origen de las actualizaciones"),
                    symbol: "arrow.down.circle.fill", color: .red,
                    caution: true,
                    disabled: locked || loading || reloading
                        || runner.busy,
                    isOn: Binding(get: { otaBlocked },
                                  set: { setOTA($0) }))
            } header: {
                Text(CL("OTAアップデート", "OTA Updates",
                        "OTA 更新", "Actualizaciones OTA"))
            } footer: {
                Text(CL("トグルを選んで、下の「適用する」を押してください。反映には再起動が必要な場合があります。戻すときはこのスイッチをオフにして適用するか、この画面の「変更前の状態に戻す」を使ってください。",
                        "Choose the switch, then tap Apply below. A restart may be needed. To undo, turn this switch off and apply, or use “Restore the Previous State” on this screen.",
                        "请选择开关，然后点按下方“应用”。可能需要重启。恢复时请关闭此开关并应用，或使用此画面的“恢复更改前的状态”。",
                        "Elige el interruptor y toca Aplicar abajo. Puede hacer falta reiniciar. Para deshacerlo, desactívalo y aplica, o usa «Restaurar el estado anterior» en esta pantalla."))
            }
            Section {
                if profiles.isEmpty {
                    Text(CL("管理設定の項目は見つかりませんでした。",
                            "No managed preference items were found.",
                            "未找到管理设置项目。",
                            "No se encontraron elementos gestionados."))
                        .foregroundStyle(.secondary)
                }
                ForEach(profiles, id: \.self) { path in
                    RowLabel(title: (path as NSString).lastPathComponent,
                             detail: path,
                             symbol: "doc.badge.gearshape.fill",
                             color: .red)
                }
            } header: {
                Text(CL("管理設定の項目", "Managed Preference Items",
                        "管理设置项目", "Elementos gestionados"))
            }
            CandidateRestoreSection(runner: runner,
                                    feature: .profileSwitches)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                CandidateBarMessage(message: runner.message)
                ToggleApplyBar(
                    changeCount: otaBlocked == appliedOtaBlocked ? 0 : 1,
                    busy: runner.busy,
                    onClear: { otaBlocked = appliedOtaBlocked },
                    onApply: applyOTA)
            }
        }
        .onAppear { if loading || otaBlocked == appliedOtaBlocked { load() } }
        .onChange(of: runner.busy) { if !$0 { finished() } }
    }

    private func finished() {
        if awaitingApply && runner.lastSucceeded {
            appliedOtaBlocked = otaBlocked
            // The managed-items list may have gained or lost
            // the MobileAsset file; refresh only that list,
            // not the switch state.
            loadProfilesOnly()
        } else if !awaitingApply {
            load()
        }
        // A failed Apply keeps the staged selection on screen
        // instead of reloading from disk and silently turning
        // every switch back off; the error is shown in the bar
        // and Apply can simply be tapped again.
        awaitingApply = false
    }

    private func loadProfilesOnly() {
        let store = self.store
        Task.detached(priority: .userInitiated) {
            let files = (try? CandidateFiles.scan(
                store: store, root: Self.managedDirectory,
                maxDepth: 2)) ?? []
            await MainActor.run {
                profiles = Array(files.filter {
                    $0.lowercased().hasSuffix(".plist")
                }.sorted().prefix(40))
            }
        }
    }

    private func load() {
        reloading = true
        let store = self.store
        Task.detached(priority: .userInitiated) {
            let dict = (try? CandidateFiles.readPlist(
                store: store, path: Self.mobileAssetPath)) ?? [:]
            let blocked = Self.payload.allSatisfy { key, value in
                if let text = value as? String {
                    return dict[key] as? String == text
                }
                if let number = value as? NSNumber {
                    return (dict[key] as? NSNumber)?.boolValue
                        == number.boolValue
                }
                return false
            }
            let files = (try? CandidateFiles.scan(
                store: store, root: Self.managedDirectory,
                maxDepth: 2)) ?? []
            await MainActor.run {
                otaBlocked = blocked; appliedOtaBlocked = blocked
                profiles = Array(files.filter {
                    $0.lowercased().hasSuffix(".plist")
                }.sorted().prefix(40))
                loading = false; reloading = false
            }
        }
    }

    private func setOTA(_ block: Bool) {
        guard !runner.busy, !loading, !reloading else { return }
        otaBlocked = block
    }

    private func applyOTA() {
        let block = otaBlocked
        guard block != appliedOtaBlocked else { return }
        awaitingApply = true
        runner.run(store: store, feature: .profileSwitches, success: block ? CL(
            "OTAアップデートを止める設定にしました。再起動すると反映される場合があります。",
            "OTA updates are set to be stopped. A restart may apply it.",
            "已设置停止 OTA 更新。重启后可能生效。",
            "Las actualizaciones OTA quedarán detenidas. Reiniciar puede aplicarlo.") : CL(
            "OTAアップデートの停止を解除しました。再起動すると反映される場合があります。",
            "OTA update blocking was removed. A restart may apply it.",
            "已解除 OTA 更新停止。重启后可能生效。",
            "Se quitó el bloqueo de OTA. Reiniciar puede aplicarlo.")) { store in
            try CandidateFiles.writePlistEdits(
                store: store, feature: .profileSwitches,
                paths: [Self.mobileAssetPath]) { _, dict in
                for (key, value) in Self.payload {
                    if block {
                        dict[key] = value
                    } else {
                        dict.removeValue(forKey: key)
                    }
                }
                return true
            }
            // This screen previously had no read-back check
            // at all; verify like the other toggle screens.
            try CandidateFiles.verifyOrRollback(
                store: store, feature: .profileSwitches) {
                let check = try CandidateFiles.readPlist(
                    store: store, path: Self.mobileAssetPath)
                return Self.payload.allSatisfy { key, value in
                    if !block { return check[key] == nil }
                    if let text = value as? String {
                        return check[key] as? String == text
                    }
                    if let number = value as? NSNumber {
                        return (check[key] as? NSNumber)?.boolValue
                            == number.boolValue
                    }
                    return false
                }
            }
            return nil
        }
    }
}

// MARK: - 12. Shortcuts and hidden system apps

struct ShortcutsCandidateView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = CandidateRunner()
    @State private var selected: AppEntry?
    @State private var bannerClips: [String] = []
    @State private var loading = true
    @State private var loadFailed = false
    @State private var confirmRemove = false

    private static let webClips =
        "/private/var/mobile/Library/WebClips"

    var body: some View {
        List {
            CandidateHeaderSection(feature: .shortcuts, what: CL(
                "ホーム画面に追加したショートカットの実行時バナーを消したり、通常は表示されないシステムアプリを選んで開いたりできます。",
                "Remove the run banner from shortcuts added to the Home Screen, and choose and open system apps that are not normally shown.",
                "可移除已添加到主屏幕的快捷指令的运行横幅，并选择打开通常不显示的系统应用。",
                "Quita el banner de ejecución de atajos añadidos a la pantalla de inicio y abre apps del sistema que no se muestran normalmente."))
            Section {
                if loading {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("対象を探しています…", "Searching…",
                                "正在查找…", "Buscando…"))
                            .foregroundStyle(.secondary)
                    }
                } else if loadFailed && bannerClips.isEmpty {
                    Text(CL("対象を確認できませんでした。権限の取得に失敗した可能性があります。",
                            "The targets could not be checked. Access may have been refused.",
                            "无法确认对象。可能未能取得权限。",
                            "No se pudieron comprobar los destinos. Puede que se denegara el acceso."))
                        .foregroundStyle(.orange)
                    Button {
                        load()
                    } label: {
                        Label(CL("もう一度探す", "Search Again",
                                 "重新查找", "Buscar de nuevo"),
                              systemImage: "arrow.clockwise")
                    }
                    .disabled(runner.busy)
                } else if bannerClips.isEmpty {
                    Text(CL("バナーの対象になるショートカットは見つかりませんでした。",
                            "No shortcuts with a banner were found.",
                            "未找到带横幅的快捷指令。",
                            "No se encontraron atajos con banner."))
                        .foregroundStyle(.secondary)
                } else {
                    Text(CL("\(bannerClips.count) 件の対象が見つかりました。",
                            "\(bannerClips.count) targets found.",
                            "找到 \(bannerClips.count) 个对象。",
                            "Se encontraron \(bannerClips.count) destinos."))
                        .foregroundStyle(.secondary)
                }
                if loadFailed && !bannerClips.isEmpty {
                    Text(CL("一部の対象を確認できませんでした。見つかった分だけが対象です。",
                            "Some targets could not be checked. Only the ones found are included.",
                            "部分对象无法确认。仅包括已找到的对象。",
                            "Algunos destinos no se pudieron comprobar. Solo se incluyen los encontrados."))
                        .font(.footnote)
                        .foregroundStyle(.orange)
                }
                Button {
                    confirmRemove = true
                } label: {
                    Label(CL("ショートカットのバナーを消す",
                             "Remove Shortcut Banners",
                             "移除快捷指令横幅",
                             "Quitar banners de atajos"),
                          systemImage: "bolt.square.fill")
                }
                .disabled(loading || bannerClips.isEmpty || runner.busy)
                if runner.busy {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("実行しています…", "Working…",
                                "正在执行…", "Trabajando…"))
                            .foregroundStyle(.secondary)
                    }
                } else if let message = runner.message {
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } header: {
                Text(CL("通知バナー", "Notification Banner",
                        "通知横幅", "Banner de notificación"))
            } footer: {
                Text(CL("対象はホーム画面に追加したショートカットだけです。自動化の通知すべてが消えるわけではありません。",
                        "Only shortcuts added to the Home Screen are affected. Not every automation notification disappears.",
                        "仅影响已添加到主屏幕的快捷指令。并非所有自动化通知都会消失。",
                        "Solo afecta a atajos añadidos a la pantalla de inicio. No desaparecen todas las notificaciones de automatización."))
            }
            CandidateRestoreSection(runner: runner, feature: .shortcuts)
            MoreAppPicker(selected: $selected, opensOnSelect: true)
        }
        .listStyle(.insetGrouped)
        .onAppear(perform: load)
        .onChange(of: runner.busy) { if !$0 { load() } }
        .confirmationDialog(
            CL("ショートカットのバナーを消しますか？",
               "Remove Shortcut Banners?",
               "要移除快捷指令横幅吗？",
               "¿Quitar los banners de atajos?"),
            isPresented: $confirmRemove,
            titleVisibility: .visible) {
            Button(CL("\(bannerClips.count) 件のバナーを消す",
                      "Remove \(bannerClips.count) Banners",
                      "移除 \(bannerClips.count) 个横幅",
                      "Quitar \(bannerClips.count) banners"),
                   role: .destructive) {
                removeBanners()
            }
            Button(L("キャンセル"), role: .cancel) {}
        } message: {
            Text(CL("ホーム画面に追加したショートカットの実行時バナーを消します。あとから下の「変更前の状態に戻す」で戻せます。",
                    "This removes the run banner from shortcuts added to the Home Screen. You can undo it later with “Restore the Previous State” below.",
                    "将移除已添加到主屏幕的快捷指令的运行横幅。之后可用下方的“恢复更改前的状态”还原。",
                    "Quita el banner de ejecución de los atajos añadidos a la pantalla de inicio. Puedes deshacerlo con «Restaurar el estado anterior» abajo."))
        }
    }

    private func load() {
        loading = true
        let store = self.store
        Task.detached(priority: .userInitiated) {
            var failed = false
            var found: [String] = []
            do {
                let files = try CandidateFiles.scan(
                    store: store, root: Self.webClips, maxDepth: 2)
                for path in files where path.hasSuffix("/Info.plist") {
                    do {
                        let dict = try CandidateFiles.readPlist(
                            store: store, path: path)
                        if dict["ShortcutIdentifier"] != nil {
                            found.append(path)
                        }
                    } catch {
                        failed = true
                    }
                }
            } catch {
                failed = true
            }
            let result = found.sorted()
            let didFail = failed
            await MainActor.run {
                bannerClips = result
                loadFailed = didFail
                loading = false
            }
        }
    }

    private func removeBanners() {
        let targets = bannerClips
        runner.run(store: store, feature: .shortcuts, success: CL(
            "ショートカットのバナーを消しました。リスプリングすると反映される場合があります。",
            "Shortcut banners removed. A respring may apply it.",
            "已移除快捷指令横幅。注销后可能生效。",
            "Banners de atajos eliminados. Un respring puede aplicarlo.")) { store in
            var files: [(String, Data?)] = []
            for path in targets {
                // Re-check each target right before writing:
                // a clip deleted or already cleaned since the
                // list was built is skipped, never recreated
                // as an empty plist, and only clips whose
                // banner key is actually removed are counted.
                // An unreadable target aborts the whole change.
                var dict = try CandidateFiles.readPlist(
                    store: store, path: path)
                guard dict.removeValue(
                    forKey: "ShortcutIdentifier") != nil
                else { continue }
                files.append((path, try CandidatePlist.data(dict)))
            }
            guard !files.isEmpty else { throw CandidateImage.notFound() }
            try CandidateFiles.writeMany(store: store,
                                         feature: .shortcuts,
                                         files: files)
            return CL("\(files.count) 件のバナーを消しました。リスプリングすると反映される場合があります。",
                      "Removed \(files.count) banners. A respring may apply it.",
                      "已移除 \(files.count) 个横幅。注销后可能生效。",
                      "Se quitaron \(files.count) banners. Un respring puede aplicarlo.")
        }
    }
}

// MARK: - 13. Liquid Glass settings

/// Every Liquid Glass switch in one screen: fine-tuning the
/// look (rim highlights, disabling it everywhere), applying it
/// to other apps, and the Metal performance overlay. All of
/// them are keys in the same global preferences file, written
/// together under one pre-change backup. Dangerous, because
/// disabling Liquid Glass everywhere and forcing it into other
/// apps can break layouts; restoring stays available while
/// locked. The feature case keeps its original name so backups
/// made by the previous screen remain restorable here.
struct LiquidGlassCandidateView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = CandidateRunner()
    @State private var states: [String: Bool] = [:]
    @State private var appliedStates: [String: Bool] = [:]
    @State private var loading = true
    @State private var loadGeneration = 0
    @State private var awaitingApply = false
    @State private var reloading = false

    private var locked: Bool { !store.dangerousEditingEnabled }
    private var changeCount: Int {
        items.filter { (states[$0.key] ?? false) != (appliedStates[$0.key] ?? false) }.count
    }

    private static let path =
        "/private/var/mobile/Library/Preferences/.GlobalPreferences.plist"

    private struct Item: Identifiable {
        let key: String
        let title: String
        let detail: String
        let symbol: String
        var id: String { key }
    }

    private var appearanceItems: [Item] {
        [
            Item(key: "SBDisableSpecularEverywhere",
                 title: CL("縁の反射を消す", "Remove Rim Highlights",
                           "去除边缘反光", "Quitar reflejos del borde"),
                 detail: CL("Dockやフォルダなどの明るい縁を弱めます。効かないという報告もあります。",
                            "Weakens bright rims on the Dock, folders and more. There are also reports that it does not work.",
                            "减弱程序坞、文件夹等的明亮边缘。也有报告称其无效。",
                            "Debilita los bordes brillantes del Dock y las carpetas. También hay informes de que no surte efecto."),
                 symbol: "drop.fill"),
            Item(key: "com.apple.SwiftUI.DisableSolarium",
                 title: CL("Liquid Glassを全体で無効化",
                           "Disable Liquid Glass Everywhere",
                           "全局禁用 Liquid Glass",
                           "Desactivar Liquid Glass en todo"),
                 detail: CL("対応する画面でガラスの見た目を止めます。表示が崩れる場合があります。",
                            "Stops the glass look where supported. Layout may break in places.",
                            "在受支持的画面停止玻璃外观。部分布局可能异常。",
                            "Detiene el aspecto de cristal donde se admite. Puede romper diseños."),
                 symbol: "drop.fill"),
        ]
    }

    private var otherAppItems: [Item] {
        [
            Item(key: "com.apple.SwiftUI.IgnoreSolariumLinkedOnCheck",
                 title: CL("古いアプリにもLiquid Glassを適用",
                           "Apply Liquid Glass to Older Apps",
                           "让旧版应用也使用 Liquid Glass",
                           "Aplicar Liquid Glass a apps antiguas"),
                 detail: CL("古い作りのアプリでもガラスの見た目を使わせます",
                            "Makes even older apps use the glass look",
                            "让旧版应用也使用玻璃外观",
                            "Hace que incluso apps antiguas usen el cristal"),
                 symbol: "drop.fill"),
            Item(key: "com.apple.SwiftUI.IgnoreSolariumOptOut",
                 title: CL("開発者の無効化設定を上書きする",
                           "Override Developer Opt-Out",
                           "覆盖开发者的停用设置",
                           "Anular la desactivación del desarrollador"),
                 detail: CL("Liquid Glassを止めているアプリにも適用します",
                            "Applies Liquid Glass even where developers opted out",
                            "即使开发者停用也应用 Liquid Glass",
                            "Aplica Liquid Glass aunque el desarrollador lo desactivara"),
                 symbol: "drop.fill"),
            Item(key: "com.apple.SwiftUI.IgnoreSolariumHardwareCheck",
                 title: CL("機種の確認を無視する",
                           "Ignore the Hardware Check",
                           "忽略机型检查",
                           "Ignorar la comprobación de hardware"),
                 detail: CL("機種によるLiquid Glassの制限を外します",
                            "Removes hardware gating for Liquid Glass",
                            "取消机型对 Liquid Glass 的限制",
                            "Quita la limitación de hardware de Liquid Glass"),
                 symbol: "drop.fill"),
        ]
    }

    private var performanceItems: [Item] {
        [
            Item(key: "MetalForceHudEnabled",
                 title: CL("Metalの性能表示", "Metal Performance Overlay",
                           "Metal 性能显示",
                           "Superposición de rendimiento Metal"),
                 detail: CL("対応するアプリでフレームレートなどを表示します。通常のアプリでは表示されない場合があります。",
                            "Shows frame rate and more in supported apps. Regular apps may not show it.",
                            "在受支持的应用中显示帧率等。普通应用可能不显示。",
                            "Muestra la velocidad de fotogramas en apps compatibles. Las apps normales pueden no mostrarlo."),
                 symbol: "gauge.with.dots.needle.33percent"),
        ]
    }

    private var items: [Item] {
        appearanceItems + otherAppItems + performanceItems
    }

    /// The six adjustment keys, for the beta automatic
    /// tests to judge without applying anything.
    var itemKeys: [String] { items.map(\.key) }

    var body: some View {
        List {
            CandidateHeaderSection(feature: .liquidGlassApps, what: CL(
                "Liquid Glassの見た目を細かく調整し、他社アプリ内部の実験設定も全体設定で有効化できます。全体で無効化するなど、表示が崩れる項目があります。アプリの更新で効かなくなる場合もあります。",
                "Fine-tune the Liquid Glass look and enable the experimental settings inside other apps through the global preferences. Some items, such as disabling it everywhere, can break layouts. App updates may also stop these settings from working.",
                "可细致调整 Liquid Glass 的外观，也可通过全局设置启用其他应用内的实验设置。全局禁用等项目可能导致显示异常。应用更新后也可能失效。",
                "Ajusta en detalle el aspecto de Liquid Glass y activa los ajustes experimentales de otras apps mediante las preferencias globales. Algunos elementos, como desactivarlo en todo, pueden romper los diseños. Las actualizaciones de las apps también pueden hacer que dejen de funcionar."))
            Section {
                if loading {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("設定を読み込んでいます…", "Loading settings…",
                                "正在读取设置…", "Cargando ajustes…"))
                            .foregroundStyle(.secondary)
                    }
                }
                ForEach(appearanceItems) { item in row(item) }
            } header: {
                Text(CL("見た目の調整", "Appearance Tuning",
                        "外观调整", "Ajuste de apariencia"))
            }
            Section {
                ForEach(otherAppItems) { item in row(item) }
            } header: {
                Text(CL("他社アプリへの適用", "Applying to Other Apps",
                        "应用于其他应用", "Aplicación a otras apps"))
            }
            Section {
                ForEach(performanceItems) { item in row(item) }
            } header: {
                Text(CL("性能表示", "Performance", "性能", "Rendimiento"))
            } footer: {
                Text(CL("トグルを選んで、下の「適用する」を押してください。反映にはリスプリングや対象のアプリの開き直しが必要な場合があります。効かない場合や表示が崩れた場合は、オフに戻して適用するか、下の「変更前の状態に戻す」を使ってください。",
                        "Choose switches, then tap Apply below. A respring or reopening the target app may be needed. If it does not work or the layout breaks, turn the switch off and apply again, or use “Restore the Previous State” below.",
                        "请选择开关，然后点按下方“应用”。可能需要注销或重新打开目标应用才能生效。若无效或显示异常，请关闭开关并再次应用，或使用下方的“恢复更改前的状态”。",
                        "Elige interruptores y toca Aplicar abajo. Puede hacer falta un respring o reabrir la app de destino. Si no surte efecto o el diseño se rompe, desactiva el interruptor y aplica de nuevo, o usa «Restaurar el estado anterior» abajo."))
            }
            CandidateRestoreSection(runner: runner,
                                    feature: .liquidGlassApps)
        }
        .listStyle(.insetGrouped)
        // Same icon-only respring button as beside Clear All on
        // the presets screen, top-right. This is a pushed
        // screen, so the tab-root settings button is absent and
        // nothing else sits in the trailing toolbar.
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                RespringToolbarButton()
            }
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                CandidateBarMessage(message: runner.message)
                ToggleApplyBar(changeCount: locked ? 0 : changeCount,
                               busy: runner.busy,
                               onClear: { states = appliedStates },
                               onApply: apply)
            }
        }
        .onAppear { if loading || changeCount == 0 { load() } }
        .onChange(of: runner.busy) { if !$0 { finished() } }
    }

    private func row(_ item: Item) -> some View {
        CandidateToggleRow(
            title: item.title, detail: item.detail,
            symbol: item.symbol, color: .blue, caution: true,
            disabled: locked || loading || reloading || runner.busy,
            isOn: Binding(
                get: { states[item.key] ?? false },
                set: { set(item, on: $0) }))
    }

    private func finished() {
        if awaitingApply && runner.lastSucceeded {
            appliedStates = states
        } else if !awaitingApply {
            load()
        }
        // A failed Apply keeps the staged selection on screen
        // instead of reloading from disk and silently turning
        // every switch back off; the error is shown in the bar
        // and Apply can simply be tapped again.
        awaitingApply = false
    }

    /// Only the first load shows the loading row and disables
    /// the switches. Reloading after a change must not flash
    /// them disabled (which looks like a white, stateless pill)
    /// or shift the rows while a switch is animating.
    private func load() {
        reloading = true
        loadGeneration += 1
        let generation = loadGeneration
        let store = self.store
        let keys = items.map(\.key)
        Task.detached(priority: .userInitiated) {
            let dict = (try? CandidateFiles.readPlist(
                store: store, path: Self.path)) ?? [:]
            var result: [String: Bool] = [:]
            for key in keys {
                result[key] = (dict[key] as? NSNumber)?.boolValue ?? false
            }
            await MainActor.run {
                guard generation == loadGeneration else { return }
                states = result; appliedStates = result
                loading = false; reloading = false
            }
        }
    }

    /// Switches only stage a selection; nothing is written
    /// until Apply in the bar below is tapped.
    private func set(_ item: Item, on: Bool) {
        guard !locked, !runner.busy, !loading, !reloading else { return }
        states[item.key] = on
    }

    private func apply() {
        guard !locked else { return }
        let changed = items.filter {
            (states[$0.key] ?? false) != (appliedStates[$0.key] ?? false)
        }
        guard !changed.isEmpty else { return }
        let selection = states
        awaitingApply = true
        runner.run(store: store, feature: .liquidGlassApps, success: CL(
            "設定を変更しました。反映にはリスプリングや対象のアプリの開き直しが必要な場合があります。",
            "Settings changed. A respring or reopening the target app may be needed for it to take effect.",
            "已更改设置。可能需要注销或重新打开目标应用才能生效。",
            "Ajustes cambiados. Puede hacer falta un respring o reabrir la app de destino para que surtan efecto.")) { store in
            try CandidateFiles.writePlistEdits(
                store: store, feature: .liquidGlassApps,
                paths: [Self.path]) { _, dict in
                for item in changed {
                    if selection[item.key] ?? false {
                        dict[item.key] = NSNumber(value: true)
                    } else {
                        dict.removeValue(forKey: item.key)
                    }
                }
                return true
            }
            try CandidateFiles.verifyOrRollback(
                store: store, feature: .liquidGlassApps) {
                let check = try CandidateFiles.readPlist(
                    store: store, path: Self.path)
                return changed.allSatisfy { item in
                    ((check[item.key] as? NSNumber)?.boolValue ?? false)
                        == (selection[item.key] ?? false)
                }
            }
            return nil
        }
    }
}
