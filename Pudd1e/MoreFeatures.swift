// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — additional tools: app data, file editing, sharing,
// diagnostics and Shortcuts. Every write outside this app's own
// container first keeps a verified backup of the previous state
// inside the container and can be restored from the same screen.
// Dangerous items stay behind the same lock and red warning as
// dangerous Gestalt editing.
import AppIntents
import Compression
import CryptoKit
import Darwin
import Foundation
import Network
import PhotosUI
import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - Catalogue

enum MoreFeature: String, CaseIterable, Identifiable {
    case appData, evacuation, splashAds, screenTime, resolution
    case ipadDisplay
    case animationSpeed
    case recipeImport
    case alertBehavior
    case watchPairing, fontProfile
    case fileEditor, wifiShare, storage, crashLogs
    case ringtones, exports, network, shortcuts
    case fileVault

    var id: String { rawValue }

    var title: String {
        switch self {
        case .appData:
            return CL("アプリデータのバックアップ・移行", "App Data Backup and Transfer", "应用数据备份与迁移", "Copia y transferencia de datos de apps")
        case .evacuation:
            return CL("証明書が切れる前のアプリデータ退避", "Evacuate App Data Before Signing Expires", "签名到期前暂存应用数据", "Resguardar datos antes de que caduque la firma")
        case .splashAds:
            return CL("起動時広告のキャッシュ封鎖", "Block Splash Ad Caches", "封锁启动广告缓存", "Bloquear cachés de anuncios de inicio")
        case .screenTime:
            return CL("スクリーンタイムの無効化", "Disable Screen Time", "禁用屏幕使用时间", "Desactivar Tiempo de uso")
        case .resolution:
            return CL("解像度変更", "Display Resolution", "分辨率更改", "Resolución de pantalla")
        case .ipadDisplay:
            return CL("iPad向け表示調整", "iPad Display Settings", "iPad 显示设置", "Ajustes de pantalla del iPad")
        case .animationSpeed:
            return CL("アニメーション速度", "Animation Speed", "动画速度", "Velocidad de animación")
        case .recipeImport:
            return CL("改造レシピ取り込み", "Import Modification Recipes", "导入修改配方", "Importar recetas de modificación")
        case .alertBehavior:
            return CL("警告と共有の挙動", "Alerts and Sharing Behaviour", "警告与共享行为", "Comportamiento de avisos y uso compartido")
        case .watchPairing:
            return CL("Apple Watchペアリング互換", "Apple Watch Pairing Compatibility", "Apple Watch 配对兼容性", "Compatibilidad de enlace del Apple Watch")
        case .fontProfile:
            return CL("フォントプロファイル作成", "Create Font Profile", "创建字体描述文件", "Crear perfil de fuentes")
        case .fileEditor:
            return CL("ファイル編集", "File Editor", "文件编辑", "Editor de archivos")
        case .wifiShare:
            return CL("Wi-Fiファイル共有", "Wi-Fi File Sharing", "Wi-Fi 文件共享", "Compartir archivos por Wi-Fi")
        case .storage:
            return CL("ストレージ分析と重複ファイル探し", "Storage Analysis and Duplicates", "存储分析与重复文件", "Análisis de almacenamiento y duplicados")
        case .crashLogs:
            return CL("クラッシュログの確認", "Crash Logs", "崩溃日志", "Registros de fallos")
        case .ringtones:
            return CL("システム着信音の取り込み", "Import System Ringtones", "导入系统铃声", "Importar tonos del sistema")
        case .exports:
            return CL("ボイスメモとSafariブックマークの書き出し", "Export Voice Memos and Safari Bookmarks", "导出语音备忘录与 Safari 书签", "Exportar notas de voz y marcadores de Safari")
        case .network:
            return CL("ネットワーク診断", "Network Diagnostics", "网络诊断", "Diagnóstico de red")
        case .shortcuts:
            return CL("ショートカット連携", "Shortcuts", "快捷指令", "Atajos")
        case .fileVault:
            return CL("暗号化ファイル金庫", "Encrypted File Vault", "加密文件金库", "Caja fuerte de archivos cifrados")
        }
    }

    var detail: String {
        switch self {
        case .appData:
            return CL("保存、復元、別の端末への移行", "Back up, restore and transfer", "备份、恢复与迁移", "Copiar, restaurar y transferir")
        case .evacuation:
            return CL("容量をほぼ使わずに退避して戻す", "Snapshot with almost no extra space", "几乎不占空间地暂存并恢复", "Instantánea casi sin espacio extra")
        case .splashAds:
            return CL("広告キャッシュを作らせない", "Stop ad caches from regenerating", "阻止广告缓存重新生成", "Evitar que se regeneren los anuncios")
        case .screenTime:
            return CL("設定ファイルを移して読み込めなくする", "Move the settings files aside so they cannot load", "移开设置文件使其无法加载", "Mover los archivos de ajustes para que no se carguen")
        case .resolution:
            return CL("全iPhone・iPadのプリセットと手動設定", "Presets for every iPhone and iPad, plus manual values", "全部 iPhone 与 iPad 预设及手动设置", "Preajustes de todos los iPhone y iPad, y valores manuales")
        case .ipadDisplay:
            return CL("タブバー、Stage Manager、Dock、ウィンドウ", "Tab bar, Stage Manager, Dock and windows", "标签栏、台前调度、程序坞与窗口", "Barra de pestañas, Organizador visual, Dock y ventanas")
        case .animationSpeed:
            return CL("画面の動きを速く・遅くする", "Make screen motion faster or slower", "让屏幕动画更快或更慢", "Animaciones más rápidas o más lentas")
        case .recipeImport:
            return CL("差分を確認してから適用・復元", "Preview the diff, then apply or restore", "先确认差异再应用或恢复", "Vista previa de cambios, aplicar o restaurar")
        case .alertBehavior:
            return CL("SIM警告、画面共有中の通知、スナップショット", "No SIM alert, screen-sharing banners and snapshots", "SIM 警告、屏幕共享通知与快照", "Aviso de SIM, banners al compartir y instantáneas")
        case .watchPairing:
            return CL("新しいwatchOSや古いApple Watchとのペアリングを試す", "Try pairing a newer watchOS or an older Apple Watch", "尝试与更新的 watchOS 或旧款 Apple Watch 配对", "Intentar enlazar un watchOS más nuevo o un Apple Watch antiguo")
        case .fontProfile:
            return CL("フォントを選んで構成プロファイルを作成", "Choose fonts and create a configuration profile", "选择字体并创建配置描述文件", "Elegir fuentes y crear un perfil de configuración")
        case .fileEditor:
            return CL("plist、SQLite、Hex、圧縮と展開", "plist, SQLite, Hex, compress and extract", "plist、SQLite、Hex、压缩与解压", "plist, SQLite, Hex, comprimir y extraer")
        case .wifiShare:
            return CL("ファイルや写真を選んで、PIN付きで共有", "Choose files and photos, share with a PIN", "选择文件和照片，用 PIN 共享", "Elige archivos y fotos, comparte con PIN")
        case .storage:
            return CL("容量の内訳と重複を確認", "See usage breakdown and duplicates", "查看容量明细与重复文件", "Ver uso y duplicados")
        case .crashLogs:
            return CL("落ちた記録とメモリ不足の記録", "Crash and memory-pressure records", "崩溃与内存不足记录", "Fallos y presión de memoria")
        case .ringtones:
            return CL("好きな音声を着信音として登録", "Register audio as a ringtone", "将音频注册为铃声", "Registrar audio como tono")
        case .exports:
            return CL("元の音質とブックマークを保存", "Save originals and bookmarks", "保存原音质与书签", "Guardar originales y marcadores")
        case .network:
            return CL("公開IP、DNS、ポート、TLSを確認", "Check public IP, DNS, ports and TLS", "检查公网 IP、DNS、端口与 TLS", "Comprobar IP pública, DNS, puertos y TLS")
        case .shortcuts:
            return CL("Gestalt編集も選んで実行", "Run Gestalt edits by choice", "选择并执行 Gestalt 编辑", "Ejecutar ediciones de Gestalt a elección")
        case .fileVault:
            return CL("パスワードで暗号化してアプリ内に保管", "Encrypt with a password and keep inside the app", "用密码加密并保存在应用内", "Cifrar con contraseña y guardar en la app")
        }
    }

    var symbol: String {
        switch self {
        case .appData: return "externaldrive.badge.timemachine"
        case .evacuation: return "lifepreserver.fill"
        case .splashAds: return "rectangle.slash"
        case .screenTime: return "hourglass"
        case .resolution: return "aspectratio"
        case .ipadDisplay: return "ipad.landscape"
        case .animationSpeed: return "gauge.with.dots.needle.67percent"
        case .recipeImport: return "doc.badge.plus"
        case .alertBehavior: return "bell.slash.fill"
        case .watchPairing: return "applewatch"
        case .fontProfile: return "textformat"
        case .fileEditor: return "doc.text.fill"
        case .wifiShare: return "wifi"
        case .storage: return "chart.pie.fill"
        case .crashLogs: return "waveform.path.ecg"
        case .ringtones: return "bell.fill"
        case .exports: return "square.and.arrow.up.fill"
        case .network: return "network"
        case .shortcuts: return "bolt.square.fill"
        case .fileVault: return "lock.doc.fill"
        }
    }

    var color: IconColor {
        switch self {
        case .appData, .evacuation: return .green
        case .splashAds, .screenTime, .resolution, .alertBehavior, .watchPairing, .crashLogs, .recipeImport: return .red
        case .wifiShare, .network, .animationSpeed: return .blue
        case .fileEditor, .storage: return .orange
        case .ringtones, .exports, .fontProfile: return .pink
        case .shortcuts, .ipadDisplay, .fileVault: return .indigo
        }
    }

    var dangerous: Bool {
        switch self {
        case .appData, .evacuation, .splashAds, .screenTime,
             .resolution, .ipadDisplay, .alertBehavior, .watchPairing,
             .fileEditor, .ringtones, .recipeImport:
            return true
        default:
            return false
        }
    }

    /// Splash-ad blocking, Screen Time disabling,
    /// resolution changing and ringtones are promoted to the top
    /// level of the Tools tab, and file editing is part of the
    /// file browser there, so the hub list no longer shows
    /// them. They stay in the catalogue for their screens,
    /// backups and the feature tests.
    var listedInMoreTools: Bool {
        self != .splashAds && self != .screenTime
            && self != .resolution && self != .animationSpeed
            && self != .alertBehavior
            && self != .watchPairing && self != .fontProfile
            && self != .ringtones && self != .fileEditor
            && self != .recipeImport
    }

    var section: String {
        switch self {
        case .appData, .evacuation, .storage, .exports, .fileVault:
            return CL("データ", "Data", "数据", "Datos")
        case .splashAds, .screenTime, .resolution, .animationSpeed,
             .ipadDisplay, .alertBehavior, .watchPairing,
             .fontProfile, .ringtones, .shortcuts, .recipeImport:
            return CL("カスタマイズ", "Customization", "自定义", "Personalización")
        case .fileEditor, .wifiShare, .crashLogs, .network:
            return CL("ツール", "Tools", "工具", "Herramientas")
        }
    }
}

// MARK: - Backup-first file engine

enum MoreFiles {
    static var root: URL {
        Store.supportDirectory.appendingPathComponent(
            "MoreBackups", isDirectory: true)
    }

    static func error(_ ja: String, _ en: String,
                      _ zh: String, _ es: String) -> NSError {
        NSError(domain: "Pudd1e", code: -60,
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
            throw MoreFiles.error("対象の場所が確認できないため、何も変更していません。",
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
            throw MoreFiles.error("対象のファイルを確認できなかったため、何も変更していません。",
                        "The target file could not be checked, so nothing was changed.",
                        "无法确认目标文件，因此未做任何更改。",
                        "No se pudo comprobar el archivo de destino, así que no se cambió nada.")
        }
        guard (info.st_mode & S_IFMT) == S_IFREG else {
            throw MoreFiles.error("対象が通常のファイルではないため、何も変更していません。",
                        "The target is not a regular file, so nothing was changed.",
                        "目标不是普通文件，因此未做任何更改。",
                        "El destino no es un archivo normal, así que no se cambió nada.")
        }
        guard let data = FileManager.default.contents(atPath: path)
        else {
            throw MoreFiles.error("対象のファイルを読み取れなかったため、何も変更していません。",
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
            throw MoreFiles.error("対象のファイルを確認できなかったため、何も変更していません。",
                        "The target file could not be checked, so nothing was changed.",
                        "无法确认目标文件，因此未做任何更改。",
                        "No se pudo comprobar el archivo de destino, así que no se cambió nada.")
        }
        guard (info.st_mode & S_IFMT) == S_IFREG else {
            throw MoreFiles.error("対象が通常のファイルではないため、何も変更していません。",
                        "The target is not a regular file, so nothing was changed.",
                        "目标不是普通文件，因此未做任何更改。",
                        "El destino no es un archivo normal, así que no se cambió nada.")
        }
        try FileManager.default.removeItem(atPath: path)
    }

    struct Entry: Codable {
        var path: String
        var existed: Bool
        var fileName: String?
    }
    struct Record: Codable {
        var feature: String
        var date: Date
        var safety: Bool
        var entries: [Entry]
        var directory: URL = URL(fileURLWithPath: "/")
        private enum CodingKeys: String, CodingKey {
            case feature, date, safety, entries
        }
    }

    @discardableResult
    static func backup(store: Store, feature: String,
                       paths: [String], safety: Bool = false) throws -> Record {
        let unique = Array(Set(paths)).sorted()
        for path in unique { try checkPath(path) }
        let stamp = ISO8601DateFormatter().string(from: Date())
            .replacingOccurrences(of: ":", with: "-")
        let directory = root.appendingPathComponent(feature)
            .appendingPathComponent(
                stamp + "-" + String(UUID().uuidString.prefix(8)),
                isDirectory: true)
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true)
        var entries: [Entry] = []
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
                        throw MoreFiles.error("変更前のバックアップを確認できなかったため、何も変更していません。",
                                    "The pre-change backup could not be verified, so nothing was changed.",
                                    "无法验证更改前的备份，因此未做任何更改。",
                                    "No se pudo verificar la copia previa, así que no se cambió nada.")
                    }
                    entries.append(Entry(path: path, existed: true, fileName: name))
                } else {
                    entries.append(Entry(path: path, existed: false, fileName: nil))
                }
            }
            var record = Record(feature: feature, date: Date(),
                                safety: safety, entries: entries)
            record.directory = directory
            try JSONEncoder().encode(record).write(
                to: directory.appendingPathComponent("manifest.json"),
                options: .atomic)
            return record
        } catch {
            try? FileManager.default.removeItem(at: directory)
            throw MoreFiles.error("変更前のバックアップを作成できなかったため、何も変更していません。",
                        "The pre-change backup could not be created, so nothing was changed.",
                        "无法创建更改前的备份，因此未做任何更改。",
                        "No se pudo crear la copia previa, así que no se cambió nada.")
        }
    }

    static func records(feature: String) -> [Record] {
        let directory = root.appendingPathComponent(feature)
        let children = (try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: nil)) ?? []
        // Manifests are independent small files; decode them
        // in parallel so a long backup history does not make
        // every restore section wait on serial reads.
        var decoded: [Record] = []
        let lock = NSLock()
        DispatchQueue.concurrentPerform(iterations: children.count) { index in
            let child = children[index]
            guard let data = try? Data(contentsOf:
                    child.appendingPathComponent("manifest.json")),
                  var record = try? JSONDecoder().decode(Record.self, from: data)
            else { return }
            record.directory = child
            lock.lock(); decoded.append(record); lock.unlock()
        }
        return decoded.sorted { $0.date > $1.date }
    }

    @discardableResult
    static func restoreLatest(store: Store, feature: String) throws -> Int {
        guard let record = records(feature: feature)
            .first(where: { !$0.safety }) else {
            throw MoreFiles.error("戻せるバックアップがまだありません。",
                        "There is no backup to restore yet.",
                        "尚无可恢复的备份。",
                        "Aún no hay una copia para restaurar.")
        }
        let safety = try backup(store: store, feature: feature,
                       paths: record.entries.map(\.path), safety: true)
        do {
        for entry in record.entries {
            try checkPath(entry.path)
            let parent = (entry.path as NSString).deletingLastPathComponent
            PreferencesCache.flush(path: entry.path)
            try store.withAccessPath(parent) {
                // Undoing a splash-ad block must be able to write
                // back into a folder that was made read-only.
                try? FileManager.default.setAttributes(
                    [.posixPermissions: 0o755], ofItemAtPath: parent)
                if entry.existed {
                    guard let name = entry.fileName else {
                        throw MoreFiles.error("バックアップの記録が読み取れなかったため、何も変更していません。",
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
                        throw MoreFiles.error("復元後の確認ができませんでした。",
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
        } catch {
            // Put the pre-restore state back, like
            // CandidateFiles, instead of leaving a half restore.
            var restored = true
            for entry in safety.entries {
                let parent = (entry.path as NSString)
                    .deletingLastPathComponent
                PreferencesCache.flush(path: entry.path)
                let ok = (try? store.withAccessPath(parent) { () -> Void in
                    if entry.existed {
                        guard let name = entry.fileName else {
                            throw MoreFiles.error("バックアップの記録が読み取れなかったため、何も変更していません。",
                                        "The backup record could not be read, so nothing was changed.",
                                        "无法读取备份记录，因此未做任何更改。",
                                        "No se pudo leer el registro de la copia, así que no se cambió nada.")
                        }
                        let data = try Data(contentsOf:
                            safety.directory
                                .appendingPathComponent(name))
                        try data.write(
                            to: URL(fileURLWithPath: entry.path))
                        guard FileManager.default
                            .contents(atPath: entry.path) == data else {
                            throw MoreFiles.error("復元後の確認ができませんでした。",
                                        "The restored file could not be verified.",
                                        "无法验证恢复后的文件。",
                                        "No se pudo verificar el archivo restaurado.")
                        }
                    } else {
                        try removeRegularFile(atPath: entry.path)
                    }
                    PreferencesCache.flush(path: entry.path)
                }) != nil
                if !ok { restored = false }
            }
            throw localizedFailure(error, restored: restored)
        }
        return record.entries.count
    }

    static func writeMany(store: Store, feature: String,
                          files: [(String, Data?)]) throws {
        guard !files.isEmpty else { return }
        _ = try backup(store: store, feature: feature, paths: files.map(\.0))
        var originals: [String: Data?] = [:]
        do {
            for (path, data) in files {
                let parent = (path as NSString).deletingLastPathComponent
                PreferencesCache.flush(path: path)
                try store.withAccessPath(parent) {
                    if !originals.keys.contains(path) {
                        // .some(nil) records "did not exist";
                        // assigning nil would drop the key and
                        // rollback would leave a created file.
                        originals[path] = .some(
                            try existingData(atPath: path))
                    }
                    if let data {
                        try FileManager.default.createDirectory(
                            atPath: parent, withIntermediateDirectories: true)
                        try data.write(to: URL(fileURLWithPath: path))
                        PreferencesCache.flush(path: path)
                        guard FileManager.default.contents(atPath: path) == data else {
                            throw MoreFiles.error("書き込み後の確認ができませんでした。元の状態に戻します。",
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
            // Only report "restored" when every rollback step
            // and its read-back verification succeeded.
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
                            throw MoreFiles.error("元の状態に戻したあとの確認ができませんでした。",
                                        "The rollback could not be verified.",
                                        "无法验证回滚结果。",
                                        "No se pudo verificar la reversión.")
                        }
                    } else {
                        try removeRegularFile(atPath: path)
                    }
                    // The rollback is a write too: without this
                    // flush cfprefsd could put the failed value
                    // back over the restored one.
                    PreferencesCache.flush(path: path)
                }) != nil
                if !ok { restored = false }
            }
            throw localizedFailure(error, restored: restored)
        }
    }

    static func write(store: Store, feature: String,
                      path: String, data: Data?) throws {
        try writeMany(store: store, feature: feature, files: [(path, data)])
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
            throw MoreFiles.error("対象の設定ファイルが読み取れなかったため、何も変更していません。",
                        "The settings file could not be read, so nothing was changed.",
                        "无法读取设置文件，因此未做任何更改。",
                        "No se pudo leer el archivo de ajustes, así que no se cambió nada.")
        }
        return dict
    }

    /// Flushes every preference plist under a tree before the
    /// tree is removed or replaced, so cfprefsd cannot write a
    /// deleted or replaced value back afterwards.
    static func flushTree(_ root: String) {
        guard let walker = FileManager.default.enumerator(atPath: root)
        else { return }
        for case let name as String in walker {
            PreferencesCache.flush(path: root + "/" + name)
        }
    }

    static func editPlist(store: Store, feature: String, path: String,
                          _ mutate: (inout [String: Any]) -> Bool) throws {
        var dict = try readPlist(store: store, path: path)
        guard mutate(&dict) else { return }
        guard PropertyListSerialization.propertyList(dict, isValidFor: .binary)
        else {
            throw MoreFiles.error("編集後の内容が正しいplistにならなかったため、書き込んでいません。",
                        "The edited content was not a valid plist, so it was not written.",
                        "编辑后的内容不是有效的 plist，因此未写入。",
                        "El contenido editado no era un plist válido, así que no se escribió.")
        }
        let data: Data
        do {
            data = try PropertyListSerialization.data(
                fromPropertyList: dict, format: .binary, options: 0)
        } catch {
            throw localizedFailure(error, restored: true)
        }
        try write(store: store, feature: feature, path: path, data: data)
    }

    /// Bounded recursive file listing under one granted root.
    /// One enumerator pass with prefetched resource values:
    /// the old walk paid a directory listing, an existence
    /// check and an attribute lookup for every single entry,
    /// which dominated storage, crash-log and export scans.
    static func scan(store: Store, root: String, maxDepth: Int = 6,
                     limit: Int = 6000) throws -> [(path: String, size: Int64)] {
        try scanDetailed(store: store, root: root,
                         maxDepth: maxDepth, limit: limit).files
    }

    /// Like scan, but also reports whether the result is
    /// partial: the limit was reached, a subtree could not
    /// be read, or entries sat deeper than maxDepth.
    /// maxDepth counts directory levels below the root, so
    /// files inside a directory at that depth are included.
    static func scanDetailed(store: Store, root: String,
                             maxDepth: Int = 6, limit: Int = 6000)
        throws -> (files: [(path: String, size: Int64)],
                   truncated: Bool) {
        try checkPath(root)
        return try store.withAccessPath(root) {
            var found: [(path: String, size: Int64)] = []
            var truncated = false
            found.reserveCapacity(min(limit, 1024))
            guard let walker = FileManager.default.enumerator(
                at: URL(fileURLWithPath: root),
                includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey],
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
                let values = try? url.resourceValues(
                    forKeys: [.isDirectoryKey, .fileSizeKey])
                if values?.isDirectory == true {
                    if walker.level > maxDepth {
                        truncated = true
                        walker.skipDescendants()
                    }
                } else if walker.level <= maxDepth + 1 {
                    found.append((url.path,
                                  Int64(values?.fileSize ?? 0)))
                } else {
                    truncated = true
                }
            }
            return (found.sorted { $0.path < $1.path }, truncated)
        }
    }

    static func directories(store: Store, root: String, maxDepth: Int = 5,
                            limit: Int = 3000) throws -> [String] {
        try checkPath(root)
        return try store.withAccessPath(root) {
            var found: [String] = []
            guard let walker = FileManager.default.enumerator(
                at: URL(fileURLWithPath: root),
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [], errorHandler: { _, _ in true })
            else { return found }
            for case let url as URL in walker {
                if found.count >= limit { break }
                guard (try? url.resourceValues(
                    forKeys: [.isDirectoryKey]))?.isDirectory == true
                else { continue }
                if walker.level <= maxDepth + 1 {
                    found.append(url.path)
                }
                if walker.level > maxDepth {
                    walker.skipDescendants()
                }
            }
            return found.sorted()
        }
    }
}

// MARK: - Shared screen pieces

@MainActor
final class MoreRunner: ObservableObject {
    @Published var busy = false
    @Published var message: String?
    /// Whether the last finished run succeeded. Toggle
    /// screens use this to keep their staged selection as
    /// the applied state after a verified write, instead of
    /// reloading from disk and risking a switch visibly
    /// returning.
    @Published var lastSucceeded = false

    func run(store: Store, feature: MoreFeature, success: String,
             _ work: @escaping (Store) async throws -> String?) {
        guard !busy else { return }
        busy = true
        message = nil
        lastSucceeded = false
        Task.detached(priority: .userInitiated) {
            do {
                let extra = try await work(store)
                await MainActor.run {
                    self.lastSucceeded = true
                    self.busy = false
                    self.message = extra ?? success
                    store.appendLog(feature.title + "：" + (extra ?? success))
                    store.recordHistory(title: feature.title,
                                        detail: extra ?? success)
                    store.refreshBackups()
                }
            } catch {
                await MainActor.run {
                    self.lastSucceeded = false
                    self.busy = false
                    self.message = localizedFailureText(error)
                    store.appendLog(feature.title + "：" + error.localizedDescription)
                }
            }
        }
    }
}

struct MoreNotice: View {
    var body: some View {
        Text(CL("変更する前に自動でバックアップを作成し、この画面から元に戻せます。実機確認はまだのため、効かない場合があります。",
                "A backup is created automatically before each change and can be restored from this screen. This has not yet been confirmed on a real device, so it may not work.",
                "每次更改前都会自动创建备份，并可在此画面恢复。尚未在真机上确认，因此可能无效。",
                "Se crea una copia automáticamente antes de cada cambio y se puede restaurar desde esta pantalla. Aún no se ha confirmado en un dispositivo real, por lo que puede no surtir efecto."))
            .font(.footnote).foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct MoreRestoreSection: View {
    @EnvironmentObject var store: Store
    @ObservedObject var runner: MoreRunner
    let feature: MoreFeature
    var disabled = false

    var body: some View {
        Section {
            Button {
                runner.run(store: store, feature: feature,
                           success: CL("元に戻しました。反映にはリスプリングや再起動が必要な場合があります。",
                                       "Restored. A respring or restart may be needed for it to take effect.",
                                       "已恢复。可能需要注销或重启才能生效。",
                                       "Restaurado. Puede hacer falta un respring o reinicio para que surta efecto.")) { store in
                    _ = try MoreFiles.restoreLatest(
                        store: store, feature: feature.rawValue)
                    return nil
                }
            } label: {
                Label(CL("変更前の状態に戻す", "Restore the Previous State",
                         "恢复更改前的状态", "Restaurar el estado anterior"),
                      systemImage: "arrow.uturn.backward")
            }
            .disabled(disabled || runner.busy)
            if runner.busy {
                HStack(spacing: DS.rowSpacing) {
                    ProgressView()
                    Text(CL("処理中…", "Working…", "处理中…", "Procesando…"))
                        .foregroundStyle(.secondary)
                }
            }
            if let message = runner.message {
                Text(message).font(.footnote).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        } header: {
            Text(CL("元に戻す", "Restore", "恢复", "Restaurar"))
        } footer: {
            MoreNotice()
        }
    }
}

/// Bottom-fixed action bar for the tools whose main action is
/// not a set of switches, in the same shape as ToggleApplyBar:
/// a short status on the left and the one main action on the
/// right, reachable without scrolling. Screens whose action
/// needs a selection or an edit first pass `visible: false`
/// until then, like the Gestalt apply bar; screens whose main
/// action stands on its own (start/stop, export, search) keep
/// it always. Real system Liquid Glass.
struct MoreActionBar: View {
    var visible = true
    let status: String
    let primaryTitle: String
    let primarySymbol: String
    var destructive = false
    var disabled = false
    var busy = false
    let onPrimary: () -> Void
    var secondaryTitle: String?
    var secondarySymbol: String?
    var secondaryDisabled = false
    var onSecondary: (() -> Void)?

    var body: some View {
        Group {
            if visible || busy {
                bar
                    .transition(.move(edge: .bottom)
                        .combined(with: .opacity))
            }
        }
        .animation(.snappy, value: visible)
    }

    private var bar: some View {
        HStack(spacing: DS.rowSpacing) {
            Text(status)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: 0)
            if let secondaryTitle, let secondarySymbol, let onSecondary {
                Button { onSecondary() } label: {
                    Label(secondaryTitle, systemImage: secondarySymbol)
                        .lineLimit(1)
                }
                .applyBarSecondary()
                .disabled(secondaryDisabled || busy)
            }
            Button { onPrimary() } label: {
                if busy {
                    ProgressView()
                } else {
                    Label(primaryTitle, systemImage: primarySymbol)
                        .bold().lineLimit(1)
                }
            }
            .applyBarPrimary()
            .tint(destructive ? .red : nil)
            .disabled(disabled || busy)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .glassEffect(.regular, in: .capsule)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .animation(.snappy, value: status)
    }
}

/// One app's real icon, loaded lazily per row and cached by
/// the access layer, so a long list never waits for icons.
/// Apps whose icon cannot be read show a plain placeholder.
struct AppIconView: View {
    let app: AppEntry
    var size: CGFloat = 40
    @State private var icon: UIImage?

    init(app: AppEntry, size: CGFloat = 40) {
        self.app = app
        self.size = size
        // Show a cached icon on the first frame; loading
        // only happens for rows never seen this launch.
        _icon = State(initialValue:
            GXCustomizationAccess.cachedApplicationIcon(
                forIdentifier: app.identifier,
                bundlePath: app.bundlePath, scale: 2))
    }

    var body: some View {
        Group {
            if let icon {
                Image(uiImage: icon)
                    .resizable()
                    .scaledToFit()
            } else {
                RoundedRectangle(cornerRadius: size * 0.22,
                                 style: .continuous)
                    .fill(Color.secondary.opacity(0.18))
                    .overlay {
                        Image(systemName: "app.fill")
                            .foregroundStyle(.secondary)
                    }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.22,
                                    style: .continuous))
        .task(id: app.identifier + "|" + (app.bundlePath ?? "")) {
            // A reused row for a different app (or an updated
            // bundle) must not keep the previous icon, and a
            // slow load finishing after the row changed must
            // not overwrite the new app's icon.
            if icon == nil {
                icon = GXCustomizationAccess
                    .cachedApplicationIcon(
                        forIdentifier: app.identifier,
                        bundlePath: app.bundlePath, scale: 2)
            }
            if icon != nil { return }
            let identifier = app.identifier
            let bundlePath = app.bundlePath
            let loaded = await Task.detached(priority: .userInitiated) {
                GXCustomizationAccess.applicationIcon(
                    forIdentifier: identifier,
                    bundlePath: bundlePath, scale: 2)
            }.value
            guard !Task.isCancelled,
                  app.identifier == identifier,
                  app.bundlePath == bundlePath else { return }
            icon = loaded
        }
        .accessibilityHidden(true)
    }
}

/// Icon, display name and details for one app row, shared by
/// the app list and every per-app picker.
struct AppRowLabel: View {
    let app: AppEntry
    var showsDeveloper = true
    var showsDate = false

    var body: some View {
        HStack(spacing: DS.rowSpacing) {
            AppIconView(app: app)
            VStack(alignment: .leading, spacing: DS.textSpacing) {
                Text(app.name)
                    .foregroundStyle(.primary).lineLimit(1)
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary).lineLimit(1)
                    .truncationMode(.middle)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .contentShape(Rectangle())
    }

    private var detail: String {
        var parts: [String] = []
        if showsDeveloper, !app.developer.isEmpty {
            parts.append(app.developer)
        }
        if showsDate, let date = app.installedDate {
            parts.append(date.localizedFormatted(
                date: .abbreviated, time: .omitted))
        }
        parts.append(app.identifier)
        return parts.joined(separator: " · ")
    }
}

/// Sort order menu shared by the app list and the pickers.
/// The choice is kept between screens.
struct AppSortPicker: View {
    @Binding var sort: AppSort

    var body: some View {
        Picker(selection: $sort) {
            ForEach(AppSort.allCases) { order in
                Text(order.title).tag(order)
            }
        } label: {
            Label(CL("並び順", "Sort Order", "排序方式",
                     "Ordenar por"),
                  systemImage: "arrow.up.arrow.down")
        }
        .pickerStyle(.menu)
    }
}

/// App picker shared by the per-app tools. Every installed
/// app is listed with its icon and display name; the order
/// can be switched between name, developer and install date.
/// With `opensOnSelect`, tapping a row also opens that app
/// (the hidden-system-apps screen); other tools only select.
struct MoreAppPicker: View {
    @EnvironmentObject var store: Store
    @Binding var selected: AppEntry?
    var opensOnSelect = false
    @State private var apps: [AppEntry] = []
    @State private var displayApps: [AppEntry] = []
    @State private var displayGroups:
        [(developer: String, apps: [AppEntry])] = []
    @State private var loading = false
    @State private var loadGeneration = 0
    @State private var query = ""
    @State private var openMessage: String?
    @AppStorage("poth0le.appListSort") private var sortRaw = AppSort.name.rawValue

    private var sort: AppSort {
        AppSort(rawValue: sortRaw) ?? .name
    }

    /// Filtered and sorted once per change, not on every
    /// body pass: localized sorting of hundreds of apps in
    /// `body` stuttered while scrolling.
    private func refreshDisplay() {
        let filtered = query.isEmpty ? apps : apps.filter {
            $0.name.localizedCaseInsensitiveContains(query)
                || $0.identifier.localizedCaseInsensitiveContains(query)
                || $0.developer.localizedCaseInsensitiveContains(query)
        }
        if sort == .developer {
            displayGroups = sort.developerGroups(filtered)
            displayApps = []
        } else {
            displayApps = sort.sorted(filtered)
            displayGroups = []
        }
    }

    private var displayEmpty: Bool {
        displayApps.isEmpty && displayGroups.isEmpty
    }

    var body: some View {
        Section {
            TextField(CL("アプリを検索", "Search apps", "搜索应用", "Buscar apps"),
                      text: $query)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            AppSortPicker(sort: Binding(
                get: { sort },
                set: { sortRaw = $0.rawValue }))
            if loading {
                HStack(spacing: DS.rowSpacing) {
                    ProgressView()
                    Text(CL("アプリ一覧を取得中…", "Loading apps…",
                            "正在获取应用列表…", "Cargando apps…"))
                        .foregroundStyle(.secondary)
                }
            } else if displayEmpty {
                Text(CL("アプリが見つかりませんでした。",
                        "No apps were found.",
                        "未找到应用。",
                        "No se encontraron apps."))
                    .foregroundStyle(.secondary)
            }
            if sort == .developer {
                ForEach(displayGroups,
                        id: \.developer) { group in
                    Text(group.developer.isEmpty
                         ? CL("デベロッパ不明", "Unknown Developer",
                              "开发者不明", "Desarrollador desconocido")
                         : group.developer)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                    ForEach(group.apps) { app in row(app) }
                }
            } else {
                ForEach(displayApps) { app in row(app) }
            }
            if let openMessage {
                Label(openMessage,
                      systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote).foregroundStyle(.orange)
            }
        } header: {
            Text(CL("対象のアプリ", "Target App", "目标应用", "App de destino"))
        } footer: {
            Text(opensOnSelect
                 ? CL("アプリを選ぶと、そのアプリを開きます。開けないアプリもあります。",
                      "Choosing an app opens it. Some apps cannot be opened.",
                      "选择应用即可打开它。有些应用无法打开。",
                      "Al elegir una app se abre. Algunas apps no se pueden abrir.")
                 : CL("対象のアプリは閉じてから実行してください。",
                      "Close the target app before running this.",
                      "执行前请关闭目标应用。",
                      "Cierra la app de destino antes de ejecutarlo."))
        }
        .onChange(of: query) { _ in refreshDisplay() }
        .onChange(of: sortRaw) { _ in refreshDisplay() }
        .onAppear {
            // Show the last built list immediately, then
            // refresh behind it. Waiting for the full
            // inventory before showing anything took many
            // seconds on device.
            if apps.isEmpty {
                apps = store.installedAppsCached()
                refreshDisplay()
            }
            loadGeneration += 1
            let generation = loadGeneration
            if apps.isEmpty { loading = true }
            let store = self.store
            Task.detached(priority: .userInitiated) {
                let result = store.installedApps()
                await MainActor.run {
                    guard generation == loadGeneration else { return }
                    if !result.isEmpty { apps = result }
                    refreshDisplay()
                    loading = false
                }
            }
        }
    }

    private func row(_ app: AppEntry) -> some View {
        Button {
            selected = app
            openMessage = nil
            if opensOnSelect, !store.openApp(app.identifier) {
                openMessage = CL(
                    "\(app.name) を開けませんでした。開けないアプリもあります。",
                    "Could not open \(app.name). Some apps cannot be opened.",
                    "无法打开 \(app.name)。有些应用无法打开。",
                    "No se pudo abrir \(app.name). Algunas apps no se pueden abrir.")
            }
        } label: {
            HStack(spacing: DS.rowSpacing) {
                AppRowLabel(app: app,
                            showsDeveloper: sort != .developer,
                            showsDate: sort == .installedDate)
                if selected?.identifier == app.identifier {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Color.accentColor)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Hub

struct MoreFeaturesView: View {
    @State private var query = ""

    private var sections: [String] {
        [CL("データ", "Data", "数据", "Datos"),
         CL("カスタマイズ", "Customization", "自定义", "Personalización"),
         CL("ツール", "Tools", "工具", "Herramientas")]
    }

    private func shown(_ section: String) -> [MoreFeature] {
        MoreFeature.allCases.filter {
            $0.listedInMoreTools && $0.section == section
                && (query.isEmpty
                    || $0.title.localizedCaseInsensitiveContains(query)
                    || $0.detail.localizedCaseInsensitiveContains(query))
        }
    }

    var body: some View {
        // Filter once per pass instead of once per section
        // check while scrolling.
        let shownBySection: [String: [MoreFeature]] = Dictionary(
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
                                MoreDetailView(feature: feature)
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
        .navigationTitle(CL("その他のツール", "More Tools", "更多工具", "Más herramientas"))
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query,
                    prompt: CL("ツールを検索", "Search tools",
                               "搜索工具", "Buscar herramientas"))
    }
}

struct MoreDetailView: View {
    let feature: MoreFeature
    var body: some View {
        Group {
            switch feature {
            case .appData: MoreAppDataView()
            case .evacuation: MoreEvacuationView()
            case .splashAds: MoreSplashAdsView()
            case .screenTime: ScreenTimeView()
            case .resolution: ResolutionView()
            case .ipadDisplay: IPadDisplayView()
            case .animationSpeed: AnimationSpeedView()
            case .recipeImport: RecipeImportView()
            case .alertBehavior: AlertBehaviorView()
            case .watchPairing: WatchPairingView()
            case .fontProfile: FontProfileView()
            case .fileEditor: FileBrowserView()
            case .wifiShare: MoreWiFiShareView()
            case .storage: MoreStorageView()
            case .crashLogs: MoreCrashLogsView()
            case .ringtones: MoreRingtonesView()
            case .exports: MoreExportsView()
            case .network: MoreNetworkView()
            case .shortcuts: MoreShortcutsView()
            case .fileVault: FileVaultView()
            }
        }
        .navigationTitle(feature.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Tree copy and ZIP

enum MoreTree {
    /// Copies a directory tree. With clone=true each file first
    /// tries APFS clonefile, which shares storage until either
    /// side changes; plain copying is the fallback. One
    /// enumerator pass with prefetched directory flags, and
    /// Caches/tmp subtrees are skipped without descending.
    @discardableResult
    static func copy(from source: String, to destination: String,
                     clone: Bool = false, limit: Int = 8000) throws -> Int {
        try FileManager.default.createDirectory(
            atPath: destination, withIntermediateDirectories: true)
        var walkFailed = false
        guard let walker = FileManager.default.enumerator(
            at: URL(fileURLWithPath: source),
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [], errorHandler: { _, _ in
                walkFailed = true
                return true
            })
        else {
            throw MoreFiles.error("コピー元のフォルダを読み取れなかったため、何も変更していません。",
                                  "The source folder could not be read, so nothing was changed.",
                                  "无法读取源文件夹，因此未做任何更改。",
                                  "No se pudo leer la carpeta de origen, así que no se cambió nada.")
        }
        let prefix = source.hasSuffix("/") ? source : source + "/"
        var count = 0
        for case let url as URL in walker {
            let isDirectory = (try? url.resourceValues(
                forKeys: [.isDirectoryKey]))?.isDirectory == true
            guard url.path.hasPrefix(prefix) else { continue }
            let relative = String(url.path.dropFirst(prefix.count))
            // Only the expected cache locations are skipped:
            // Library/Caches inside a Library tree, a Caches
            // directory at the top of the copied tree, and a
            // top-level tmp directory. A regular file or a
            // deeper folder that happens to share the name
            // is copied like anything else.
            if isDirectory
                && (relative == "Caches" || relative == "tmp"
                    || relative == "Library/Caches") {
                walker.skipDescendants()
                continue
            }
            if !isDirectory && count >= limit {
                throw MoreFiles.error("ファイル数が多すぎるため、途中で止めました。コピーは完了していません。",
                                      "There were too many files, so copying stopped part-way. The copy is not complete.",
                                      "文件过多，已中途停止。复制未完成。",
                                      "Había demasiados archivos y la copia se detuvo. No está completa.")
            }
            let childDst = destination + "/" + relative
            if isDirectory {
                try FileManager.default.createDirectory(
                    atPath: childDst, withIntermediateDirectories: true)
                continue
            }
            PreferencesCache.flush(path: childDst)
            if FileManager.default.fileExists(atPath: childDst) {
                try FileManager.default.removeItem(atPath: childDst)
            }
            var done = false
            if clone {
                done = url.path.withCString { s in
                    childDst.withCString { d in
                        clonefile(s, d, 0) == 0
                    }
                }
            }
            if !done {
                try FileManager.default.copyItem(
                    atPath: url.path, toPath: childDst)
            }
            PreferencesCache.flush(path: childDst)
            count += 1
        }
        if walkFailed {
            throw MoreFiles.error("一部のフォルダを読み取れなかったため、コピーは完了していません。",
                                  "Some folders could not be read, so the copy is not complete.",
                                  "部分文件夹无法读取，复制未完成。",
                                  "Algunas carpetas no se pudieron leer, así que la copia no está completa.")
        }
        return count
    }

    static func fileCount(_ path: String) -> Int {
        var count = 0
        guard let walker = FileManager.default.enumerator(
            at: URL(fileURLWithPath: path),
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [], errorHandler: { _, _ in true })
        else { return 0 }
        for case let url as URL in walker {
            if (try? url.resourceValues(
                forKeys: [.isDirectoryKey]))?.isDirectory != true {
                count += 1
            }
        }
        return count
    }
}

enum MoreZip {
    struct Entry {
        var name: String
        var data: Data
    }

    private static let crcTable: [UInt32] = (0..<256).map { value in
        var crc = UInt32(value)
        for _ in 0..<8 {
            crc = (crc & 1) != 0 ? (0xEDB88320 ^ (crc >> 1)) : (crc >> 1)
        }
        return crc
    }

    static func crc32(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFFFFFF
        for byte in data {
            crc = crcTable[Int((crc ^ UInt32(byte)) & 0xFF)] ^ (crc >> 8)
        }
        return crc ^ 0xFFFFFFFF
    }

    /// Stored (uncompressed) ZIP, readable everywhere.
    static func write(entries: [Entry], to url: URL) throws {
        var out = Data()
        var central = Data()
        func append16(_ value: Int, to data: inout Data) {
            var v = UInt16(truncatingIfNeeded: value).littleEndian
            withUnsafeBytes(of: &v) { data.append(contentsOf: $0) }
        }
        func append32(_ value: UInt32, to data: inout Data) {
            var v = value.littleEndian
            withUnsafeBytes(of: &v) { data.append(contentsOf: $0) }
        }
        for entry in entries {
            let name = Data(entry.name.utf8)
            let crc = crc32(entry.data)
            let offset = UInt32(out.count)
            append32(0x04034B50, to: &out)
            append16(20, to: &out); append16(0x0800, to: &out)
            append16(0, to: &out); append16(0, to: &out); append16(0, to: &out)
            append32(crc, to: &out)
            append32(UInt32(entry.data.count), to: &out)
            append32(UInt32(entry.data.count), to: &out)
            append16(name.count, to: &out); append16(0, to: &out)
            out.append(name)
            out.append(entry.data)

            append32(0x02014B50, to: &central)
            append16(20, to: &central); append16(20, to: &central)
            append16(0x0800, to: &central); append16(0, to: &central)
            append16(0, to: &central); append16(0, to: &central)
            append32(crc, to: &central)
            append32(UInt32(entry.data.count), to: &central)
            append32(UInt32(entry.data.count), to: &central)
            append16(name.count, to: &central)
            append16(0, to: &central); append16(0, to: &central)
            append16(0, to: &central); append16(0, to: &central)
            append32(0, to: &central)
            append32(offset, to: &central)
            central.append(name)
        }
        let centralOffset = UInt32(out.count)
        out.append(central)
        append32(0x06054B50, to: &out)
        append16(0, to: &out); append16(0, to: &out)
        append16(entries.count, to: &out); append16(entries.count, to: &out)
        append32(UInt32(central.count), to: &out)
        append32(centralOffset, to: &out)
        append16(0, to: &out)
        try out.write(to: url, options: .atomic)
    }

    /// Reads stored and deflated entries, verifying CRC-32.
    static func read(url: URL) throws -> [Entry] {
        let data = try Data(contentsOf: url)
        let bytes = [UInt8](data)
        func u16(_ i: Int) -> Int {
            guard i + 1 < bytes.count else { return 0 }
            return Int(bytes[i]) | Int(bytes[i + 1]) << 8
        }
        func u32(_ i: Int) -> Int {
            guard i + 3 < bytes.count else { return 0 }
            return Int(bytes[i]) | Int(bytes[i + 1]) << 8
                | Int(bytes[i + 2]) << 16 | Int(bytes[i + 3]) << 24
        }
        var entries: [Entry] = []
        var offset = 0
        while offset + 30 <= bytes.count, u32(offset) == 0x04034B50 {
            let method = u16(offset + 8)
            let crc = UInt32(u32(offset + 14))
            let compressedSize = u32(offset + 18)
            let size = u32(offset + 22)
            let nameLength = u16(offset + 26)
            let extraLength = u16(offset + 28)
            let nameStart = offset + 30
            let dataStart = nameStart + nameLength + extraLength
            guard dataStart + compressedSize <= bytes.count,
                  nameStart + nameLength <= bytes.count else { break }
            let name = String(bytes: bytes[nameStart..<(nameStart + nameLength)],
                              encoding: .utf8) ?? ""
            let payload = Data(bytes[dataStart..<(dataStart + compressedSize)])
            let decoded: Data?
            switch method {
            case 0:
                decoded = payload
            case 8:
                decoded = inflate(payload, expected: size)
            default:
                decoded = nil
            }
            if let decoded, !name.hasSuffix("/"),
               crc32(decoded) == crc {
                entries.append(Entry(name: name, data: decoded))
            }
            offset = dataStart + compressedSize
        }
        guard !entries.isEmpty else {
            throw MoreFiles.error("ZIPとして読み取れませんでした。",
                                  "Could not read this as a ZIP file.",
                                  "无法将其作为 ZIP 文件读取。",
                                  "No se pudo leer como archivo ZIP.")
        }
        return entries
    }

    private static func inflate(_ data: Data, expected: Int) -> Data? {
        guard expected > 0 else { return Data() }
        var destination = [UInt8](repeating: 0, count: expected)
        let written = data.withUnsafeBytes { source -> Int in
            guard let base = source.bindMemory(to: UInt8.self).baseAddress
            else { return 0 }
            return compression_decode_buffer(
                &destination, expected, base, data.count,
                nil, COMPRESSION_ZLIB)
        }
        guard written == expected else { return nil }
        return Data(destination)
    }

    /// Collects a directory tree as ZIP entries under a prefix.
    /// Prefetched directory flags and no descent into Caches,
    /// instead of stat-ing every path the walker produced.
    static func entries(root: String, prefix: String,
                        limit: Int = 4000) throws -> [Entry] {
        var result: [Entry] = []
        var walkFailed = false
        guard let walker = FileManager.default.enumerator(
            at: URL(fileURLWithPath: root),
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [], errorHandler: { _, _ in
                walkFailed = true
                return true
            })
        else { return result }
        let base = root.hasSuffix("/") ? root : root + "/"
        for case let url as URL in walker {
            let isDirectory = (try? url.resourceValues(
                forKeys: [.isDirectoryKey]))?.isDirectory == true
            guard url.path.hasPrefix(base) else { continue }
            let relative = String(url.path.dropFirst(base.count))
            if isDirectory
                && (relative == "Caches"
                    || relative == "Library/Caches") {
                walker.skipDescendants()
                continue
            }
            guard !isDirectory else { continue }
            guard result.count < limit else {
                throw MoreFiles.error("ファイル数が多すぎるため、ZIPを作成できませんでした。",
                                      "There were too many files, so the ZIP could not be created.",
                                      "文件过多，无法创建 ZIP。",
                                      "Había demasiados archivos y no se pudo crear el ZIP.")
            }
            guard let data = FileManager.default
                .contents(atPath: url.path) else {
                throw MoreFiles.error("一部のファイルを読み取れなかったため、ZIPを作成できませんでした。",
                                      "Some files could not be read, so the ZIP could not be created.",
                                      "部分文件无法读取，无法创建 ZIP。",
                                      "Algunos archivos no se pudieron leer y no se pudo crear el ZIP.")
            }
            result.append(Entry(name: prefix + "/" + relative, data: data))
        }
        if walkFailed {
            throw MoreFiles.error("一部のフォルダを読み取れなかったため、ZIPを作成できませんでした。",
                                  "Some folders could not be read, so the ZIP could not be created.",
                                  "部分文件夹无法读取，无法创建 ZIP。",
                                  "Algunas carpetas no se pudieron leer y no se pudo crear el ZIP.")
        }
        return result
    }
}

// MARK: - 1. App data backup and transfer

struct MoreAppDataView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = MoreRunner()
    @State private var selected: AppEntry?
    @State private var backups: [URL] = []
    @State private var shareURL: URL?
    @State private var importing = false
    @State private var confirmRestore: URL?
    @State private var confirmDelete: URL?
    @State private var pendingZip: URL?

    private var root: URL {
        Store.supportDirectory.appendingPathComponent(
            "AppDataBackups", isDirectory: true)
    }
    private var locked: Bool { !store.dangerousEditingEnabled }

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            MoreAppPicker(selected: $selected)
            Section {
                Text(CL("アプリを選んで、下の「保存」を押してください。ZIPから戻すときは下の「ZIP」を押してください。",
                        "Choose an app, then tap Save below. To restore from a ZIP, tap ZIP below.",
                        "请选择应用，然后点按下方“保存”。从 ZIP 恢复时，请点按下方“ZIP”。",
                        "Elige una app y toca Guardar abajo. Para restaurar desde ZIP, toca ZIP abajo."))
                    .font(.footnote).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } header: {
                Text(CL("保存と移行", "Backup and Transfer", "备份与迁移", "Copia y transferencia"))
            } footer: {
                Text(CL("DocumentsとLibraryを保存します。キャッシュと一時ファイルは含みません。復元する前に、現在のデータを自動で退避します。",
                        "Saves Documents and Library, without caches or temporary files. Current data is kept automatically before restoring.",
                        "保存 Documents 与 Library，不含缓存与临时文件。恢复前会自动保留当前数据。",
                        "Guarda Documents y Library, sin cachés ni temporales. Antes de restaurar se conserva lo actual."))
            }
            Section {
                if backups.isEmpty {
                    Text(CL("保存済みのバックアップはありません。",
                            "No saved backups yet.",
                            "尚无已保存的备份。",
                            "Aún no hay copias guardadas."))
                        .foregroundStyle(.secondary)
                }
                ForEach(backups, id: \.path) { url in
                    HStack(spacing: DS.rowSpacing) {
                        VStack(alignment: .leading, spacing: DS.textSpacing) {
                            Text(url.deletingLastPathComponent().lastPathComponent)
                                .lineLimit(1)
                            Text(url.lastPathComponent)
                                .font(.footnote).foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Menu {
                            Button { confirmRestore = url } label: {
                                Label(CL("選択中のアプリへ復元", "Restore to Selected App",
                                         "恢复到所选应用", "Restaurar en la app elegida"),
                                      systemImage: "arrow.uturn.backward")
                            }
                            .disabled(locked || selected == nil || runner.busy)
                            Button {
                                shareURL = Self.zip(url)
                                if shareURL == nil {
                                    runner.message = CL("ZIPを作成できませんでした。",
                                                        "The ZIP could not be created.",
                                                        "无法创建 ZIP。",
                                                        "No se pudo crear el ZIP.")
                                }
                            } label: {
                                Label(CL("ZIPで共有", "Share as ZIP",
                                         "以 ZIP 分享", "Compartir como ZIP"),
                                      systemImage: "square.and.arrow.up")
                            }
                            Button(role: .destructive) {
                                confirmDelete = url
                            } label: {
                                Label(CL("削除", "Delete", "删除", "Eliminar"),
                                      systemImage: "trash")
                            }
                            .disabled(locked || runner.busy)
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .font(.system(size: 21))
                                .foregroundStyle(Color.accentColor)
                                .frame(width: DS.tapTarget, height: DS.tapTarget)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                if runner.busy {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("処理中…", "Working…", "处理中…", "Procesando…"))
                            .foregroundStyle(.secondary)
                    }
                }
                if let message = runner.message {
                    Text(message).font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let shareURL {
                    ShareLink(item: shareURL) {
                        Label(CL("ZIPを共有", "Share ZIP", "分享 ZIP", "Compartir ZIP"),
                              systemImage: "square.and.arrow.up")
                    }
                }
            } header: {
                Text(CL("保存済み", "Saved", "已保存", "Guardado"))
            } footer: {
                MoreNotice()
            }
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                visible: selected != nil,
                status: selected?.name
                    ?? CL("アプリを選んでください", "Choose an App",
                          "请选择应用", "Elige una app"),
                primaryTitle: CL("保存", "Save", "保存", "Guardar"),
                primarySymbol: "externaldrive.badge.timemachine",
                disabled: locked || selected == nil,
                busy: runner.busy,
                onPrimary: {
                    guard let app = selected else { return }
                    runner.run(store: store, feature: .appData,
                               success: CL("バックアップを作成しました。",
                                           "Backup created.",
                                           "已创建备份。",
                                           "Copia creada.")) { store in
                        try Self.backup(store: store, app: app)
                    }
                },
                secondaryTitle: "ZIP",
                secondarySymbol: "shippingbox.fill",
                secondaryDisabled: locked || selected == nil,
                onSecondary: { importing = true })
        }
        .onAppear(perform: reload)
        .onChange(of: runner.busy) { if !$0 { reload() } }
        .fileImporter(isPresented: $importing,
                      allowedContentTypes: [.zip]) { result in
            guard case .success(let url) = result, selected != nil else { return }
            pendingZip = url
        }
        .confirmationDialog(
            CL("ZIPから復元しますか？", "Restore from ZIP?",
               "要从 ZIP 恢复吗？", "¿Restaurar desde ZIP?"),
            isPresented: Binding(get: { pendingZip != nil },
                                 set: { if !$0 { pendingZip = nil } }),
            titleVisibility: .visible) {
            Button(CL("復元", "Restore", "恢复", "Restaurar"),
                   role: .destructive) {
                if let url = pendingZip, let app = selected, !locked {
                    runner.run(store: store, feature: .appData,
                               success: CL("ZIPから復元しました。",
                                           "Restored from ZIP.",
                                           "已从 ZIP 恢复。",
                                           "Restaurado desde ZIP.")) { store in
                        let scoped = url.startAccessingSecurityScopedResource()
                        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                        try Self.restoreZip(store: store, app: app, zip: url)
                        return nil
                    }
                }
                pendingZip = nil
            }
            .disabled(locked || selected == nil || runner.busy)
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) { pendingZip = nil }
        } message: {
            Text(CL("選択中のアプリの現在のデータは、復元前に自動で退避されます。",
                    "The selected app's current data is kept automatically before restoring.",
                    "恢复前会自动保留所选应用的当前数据。",
                    "Los datos actuales de la app elegida se conservan antes de restaurar."))
        }
        .confirmationDialog(
            CL("このバックアップを削除しますか？", "Delete This Backup?",
               "要删除此备份吗？", "¿Eliminar esta copia?"),
            isPresented: Binding(get: { confirmDelete != nil },
                                 set: { if !$0 { confirmDelete = nil } }),
            titleVisibility: .visible) {
            Button(CL("削除", "Delete", "删除", "Eliminar"),
                   role: .destructive) {
                if let url = confirmDelete, !locked {
                    try? FileManager.default.removeItem(
                        at: url.deletingLastPathComponent())
                    reload()
                }
                confirmDelete = nil
            }
            .disabled(locked || runner.busy)
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) { confirmDelete = nil }
        } message: {
            Text(CL("削除したバックアップは元に戻せません。",
                    "A deleted backup cannot be recovered.",
                    "删除的备份无法恢复。",
                    "Una copia eliminada no se puede recuperar."))
        }
        .confirmationDialog(
            CL("復元しますか？", "Restore?", "要恢复吗？", "¿Restaurar?"),
            isPresented: Binding(get: { confirmRestore != nil },
                                 set: { if !$0 { confirmRestore = nil } }),
            titleVisibility: .visible) {
            Button(CL("復元", "Restore", "恢复", "Restaurar"),
                   role: .destructive) {
                if let url = confirmRestore, let app = selected, !locked {
                    runner.run(store: store, feature: .appData,
                               success: CL("復元しました。対象のアプリを開き直してください。",
                                           "Restored. Reopen the target app.",
                                           "已恢复。请重新打开目标应用。",
                                           "Restaurado. Vuelve a abrir la app.")) { store in
                        try Self.restore(store: store, app: app, backup: url)
                        return nil
                    }
                }
                confirmRestore = nil
            }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) { confirmRestore = nil }
        } message: {
            Text(CL("現在のデータは復元前に自動で退避されます。",
                    "Current data is kept automatically before restoring.",
                    "恢复前会自动保留当前数据。",
                    "Los datos actuales se conservan antes de restaurar."))
        }
    }

    private func reload() {
        let children = (try? FileManager.default.contentsOfDirectory(
            at: root, includingPropertiesForKeys: nil)) ?? []
        backups = children.flatMap { appDir in
            ((try? FileManager.default.contentsOfDirectory(
                at: appDir, includingPropertiesForKeys: nil)) ?? [])
                .map { $0.appendingPathComponent("manifest.json") }
                .filter { FileManager.default.fileExists(atPath: $0.path) }
        }.sorted { $0.path > $1.path }
    }

    private static func container(_ app: AppEntry) throws -> String {
        guard let container = GXCustomizationAccess.launchContainer(
            for: app.identifier) else {
            throw MoreFiles.error("アプリのデータ領域が見つかりませんでした。",
                                  "The app's data container was not found.",
                                  "未找到应用的数据容器。",
                                  "No se encontró el contenedor de datos de la app.")
        }
        return container
    }

    private static func backup(store: Store, app: AppEntry) throws -> String {
        let container = try container(app)
        let stamp = ISO8601DateFormatter().string(from: Date())
            .replacingOccurrences(of: ":", with: "-")
        let destination = Store.supportDirectory
            .appendingPathComponent("AppDataBackups", isDirectory: true)
            .appendingPathComponent(app.identifier, isDirectory: true)
            .appendingPathComponent(stamp, isDirectory: true)
        var total = 0
        for sub in ["Documents", "Library"] {
            let source = container + "/" + sub
            total += try store.withAccessPath(container) {
                try MoreTree.copy(from: source,
                                  to: destination.appendingPathComponent(sub).path)
            }
        }
        let manifest: [String: String] = [
            "identifier": app.identifier, "name": app.name,
            "date": stamp, "files": String(total),
        ]
        try JSONSerialization.data(withJSONObject: manifest)
            .write(to: destination.appendingPathComponent("manifest.json"),
                   options: .atomic)
        return CL("\(app.name)のデータを\(total)件保存しました。",
                  "Saved \(total) files from \(app.name).",
                  "已保存 \(app.name) 的 \(total) 个文件。",
                  "Se guardaron \(total) archivos de \(app.name).")
    }

    @discardableResult
    private static func safetyCopy(store: Store, app: AppEntry,
                                   container: String) throws -> URL {
        let stamp = ISO8601DateFormatter().string(from: Date())
            .replacingOccurrences(of: ":", with: "-")
        let destination = Store.supportDirectory
            .appendingPathComponent("AppDataBackups", isDirectory: true)
            .appendingPathComponent(app.identifier, isDirectory: true)
            .appendingPathComponent("safety-" + stamp, isDirectory: true)
        var total = 0
        for sub in ["Documents", "Library"] {
            total += try store.withAccessPath(container) {
                try MoreTree.copy(from: container + "/" + sub,
                                  to: destination.appendingPathComponent(sub).path)
            }
        }
        try JSONSerialization.data(withJSONObject: [
            "identifier": app.identifier, "name": app.name,
            "date": stamp, "files": String(total), "safety": "true",
        ]).write(to: destination.appendingPathComponent("manifest.json"),
                 options: .atomic)
        return destination
    }

    /// Puts a safety copy back after a failed restore, so a
    /// part-way failure never leaves the app with a half
    /// replaced tree. Returns whether it fully succeeded.
    private static func rollbackToSafety(
        store: Store, container: String, safety: URL) -> Bool {
        var ok = true
        for sub in ["Documents", "Library"] {
            let source = safety.appendingPathComponent(sub).path
            guard FileManager.default.fileExists(atPath: source)
            else { continue }
            let done = (try? store.withAccessPath(container) { () -> Void in
                let destination = container + "/" + sub
                MoreFiles.flushTree(destination)
                if FileManager.default.fileExists(atPath: destination) {
                    try FileManager.default.removeItem(
                        atPath: destination)
                }
                _ = try MoreTree.copy(from: source, to: destination)
            }) != nil
            if !done { ok = false }
        }
        return ok
    }

    private static func restore(store: Store, app: AppEntry,
                                backup manifest: URL) throws {
        let container = try container(app)
        let safety = try safetyCopy(store: store, app: app,
                                    container: container)
        let base = manifest.deletingLastPathComponent()
        do {
            for sub in ["Documents", "Library"] {
                let source = base.appendingPathComponent(sub).path
                guard FileManager.default.fileExists(atPath: source)
                else { continue }
                try store.withAccessPath(container) {
                    let destination = container + "/" + sub
                    MoreFiles.flushTree(destination)
                    if FileManager.default
                        .fileExists(atPath: destination) {
                        try FileManager.default.removeItem(
                            atPath: destination)
                    }
                    _ = try MoreTree.copy(from: source,
                                          to: destination)
                }
            }
        } catch {
            let restored = rollbackToSafety(
                store: store, container: container, safety: safety)
            throw MoreFiles.localizedFailure(error,
                                             restored: restored)
        }
    }

    private static func restoreZip(store: Store, app: AppEntry,
                                   zip: URL) throws {
        let entries = try MoreZip.read(url: zip)
        let container = try container(app)
        try safetyCopy(store: store, app: app, container: container)
        var files: [(String, Data?)] = []
        for entry in entries {
            let parts = entry.name.split(separator: "/").map(String.init)
            guard let index = parts.firstIndex(where: {
                $0 == "Documents" || $0 == "Library"
            }) else { continue }
            let relative = parts[index...].joined(separator: "/")
            guard !relative.contains("..") else { continue }
            files.append((container + "/" + relative, entry.data))
        }
        guard !files.isEmpty else {
            throw MoreFiles.error("ZIPの中にDocumentsやLibraryが見つかりませんでした。",
                                  "No Documents or Library folder was found in the ZIP.",
                                  "ZIP 中未找到 Documents 或 Library 文件夹。",
                                  "No se encontró Documents ni Library en el ZIP.")
        }
        try MoreFiles.writeMany(store: store, feature: "appDataZip",
                                files: files)
    }

    private static func zip(_ manifest: URL) -> URL? {
        let base = manifest.deletingLastPathComponent()
        var entries: [MoreZip.Entry] = []
        for sub in ["Documents", "Library"] {
            entries += (try? MoreZip.entries(
                root: base.appendingPathComponent(sub).path,
                prefix: sub)) ?? []
        }
        if let data = try? Data(contentsOf: manifest) {
            entries.append(MoreZip.Entry(name: "manifest.json", data: data))
        }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(base.lastPathComponent + ".zip")
        guard !entries.isEmpty,
              (try? MoreZip.write(entries: entries, to: url)) != nil
        else { return nil }
        return url
    }
}

// MARK: - 2. Evacuation before signing expires

struct MoreEvacuationView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = MoreRunner()
    @State private var selected: AppEntry?
    @State private var snapshots: [URL] = []
    @State private var confirmRestore: URL?
    @State private var confirmDelete: URL?

    private var root: URL {
        Store.supportDirectory.appendingPathComponent(
            "Evacuations", isDirectory: true)
    }
    private var locked: Bool { !store.dangerousEditingEnabled }

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            MoreAppPicker(selected: $selected)
            Section {
                Text(CL("アプリを選んで、下の「退避」を押してください。",
                        "Choose an app, then tap Evacuate below.",
                        "请选择应用，然后点按下方“暂存”。",
                        "Elige una app y toca Resguardar abajo."))
                    .font(.footnote).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } header: {
                Text(CL("退避", "Evacuate", "暂存", "Resguardar"))
            } footer: {
                Text(CL("APFSの仕組みで容量をほぼ使わずに退避します。ただし、このアプリ自体を削除すると退避したデータも消えます。証明書が切れる前に、ZIPでも保存しておくことをおすすめします。",
                        "Uses APFS cloning so it takes almost no extra space. Deleting this app also deletes the evacuated data, so also save a ZIP before signing expires.",
                        "利用 APFS 克隆，几乎不占额外空间。但删除本应用也会删除暂存数据，建议在签名到期前另存 ZIP。",
                        "Usa clonación APFS y casi no ocupa espacio. Si borras esta app también se borra lo resguardado; guarda también un ZIP."))
            }
            Section {
                if snapshots.isEmpty {
                    Text(CL("退避済みのデータはありません。",
                            "Nothing evacuated yet.",
                            "尚无暂存数据。",
                            "Aún no hay nada resguardado."))
                        .foregroundStyle(.secondary)
                }
                ForEach(snapshots, id: \.path) { url in
                    HStack(spacing: DS.rowSpacing) {
                        VStack(alignment: .leading, spacing: DS.textSpacing) {
                            Text(url.deletingLastPathComponent().lastPathComponent)
                                .lineLimit(1)
                            Text(url.lastPathComponent)
                                .font(.footnote).foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Menu {
                            Button { confirmRestore = url } label: {
                                Label(CL("選択中のアプリへ戻す", "Restore to Selected App",
                                         "恢复到所选应用", "Restaurar en la app elegida"),
                                      systemImage: "arrow.uturn.backward")
                            }
                            .disabled(locked || selected == nil || runner.busy)
                            Button(role: .destructive) {
                                confirmDelete = url
                            } label: {
                                Label(CL("削除", "Delete", "删除", "Eliminar"),
                                      systemImage: "trash")
                            }
                            .disabled(locked || runner.busy)
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .font(.system(size: 21))
                                .foregroundStyle(Color.accentColor)
                                .frame(width: DS.tapTarget, height: DS.tapTarget)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                if runner.busy {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("処理中…", "Working…", "处理中…", "Procesando…"))
                            .foregroundStyle(.secondary)
                    }
                }
                if let message = runner.message {
                    Text(message).font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } header: {
                Text(CL("退避済み", "Evacuated", "已暂存", "Resguardado"))
            } footer: {
                MoreNotice()
            }
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                visible: selected != nil,
                status: selected?.name
                    ?? CL("アプリを選んでください", "Choose an App",
                          "请选择应用", "Elige una app"),
                primaryTitle: CL("退避", "Evacuate", "暂存", "Resguardar"),
                primarySymbol: "lifepreserver.fill",
                disabled: locked || selected == nil,
                busy: runner.busy,
                onPrimary: {
                    guard let app = selected else { return }
                    runner.run(store: store, feature: .evacuation,
                               success: CL("退避しました。",
                                           "Evacuated.",
                                           "已暂存。",
                                           "Resguardado.")) { store in
                        try Self.evacuate(store: store, app: app)
                    }
                })
        }
        .onAppear(perform: reload)
        .onChange(of: runner.busy) { if !$0 { reload() } }
        .confirmationDialog(
            CL("戻しますか？", "Restore?", "要恢复吗？", "¿Restaurar?"),
            isPresented: Binding(get: { confirmRestore != nil },
                                 set: { if !$0 { confirmRestore = nil } }),
            titleVisibility: .visible) {
            Button(CL("戻す", "Restore", "恢复", "Restaurar"),
                   role: .destructive) {
                if let url = confirmRestore, let app = selected, !locked {
                    runner.run(store: store, feature: .evacuation,
                               success: CL("戻しました。対象のアプリを開き直してください。",
                                           "Restored. Reopen the target app.",
                                           "已恢复。请重新打开目标应用。",
                                           "Restaurado. Vuelve a abrir la app.")) { store in
                        try Self.restore(store: store, app: app, snapshot: url)
                        return nil
                    }
                }
                confirmRestore = nil
            }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) { confirmRestore = nil }
        } message: {
            Text(CL("現在のデータは戻す前に自動で退避されます。",
                    "Current data is evacuated automatically first.",
                    "恢复前会自动暂存当前数据。",
                    "Los datos actuales se resguardan antes."))
        }
        .confirmationDialog(
            CL("この退避データを削除しますか？", "Delete This Evacuated Data?",
               "要删除此暂存数据吗？", "¿Eliminar estos datos resguardados?"),
            isPresented: Binding(get: { confirmDelete != nil },
                                 set: { if !$0 { confirmDelete = nil } }),
            titleVisibility: .visible) {
            Button(CL("削除", "Delete", "删除", "Eliminar"),
                   role: .destructive) {
                if let url = confirmDelete, !locked {
                    try? FileManager.default.removeItem(at: url)
                    reload()
                }
                confirmDelete = nil
            }
            .disabled(locked || runner.busy)
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) { confirmDelete = nil }
        } message: {
            Text(CL("削除した退避データは元に戻せません。",
                    "Deleted evacuated data cannot be recovered.",
                    "删除的暂存数据无法恢复。",
                    "Los datos resguardados eliminados no se pueden recuperar."))
        }
    }

    private func reload() {
        let children = (try? FileManager.default.contentsOfDirectory(
            at: root, includingPropertiesForKeys: nil)) ?? []
        snapshots = children.flatMap { appDir in
            (try? FileManager.default.contentsOfDirectory(
                at: appDir, includingPropertiesForKeys: nil)) ?? []
        }.sorted { $0.path > $1.path }
    }

    private static func container(_ app: AppEntry) throws -> String {
        guard let container = GXCustomizationAccess.launchContainer(
            for: app.identifier) else {
            throw MoreFiles.error("アプリのデータ領域が見つかりませんでした。",
                                  "The app's data container was not found.",
                                  "未找到应用的数据容器。",
                                  "No se encontró el contenedor de datos de la app.")
        }
        return container
    }

    private static func evacuate(store: Store, app: AppEntry) throws -> String {
        try evacuateWithDestination(store: store, app: app).message
    }

    private static func evacuateWithDestination(
        store: Store, app: AppEntry)
        throws -> (message: String, destination: URL) {
        let container = try container(app)
        let stamp = ISO8601DateFormatter().string(from: Date())
            .replacingOccurrences(of: ":", with: "-")
        let destination = Store.supportDirectory
            .appendingPathComponent("Evacuations", isDirectory: true)
            .appendingPathComponent(app.identifier, isDirectory: true)
            .appendingPathComponent(stamp, isDirectory: true)
        var total = 0
        for sub in ["Documents", "Library"] {
            total += try store.withAccessPath(container) {
                try MoreTree.copy(
                    from: container + "/" + sub,
                    to: destination.appendingPathComponent(sub).path,
                    clone: true)
            }
        }
        return (CL("\(app.name)のデータを\(total)件退避しました。",
                  "Evacuated \(total) files from \(app.name).",
                  "已暂存 \(app.name) 的 \(total) 个文件。",
                  "Se resguardaron \(total) archivos de \(app.name)."),
                destination)
    }

    private static func restore(store: Store, app: AppEntry,
                                snapshot: URL) throws {
        let safety = try evacuateWithDestination(
            store: store, app: app).destination
        let container = try container(app)
        do {
            for sub in ["Documents", "Library"] {
                let source = snapshot.appendingPathComponent(sub).path
                guard FileManager.default.fileExists(atPath: source)
                else { continue }
                try store.withAccessPath(container) {
                    let destination = container + "/" + sub
                    MoreFiles.flushTree(destination)
                    if FileManager.default
                        .fileExists(atPath: destination) {
                        try FileManager.default.removeItem(
                            atPath: destination)
                    }
                    _ = try MoreTree.copy(from: source,
                                          to: destination,
                                          clone: true)
                }
            }
        } catch {
            // Put the just-evacuated current data back rather
            // than leaving a half-replaced tree.
            var restored = true
            for sub in ["Documents", "Library"] {
                let source = safety.appendingPathComponent(sub).path
                guard FileManager.default.fileExists(atPath: source)
                else { continue }
                let ok = (try? store.withAccessPath(container) { () -> Void in
                    let destination = container + "/" + sub
                    MoreFiles.flushTree(destination)
                    if FileManager.default
                        .fileExists(atPath: destination) {
                        try FileManager.default.removeItem(
                            atPath: destination)
                    }
                    _ = try MoreTree.copy(from: source,
                                          to: destination,
                                          clone: true)
                }) != nil
                if !ok { restored = false }
            }
            throw MoreFiles.localizedFailure(error,
                                             restored: restored)
        }
    }
}

// MARK: - 3. Splash ad cache blocking

struct MoreSplashAdsView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = MoreRunner()
    @State private var selected: AppEntry?
    @State private var found: [String] = []
    @State private var searched = false
    @State private var confirmBlock = false

    private var locked: Bool { !store.dangerousEditingEnabled }
    private static let keywords = [
        "splash", "adcache", "ads_cache", "gdt", "pangle",
        "bytedance", "applovin", "admob", "unityads", "vungle",
        "inmobi", "mopub", "splashad", "launchad",
    ]

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            MoreAppPicker(selected: $selected)
            Section {
                if !searched {
                    Text(CL("アプリを選んで、下の「探す」を押してください。見つかった候補を確認してから封鎖できます。",
                            "Choose an app, then tap Find below. You can review the candidates before blocking them.",
                            "请选择应用，然后点按下方“查找”。确认候选后再封锁。",
                            "Elige una app y toca Buscar abajo. Revisa los candidatos antes de bloquearlos."))
                        .font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else if found.isEmpty {
                    Text(CL("広告キャッシュの候補は見つかりませんでした。",
                            "No ad cache candidates were found.",
                            "未找到广告缓存候选。",
                            "No se encontraron candidatos."))
                        .foregroundStyle(.secondary)
                }
                ForEach(found, id: \.self) { path in
                    Text(path).font(.system(.caption, design: .monospaced))
                        .fixedSize(horizontal: false, vertical: true)
                }
            } header: {
                Text(CL("封鎖", "Block", "封锁", "Bloquear"))
            } footer: {
                Text(CL("封鎖する前に中身を自動でバックアップし、フォルダを書き込み不可にします。対象は主に一部のアプリのため、効かない場合があります。",
                        "Contents are backed up automatically first, then the folders are made read-only. This mainly affects some apps, so it may not work in other cases.",
                        "封锁前会自动备份内容，再将文件夹设为只读。由于主要针对部分应用，其他情况下可能无效。",
                        "Primero se copia el contenido y luego las carpetas quedan de solo lectura. Afecta sobre todo a algunas apps, por lo que puede no surtir efecto en otros casos."))
            }
            MoreRestoreSection(runner: runner, feature: .splashAds,
                               disabled: locked)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                visible: selected != nil,
                status: selected == nil
                    ? CL("アプリを選んでください", "Choose an App",
                         "请选择应用", "Elige una app")
                    : searched
                        ? CL("候補\(found.count)件", "\(found.count) Candidates",
                             "候选 \(found.count) 个", "\(found.count) candidatos")
                        : (selected?.name ?? ""),
                primaryTitle: found.isEmpty
                    ? CL("探す", "Find", "查找", "Buscar")
                    : CL("封鎖", "Block", "封锁", "Bloquear"),
                primarySymbol: found.isEmpty
                    ? "magnifyingglass" : "rectangle.slash",
                destructive: !found.isEmpty,
                disabled: selected == nil || (!found.isEmpty && locked),
                busy: runner.busy,
                onPrimary: {
                    if found.isEmpty { search() }
                    else { confirmBlock = true }
                },
                secondaryTitle: found.isEmpty
                    ? nil : CL("探し直す", "Search Again",
                               "重新查找", "Buscar otra vez"),
                secondarySymbol: found.isEmpty ? nil : "arrow.clockwise",
                secondaryDisabled: selected == nil,
                onSecondary: found.isEmpty ? nil : { search() })
        }
        .onChange(of: selected?.identifier) { _ in
            // Candidates belong to the app they were found in;
            // never block another app's folders by mistake.
            found = []
            searched = false
            confirmBlock = false
        }
        .confirmationDialog(
            CL("封鎖しますか？", "Block?", "要封锁吗？", "¿Bloquear?"),
            isPresented: $confirmBlock, titleVisibility: .visible) {
            Button(CL("封鎖", "Block", "封锁", "Bloquear"),
                   role: .destructive) {
                guard let app = selected else { return }
                let paths = found
                runner.run(store: store, feature: .splashAds,
                           success: CL("封鎖しました。対象のアプリを開き直してください。",
                                       "Blocked. Reopen the target app.",
                                       "已封锁。请重新打开目标应用。",
                                       "Bloqueado. Vuelve a abrir la app.")) { store in
                    try Self.block(store: store, app: app, paths: paths)
                    return nil
                }
            }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
        } message: {
            Text(CL("中身は自動でバックアップされます。下の「変更前の状態に戻す」で戻せます。",
                    "Contents are backed up automatically and can be restored below.",
                    "内容会自动备份，可在下方恢复。",
                    "El contenido se copia y se puede restaurar abajo."))
        }
    }

    private func search() {
        guard let app = selected else { return }
        runner.run(store: store, feature: .splashAds,
                   success: CL("探しました。",
                               "Search finished.",
                               "查找完成。",
                               "Búsqueda terminada.")) { store in
            let result = try Self.find(store: store, app: app)
            await MainActor.run { found = result; searched = true }
            return CL("広告キャッシュの候補が\(result.count)件見つかりました。",
                      "Found \(result.count) ad cache candidates.",
                      "找到 \(result.count) 个广告缓存候选。",
                      "Se encontraron \(result.count) candidatos.")
        }
    }

    private static func find(store: Store, app: AppEntry) throws -> [String] {
        guard let container = GXCustomizationAccess.launchContainer(
            for: app.identifier) else {
            throw MoreFiles.error("アプリのデータ領域が見つかりませんでした。",
                                  "The app's data container was not found.",
                                  "未找到应用的数据容器。",
                                  "No se encontró el contenedor de datos de la app.")
        }
        var result: [String] = []
        for sub in ["Library/Caches", "Documents", "Library"] {
            let root = container + "/" + sub
            let dirs = (try? MoreFiles.directories(
                store: store, root: root, maxDepth: 3)) ?? []
            for dir in dirs {
                let name = (dir as NSString).lastPathComponent.lowercased()
                if keywords.contains(where: { name.contains($0) }) {
                    result.append(dir)
                }
            }
        }
        return Array(Set(result)).sorted()
    }

    private static func block(store: Store, app: AppEntry,
                              paths: [String]) throws {
        guard let container = GXCustomizationAccess.launchContainer(
            for: app.identifier) else { return }
        // Back up every file inside first.
        var files: [String] = []
        for path in paths {
            files += ((try? MoreFiles.scan(store: store, root: path)) ?? [])
                .map(\.path)
        }
        _ = try MoreFiles.backup(store: store, feature: "splashAds",
                                 paths: files)
        try store.withAccessPath(container) {
            for path in paths {
                MoreFiles.flushTree(path)
                let names = (try? FileManager.default
                    .contentsOfDirectory(atPath: path)) ?? []
                for name in names {
                    try? FileManager.default.removeItem(atPath: path + "/" + name)
                    PreferencesCache.flush(path: path + "/" + name)
                }
                try? FileManager.default.setAttributes(
                    [.posixPermissions: 0o555], ofItemAtPath: path)
            }
        }
    }
}

// MARK: - File editor (plist / SQLite / Hex / ZIP)
//
// Reached from the file browser in Tools > Browse: opening a
// file there lands on this screen, so browsing and editing are
// one place. The backup identity stays "fileEditor", so
// backups made from the old separate item still restore here.

struct FileEditorView: View {
    @EnvironmentObject var store: Store
    let entry: FileEntry
    @StateObject private var runner = MoreRunner()
    @State private var data: Data?
    @State private var text = ""
    @State private var plistRows: [(key: String, value: String, kind: String,
                                    kindValue: Store.ValueKind, isReal: Bool)] = []
    @State private var sqliteRows: [String] = []
    @State private var queryText = "SELECT name FROM sqlite_master WHERE type='table'"
    @State private var hexOffset = ""
    @State private var hexByte = ""
    @State private var shareURL: URL?
    @State private var editKey: String?
    @State private var editValue = ""
    @State private var editKind: Store.ValueKind?
    @State private var editIsReal = false
    @State private var plistError: String?
    @State private var confirmWriteQuery = false
    @State private var loadFailed = false
    @State private var loadFinished = false
    @State private var loadedText = ""
    @State private var textTruncated = false
    @State private var textNotUTF8 = false
    @State private var plistLoadFailed = false

    private var locked: Bool { !store.dangerousEditingEnabled }
    private var lowerName: String { entry.name.lowercased() }
    private var isPlist: Bool { lowerName.hasSuffix(".plist") }
    private var isSQLite: Bool {
        lowerName.hasSuffix(".db") || lowerName.hasSuffix(".sqlite")
            || lowerName.hasSuffix(".sqlite3")
    }
    private var isZip: Bool { lowerName.hasSuffix(".zip") }

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            Section {
                LabeledContent(CL("パス", "Path", "路径", "Ruta")) {
                    Text(entry.path)
                        .font(.system(.caption, design: .monospaced))
                        .multilineTextAlignment(.trailing)
                }
                LabeledContent(CL("サイズ", "Size", "大小", "Tamaño"),
                               value: ByteCountFormatter.string(
                                fromByteCount: entry.size, countStyle: .file))
                Button {
                    runner.run(store: store, feature: .fileEditor,
                               success: CL("圧縮しました。",
                                           "Compressed.",
                                           "已压缩。",
                                           "Comprimido.")) { store in
                        guard let data = try MoreFiles.read(
                            store: store, path: entry.path) else {
                            throw MoreFiles.error("ファイルが読み取れませんでした。",
                                                  "The file could not be read.",
                                                  "无法读取文件。",
                                                  "No se pudo leer el archivo.")
                        }
                        let url = Store.supportDirectory
                            .appendingPathComponent("Exports", isDirectory: true)
                            .appendingPathComponent(entry.name + ".zip")
                        try FileManager.default.createDirectory(
                            at: url.deletingLastPathComponent(),
                            withIntermediateDirectories: true)
                        try MoreZip.write(
                            entries: [MoreZip.Entry(name: entry.name, data: data)],
                            to: url)
                        await MainActor.run { shareURL = url }
                        return CL("ZIPを作成しました。下から共有できます。",
                                  "ZIP created. Share it below.",
                                  "已创建 ZIP，可在下方分享。",
                                  "ZIP creado. Compártelo abajo.")
                    }
                } label: {
                    Label(CL("ZIPに圧縮", "Compress to ZIP", "压缩为 ZIP", "Comprimir en ZIP"),
                          systemImage: "archivebox.fill")
                }
                .disabled(runner.busy)
                if isZip {
                    Button {
                        runner.run(store: store, feature: .fileEditor,
                                   success: CL("展開しました。",
                                               "Extracted.",
                                               "已解压。",
                                               "Extraído.")) { store in
                            guard let data = try MoreFiles.read(
                                store: store, path: entry.path) else {
                                throw MoreFiles.error("ファイルが読み取れませんでした。",
                                                      "The file could not be read.",
                                                      "无法读取文件。",
                                                      "No se pudo leer el archivo.")
                            }
                            let temporary = FileManager.default.temporaryDirectory
                                .appendingPathComponent(UUID().uuidString + ".zip")
                            try data.write(to: temporary)
                            defer { try? FileManager.default.removeItem(at: temporary) }
                            let entries = try MoreZip.read(url: temporary)
                            let destination = Store.supportDirectory
                                .appendingPathComponent("Exports", isDirectory: true)
                                .appendingPathComponent(
                                    entry.name + "-extracted", isDirectory: true)
                            for item in entries {
                                guard !item.name.contains("..") else { continue }
                                let url = destination.appendingPathComponent(item.name)
                                try FileManager.default.createDirectory(
                                    at: url.deletingLastPathComponent(),
                                    withIntermediateDirectories: true)
                                try item.data.write(to: url, options: .atomic)
                            }
                            return CL("\(entries.count)件を展開しました。",
                                      "Extracted \(entries.count) files.",
                                      "已解压 \(entries.count) 个文件。",
                                      "Se extrajeron \(entries.count) archivos.")
                        }
                    } label: {
                        Label(CL("ZIPを展開", "Extract ZIP", "解压 ZIP", "Extraer ZIP"),
                              systemImage: "shippingbox.fill")
                    }
                    .disabled(runner.busy)
                }
                if let shareURL {
                    ShareLink(item: shareURL) {
                        Label(CL("ZIPを共有", "Share ZIP", "分享 ZIP", "Compartir ZIP"),
                              systemImage: "square.and.arrow.up")
                    }
                }
            }

            if isPlist {
                Section {
                    if plistLoadFailed {
                        Label(CL("このplistは読み取れなかったため、編集できません。",
                                 "This plist could not be read, so it cannot be edited.",
                                 "无法读取此 plist，因此不能编辑。",
                                 "Este plist no se pudo leer, así que no se puede editar."),
                              systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote).foregroundStyle(.orange)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    ForEach(plistRows, id: \.key) { row in
                        Button {
                            editKey = row.key
                            editValue = row.value
                            editKind = row.kindValue
                            editIsReal = row.isReal
                        } label: {
                            HStack(spacing: DS.rowSpacing) {
                                VStack(alignment: .leading, spacing: DS.textSpacing) {
                                    Text(row.key).foregroundStyle(.primary)
                                        .lineLimit(1).truncationMode(.middle)
                                    Text(row.value).font(.footnote)
                                        .foregroundStyle(.secondary).lineLimit(1)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                Text(row.kind).font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(locked || plistLoadFailed
                                  || row.kindValue == .other)
                    }
                    if plistRows.isEmpty && !plistLoadFailed {
                        Text(CL("項目がありません。", "No items.", "没有项目。", "Sin elementos."))
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("plist")
                } footer: {
                    Text(CL("文字列、数値、ブール値を編集できます。辞書や配列はそのまま保持します。",
                            "Edit strings, numbers and booleans. Dictionaries and arrays are kept as they are.",
                            "可编辑字符串、数值与布尔值。字典与数组保持原样。",
                            "Edita cadenas, números y booleanos. Diccionarios y listas se conservan."))
                }
            } else if isSQLite {
                Section {
                    TextField("SQL", text: $queryText, axis: .vertical)
                        .font(.system(.caption, design: .monospaced))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    ForEach(sqliteRows, id: \.self) { row in
                        Text(row).font(.system(.caption, design: .monospaced))
                            .fixedSize(horizontal: false, vertical: true)
                            .textSelection(.enabled)
                    }
                } header: {
                    Text("SQLite")
                } footer: {
                    Text(CL("読み取りはそのまま実行できます。書き換えるSQLは、変更前のバックアップを作成してから実行します。",
                            "Read queries run directly. Writing SQL first creates a pre-change backup.",
                            "读取查询可直接执行。写入 SQL 会先创建更改前备份。",
                            "Las consultas de lectura se ejecutan directamente. Escribir crea antes una copia."))
                }
            } else {
                Section {
                    if loadFinished && loadFailed {
                        Label(CL("ファイルが読み取れなかったため、保存できません。",
                                 "The file could not be read, so it cannot be saved.",
                                 "无法读取文件，因此不能保存。",
                                 "No se pudo leer el archivo, así que no se puede guardar."),
                              systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote).foregroundStyle(.orange)
                            .fixedSize(horizontal: false, vertical: true)
                    } else if textTruncated {
                        Label(CL("ファイルが大きいため先頭だけを表示しています。切り捨てを防ぐため、保存は無効です。",
                                 "Only the beginning is shown because the file is large. Saving is disabled to prevent truncation.",
                                 "文件较大，仅显示开头。为防止截断，已禁用保存。",
                                 "Solo se muestra el principio porque el archivo es grande. Guardar está desactivado para evitar truncarlo."),
                              systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote).foregroundStyle(.orange)
                            .fixedSize(horizontal: false, vertical: true)
                    } else if textNotUTF8 {
                        Label(CL("UTF-8のテキストとして読み取れなかったため、保存できません。",
                                 "This could not be read as UTF-8 text, so it cannot be saved.",
                                 "无法以 UTF-8 文本读取，因此不能保存。",
                                 "No se pudo leer como texto UTF-8, así que no se puede guardar."),
                              systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote).foregroundStyle(.orange)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    TextEditor(text: $text)
                        .font(.system(.caption, design: .monospaced))
                        .frame(minHeight: 180)
                        .disabled(!canSaveText)
                } header: {
                    Text(CL("テキスト", "Text", "文本", "Texto"))
                }
            }

            Section {
                Text(hexPreview)
                    .font(.system(.caption, design: .monospaced))
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                HStack(spacing: DS.rowSpacing) {
                    TextField(CL("位置（10進数）", "Offset (decimal)",
                                 "偏移（十进制）", "Posición (decimal)"),
                              text: $hexOffset)
                        .keyboardType(.numberPad)
                    TextField(CL("値（16進数）", "Value (hex)",
                                 "值（十六进制）", "Valor (hex)"),
                              text: $hexByte)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                }
                Button {
                    saveHex()
                } label: {
                    Label(CL("1バイトを書き換える", "Write One Byte",
                             "写入一个字节", "Escribir un byte"),
                          systemImage: "pencil")
                }
                .disabled(locked || runner.busy || loadFailed || !loadFinished)
            } header: {
                Text("Hex")
            } footer: {
                Text(CL("先頭から最大512バイトを表示します。書き換える前に自動でバックアップを作成します。",
                        "Shows up to the first 512 bytes. A backup is created before writing.",
                        "显示开头最多 512 字节。写入前会自动备份。",
                        "Muestra hasta los primeros 512 bytes. Se crea una copia antes de escribir."))
            }

            MoreRestoreSection(runner: runner, feature: .fileEditor,
                               disabled: locked)
                .alert(CL("保存できません", "Cannot Save", "无法保存", "No se puede guardar"),
                       isPresented: Binding(get: { plistError != nil },
                                            set: { if !$0 { plistError = nil } })) {
                    Button("OK") { plistError = nil }
                } message: {
                    Text(plistError ?? "")
                }
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            // The main action depends on the file kind: text
            // saves, SQLite runs. plist values are edited one
            // at a time from their rows, and Hex writes one
            // byte from its own section, so neither gets a bar
            // that would mean something else.
            if isSQLite {
                MoreActionBar(
                    status: isReadOnlyQuery
                        ? CL("読み取りのみ", "Read Only", "只读", "Solo lectura")
                        : CL("書き込むSQL", "Writing SQL",
                             "写入 SQL", "SQL de escritura"),
                    primaryTitle: CL("実行", "Run", "执行", "Ejecutar"),
                    primarySymbol: "play.fill",
                    destructive: !isReadOnlyQuery,
                    disabled: locked && !isReadOnlyQuery,
                    busy: runner.busy,
                    onPrimary: {
                        if isReadOnlyQuery { runQuery() }
                        else { confirmWriteQuery = true }
                    })
            } else if !isPlist {
                MoreActionBar(
                    visible: text != loadedText,
                    status: !canSaveText
                        ? CL("保存できません", "Cannot Save",
                             "无法保存", "No se puede guardar")
                        : text == loadedText
                            ? CL("変更はありません", "No Changes",
                                 "没有更改", "Sin cambios")
                            : CL("変更があります", "Unsaved Changes",
                                 "有未保存的更改", "Cambios sin guardar"),
                    primaryTitle: CL("保存", "Save", "保存", "Guardar"),
                    primarySymbol: "square.and.arrow.down.fill",
                    disabled: locked || !canSaveText || text == loadedText,
                    busy: runner.busy,
                    onPrimary: { saveText() })
            }
        }
        .navigationTitle(entry.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: load)
        .alert(CL("値を編集", "Edit Value", "编辑值", "Editar valor"),
               isPresented: Binding(get: { editKey != nil },
                                    set: { if !$0 { editKey = nil } })) {
            TextField(CL("値", "Value", "值", "Valor"), text: $editValue)
            Button(CL("保存", "Save", "保存", "Guardar")) { savePlist() }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) { editKey = nil }
        } message: {
            Text((editKey ?? "") + "\n" + editHint)
        }
        .confirmationDialog(
            CL("書き込むSQLを実行しますか？", "Run Writing SQL?",
               "要执行写入 SQL 吗？", "¿Ejecutar SQL de escritura?"),
            isPresented: $confirmWriteQuery, titleVisibility: .visible) {
            Button(CL("実行", "Run", "执行", "Ejecutar"),
                   role: .destructive) { runQuery() }
                .disabled(locked || runner.busy)
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
        } message: {
            Text(CL("このSQLはデータベースを変更します。実行前に自動でバックアップを作成します。\n\(queryText)",
                    "This SQL changes the database. A backup is created automatically first.\n\(queryText)",
                    "此 SQL 会更改数据库。执行前会自动创建备份。\n\(queryText)",
                    "Este SQL cambia la base de datos. Primero se crea una copia automáticamente.\n\(queryText)"))
        }
    }

    private var canSaveText: Bool {
        loadFinished && !loadFailed && !textTruncated && !textNotUTF8
    }

    private var editHint: String {
        switch editKind {
        case .boolean:
            return CL("ブール値です。true、false、1、0、yes、noのいずれかを入力してください。",
                      "A boolean. Enter true, false, 1, 0, yes or no.",
                      "布尔值。请输入 true、false、1、0、yes 或 no。",
                      "Un booleano. Escribe true, false, 1, 0, yes o no.")
        case .number where editIsReal:
            return CL("実数です。例：1.5、-0.25",
                      "A real number, for example 1.5 or -0.25.",
                      "实数，例如 1.5 或 -0.25。",
                      "Un número real, por ejemplo 1.5 o -0.25.")
        case .number:
            return CL("整数です。例：42、-3",
                      "An integer, for example 42 or -3.",
                      "整数，例如 42 或 -3。",
                      "Un entero, por ejemplo 42 o -3.")
        case .string:
            return CL("文字列です。そのまま保存されます。",
                      "A string. It is saved exactly as entered.",
                      "字符串，将按输入原样保存。",
                      "Una cadena. Se guarda tal como se escribe.")
        default:
            return CL("この型はここでは編集できません。",
                      "This type cannot be edited here.",
                      "此类型不能在此编辑。",
                      "Este tipo no se puede editar aquí.")
        }
    }

    /// Only plain reads run without the lock and confirmation.
    /// A PRAGMA that assigns a value (PRAGMA user_version = 5,
    /// PRAGMA journal_mode(WAL), PRAGMA foreign_keys(ON), …)
    /// writes, so it is treated like any other writing SQL;
    /// only the bare form and known inspection PRAGMAs read.
    private var isReadOnlyQuery: Bool {
        var sql = queryText.trimmingCharacters(in: .whitespacesAndNewlines)
        // Leading comments and semicolons do not change the verb.
        while true {
            if sql.hasPrefix("--"),
               let newline = sql.firstIndex(of: "\n") {
                sql = String(sql[sql.index(after: newline)...])
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            } else if sql.hasPrefix("/*"),
                      let end = sql.range(of: "*/") {
                sql = String(sql[end.upperBound...])
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            } else if sql.hasPrefix(";") {
                sql = String(sql.dropFirst())
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            } else { break }
        }
        let upper = sql.uppercased()
        func word(_ verb: String) -> Bool {
            upper == verb || upper.hasPrefix(verb + " ")
                || upper.hasPrefix(verb + "\t") || upper.hasPrefix(verb + "\n")
                || upper.hasPrefix(verb + "(")
        }
        if word("SELECT") || word("VALUES") || word("EXPLAIN") {
            return true
        }
        if word("WITH") {
            // A common table expression can still end in a write.
            let writes = ["INSERT", "UPDATE", "DELETE", "REPLACE"]
            let tokens = upper.split { !$0.isLetter && $0 != "_" }
                .map(String.init)
            return !tokens.contains { writes.contains($0) }
                && tokens.contains("SELECT")
        }
        guard word("PRAGMA") else { return false }
        let body = String(upper.dropFirst("PRAGMA".count))
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if body.contains("=") { return false }
        let name = body.prefix { $0.isLetter || $0 == "_" }
        if body.dropFirst(name.count)
            .trimmingCharacters(in: .whitespaces).hasPrefix("(") {
            // PRAGMA name(value) assigns, except for inspections.
            let inspections: Set<String> = [
                "TABLE_INFO", "TABLE_XINFO", "INDEX_LIST", "INDEX_INFO",
                "INDEX_XINFO", "FOREIGN_KEY_LIST", "INTEGRITY_CHECK",
                "QUICK_CHECK", "FOREIGN_KEY_CHECK",
            ]
            return inspections.contains(String(name))
        }
        return !name.isEmpty
    }

    private var hexPreview: String {
        guard let data else {
            return CL("読み込み中…", "Loading…", "加载中…", "Cargando…")
        }
        let slice = data.prefix(512)
        var lines: [String] = []
        var index = 0
        while index < slice.count {
            let chunk = slice[index..<min(index + 16, slice.count)]
            let hex = chunk.map { String(format: "%02X", $0) }
                .joined(separator: " ")
            lines.append(String(format: "%08X  %@", index, hex))
            index += 16
        }
        return lines.joined(separator: "\n")
    }

    private func load() {
        guard !loadFinished else { return }
        let store = self.store
        let path = entry.path
        Task.detached(priority: .userInitiated) {
            let loaded: Data?
            do { loaded = try MoreFiles.read(store: store, path: path) }
            catch { loaded = nil }
            await MainActor.run { applyLoaded(loaded) }
        }
    }

    /// Applies freshly read bytes to every editor. A failed read
    /// is kept distinct from an empty file so saving can never
    /// silently replace unread content with nothing.
    @MainActor
    private func applyLoaded(_ loaded: Data?) {
        loadFinished = true
        guard let loaded else {
            loadFailed = true
            data = nil
            text = ""
            loadedText = ""
            textTruncated = false
            textNotUTF8 = false
            plistRows = []
            plistLoadFailed = isPlist
            return
        }
        loadFailed = false
        data = loaded
        textTruncated = loaded.count > 200_000
        if let decoded = String(data: loaded.prefix(200_000),
                                encoding: .utf8) {
            text = decoded
            loadedText = decoded
            textNotUTF8 = false
        } else {
            text = ""
            loadedText = ""
            textNotUTF8 = true
        }
        if isPlist {
            if let object = try? PropertyListSerialization.propertyList(
                    from: loaded, options: [], format: nil),
               let dict = object as? [String: Any] {
                plistLoadFailed = false
                plistRows = dict.keys.sorted().map { key in
                    let value = dict[key]
                    let kind = Store.valueKind(of: value)
                    var isReal = false
                    if let number = value as? NSNumber,
                       CFGetTypeID(number) != CFBooleanGetTypeID() {
                        isReal = CFNumberIsFloatType(number as CFNumber)
                    }
                    // Show editable values exactly, not the
                    // shortened description used for display.
                    let shown: String
                    switch kind {
                    case .boolean:
                        shown = (value as? NSNumber)?.boolValue == true
                            ? "true" : "false"
                    case .number:
                        shown = (value as? NSNumber)?.stringValue ?? ""
                    case .string:
                        shown = value as? String ?? ""
                    case .other:
                        shown = Store.describe(value)
                    }
                    return (key, shown, kind.label, kind, isReal)
                }
            } else {
                plistLoadFailed = true
                plistRows = []
            }
        }
    }

    /// Re-reads the file after a save so the screen shows what
    /// is actually on disk. Returns a note when the re-read
    /// failed even though the save itself succeeded.
    private func reloadAfterSave(store: Store) async -> String? {
        let loaded: Data?
        do { loaded = try MoreFiles.read(store: store, path: entry.path) }
        catch { loaded = nil }
        await MainActor.run { applyLoaded(loaded) }
        return loaded == nil
            ? CL("保存しましたが、保存後の再読み込みに失敗しました。",
                 "Saved, but re-reading the file afterwards failed.",
                 "已保存，但保存后重新读取失败。",
                 "Se guardó, pero la relectura posterior falló.")
            : nil
    }

    private func saveText() {
        guard canSaveText else { return }
        let newText = text
        runner.run(store: store, feature: .fileEditor,
                   success: CL("保存しました。", "Saved.", "已保存。", "Guardado.")) { store in
            try MoreFiles.write(store: store, feature: "fileEditor",
                                path: entry.path, data: Data(newText.utf8))
            return await reloadAfterSave(store: store)
        }
    }

    private func saveHex() {
        guard let offset = Int(hexOffset.filter { $0.isNumber }),
              let byte = UInt8(hexByte.trimmingCharacters(
                in: .whitespaces), radix: 16) else {
            runner.message = CL("位置と値を正しく入力してください。",
                                "Enter a valid offset and value.",
                                "请输入有效的偏移与值。",
                                "Introduce una posición y un valor válidos.")
            return
        }
        runner.run(store: store, feature: .fileEditor,
                   success: CL("書き換えました。", "Written.", "已写入。", "Escrito.")) { store in
            guard var current = try MoreFiles.read(
                store: store, path: entry.path), offset < current.count else {
                throw MoreFiles.error("位置がファイルの範囲外です。",
                                      "The offset is outside the file.",
                                      "偏移超出文件范围。",
                                      "La posición está fuera del archivo.")
            }
            current[offset] = byte
            try MoreFiles.write(store: store, feature: "fileEditor",
                                path: entry.path, data: current)
            return await reloadAfterSave(store: store)
        }
    }

    private func savePlist() {
        guard let key = editKey, let kind = editKind else { return }
        let raw = editValue
        let isReal = editIsReal
        editKey = nil
        // Validate strictly by the value's own type first.
        // Nothing is silently converted: text that is not a
        // valid boolean / integer / real number is an error,
        // never a guessed replacement.
        let converted: Any
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        switch kind {
        case .boolean:
            switch trimmed.lowercased() {
            case "true", "1", "yes": converted = NSNumber(value: true)
            case "false", "0", "no": converted = NSNumber(value: false)
            default:
                plistError = CL("ブール値として読み取れませんでした。true、false、1、0、yes、noのいずれかを入力してください。何も変更していません。",
                                "That is not a boolean. Enter true, false, 1, 0, yes or no. Nothing was changed.",
                                "无法将其读作布尔值。请输入 true、false、1、0、yes 或 no。未做任何更改。",
                                "Eso no es un booleano. Escribe true, false, 1, 0, yes o no. No se cambió nada.")
                return
            }
        case .number where isReal:
            let pattern = "^[+-]?(\\d+(\\.\\d*)?|\\.\\d+)([eE][+-]?\\d+)?$"
            guard trimmed.range(of: pattern, options: .regularExpression) != nil,
                  let number = Double(trimmed), number.isFinite else {
                plistError = CL("実数として読み取れませんでした。例：1.5、-0.25。何も変更していません。",
                                "That is not a real number, for example 1.5 or -0.25. Nothing was changed.",
                                "无法将其读作实数，例如 1.5 或 -0.25。未做任何更改。",
                                "Eso no es un número real, por ejemplo 1.5 o -0.25. No se cambió nada.")
                return
            }
            converted = NSNumber(value: number)
        case .number:
            let pattern = "^[+-]?\\d+$"
            guard trimmed.range(of: pattern, options: .regularExpression) != nil,
                  let number = Int64(trimmed) else {
                plistError = CL("整数として読み取れませんでした。例：42、-3。何も変更していません。",
                                "That is not an integer, for example 42 or -3. Nothing was changed.",
                                "无法将其读作整数，例如 42 或 -3。未做任何更改。",
                                "Eso no es un entero, por ejemplo 42 o -3. No se cambió nada.")
                return
            }
            converted = NSNumber(value: number)
        case .string:
            converted = raw
        case .other:
            plistError = CL("この型はここでは編集できません。何も変更していません。",
                            "This type cannot be edited here. Nothing was changed.",
                            "此类型不能在此编辑。未做任何更改。",
                            "Este tipo no se puede editar aquí. No se cambió nada.")
            return
        }
        final class Applied { var value = false }
        let applied = Applied()
        runner.run(store: store, feature: .fileEditor,
                   success: CL("保存しました。", "Saved.", "已保存。", "Guardado.")) { store in
            try MoreFiles.editPlist(store: store, feature: "fileEditor",
                                    path: entry.path) { dict in
                // The value may have changed type since it was
                // loaded; refuse instead of overwriting blindly.
                guard Store.valueKind(of: dict[key]) == kind else {
                    return false
                }
                dict[key] = converted
                applied.value = true
                return true
            }
            guard applied.value else {
                throw MoreFiles.error("値の型が変わっていたため、保存しませんでした。再読み込みしてからやり直してください。",
                                      "The value's type had changed, so it was not saved. Reload and try again.",
                                      "值的类型已改变，因此未保存。请重新加载后再试。",
                                      "El tipo del valor había cambiado, así que no se guardó. Vuelve a cargarlo e inténtalo de nuevo.")
            }
            return await reloadAfterSave(store: store)
        }
    }

    private func runQuery() {
        let sql = queryText
        let readOnly = isReadOnlyQuery
        runner.run(store: store, feature: .fileEditor,
                   success: CL("実行しました。", "Done.", "已执行。", "Hecho.")) { store in
            if !readOnly {
                _ = try MoreFiles.backup(store: store, feature: "fileEditor",
                                         paths: [entry.path])
            }
            let rows = try MoreSQLite.query(
                store: store, path: entry.path, sql: sql,
                readOnly: readOnly)
            if !readOnly { PreferencesCache.flush(path: entry.path) }
            await MainActor.run { sqliteRows = rows }
            return CL("\(rows.count)行を表示しています。",
                      "Showing \(rows.count) rows.",
                      "正在显示 \(rows.count) 行。",
                      "Mostrando \(rows.count) filas.")
        }
    }
}

/// Minimal SQLite access through the system library, so no
/// extra linking is needed.
enum MoreSQLite {
    private typealias OpenFn = @convention(c) (
        UnsafePointer<CChar>, UnsafeMutablePointer<OpaquePointer?>,
        Int32, UnsafePointer<CChar>?) -> Int32
    private typealias PrepareFn = @convention(c) (
        OpaquePointer?, UnsafePointer<CChar>, Int32,
        UnsafeMutablePointer<OpaquePointer?>,
        UnsafeMutablePointer<UnsafePointer<CChar>?>?) -> Int32
    private typealias StepFn = @convention(c) (OpaquePointer?) -> Int32
    private typealias ColumnCountFn = @convention(c) (OpaquePointer?) -> Int32
    private typealias ColumnTextFn = @convention(c) (
        OpaquePointer?, Int32) -> UnsafePointer<UInt8>?
    private typealias FinalizeFn = @convention(c) (OpaquePointer?) -> Int32
    private typealias CloseFn = @convention(c) (OpaquePointer?) -> Int32
    private typealias ErrmsgFn = @convention(c) (
        OpaquePointer?) -> UnsafePointer<CChar>?

    private static func symbol<T>(_ name: String, as type: T.Type) -> T? {
        guard let handle = dlopen("/usr/lib/libsqlite3.dylib", RTLD_NOW),
              let pointer = dlsym(handle, name) else { return nil }
        return unsafeBitCast(pointer, to: type)
    }

    static func query(store: Store, path: String, sql: String,
                      readOnly: Bool, limit: Int = 200) throws -> [String] {
        guard let open = symbol("sqlite3_open_v2", as: OpenFn.self),
              let prepare = symbol("sqlite3_prepare_v2", as: PrepareFn.self),
              let step = symbol("sqlite3_step", as: StepFn.self),
              let columnCount = symbol("sqlite3_column_count",
                                       as: ColumnCountFn.self),
              let columnText = symbol("sqlite3_column_text",
                                      as: ColumnTextFn.self),
              let finalize = symbol("sqlite3_finalize", as: FinalizeFn.self),
              let close = symbol("sqlite3_close", as: CloseFn.self),
              let errmsg = symbol("sqlite3_errmsg", as: ErrmsgFn.self)
        else {
            throw MoreFiles.error("SQLiteが利用できませんでした。",
                                  "SQLite was not available.",
                                  "SQLite 不可用。",
                                  "SQLite no estaba disponible.")
        }
        let parent = (path as NSString).deletingLastPathComponent
        return try store.withAccessPath(parent) {
            var database: OpaquePointer?
            let flags: Int32 = readOnly ? 0x1 : 0x2 // READONLY / READWRITE
            guard path.withCString({ open($0, &database, flags, nil) }) == 0,
                  let database else {
                throw MoreFiles.error("SQLiteファイルを開けませんでした。",
                                      "Could not open the SQLite file.",
                                      "无法打开 SQLite 文件。",
                                      "No se pudo abrir el archivo SQLite.")
            }
            defer { _ = close(database) }
            var statement: OpaquePointer?
            let prepared = sql.withCString {
                prepare(database, $0, -1, &statement, nil)
            }
            guard prepared == 0, let statement else {
                let message = errmsg(database).map { String(cString: $0) } ?? ""
                throw MoreFiles.error("SQLを実行できませんでした。\(message)",
                                      "Could not run the SQL. \(message)",
                                      "无法执行 SQL。\(message)",
                                      "No se pudo ejecutar el SQL. \(message)")
            }
            defer { _ = finalize(statement) }
            var rows: [String] = []
            while rows.count < limit {
                let result = step(statement)
                if result == 100 { // ROW
                    let count = columnCount(statement)
                    var values: [String] = []
                    for index in 0..<count {
                        if let text = columnText(statement, index) {
                            values.append(text.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) })
                        } else {
                            values.append("NULL")
                        }
                    }
                    rows.append(values.joined(separator: " | "))
                } else if result == 101 { // DONE
                    break
                } else {
                    let message = errmsg(database).map {
                        String(cString: $0)
                    } ?? ""
                    throw MoreFiles.error("SQLを実行できませんでした。\(message)",
                                          "Could not run the SQL. \(message)",
                                          "无法执行 SQL。\(message)",
                                          "No se pudo ejecutar el SQL. \(message)")
                }
            }
            return rows
        }
    }
}

// MARK: - 5. Wi-Fi file sharing

@MainActor
final class MoreWiFiServer: ObservableObject {
    /// Sharing always stops itself after ten minutes.
    static let autoStopInterval: TimeInterval = 600
    @Published var running = false
    @Published var pin = ""
    @Published var address = ""
    @Published var message: String?
    /// Bumped whenever a file arrives from the computer, so
    /// the screen list can refresh itself.
    @Published var revision = 0
    @Published var endsAt: Date?

    private var listener: NWListener?
    private var starting = false
    private var stopTimer: Timer?
    private let port: UInt16 = 18080

    nonisolated var folder: URL {
        Store.supportDirectory.appendingPathComponent(
            "WiFiShare", isDirectory: true)
    }
    /// Serialises choosing a free name and writing the file,
    /// so an upload and a locally added file cannot pick the
    /// same destination.
    private nonisolated static let folderLock = NSLock()

    func start() {
        // `running` only turns true once the listener is
        // ready, so guard the whole starting phase too:
        // rapid taps must not create several listeners.
        guard !running, !starting else { return }
        starting = true
        try? FileManager.default.createDirectory(
            at: folder, withIntermediateDirectories: true)
        pin = String(format: "%06d", Int.random(in: 0...999_999))
        do {
            let parameters = NWParameters.tcp
            parameters.allowLocalEndpointReuse = true
            let listener = try NWListener(
                using: parameters,
                on: NWEndpoint.Port(rawValue: port)!)
            self.listener = listener
            listener.newConnectionHandler = { [weak self] connection in
                Task { @MainActor in self?.handle(connection) }
            }
            listener.stateUpdateHandler = { [weak self, weak listener] state in
                Task { @MainActor in
                    // A late failure from a listener that was
                    // already replaced must not stop the
                    // current server.
                    guard let self, self.listener === listener
                    else { return }
                    switch state {
                    case .ready:
                        self.starting = false
                        self.running = true
                        self.address = Self.localAddress() ?? ""
                    case .failed(let error):
                        self.message = localizedFailureText(error)
                        self.stop()
                    case .cancelled:
                        self.starting = false
                    default:
                        break
                    }
                }
            }
            listener.start(queue: .main)
            // Automatic stop after ten minutes, always.
            endsAt = Date().addingTimeInterval(
                Self.autoStopInterval)
            stopTimer?.invalidate()
            stopTimer = Timer.scheduledTimer(
                withTimeInterval: Self.autoStopInterval,
                repeats: false) { [weak self] _ in
                Task { @MainActor in self?.stop() }
            }
        } catch {
            starting = false
            message = localizedFailureText(error)
        }
    }

    func stop() {
        listener?.cancel()
        listener = nil
        starting = false
        stopTimer?.invalidate()
        stopTimer = nil
        running = false
        pin = ""
        address = ""
        endsAt = nil
    }

    /// A destination inside the shared folder that never
    /// overwrites a file already there: "name 2.ext",
    /// "name 3.ext", and so on.
    nonisolated func uniqueDestination(for preferredName: String) -> URL {
        try? FileManager.default.createDirectory(
            at: folder, withIntermediateDirectories: true)
        let safe = (preferredName as NSString).lastPathComponent
        let base = safe.isEmpty ? "file" : safe
        var candidate = folder.appendingPathComponent(base)
        guard FileManager.default.fileExists(atPath: candidate.path)
        else { return candidate }
        let stem = (base as NSString).deletingPathExtension
        let ext = (base as NSString).pathExtension
        var number = 2
        while true {
            let name = ext.isEmpty ? "\(stem) \(number)"
                : "\(stem) \(number).\(ext)"
            candidate = folder.appendingPathComponent(name)
            if !FileManager.default.fileExists(atPath: candidate.path) {
                return candidate
            }
            number += 1
        }
    }

    /// Copies a chosen file into the shared folder. The
    /// original is never changed. Folders are refused, so
    /// everything in the shared folder can be opened or
    /// downloaded from the computer as one file.
    @discardableResult
    nonisolated func addFile(at source: URL) throws -> String {
        let values = try source.resourceValues(
            forKeys: [.isDirectoryKey])
        guard values.isDirectory != true else {
            throw MoreFiles.error(
                "フォルダは共有できません。中のファイルを選んでください。",
                "Folders cannot be shared. Choose the files inside.",
                "不能共享文件夹。请选择其中的文件。",
                "No se pueden compartir carpetas. Elige los archivos de dentro.")
        }
        Self.folderLock.lock()
        defer { Self.folderLock.unlock() }
        let destination = uniqueDestination(
            for: source.lastPathComponent)
        try FileManager.default.copyItem(at: source, to: destination)
        return destination.lastPathComponent
    }

    @discardableResult
    nonisolated func addData(_ data: Data, preferredName: String) throws -> String {
        Self.folderLock.lock()
        defer { Self.folderLock.unlock() }
        let destination = uniqueDestination(for: preferredName)
        try data.write(to: destination, options: .atomic)
        return destination.lastPathComponent
    }

    nonisolated func addUpload(_ data: Data,
                               preferredName: String) throws {
        _ = try addData(data, preferredName: preferredName)
    }

    private func handle(_ connection: NWConnection) {
        connection.start(queue: .main)
        receive(connection, buffer: Data())
    }

    private func receive(_ connection: NWConnection, buffer: Data) {
        connection.receive(minimumIncompleteLength: 1,
                           maximumLength: 1_048_576) { [weak self] data, _, isComplete, _ in
            Task { @MainActor in
                guard let self else { return }
                var all = buffer
                if let data { all.append(data) }
                if let headerEnd = all.range(of: Data("\r\n\r\n".utf8)) {
                    let header = String(
                        data: all[..<headerEnd.lowerBound],
                        encoding: .utf8) ?? ""
                    let length = Self.contentLength(header)
                    let bodyStart = headerEnd.upperBound
                    // Refuse oversized uploads from the header
                    // alone, before the body is received, and
                    // never buffer more than the declared
                    // length plus the header.
                    guard length >= 0, length <= 200_000_000 else {
                        self.send(connection,
                                  status: "413 Content Too Large",
                                  body: Data())
                        return
                    }
                    if all.count - bodyStart >= length {
                        let body = Data(
                            all[bodyStart..<(bodyStart + length)])
                        self.respond(connection, header: header, body: body)
                        return
                    }
                    if isComplete {
                        connection.cancel()
                        return
                    }
                } else if all.count > 65_536 {
                    // No header terminator within a sane size.
                    self.send(connection, status: "400 Bad Request",
                              body: Data())
                    return
                }
                if isComplete {
                    connection.cancel()
                } else {
                    self.receive(connection, buffer: all)
                }
            }
        }
    }

    private static func contentLength(_ header: String) -> Int {
        for line in header.split(separator: "\r\n") {
            let parts = line.split(separator: ":", maxSplits: 1)
            if parts.count == 2,
               parts[0].lowercased() == "content-length" {
                return Int(parts[1].trimmingCharacters(
                    in: .whitespaces)) ?? -1
            }
        }
        return 0
    }

    private func respond(_ connection: NWConnection,
                         header: String, body: Data) {
        let firstLine = header.split(separator: "\r\n").first.map(String.init) ?? ""
        let parts = firstLine.split(separator: " ").map(String.init)
        guard parts.count >= 2 else {
            send(connection, status: "400 Bad Request", body: Data())
            return
        }
        let method = parts[0]
        let target = parts[1]
        let components = URLComponents(string: "http://local" + target)
        // A repeated query name must not trap: the first
        // value wins, as with the PIN check below.
        let query = Dictionary(
            (components?.queryItems ?? []).map { ($0.name, $0.value ?? "") },
            uniquingKeysWith: { first, _ in first })
        guard query["pin"] == pin, !pin.isEmpty else {
            send(connection, status: "403 Forbidden",
                 body: Data("PIN required".utf8))
            return
        }
        let path = components?.path ?? "/"
        if method == "GET", path == "/" {
            let folder = self.folder
            let pin = self.pin
            Task.detached(priority: .userInitiated) { [weak self] in
                let html = Self.indexHTML(folder: folder, pin: pin)
                await MainActor.run {
                    self?.send(connection, status: "200 OK",
                               contentType: "text/html; charset=utf-8",
                               body: Data(html.utf8))
                }
            }
        } else if method == "GET",
                  path == "/download" || path == "/open",
                  let name = query["name"] {
            // "/open" shows the file in the browser (photos,
            // videos, PDFs and text open as they are);
            // "/download" always saves it. The file name is
            // sent percent-encoded, so names in any language
            // survive the trip to the computer.
            let safe = (name as NSString).lastPathComponent
            let url = folder.appendingPathComponent(safe)
            let isDirectory = (try? url.resourceValues(
                forKeys: [.isDirectoryKey]))?.isDirectory == true
            let fileSize = (try? url.resourceValues(
                forKeys: [.fileSizeKey]))?.fileSize
            if !isDirectory, let fileSize,
               let handle = FileHandle(forReadingAtPath: url.path) {
                let disposition = path == "/open" ? "inline" : "attachment"
                let allowed = CharacterSet.alphanumerics
                    .union(CharacterSet(charactersIn: "-._~"))
                let encoded = safe.addingPercentEncoding(
                    withAllowedCharacters: allowed) ?? safe
                let mime = UTType(
                    filenameExtension: url.pathExtension)?
                    .preferredMIMEType ?? "application/octet-stream"
                sendFile(connection, handle: handle,
                         contentType: mime, size: fileSize,
                         extra: "Content-Disposition: \(disposition); filename*=UTF-8''\(encoded)\r\n")
            } else {
                send(connection, status: "404 Not Found", body: Data())
            }
        } else if method == "PUT", path == "/upload",
                  let name = query["name"] {
            let safe = (name as NSString).lastPathComponent
            guard !safe.isEmpty, body.count <= 200_000_000 else {
                send(connection, status: "400 Bad Request", body: Data())
                return
            }
            // Never overwrite a file already shared from
            // this device; the new one gets its own name.
            // Writing up to 200 MB happens off the main actor.
            Task.detached(priority: .userInitiated) { [weak self] in
                var ok = false
                if let self {
                    ok = (try? self.addUpload(
                        body, preferredName: safe)) != nil
                }
                await MainActor.run {
                    guard let self else {
                        connection.cancel()
                        return
                    }
                    if ok {
                        self.revision += 1
                        self.send(connection, status: "200 OK",
                                  body: Data("OK".utf8))
                    } else {
                        self.send(connection,
                                  status: "500 Internal Server Error",
                                  body: Data())
                    }
                }
            }
        } else {
            send(connection, status: "404 Not Found", body: Data())
        }
    }

    private nonisolated static func htmlEscaped(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    /// The page the computer sees: every shared file can be
    /// opened in the browser or downloaded, and files can be
    /// sent back the other way, several at once. Labels use
    /// the language selected in the app.
    private nonisolated static func indexHTML(folder: URL,
                                              pin: String) -> String {
        let listed = ((try? FileManager.default.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey]))
            ?? []).compactMap { url -> (name: String, size: Int)? in
            let values = try? url.resourceValues(
                forKeys: [.isDirectoryKey, .fileSizeKey])
            guard values?.isDirectory != true else { return nil }
            return (url.lastPathComponent, values?.fileSize ?? 0)
        }.sorted { $0.name < $1.name }
        let names = listed.map(\.name)
        let sizes = Dictionary(uniqueKeysWithValues: listed.map { ($0.name, $0.size) })
        let openLabel = CL("開く", "Open", "打开", "Abrir")
        let downloadLabel = CL("ダウンロード", "Download",
                               "下载", "Descargar")
        let items = names.map { name -> String in
            let allowed = CharacterSet.alphanumerics
                .union(CharacterSet(charactersIn: "-._~"))
            let encoded = name.addingPercentEncoding(
                withAllowedCharacters: allowed) ?? name
            let size = sizes[name] ?? 0
            let sizeText = ByteCountFormatter.string(
                fromByteCount: Int64(size), countStyle: .file)
            return "<li><span class=\"name\">\(Self.htmlEscaped(name))</span>"
                + "<span class=\"size\">\(sizeText)</span>"
                + "<a href=\"/open?pin=\(pin)&name=\(encoded)\">\(openLabel)</a>"
                + "<a href=\"/download?pin=\(pin)&name=\(encoded)\">\(downloadLabel)</a></li>"
        }.joined()
        let empty = names.isEmpty
            ? "<p class=\"empty\">\(CL("まだ何も共有されていません。", "Nothing is shared yet.", "尚未共享任何内容。", "Aún no se comparte nada."))</p>"
            : ""
        return """
        <!doctype html><meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <title>Pudd1e</title>
        <style>
        body{font-family:-apple-system,system-ui,sans-serif;margin:2rem auto;max-width:44rem;padding:0 1rem;line-height:1.5}
        h1{font-size:1.5rem} h2{font-size:1.1rem;margin-top:2rem}
        ul{list-style:none;padding:0} li{display:flex;gap:1rem;align-items:baseline;padding:.6rem 0;border-bottom:1px solid #8884}
        .name{flex:1;word-break:break-all} .size{color:#888;white-space:nowrap}
        a{white-space:nowrap} .empty{color:#888}
        button{font:inherit;padding:.4rem 1.2rem;border-radius:999px}
        </style>
        <h1>Pudd1e</h1>
        <h2>\(CL("共有中のファイル", "Shared Files", "共享中的文件", "Archivos compartidos"))</h2>
        \(empty)
        <ul>\(items)</ul>
        <h2>\(CL("パソコンから送る", "Send from This Computer", "从这台电脑发送", "Enviar desde este ordenador"))</h2>
        <input type="file" id="f" multiple>
        <button onclick="up()">\(CL("送る", "Send", "发送", "Enviar"))</button>
        <script>
        async function up(){const files=document.getElementById('f').files;
        for(const f of files){
        await fetch('/upload?pin=\(pin)&name='+encodeURIComponent(f.name),
        {method:'PUT',body:f});}
        if(files.length)location.reload();}
        </script>
        """
    }

    private func send(_ connection: NWConnection, status: String,
                      contentType: String = "text/plain; charset=utf-8",
                      body: Data, extra: String = "") {
        var head = "HTTP/1.1 \(status)\r\n"
        head += "Content-Type: \(contentType)\r\n"
        head += "Content-Length: \(body.count)\r\n"
        head += extra
        head += "Connection: close\r\n\r\n"
        var payload = Data(head.utf8)
        payload.append(body)
        connection.send(content: payload,
                        completion: .contentProcessed { _ in
            connection.cancel()
        })
    }

    /// Streams a file in chunks instead of loading it whole
    /// (and copying it again into the send payload).
    private func sendFile(_ connection: NWConnection,
                          handle: FileHandle,
                          contentType: String, size: Int,
                          extra: String) {
        var head = "HTTP/1.1 200 OK\r\n"
        head += "Content-Type: \(contentType)\r\n"
        head += "Content-Length: \(size)\r\n"
        head += extra
        head += "Connection: close\r\n\r\n"
        connection.send(content: Data(head.utf8),
                        completion: .contentProcessed { [weak self] _ in
            Task { @MainActor in
                self?.sendNextChunk(connection, handle: handle)
            }
        })
    }

    private func sendNextChunk(_ connection: NWConnection,
                               handle: FileHandle) {
        let chunk = (try? handle.read(upToCount: 1_048_576)) ?? nil
        guard let chunk, !chunk.isEmpty else {
            try? handle.close()
            connection.cancel()
            return
        }
        connection.send(content: chunk,
                        completion: .contentProcessed { [weak self] error in
            Task { @MainActor in
                if error != nil {
                    try? handle.close()
                    connection.cancel()
                } else {
                    self?.sendNextChunk(connection, handle: handle)
                }
            }
        })
    }

    private static func localAddress() -> String? {
        var interfaces: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&interfaces) == 0, let first = interfaces
        else { return nil }
        defer { freeifaddrs(interfaces) }
        var cursor: UnsafeMutablePointer<ifaddrs>? = first
        while let current = cursor {
            let name = String(cString: current.pointee.ifa_name)
            if name == "en0",
               let address = current.pointee.ifa_addr,
               address.pointee.sa_family == UInt8(AF_INET) {
                var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                if getnameinfo(address, socklen_t(address.pointee.sa_len),
                               &host, socklen_t(host.count),
                               nil, 0, NI_NUMERICHOST) == 0 {
                    return String(cString: host)
                }
            }
            cursor = current.pointee.ifa_next
        }
        return nil
    }
}

struct MoreWiFiShareView: View {
    @StateObject private var server = MoreWiFiServer()
    @State private var files: [(name: String, size: Int64)] = []
    @State private var photoItems: [PhotosPickerItem] = []
    @State private var importingFiles = false
    @State private var showingCamera = false
    @State private var busy = false
    @State private var resultText = ""
    @State private var addressCopied = false
    @State private var confirmingClear = false
    @State private var reloadGeneration = 0

    private var shareAddress: String {
        "http://\(server.address):18080/?pin=\(server.pin)"
    }

    var body: some View {
        List {
            // Step 1: pick what to share, right here. Chosen
            // files, photos, videos and captures are copied
            // into the shared folder; originals never change.
            Section {
                SettingsActionRow(
                    title: CL("ファイルを選ぶ", "Choose Files",
                              "选择文件", "Elegir archivos"),
                    detail: CL("「ファイル」アプリなどから",
                               "From the Files app and more",
                               "从“文件”应用等选择",
                               "Desde la app Archivos y más"),
                    symbol: "folder.fill", color: .blue) {
                    importingFiles = true
                }
                .disabled(busy)
                PhotosPicker(selection: $photoItems,
                             maxSelectionCount: 20,
                             matching: .any(of: [.images, .videos])) {
                    RowLabel(
                        title: CL("写真や動画を選ぶ",
                                  "Choose Photos and Videos",
                                  "选择照片和视频",
                                  "Elegir fotos y vídeos"),
                        detail: CL("最大20件まで一度に選べます",
                                   "Up to 20 at once",
                                   "一次最多选择 20 个",
                                   "Hasta 20 a la vez"),
                        symbol: "photo.on.rectangle.angled",
                        color: .pink)
                }
                .disabled(busy)
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    SettingsActionRow(
                        title: CL("カメラで撮影する", "Take a Photo or Video",
                                  "用相机拍摄", "Hacer una foto o vídeo"),
                        detail: CL("撮ったものをそのまま共有",
                                   "Share what you capture as it is",
                                   "直接共享拍摄内容",
                                   "Comparte lo que captures tal cual"),
                        symbol: "camera.fill", color: .gray) {
                        showingCamera = true
                    }
                    .disabled(busy)
                }
                if busy {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("追加中…", "Adding…",
                                "正在添加…", "Añadiendo…"))
                            .foregroundStyle(.secondary)
                    }
                }
                if !resultText.isEmpty {
                    Text(resultText)
                        .font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } header: {
                Text(CL("1. 共有するものを選ぶ",
                        "1. Choose What to Share",
                        "1. 选择要共享的内容",
                        "1. Elige qué compartir"))
            } footer: {
                Text(CL("選んだものは共有フォルダにコピーされます。元のファイルや写真は変わりません。共有を始める前でも選べます。",
                        "Chosen items are copied into the shared folder. Original files and photos do not change. You can choose before starting.",
                        "所选内容会复制到共享文件夹。原文件和照片不会改变。开始共享前也可以选择。",
                        "Lo elegido se copia a la carpeta compartida. Los originales no cambian. Puedes elegir antes de empezar."))
            }

            // Step 2: start, then open the address on the
            // computer. PIN, the ten-minute automatic stop
            // and stopping on leaving this screen stay as
            // they were.
            Section {
                if server.running {
                    if server.address.isEmpty {
                        Text(CL("アドレスを取得できませんでした。Wi-Fiに接続してから、停止して開始し直してください。",
                                "The address could not be obtained. Connect to Wi-Fi, then stop and start again.",
                                "无法获取地址。请连接 Wi-Fi 后停止并重新开始。",
                                "No se pudo obtener la dirección. Conéctate a Wi-Fi, detén y vuelve a iniciar."))
                            .font(.footnote).foregroundStyle(.orange)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        LabeledContent(CL("アドレス", "Address", "地址", "Dirección")) {
                            Text(shareAddress)
                                .font(.system(.caption, design: .monospaced))
                                .textSelection(.enabled)
                        }
                        Button {
                            UIPasteboard.general.string = shareAddress
                            addressCopied = true
                        } label: {
                            Label(addressCopied
                                  ? CL("コピーしました", "Copied",
                                       "已复制", "Copiado")
                                  : CL("アドレスをコピー", "Copy Address",
                                       "复制地址", "Copiar dirección"),
                                  systemImage: "doc.on.doc.fill")
                        }
                    }
                    LabeledContent("PIN", value: server.pin)
                    if let endsAt = server.endsAt {
                        LabeledContent(
                            CL("自動で停止する時刻", "Stops Automatically At",
                               "自动停止时间", "Se detiene automáticamente a las"),
                            value: endsAt.localizedFormatted(
                                date: .omitted, time: .shortened))
                    }
                } else {
                    Text(CL("下の「開始」を押すと、同じWi-Fiのパソコンから開けるアドレスとPINが表示されます。パソコンのブラウザでそのアドレスを開いてください。",
                            "Tap Start below to show the address and PIN for a computer on the same Wi-Fi. Open that address in the computer's browser.",
                            "点按下方“开始”后，会显示同一 Wi-Fi 电脑可打开的地址与 PIN。请在电脑浏览器中打开该地址。",
                            "Toca Iniciar abajo para mostrar la dirección y el PIN. Abre esa dirección en el navegador del ordenador."))
                        .font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let message = server.message {
                    Text(message).font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } header: {
                Text(CL("2. 開始してパソコンで開く",
                        "2. Start and Open on the Computer",
                        "2. 开始并在电脑上打开",
                        "2. Inicia y abre en el ordenador"))
            } footer: {
                Text(CL("同じWi-Fiのパソコンから開けます。PINを知っている人だけが使えます。10分で自動的に停止し、画面を離れても停止します。",
                        "Open it from a computer on the same Wi-Fi. Only people with the PIN can use it. It stops automatically after ten minutes and when you leave this screen.",
                        "可在同一 Wi-Fi 的电脑上打开。只有知道 PIN 的人才能使用。10 分钟后自动停止，离开此画面也会停止。",
                        "Ábrelo desde un ordenador en la misma Wi-Fi. Solo con el PIN. Se detiene a los diez minutos y al salir."))
            }

            // Step 3: what the computer can open now. Files
            // sent from the computer appear here too.
            Section {
                if files.isEmpty {
                    Text(CL("まだ何も選ばれていません。上の「ファイルを選ぶ」などから追加してください。",
                            "Nothing chosen yet. Add something with Choose Files above.",
                            "尚未选择任何内容。请从上方的“选择文件”等添加。",
                            "Aún no hay nada. Añade algo con Elegir archivos arriba."))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                ForEach(files, id: \.name) { file in
                    HStack(spacing: DS.rowSpacing) {
                        RowIcon(symbol: Self.symbol(for: file.name),
                                color: Self.color(for: file.name))
                        VStack(alignment: .leading, spacing: DS.textSpacing) {
                            Text(file.name).lineLimit(1)
                                .truncationMode(.middle)
                            Text(ByteCountFormatter.string(
                                fromByteCount: file.size, countStyle: .file))
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            remove(file.name)
                        } label: {
                            Label(CL("削除", "Delete", "删除", "Eliminar"),
                                  systemImage: "trash")
                        }
                    }
                }
                Button {
                    reload()
                } label: {
                    Label(CL("一覧を更新", "Refresh List", "刷新列表", "Actualizar lista"),
                          systemImage: "arrow.clockwise")
                }
                if !files.isEmpty {
                    Button(role: .destructive) {
                        confirmingClear = true
                    } label: {
                        Label(CL("共有フォルダを空にする",
                                 "Empty the Shared Folder",
                                 "清空共享文件夹",
                                 "Vaciar la carpeta compartida"),
                              systemImage: "trash")
                    }
                }
            } header: {
                Text(CL("3. 共有中のファイル（\(files.count)件）",
                        "3. Shared Files (\(files.count))",
                        "3. 共享中的文件（\(files.count) 个）",
                        "3. Archivos compartidos (\(files.count))"))
            } footer: {
                Text(CL("パソコン側では「開く」でそのまま表示し、「ダウンロード」で保存できます。パソコンから送られたファイルもここに表示されます。左にスワイプすると共有フォルダから削除できます。元のファイルや写真は消えません。",
                        "On the computer, Open shows a file as it is and Download saves it. Files sent from the computer appear here too. Swipe left to remove one from the shared folder; originals are not deleted.",
                        "在电脑上，“打开”可直接显示，“下载”可保存。从电脑发送的文件也会显示在这里。向左滑动可从共享文件夹中删除，原文件和照片不会被删除。",
                        "En el ordenador, Abrir muestra el archivo tal cual y Descargar lo guarda. Los archivos enviados desde el ordenador también aparecen aquí. Desliza a la izquierda para quitar uno de la carpeta compartida; los originales no se borran."))
            }
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                status: server.running
                    ? CL("共有中（PIN \(server.pin)）",
                         "Sharing (PIN \(server.pin))",
                         "共享中（PIN \(server.pin)）",
                         "Compartiendo (PIN \(server.pin))")
                    : files.isEmpty
                        ? CL("停止中", "Stopped", "已停止", "Detenido")
                        : CL("\(files.count)件を選んでいます",
                             "\(files.count) Chosen",
                             "已选择 \(files.count) 个",
                             "\(files.count) elegidos"),
                primaryTitle: server.running
                    ? CL("停止", "Stop", "停止", "Detener")
                    : CL("開始", "Start", "开始", "Iniciar"),
                primarySymbol: server.running ? "stop.fill" : "wifi",
                destructive: server.running,
                onPrimary: {
                    if server.running { server.stop() }
                    else { server.message = nil; server.start() }
                    addressCopied = false
                    reload()
                })
        }
        .onAppear(perform: reload)
        .onDisappear { server.stop() }
        .onChange(of: server.revision) { _ in reload() }
        .onChange(of: photoItems) { items in
            guard !items.isEmpty else { return }
            photoItems = []
            addPhotos(items)
        }
        .fileImporter(isPresented: $importingFiles,
                      allowedContentTypes: [.item],
                      allowsMultipleSelection: true) { result in
            switch result {
            case .success(let urls):
                addFiles(urls)
            case .failure:
                resultText = CL("ファイルを追加できませんでした。もう一度選んでください。",
                                "The files could not be added. Choose them again.",
                                "无法添加文件。请重新选择。",
                                "No se pudieron añadir los archivos. Elígelos de nuevo.")
            }
        }
        .sheet(isPresented: $showingCamera) {
            MoreCameraPicker(isPresented: $showingCamera) { image in
                addCapture(image)
            } onVideo: { url in
                addFiles([url], alreadyAccessible: true)
            }
            .ignoresSafeArea()
        }
        .confirmationDialog(
            CL("共有フォルダを空にしますか？",
               "Empty the Shared Folder?",
               "要清空共享文件夹吗？",
               "¿Vaciar la carpeta compartida?"),
            isPresented: $confirmingClear, titleVisibility: .visible) {
            Button(CL("空にする", "Empty", "清空", "Vaciar"),
                   role: .destructive) {
                removeAll()
            }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
        } message: {
            Text(CL("共有フォルダの中身だけが消えます。元のファイルや写真は消えません。",
                    "Only the contents of the shared folder are deleted. Original files and photos are not deleted.",
                    "只会删除共享文件夹中的内容。原文件和照片不会被删除。",
                    "Solo se borra el contenido de la carpeta compartida. Los originales no se borran."))
        }
    }

    private func reload() {
        reloadGeneration += 1
        let generation = reloadGeneration
        let folder = server.folder
        Task.detached(priority: .userInitiated) {
            let urls = (try? FileManager.default
                .contentsOfDirectory(
                    at: folder,
                    includingPropertiesForKeys: [.isDirectoryKey,
                                                 .fileSizeKey]))
                ?? []
            let listed = urls.compactMap {
                url -> (name: String, size: Int64)? in
                let values = try? url.resourceValues(
                    forKeys: [.isDirectoryKey, .fileSizeKey])
                guard values?.isDirectory != true else { return nil }
                return (url.lastPathComponent,
                        Int64(values?.fileSize ?? 0))
            }.sorted { $0.name < $1.name }
            await MainActor.run {
                guard generation == reloadGeneration else { return }
                files = listed
            }
        }
    }

    private func remove(_ name: String) {
        let folder = server.folder
        Task.detached(priority: .userInitiated) {
            let safe = (name as NSString).lastPathComponent
            try? FileManager.default.removeItem(
                at: folder.appendingPathComponent(safe))
            await MainActor.run { reload() }
        }
    }

    private func removeAll() {
        let folder = server.folder
        let names = files.map(\.name)
        Task.detached(priority: .userInitiated) {
            for name in names {
                let safe = (name as NSString).lastPathComponent
                try? FileManager.default.removeItem(
                    at: folder.appendingPathComponent(safe))
            }
            await MainActor.run { reload() }
        }
    }

    /// One plain sentence after adding, saying what to do
    /// next when sharing has not started yet.
    private func report(added: Int, failed: Int) {
        var text = CL("\(added)件を追加しました。",
                      "Added \(added) item(s).",
                      "已添加 \(added) 个。",
                      "Se añadieron \(added).")
        if failed > 0 {
            text += CL("\(failed)件は追加できませんでした。",
                       " \(failed) could not be added.",
                       "\(failed) 个无法添加。",
                       " \(failed) no se pudieron añadir.")
        }
        if added > 0, !server.running {
            text += CL("下の「開始」を押すと、パソコンから開けるようになります。",
                       " Tap Start below to make them openable from the computer.",
                       "点按下方“开始”后，即可在电脑上打开。",
                       " Toca Iniciar abajo para poder abrirlos desde el ordenador.")
        }
        resultText = text
        reload()
    }

    private func addFiles(_ urls: [URL],
                          alreadyAccessible: Bool = false) {
        busy = true
        let server = self.server
        Task.detached(priority: .userInitiated) {
            var added = 0
            var failed = 0
            var folderRefused = false
            for url in urls {
                let scoped = !alreadyAccessible
                    && url.startAccessingSecurityScopedResource()
                do {
                    try server.addFile(at: url)
                    added += 1
                } catch {
                    failed += 1
                    if (error as NSError).domain == "Pudd1e" {
                        folderRefused = true
                    }
                }
                if scoped {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            let result = (added, failed, folderRefused)
            await MainActor.run {
                busy = false
                report(added: result.0, failed: result.1)
                if result.2 {
                    resultText += CL("フォルダは共有できません。中のファイルを選んでください。",
                                     " Folders cannot be shared. Choose the files inside.",
                                     "不能共享文件夹。请选择其中的文件。",
                                     " No se pueden compartir carpetas. Elige los archivos de dentro.")
                }
            }
        }
    }

    private func addPhotos(_ items: [PhotosPickerItem]) {
        busy = true
        Task {
            var added = 0
            var failed = 0
            for (index, item) in items.enumerated() {
                let ext = item.supportedContentTypes
                    .compactMap(\.preferredFilenameExtension)
                    .first { $0 != "data" } ?? "jpg"
                guard let data = try? await item.loadTransferable(
                    type: Data.self) else {
                    failed += 1
                    continue
                }
                let name = "\(Self.captureName())-\(index + 1).\(ext)"
                if (try? server.addData(data, preferredName: name)) != nil {
                    added += 1
                } else {
                    failed += 1
                }
            }
            busy = false
            report(added: added, failed: failed)
        }
    }

    private func addCapture(_ image: UIImage) {
        guard let data = image.jpegData(compressionQuality: 0.9) else {
            report(added: 0, failed: 1)
            return
        }
        busy = true
        let server = self.server
        let name = "\(Self.captureName()).jpg"
        Task.detached(priority: .userInitiated) {
            let added = (try? server.addData(
                data, preferredName: name)) != nil
            await MainActor.run {
                busy = false
                report(added: added ? 1 : 0, failed: added ? 0 : 1)
            }
        }
    }

    /// Neutral file names that survive any computer:
    /// Pudd1e-20261231-121400, with " 2" added on collision
    /// by the shared folder itself.
    private static func captureName() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return "Pudd1e-\(formatter.string(from: Date()))"
    }

    private static func symbol(for name: String) -> String {
        switch (name as NSString).pathExtension.lowercased() {
        case "jpg", "jpeg", "png", "heic", "heif", "gif", "webp":
            return "photo.fill"
        case "mov", "mp4", "m4v":
            return "film.fill"
        case "mp3", "m4a", "wav", "aac", "flac":
            return "music.note"
        case "pdf":
            return "doc.richtext.fill"
        case "zip":
            return "archivebox.fill"
        case "txt", "md":
            return "doc.text.fill"
        default:
            return "doc.fill"
        }
    }

    private static func color(for name: String) -> IconColor {
        switch symbol(for: name) {
        case "photo.fill": return .pink
        case "film.fill": return .purple
        case "music.note": return .red
        case "archivebox.fill": return .orange
        default: return .blue
        }
    }
}

/// Plain camera capture for sharing: a photo or a video,
/// with no guide overlay. The captured video file is copied
/// into the shared folder by the caller before this screen
/// goes away, while the temporary file still exists.
struct MoreCameraPicker: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    var onImage: (UIImage) -> Void
    var onVideo: (URL) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.allowsEditing = false
        picker.mediaTypes = [UTType.image.identifier,
                             UTType.movie.identifier]
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController,
                                context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate,
                             UINavigationControllerDelegate {
        var parent: MoreCameraPicker
        init(parent: MoreCameraPicker) { self.parent = parent }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let url = info[.mediaURL] as? URL {
                parent.onVideo(url)
            } else if let image = info[.originalImage] as? UIImage {
                parent.onImage(image)
            }
            parent.isPresented = false
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.isPresented = false
        }
    }
}

// MARK: - 6. Storage analysis and duplicates

struct MoreStorageView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = MoreRunner()
    @State private var breakdown: [(name: String, size: Int64)] = []
    @State private var largest: [(path: String, size: Int64)] = []
    @State private var duplicates: [String] = []
    @State private var partial = false

    var body: some View {
        List {
            Section {
                if partial && !breakdown.isEmpty {
                    Text(CL("件数が多い、または読めない場所があったため、一部だけの集計です。実際の容量はこれより大きい場合があります。",
                            "This covers only part of the storage, because there were too many files or some places could not be read. Actual usage may be larger.",
                            "由于文件过多或部分位置无法读取，这只是部分统计。实际占用可能更大。",
                            "Esto cubre solo una parte, porque había demasiados archivos o algunos lugares no se pudieron leer. El uso real puede ser mayor."))
                        .font(.footnote).foregroundStyle(.orange)
                }
                if breakdown.isEmpty && !runner.busy {
                    Text(CL("下の「分析」を押してください。",
                            "Tap Analyze below.",
                            "请点按下方“分析”。",
                            "Toca Analizar abajo."))
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if runner.busy {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("処理中…", "Working…", "处理中…", "Procesando…"))
                            .foregroundStyle(.secondary)
                    }
                }
                if let message = runner.message {
                    Text(message).font(.footnote).foregroundStyle(.secondary)
                }
            } footer: {
                Text(CL("見るだけです。何も削除しません。",
                        "Read-only. Nothing is deleted.",
                        "只读。不会删除任何内容。",
                        "Solo lectura. No se borra nada."))
            }
            if !breakdown.isEmpty {
                Section(CL("容量の内訳", "Usage Breakdown", "容量明细", "Detalle de uso")) {
                    ForEach(breakdown, id: \.0) { item in
                        LabeledContent(item.0, value: ByteCountFormatter.string(
                            fromByteCount: item.1, countStyle: .file))
                    }
                }
            }
            if !largest.isEmpty {
                Section(CL("大きいファイル", "Largest Files", "大文件", "Archivos grandes")) {
                    ForEach(largest, id: \.0) { item in
                        VStack(alignment: .leading, spacing: DS.textSpacing) {
                            Text(item.0).font(.system(.caption, design: .monospaced))
                                .fixedSize(horizontal: false, vertical: true)
                            Text(ByteCountFormatter.string(
                                fromByteCount: item.1, countStyle: .file))
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            if !duplicates.isEmpty {
                Section(CL("重複ファイル", "Duplicate Files", "重复文件", "Archivos duplicados")) {
                    ForEach(duplicates, id: \.self) { line in
                        Text(line).font(.system(.caption, design: .monospaced))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                status: breakdown.isEmpty
                    ? CL("まだ分析していません", "Not Analyzed Yet",
                         "尚未分析", "Aún sin analizar")
                    : CL("重複の候補\(duplicates.count)件",
                         "\(duplicates.count) Duplicate Candidates",
                         "重复候选 \(duplicates.count) 个",
                         "\(duplicates.count) duplicados"),
                primaryTitle: CL("分析", "Analyze", "分析", "Analizar"),
                primarySymbol: "chart.pie.fill",
                busy: runner.busy,
                onPrimary: {
                    runner.run(store: store, feature: .storage,
                               success: CL("分析しました。",
                                           "Analysis finished.",
                                           "分析完成。",
                                           "Análisis terminado.")) { store in
                        let result = try Self.analyze(store: store)
                        await MainActor.run {
                            breakdown = result.breakdown
                            largest = result.largest
                            duplicates = result.duplicates
                            partial = result.partial
                        }
                        return CL("重複の候補が\(result.duplicates.count)件見つかりました。",
                                  "Found \(result.duplicates.count) duplicate candidates.",
                                  "找到 \(result.duplicates.count) 个重复候选。",
                                  "Se encontraron \(result.duplicates.count) duplicados.")
                    }
                })
        }
    }

    private static func analyze(store: Store) throws
        -> (breakdown: [(name: String, size: Int64)],
            largest: [(path: String, size: Int64)],
            duplicates: [String], partial: Bool) {
        let roots = [
            ("Library", "/private/var/mobile/Library"),
            ("Media", "/private/var/mobile/Media"),
            ("Containers", "/private/var/mobile/Containers"),
        ]
        var breakdown: [(name: String, size: Int64)] = []
        var all: [(path: String, size: Int64)] = []
        var partial = false
        for (name, root) in roots {
            let result = try? MoreFiles.scanDetailed(
                store: store, root: root, maxDepth: 6, limit: 6000)
            let files = result?.files ?? []
            if result == nil || result?.truncated == true {
                partial = true
            }
            breakdown.append((name, files.reduce(0) { $0 + $1.size }))
            all += files
        }
        let largest = Array(all.sorted { $0.size > $1.size }.prefix(20))
        // Duplicates: same size first, then SHA-256 for files up
        // to 50 MB, bounded so the scan stays responsive.
        var bySize: [Int64: [String]] = [:]
        for file in all where file.size > 0 && file.size <= 50_000_000 {
            bySize[file.size, default: []].append(file.path)
        }
        // Hash candidates in parallel, streaming each file in
        // chunks instead of loading up to 50 MB per file into
        // memory one at a time. One access grant covers all
        // three roots; values are still read fresh.
        // Deterministic order (by size, then path) and a
        // group-wise cap, so the same groups are checked on
        // every run and a group is never split by the limit.
        var candidates: [String] = []
        for size in bySize.keys.sorted() {
            let paths = (bySize[size] ?? []).sorted()
            guard paths.count > 1 else { continue }
            if candidates.count + paths.count > 400 {
                partial = true
                continue
            }
            candidates += paths
        }
        var byHash: [String: [String]] = [:]
        let hashLock = NSLock()
        let hashGate = DispatchSemaphore(value: 4)
        let hashAll = {
            DispatchQueue.concurrentPerform(
                iterations: candidates.count) { index in
                hashGate.wait()
                defer { hashGate.signal() }
                let path = candidates[index]
                guard let handle = FileHandle(
                    forReadingAtPath: path) else { return }
                defer { try? handle.close() }
                var hasher = SHA256()
                var readFailed = false
                while true {
                    do {
                        guard let chunk = try handle.read(
                            upToCount: 1_048_576),
                              !chunk.isEmpty else { break }
                        hasher.update(data: chunk)
                    } catch {
                        // A hash of only part of the file must
                        // never be treated as the file's hash.
                        readFailed = true
                        break
                    }
                }
                guard !readFailed else { return }
                let digest = hasher.finalize()
                    .map { String(format: "%02x", $0) }.joined()
                hashLock.lock()
                byHash[digest, default: []].append(path)
                hashLock.unlock()
            }
        }
        if (try? store.withAccessPath("/private/var/mobile/") {
            hashAll()
        }) == nil {
            hashAll()
        }
        let duplicates = byHash.values.filter { $0.count > 1 }
            .map { $0.sorted().joined(separator: "\n") }
            .sorted()
        return (breakdown, largest, duplicates, partial)
    }
}

// MARK: - 7. Crash logs

struct MoreCrashLogsView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = MoreRunner()
    @State private var logs: [(path: String, size: Int64)] = []
    @State private var searched = false
    @State private var preview = ""
    @State private var shareURL: URL?

    var body: some View {
        List {
            Section {
                if !searched && !runner.busy {
                    Text(CL("下の「探す」を押してください。",
                            "Tap Find below.",
                            "请点按下方“查找”。",
                            "Toca Buscar abajo."))
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if runner.busy {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("処理中…", "Working…", "处理中…", "Procesando…"))
                            .foregroundStyle(.secondary)
                    }
                }
                if let message = runner.message {
                    Text(message).font(.footnote).foregroundStyle(.secondary)
                }
            } footer: {
                Text(CL("見るだけです。何も削除しません。メモリ不足の記録は名前にJetsamやmemoryが含まれます。",
                        "Read-only. Nothing is deleted. Memory-pressure records contain Jetsam or memory in the name.",
                        "只读。不会删除任何内容。内存不足记录的名称含 Jetsam 或 memory。",
                        "Solo lectura. Los registros de memoria contienen Jetsam o memory."))
            }
            Section {
                ForEach(logs, id: \.0) { log in
                    Button {
                        loadPreview(log.0)
                    } label: {
                        VStack(alignment: .leading, spacing: DS.textSpacing) {
                            Text((log.0 as NSString).lastPathComponent)
                                .foregroundStyle(.primary).lineLimit(1)
                                .truncationMode(.middle)
                            Text(ByteCountFormatter.string(
                                fromByteCount: log.1, countStyle: .file))
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                if logs.isEmpty {
                    Text(searched
                         ? CL("ログは見つかりませんでした。",
                              "No logs were found.",
                              "未找到日志。",
                              "No se encontraron registros.")
                         : CL("まだ探していません。",
                              "Not searched yet.",
                              "尚未查找。",
                              "Aún no se ha buscado."))
                        .foregroundStyle(.secondary)
                }
                if let shareURL {
                    ShareLink(item: shareURL) {
                        Label(CL("ログを共有", "Share Log", "分享日志", "Compartir registro"),
                              systemImage: "square.and.arrow.up")
                    }
                }
            } header: {
                Text(CL("ログ", "Logs", "日志", "Registros"))
            }
            if !preview.isEmpty {
                Section(CL("内容", "Contents", "内容", "Contenido")) {
                    Text(preview)
                        .font(.system(.caption, design: .monospaced))
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
            }
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                status: searched
                    ? CL("ログ\(logs.count)件", "\(logs.count) Logs",
                         "日志 \(logs.count) 个", "\(logs.count) registros")
                    : CL("まだ探していません", "Not Searched Yet",
                         "尚未查找", "Aún sin buscar"),
                primaryTitle: CL("探す", "Find", "查找", "Buscar"),
                primarySymbol: "magnifyingglass",
                busy: runner.busy,
                onPrimary: {
                    runner.run(store: store, feature: .crashLogs,
                               success: CL("読み込みました。",
                                           "Loaded.",
                                           "已加载。",
                                           "Cargado.")) { store in
                        let result = Self.find(store: store)
                        await MainActor.run { logs = result; searched = true }
                        return CL("ログが\(result.count)件見つかりました。",
                                  "Found \(result.count) logs.",
                                  "找到 \(result.count) 个日志。",
                                  "Se encontraron \(result.count) registros.")
                    }
                })
        }
    }

    private static func find(store: Store) -> [(path: String, size: Int64)] {
        var result: [(path: String, size: Int64)] = []
        for root in ["/private/var/mobile/Library/Logs/CrashReporter",
                     "/private/var/mobile/Library/Logs"] {
            let files = (try? MoreFiles.scan(
                store: store, root: root, maxDepth: 3, limit: 2000)) ?? []
            result += files.filter {
                let name = $0.path.lowercased()
                return name.hasSuffix(".ips") || name.hasSuffix(".crash")
                    || name.contains("jetsam") || name.contains("memory")
            }
        }
        var seen = Set<String>()
        return result.filter { seen.insert($0.0).inserted }
            .sorted { $0.0 > $1.0 }
    }

    private func loadPreview(_ path: String) {
        let store = self.store
        Task.detached(priority: .userInitiated) {
            let data = (try? MoreFiles.read(store: store, path: path)) ?? nil
            await MainActor.run {
                if data == nil {
                    runner.message = CL("ログが読み取れませんでした。",
                                        "The log could not be read.",
                                        "无法读取日志。",
                                        "No se pudo leer el registro.")
                }
                if let data {
                    preview = String(data: data.prefix(20_000),
                                     encoding: .utf8)
                        ?? CL("テキストとして読めませんでした。",
                              "Could not read as text.",
                              "无法以文本读取。",
                              "No se pudo leer como texto.")
                    let url = FileManager.default.temporaryDirectory
                        .appendingPathComponent(
                            (path as NSString).lastPathComponent)
                    try? data.write(to: url)
                    shareURL = url
                }
            }
        }
    }
}

// MARK: - 8. Ringtones

struct MoreRingtonesView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = MoreRunner()
    @State private var importing = false
    @State private var name = ""
    @State private var pendingURL: URL?
    @State private var pendingFileName = ""
    @State private var preparing = false
    @State private var confirmRegister = false

    private var locked: Bool { !store.dangerousEditingEnabled }
    private static let directory =
        "/private/var/mobile/Media/iTunes_Control/Ringtones"
    private static let plist =
        "/private/var/mobile/Media/iTunes_Control/iTunes/Ringtones.plist"

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            Section {
                TextField(CL("着信音の名前", "Ringtone name",
                             "铃声名称", "Nombre del tono"),
                          text: $name)
                Button { importing = true } label: {
                    Label(pendingURL == nil
                          ? CL("音声ファイルを選ぶ", "Choose an Audio File",
                               "选择音频文件", "Elegir un archivo de audio")
                          : CL("音声ファイルを選び直す", "Choose a Different Audio File",
                               "重新选择音频文件", "Elegir otro archivo de audio"),
                          systemImage: "bell.fill")
                }
                .disabled(locked || runner.busy || preparing)
                if preparing {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("選んだファイルを読み込み中…",
                                "Loading the chosen file…",
                                "正在加载所选文件…",
                                "Cargando el archivo elegido…"))
                            .foregroundStyle(.secondary)
                    }
                }
                if let pendingURL {
                    LabeledContent(CL("選んだファイル", "Chosen File",
                                      "所选文件", "Archivo elegido")) {
                        Text(pendingFileName).lineLimit(1)
                            .truncationMode(.middle)
                    }
                    Button(role: .destructive) {
                        try? FileManager.default.removeItem(at: pendingURL)
                        self.pendingURL = nil
                        pendingFileName = ""
                    } label: {
                        Label(CL("選択を取り消す", "Clear Selection",
                                 "取消选择", "Borrar la selección"),
                              systemImage: "xmark.circle")
                    }
                    .disabled(runner.busy)
                }
                if runner.busy {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("処理中…", "Working…", "处理中…", "Procesando…"))
                            .foregroundStyle(.secondary)
                    }
                }
                if let message = runner.message {
                    Text(message).font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } header: {
                Text(CL("取り込み", "Import", "导入", "Importar"))
            } footer: {
                Text(CL("ファイルを選んだだけでは登録されません。名前を確認して、下の「登録」を押してください。登録する前に自動でバックアップを作成します。反映には再起動が必要な場合があります。",
                        "Choosing a file does not register it yet. Check the name, then tap Register below. A backup is created first. A restart may be needed.",
                        "仅选择文件不会注册。请确认名称后点按下方“注册”。注册前会自动备份。可能需要重启。",
                        "Elegir un archivo aún no lo registra. Comprueba el nombre y toca Registrar abajo. Primero se crea una copia. Puede hacer falta reiniciar."))
            }
            MoreRestoreSection(runner: runner, feature: .ringtones,
                               disabled: locked)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                visible: pendingURL != nil || preparing,
                status: pendingURL == nil
                    ? CL("ファイルを選んでください", "Choose a File",
                         "请选择文件", "Elige un archivo")
                    : pendingFileName,
                primaryTitle: CL("登録", "Register", "注册", "Registrar"),
                primarySymbol: "bell.fill",
                disabled: locked || pendingURL == nil || preparing,
                busy: runner.busy,
                onPrimary: { confirmRegister = true })
        }
        .confirmationDialog(
            CL("着信音として登録しますか？", "Register as a Ringtone?",
               "要注册为铃声吗？", "¿Registrar como tono?"),
            isPresented: $confirmRegister, titleVisibility: .visible) {
            Button(CL("登録", "Register", "注册", "Registrar")) {
                registerPending()
            }
            .disabled(locked || pendingURL == nil || runner.busy)
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
        } message: {
            Text(CL("「\(effectiveName)」として登録します。登録する前に自動でバックアップを作成し、この画面から元に戻せます。",
                    "It will be registered as “\(effectiveName)”. A backup is created first and can be restored from this screen.",
                    "将以“\(effectiveName)”注册。注册前会自动备份，并可在此画面恢复。",
                    "Se registrará como «\(effectiveName)». Primero se crea una copia y se puede restaurar desde esta pantalla."))
        }
        .fileImporter(isPresented: $importing,
                      allowedContentTypes: [.audio]) { result in
            // Choosing only stages the file; nothing is
            // registered until Register below is confirmed.
            guard case .success(let url) = result else { return }
            preparing = true
            runner.message = nil
            Task.detached(priority: .userInitiated) {
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                let copy = FileManager.default.temporaryDirectory
                    .appendingPathComponent(
                        UUID().uuidString + "-" + url.lastPathComponent)
                let copied = (try? FileManager.default.copyItem(
                    at: url, to: copy)) != nil
                await MainActor.run {
                    preparing = false
                    guard copied else {
                        runner.message = CL("選んだファイルが読み取れませんでした。もう一度選んでください。",
                                            "The chosen file could not be read. Choose it again.",
                                            "无法读取所选文件。请重新选择。",
                                            "No se pudo leer el archivo elegido. Elígelo de nuevo.")
                        return
                    }
                    if let old = pendingURL {
                        try? FileManager.default.removeItem(at: old)
                    }
                    pendingURL = copy
                    pendingFileName = url.lastPathComponent
                    if name.trimmingCharacters(in: .whitespaces).isEmpty {
                        name = url.deletingPathExtension().lastPathComponent
                    }
                }
            }
        }
    }

    private var effectiveName: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty
            ? (pendingFileName as NSString).deletingPathExtension
            : trimmed
    }

    private func registerPending() {
        guard let url = pendingURL, !locked else { return }
        let title = effectiveName
        runner.run(store: store, feature: .ringtones,
                   success: CL("登録しました。設定のサウンドと触覚で確認してください。",
                               "Registered. Check in Settings, Sounds & Haptics.",
                               "已注册。请在设置的“声音与触感”中确认。",
                               "Registrado. Compruébalo en Ajustes, Sonidos y vibración.")) { store in
            let data = try Data(contentsOf: url)
            try Self.register(store: store, data: data, title: title)
            await MainActor.run {
                try? FileManager.default.removeItem(at: url)
                if pendingURL == url {
                    pendingURL = nil
                    pendingFileName = ""
                }
            }
            return nil
        }
    }

    private static func register(store: Store, data: Data,
                                 title: String) throws {
        let fileName = UUID().uuidString + ".m4r"
        let destination = directory + "/" + fileName
        // Read the existing list strictly. If it exists but
        // cannot be read or understood, stop here: replacing
        // it with a fresh list would erase every ringtone
        // already registered.
        var dict: [String: Any]
        if let existing = try MoreFiles.read(store: store, path: plist) {
            guard let object = try? PropertyListSerialization.propertyList(
                    from: existing, options: [], format: nil),
                  let parsed = object as? [String: Any] else {
                throw MoreFiles.error("既存の着信音一覧が読み取れなかったため、登録を中止しました。既存の登録は変更していません。",
                                      "The existing ringtone list could not be read, so registration was stopped. Existing registrations were not changed.",
                                      "无法读取现有铃声列表，因此已中止注册。现有注册未做更改。",
                                      "No se pudo leer la lista de tonos existente, así que se detuvo el registro. No se cambiaron los tonos existentes.")
            }
            dict = parsed
        } else {
            // No bytes came back: only a truly absent file may
            // start a new list, not an unreadable one.
            let parent = (plist as NSString).deletingLastPathComponent
            let exists = try store.withAccessPath(parent) {
                FileManager.default.fileExists(atPath: plist)
            }
            guard !exists else {
                throw MoreFiles.error("既存の着信音一覧が読み取れなかったため、登録を中止しました。既存の登録は変更していません。",
                                      "The existing ringtone list could not be read, so registration was stopped. Existing registrations were not changed.",
                                      "无法读取现有铃声列表，因此已中止注册。现有注册未做更改。",
                                      "No se pudo leer la lista de tonos existente, así que se detuvo el registro. No se cambiaron los tonos existentes.")
            }
            dict = [:]
        }
        var ringtones: [String: Any]
        if let current = dict["Ringtones"] {
            guard let parsed = current as? [String: Any] else {
                throw MoreFiles.error("既存の着信音一覧が読み取れなかったため、登録を中止しました。既存の登録は変更していません。",
                                      "The existing ringtone list could not be read, so registration was stopped. Existing registrations were not changed.",
                                      "无法读取现有铃声列表，因此已中止注册。现有注册未做更改。",
                                      "No se pudo leer la lista de tonos existente, así que se detuvo el registro. No se cambiaron los tonos existentes.")
            }
            ringtones = parsed
        } else {
            ringtones = [:]
        }
        ringtones[fileName] = [
            "Name": title,
            "GUID": UUID().uuidString,
            "Total Time": NSNumber(value: 30_000),
        ]
        dict["Ringtones"] = ringtones
        let plistData = try PropertyListSerialization.data(
            fromPropertyList: dict, format: .binary, options: 0)
        try MoreFiles.writeMany(store: store, feature: "ringtones",
                                files: [(destination, data),
                                        (plist, plistData)])
    }
}

// MARK: - 9. Voice memo and Safari bookmark export

struct MoreExportsView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = MoreRunner()
    @State private var memos: [(path: String, size: Int64)] = []
    @State private var bookmarks: [String] = []
    @State private var searched = false
    @State private var shareURL: URL?

    var body: some View {
        List {
            Section {
                if !searched && !runner.busy {
                    Text(CL("下の「探す」を押してください。見つかったボイスメモをタップすると書き出して共有できます。",
                            "Tap Find below. Tap a voice memo to export and share it.",
                            "请点按下方“查找”。点按语音备忘录即可导出并分享。",
                            "Toca Buscar abajo. Toca una nota de voz para exportarla y compartirla."))
                        .font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else if searched && memos.isEmpty && bookmarks.isEmpty
                            && !runner.busy {
                    Text(CL("ボイスメモもブックマークも見つかりませんでした。",
                            "No voice memos or bookmarks were found.",
                            "未找到语音备忘录或书签。",
                            "No se encontraron notas de voz ni marcadores."))
                        .foregroundStyle(.secondary)
                }
                if runner.busy {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("処理中…", "Working…", "处理中…", "Procesando…"))
                            .foregroundStyle(.secondary)
                    }
                }
                if let message = runner.message {
                    Text(message).font(.footnote).foregroundStyle(.secondary)
                }
                if let shareURL {
                    ShareLink(item: shareURL) {
                        Label(CL("書き出したファイルを共有", "Share Exported File",
                                 "分享导出的文件", "Compartir archivo exportado"),
                              systemImage: "square.and.arrow.up")
                    }
                }
            } footer: {
                Text(CL("元の音質のまま書き出します。見るだけのため、元のデータは変更しません。",
                        "Exports at original quality. Read-only; originals are not changed.",
                        "以原音质导出。只读，不更改原始数据。",
                        "Exporta con calidad original. Solo lectura."))
            }
            if !memos.isEmpty {
                Section(CL("ボイスメモ", "Voice Memos", "语音备忘录", "Notas de voz")) {
                    ForEach(memos, id: \.0) { memo in
                        Button {
                            exportMemo(memo.0)
                        } label: {
                            HStack(spacing: DS.rowSpacing) {
                                VStack(alignment: .leading,
                                       spacing: DS.textSpacing) {
                                    Text((memo.0 as NSString).lastPathComponent)
                                        .foregroundStyle(.primary).lineLimit(1)
                                    Text(ByteCountFormatter.string(
                                        fromByteCount: memo.1, countStyle: .file))
                                        .font(.footnote).foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                Image(systemName: "square.and.arrow.up")
                                    .foregroundStyle(Color.accentColor)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            if !bookmarks.isEmpty {
                Section("Safari") {
                    ForEach(bookmarks, id: \.self) { line in
                        Text(line).font(.footnote)
                            .fixedSize(horizontal: false, vertical: true)
                            .textSelection(.enabled)
                    }
                    Button {
                        exportBookmarks()
                    } label: {
                        Label(CL("ブックマークを書き出す", "Export Bookmarks",
                                 "导出书签", "Exportar marcadores"),
                              systemImage: "bookmark.fill")
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                status: searched
                    ? CL("メモ\(memos.count)件・ブックマーク\(bookmarks.count)件",
                         "\(memos.count) Memos, \(bookmarks.count) Bookmarks",
                         "备忘录 \(memos.count) 个·书签 \(bookmarks.count) 个",
                         "\(memos.count) notas, \(bookmarks.count) marcadores")
                    : CL("まだ探していません", "Not Searched Yet",
                         "尚未查找", "Aún sin buscar"),
                primaryTitle: CL("探す", "Find", "查找", "Buscar"),
                primarySymbol: "magnifyingglass",
                busy: runner.busy,
                onPrimary: {
                    runner.run(store: store, feature: .exports,
                               success: CL("探しました。",
                                           "Search finished.",
                                           "查找完成。",
                                           "Búsqueda terminada.")) { store in
                        let foundMemos = Self.findMemos(store: store)
                        let foundBookmarks = Self.findBookmarks(store: store)
                        await MainActor.run {
                            memos = foundMemos
                            bookmarks = foundBookmarks
                            searched = true
                        }
                        return CL("ボイスメモ\(foundMemos.count)件、ブックマーク\(foundBookmarks.count)件が見つかりました。",
                                  "Found \(foundMemos.count) voice memos and \(foundBookmarks.count) bookmarks.",
                                  "找到 \(foundMemos.count) 个语音备忘录与 \(foundBookmarks.count) 个书签。",
                                  "Se encontraron \(foundMemos.count) notas de voz y \(foundBookmarks.count) marcadores.")
                    }
                })
        }
    }

    private static func findMemos(store: Store) -> [(path: String, size: Int64)] {
        var result: [(path: String, size: Int64)] = []
        for root in ["/private/var/mobile/Media/Recordings",
                     "/private/var/mobile/Library/VoiceMemos"] {
            let files = (try? MoreFiles.scan(
                store: store, root: root, maxDepth: 4, limit: 2000)) ?? []
            result += files.filter {
                let name = $0.path.lowercased()
                return name.hasSuffix(".m4a") || name.hasSuffix(".qta")
                    || name.hasSuffix(".caf")
            }
        }
        var seen = Set<String>()
        return result.filter { seen.insert($0.0).inserted }
            .sorted { $0.0 > $1.0 }
    }

    private static func findBookmarks(store: Store) -> [String] {
        let path = "/private/var/mobile/Library/Safari/Bookmarks.db"
        let rows = (try? MoreSQLite.query(
            store: store, path: path,
            sql: "SELECT title, url FROM bookmarks WHERE url IS NOT NULL LIMIT 500",
            readOnly: true)) ?? []
        if !rows.isEmpty { return rows }
        // Fallback: pull URLs out of the database bytes.
        guard let data = (try? MoreFiles.read(store: store, path: path)) ?? nil,
              let text = String(data: data, encoding: .isoLatin1) else {
            return []
        }
        var found: [String] = []
        for part in text.split(whereSeparator: { $0.isWhitespace }) {
            let value = String(part)
            if value.hasPrefix("http://") || value.hasPrefix("https://") {
                found.append(value)
            }
            if found.count >= 500 { break }
        }
        return Array(Set(found)).sorted()
    }

    private func exportMemo(_ path: String) {
        let store = self.store
        Task.detached(priority: .userInitiated) {
            let data = (try? MoreFiles.read(store: store, path: path)) ?? nil
            await MainActor.run {
                guard let data else {
                    runner.message = CL("ボイスメモが読み取れませんでした。",
                                        "The voice memo could not be read.",
                                        "无法读取语音备忘录。",
                                        "No se pudo leer la nota de voz.")
                    return
                }
                let folder = Store.supportDirectory
                    .appendingPathComponent("Exports", isDirectory: true)
                try? FileManager.default.createDirectory(
                    at: folder, withIntermediateDirectories: true)
                let url = folder.appendingPathComponent(
                    (path as NSString).lastPathComponent)
                do {
                    try data.write(to: url, options: .atomic)
                    shareURL = url
                    runner.message = CL("書き出しました。上から共有できます。",
                                        "Exported. Share it above.",
                                        "已导出，可在上方分享。",
                                        "Exportado. Compártelo arriba.")
                } catch {
                    runner.message = CL("書き出せませんでした。",
                                        "Could not export it.",
                                        "无法导出。",
                                        "No se pudo exportar.")
                }
            }
        }
    }

    private func exportBookmarks() {
        let folder = Store.supportDirectory
            .appendingPathComponent("Exports", isDirectory: true)
        try? FileManager.default.createDirectory(
            at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent("SafariBookmarks.txt")
        try? Data(bookmarks.joined(separator: "\n").utf8)
            .write(to: url, options: .atomic)
        shareURL = url
    }
}

// MARK: - 10. Network diagnostics

struct MoreNetworkView: View {
    @ObservedObject private var network = NetworkStatus.shared
    @State private var host = "example.com"
    @State private var port = "443"
    @State private var lines: [String] = []
    @State private var busy = false

    var body: some View {
        List {
            if network.isOffline {
                Section { OfflineNotice() }
            }
            Section {
                TextField(CL("ホスト名", "Host name", "主机名", "Nombre de host"),
                          text: $host)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                TextField(CL("ポート", "Port", "端口", "Puerto"), text: $port)
                    .keyboardType(.numberPad)
                if !portValid {
                    Text(CL("ポートは1から65535の数字で入力してください。",
                            "Enter a port number from 1 to 65535.",
                            "端口请输入 1 到 65535 的数字。",
                            "Introduce un puerto del 1 al 65535."))
                        .font(.footnote).foregroundStyle(.orange)
                }
                if busy {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("処理中…", "Working…", "处理中…", "Procesando…"))
                            .foregroundStyle(.secondary)
                    }
                }
            } footer: {
                Text(CL("公開IP、DNS、TCP接続、TLSとHTTPの応答を確認します。",
                        "Checks public IP, DNS, TCP connection, TLS and HTTP response.",
                        "检查公网 IP、DNS、TCP 连接、TLS 与 HTTP 响应。",
                        "Comprueba IP pública, DNS, TCP, TLS y respuesta HTTP."))
            }
            if !lines.isEmpty {
                Section(CL("結果", "Results", "结果", "Resultados")) {
                    ForEach(lines, id: \.self) { line in
                        Text(line).font(.footnote)
                            .fixedSize(horizontal: false, vertical: true)
                            .textSelection(.enabled)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                status: host.trimmingCharacters(in: .whitespaces).isEmpty
                    ? CL("ホスト名を入力してください", "Enter a Host Name",
                         "请输入主机名", "Introduce un nombre de host")
                    : "\(host.trimmingCharacters(in: .whitespaces)):\(port)",
                primaryTitle: CL("診断", "Diagnose", "诊断", "Diagnosticar"),
                primarySymbol: "network",
                disabled: busy || !portValid
                    || host.trimmingCharacters(in: .whitespaces).isEmpty,
                busy: busy,
                onPrimary: { run() })
        }
    }

    private var portValid: Bool {
        guard let value = Int(port.trimmingCharacters(in: .whitespaces))
        else { return false }
        return (1...65535).contains(value)
    }

    private func run() {
        if network.isOffline {
            lines = [NetworkStatus.offlineMessage]
            return
        }
        busy = true
        lines = []
        let host = self.host.trimmingCharacters(in: .whitespaces)
        guard !host.isEmpty, portValid,
              let port = UInt16(self.port.trimmingCharacters(in: .whitespaces))
        else { busy = false; return }
        Task { @MainActor in
            var result: [String] = []
            var publicIPRequest = URLRequest(
                url: URL(string: "https://api.ipify.org")!)
            publicIPRequest.timeoutInterval = 10
            if let (data, _) = try? await URLSession.shared.data(
                for: publicIPRequest),
               let ip = String(data: data, encoding: .utf8) {
                result.append(CL("公開IP：\(ip)",
                                 "Public IP: \(ip)",
                                 "公网 IP：\(ip)",
                                 "IP pública: \(ip)"))
            } else {
                result.append(CL("公開IP：取得できませんでした",
                                 "Public IP: unavailable",
                                 "公网 IP：无法获取",
                                 "IP pública: no disponible"))
            }
            let resolved = Self.resolve(host).joined(separator: ", ")
            result.append(CL("DNS：\(resolved)", "DNS: \(resolved)", "DNS：\(resolved)", "DNS: \(resolved)"))
            let tcp = await Self.tcpCheck(host: host, port: port)
            result.append(tcp)
            if let url = URL(string: "https://\(host)/") {
                let start = Date()
                var request = URLRequest(url: url)
                request.timeoutInterval = 10
                if let (_, response) = try? await URLSession.shared.data(
                    for: request),
                   let http = response as? HTTPURLResponse {
                    let elapsed = Int(Date().timeIntervalSince(start) * 1000)
                    result.append(CL("TLSとHTTP：成功（\(http.statusCode)、\(elapsed)ミリ秒）",
                                     "TLS and HTTP: OK (\(http.statusCode), \(elapsed) ms)",
                                     "TLS 与 HTTP：成功（\(http.statusCode)，\(elapsed) 毫秒）",
                                     "TLS y HTTP: correcto (\(http.statusCode), \(elapsed) ms)"))
                } else {
                    result.append(CL("TLSとHTTP：失敗しました",
                                     "TLS and HTTP: failed",
                                     "TLS 与 HTTP：失败",
                                     "TLS y HTTP: falló"))
                }
            }
            lines = result
            busy = false
        }
    }

    private static func resolve(_ host: String) -> [String] {
        var hints = addrinfo()
        hints.ai_family = AF_UNSPEC
        hints.ai_socktype = SOCK_STREAM
        var info: UnsafeMutablePointer<addrinfo>?
        guard getaddrinfo(host, nil, &hints, &info) == 0, let first = info
        else {
            return [CL("解決できませんでした", "could not resolve",
                       "无法解析", "no se pudo resolver")]
        }
        defer { freeaddrinfo(info) }
        var addresses: [String] = []
        var cursor: UnsafeMutablePointer<addrinfo>? = first
        while let current = cursor {
            if let address = current.pointee.ai_addr {
                var buffer = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                if getnameinfo(address, current.pointee.ai_addrlen,
                               &buffer, socklen_t(buffer.count),
                               nil, 0, NI_NUMERICHOST) == 0 {
                    addresses.append(String(cString: buffer))
                }
            }
            cursor = current.pointee.ai_next
        }
        return Array(Set(addresses)).sorted()
    }

    private static func tcpCheck(host: String, port: UInt16) async -> String {
        await withCheckedContinuation { continuation in
            guard let endpointPort = NWEndpoint.Port(rawValue: port)
            else {
                continuation.resume(returning: CL(
                    "TCP \(port)：ポートが正しくありません",
                    "TCP \(port): invalid port",
                    "TCP \(port)：端口不正确",
                    "TCP \(port): puerto no válido"))
                return
            }
            let connection = NWConnection(
                host: NWEndpoint.Host(host),
                port: endpointPort,
                using: .tcp)
            let start = Date()
            var finished = false
            connection.stateUpdateHandler = { state in
                guard !finished else { return }
                switch state {
                case .ready:
                    finished = true
                    let elapsed = Int(Date().timeIntervalSince(start) * 1000)
                    connection.cancel()
                    continuation.resume(returning: CL(
                        "TCP \(port)：接続できました（\(elapsed)ミリ秒）",
                        "TCP \(port): connected (\(elapsed) ms)",
                        "TCP \(port)：已连接（\(elapsed) 毫秒）",
                        "TCP \(port): conectado (\(elapsed) ms)"))
                case .failed, .cancelled:
                    finished = true
                    continuation.resume(returning: CL(
                        "TCP \(port)：接続できませんでした",
                        "TCP \(port): could not connect",
                        "TCP \(port)：无法连接",
                        "TCP \(port): no se pudo conectar"))
                default:
                    break
                }
            }
            connection.start(queue: .global(qos: .userInitiated))
            DispatchQueue.global().asyncAfter(deadline: .now() + 8) {
                guard !finished else { return }
                finished = true
                connection.cancel()
                continuation.resume(returning: CL(
                    "TCP \(port)：時間切れです",
                    "TCP \(port): timed out",
                    "TCP \(port)：超时",
                    "TCP \(port): tiempo agotado"))
            }
        }
    }
}

// MARK: - 11. Shortcuts (including Gestalt editing by choice)

enum MoreShortcuts {
    static let writeEnabledKey = "poth0le.shortcutsWriteEnabled"
    static let pendingRespringKey = "poth0le.pendingRespring"

    static var writeEnabled: Bool {
        UserDefaults.standard.bool(forKey: writeEnabledKey)
    }

    /// Write intents run only when the user has turned them on
    /// in this screen (off by default) and confirmed in the
    /// shortcut itself. The apply path always keeps a verified
    /// pre-change backup first.
    static func guardWrite(confirm: Bool) throws {
        guard writeEnabled else {
            throw MoreFiles.error(
                "ショートカットからの書き換えが有効化されていません。Pudd1eの「ショートカット連携」でオンにしてください。",
                "Writing from Shortcuts is not enabled. Turn it on in Pudd1e, under Shortcuts.",
                "尚未启用通过快捷指令写入。请在 Pudd1e 的“快捷指令”中打开。",
                "La escritura desde Atajos no está activada. Actívala en Pudd1e, en Atajos.")
        }
        guard confirm else {
            throw MoreFiles.error(
                "確認がオフのため、何も変更していません。ショートカットの「確認済み」をオンにしてください。",
                "Confirmation is off, so nothing was changed. Turn on “Confirmed” in the shortcut.",
                "确认已关闭，因此未做任何更改。请在快捷指令中打开“已确认”。",
                "La confirmación está desactivada, así que no se cambió nada. Activa «Confirmado» en el atajo.")
        }
    }

    @MainActor
    static func loadedStore() async -> Store {
        let store = Store()
        store.loadExtras()
        await store.loadAndWait()
        return store
    }

    @MainActor
    static func applyAndWait(_ store: Store) async throws {
        guard !store.staged.isEmpty else { return }
        store.apply()
        while store.busy {
            try? await Task.sleep(for: .milliseconds(80))
        }
        if let message = store.message {
            throw MoreFiles.error(message, message, message, message)
        }
    }
}

struct MoreShortcutsView: View {
    @EnvironmentObject var store: Store
    @AppStorage(MoreShortcuts.writeEnabledKey)
    private var writeEnabled = false

    var body: some View {
        List {
            Section {
                Toggle(isOn: $writeEnabled) {
                    RowLabel(
                        title: CL("ショートカットからの書き換えを許可",
                                  "Allow Writing from Shortcuts",
                                  "允许通过快捷指令写入",
                                  "Permitir escribir desde Atajos"),
                        detail: CL("既定ではオフです",
                                   "Off by default",
                                   "默认关闭",
                                   "Desactivado por defecto"),
                        symbol: "bolt.square.fill", color: .indigo)
                }
            } header: {
                Text(CL("安全設定", "Safety", "安全设置", "Seguridad"))
            } footer: {
                Text(CL("オンにしても、ショートカット側で「確認済み」をオンにしないと書き換えません。変更する前に自動でバックアップを作成します。個別設定とキー編集は、設定で「危険な項目の有効化」もオンにしてください。",
                        "Even when on, a shortcut must also have “Confirmed” on. A backup is created automatically before each change. Individual settings and key editing also need “Enable Dangerous Items” turned on in Settings.",
                        "即使打开，快捷指令中也必须打开“已确认”。每次更改前都会自动备份。个别设置与键编辑还需在设置中打开“启用危险项目”。",
                        "Aunque esté activado, el atajo debe tener «Confirmado». Se crea una copia antes de cada cambio. Los ajustes individuales y la edición de claves también necesitan «Activar elementos peligrosos» en Ajustes."))
            }
            Section {
                ForEach(Self.actions, id: \.0) { action in
                    RowLabel(title: action.0, detail: action.1,
                             symbol: "bolt.fill", color: .indigo)
                }
            } header: {
                Text(CL("使えるアクション", "Available Actions",
                        "可用操作", "Acciones disponibles"))
            } footer: {
                Text(CL("ショートカットアプリでPudd1eを検索してください。Dynamic Islandの種類、プリセット、地域コード、フリップブック件数などを選んで実行できます。",
                        "Search for Pudd1e in the Shortcuts app. Choose the Dynamic Island type, presets, region code, flipbook count and more.",
                        "在快捷指令应用中搜索 Pudd1e。可选择 Dynamic Island 类型、预设、地区代码、翻页数量等。",
                        "Busca Pudd1e en Atajos. Elige el tipo de Dynamic Island, preajustes, región, cantidad de flipbook y más."))
            }
        }
        .listStyle(.insetGrouped)
    }

    private static var actions: [(String, String)] {
        [
            (CL("Dynamic Islandを選ぶ", "Choose Dynamic Island",
                "选择 Dynamic Island", "Elegir Dynamic Island"),
             CL("有効化、常に描画、サブタイプを選べます",
                "Enable, always render, or pick a subtype",
                "可启用、始终绘制或选择子类型",
                "Activar, dibujar siempre o elegir subtipo")),
            (CL("プリセットを適用", "Apply a Preset",
                "应用预设", "Aplicar un preajuste"),
             CL("パックや各プリセットを選んでオン・オフ",
                "Pick a pack or preset and turn it on or off",
                "选择套装或预设并开关",
                "Elige un paquete o preajuste y actívalo o desactívalo")),
            (CL("個別設定を切り替える", "Toggle an Individual Setting",
                "切换个别设置", "Alternar un ajuste individual"),
             CL("Gestaltの項目を選んで切り替え",
                "Pick a Gestalt item and toggle it",
                "选择 Gestalt 项目并切换",
                "Elige un elemento de Gestalt y altérnalo")),
            (CL("キーを編集", "Edit a Key", "编辑键", "Editar una clave"),
             CL("文字列、数値、ブール値、削除を選べます",
                "Choose string, number, boolean or remove",
                "可选择字符串、数值、布尔值或删除",
                "Elige cadena, número, booleano o eliminar")),
            (CL("プロファイルを適用", "Apply a Profile",
                "应用配置文件", "Aplicar un perfil"),
             CL("保存済みプロファイルの名前で適用",
                "Apply a saved profile by name",
                "按名称应用已保存的配置文件",
                "Aplica un perfil guardado por nombre")),
            (CL("Gestaltの値を読む", "Read a Gestalt Value",
                "读取 Gestalt 值", "Leer un valor de Gestalt"),
             CL("書き換えなしで現在の値を返します",
                "Returns the current value without writing",
                "不写入，返回当前值",
                "Devuelve el valor actual sin escribir")),
            (CL("リスプリング", "Respring", "注销", "Respring"),
             CL("Pudd1eを開いてSpringBoardを再起動",
                "Opens Pudd1e and restarts SpringBoard",
                "打开 Pudd1e 并重启 SpringBoard",
                "Abre Pudd1e y reinicia SpringBoard")),
        ]
    }
}

/// What to do with a chosen preset or setting.
enum MoreSwitchAction: String, AppEnum {
    case on, off, toggle

    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        "オン・オフ"
    }
    static var caseDisplayRepresentations: [MoreSwitchAction: DisplayRepresentation] {
        [
            .on: "オンにする",
            .off: "オフにする",
            .toggle: "切り替える",
        ]
    }
}

/// Dynamic Island choices, by formal name.
enum MoreDynamicIslandChoice: String, AppEnum {
    case enable
    case alwaysRenderOn
    case alwaysRenderOff
    case subtype2436
    case subtype2556
    case subtype2622
    case subtype2670
    case subtype2736
    case subtype2796
    case subtype2868
    case subtype2976

    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        "Dynamic Islandの種類"
    }
    static var caseDisplayRepresentations: [MoreDynamicIslandChoice: DisplayRepresentation] {
        [
            .enable: "Dynamic Islandを有効化",
            .alwaysRenderOn: "Dynamic Islandを常に描画（オン）",
            .alwaysRenderOff: "Dynamic Islandを常に描画（オフ）",
            .subtype2436: "サブタイプ 2436（iPhone Xと同じ・ホームバー）",
            .subtype2556: "サブタイプ 2556（iPhone 14 Proと同じ）",
            .subtype2622: "サブタイプ 2622（iPhone 16 Proと同じ）",
            .subtype2670: "サブタイプ 2670（対応機種名は未確認）",
            .subtype2736: "サブタイプ 2736（iPhone Airと同じ）",
            .subtype2796: "サブタイプ 2796（iPhone 14 Pro Maxと同じ）",
            .subtype2868: "サブタイプ 2868（iPhone 16 Pro Maxと同じ）",
            .subtype2976: "サブタイプ 2976（iPhone 15 Pro Maxと同じ）",
        ]
    }

    var presetID: String? {
        switch self {
        case .enable: return "dynamicIsland"
        case .subtype2436: return "homeBar2436"
        case .subtype2556: return "subtype2556"
        case .subtype2622: return "subtype2622"
        case .subtype2670: return "subtype2670"
        case .subtype2736: return "subtype2736"
        case .subtype2796: return "subtype2796"
        case .subtype2868: return "subtype2868"
        case .subtype2976: return "subtype2976"
        case .alwaysRenderOn, .alwaysRenderOff: return nil
        }
    }
}

/// Preset choices, by formal name.
enum MorePresetChoice: String, AppEnum {
    case packPowerSave, packProLike, packAI, packDisplayMax
    case packSELife, packIslandHomeBar, packCamera, packExperiment
    case aod, aodFlipbook, aodVibrancy, aodHighLuminance
    case dynamicIsland, liquidGlass, parallaxOff, hdrPhoto, pwm
    case bootChime, chargeLimit, tapToWake, actionButton
    case cameraControl, collisionSOS, stageManager, ipadApps
    case ai, generative, siriAIMode
    case regionUS, regionJP, regionHK, regionCN, regionTW
    case regionUK, regionCA
    case flipbook1, flipbook3, flipbook5

    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        "プリセット"
    }
    static var caseDisplayRepresentations: [MorePresetChoice: DisplayRepresentation] {
        [
            .packPowerSave: "省電力パック",
            .packProLike: "Proモデル向けパック",
            .packAI: "インテリジェンスパック",
            .packDisplayMax: "高輝度ディスプレイパック",
            .packSELife: "長持ちパック",
            .packIslandHomeBar: "Dynamic Islandとホームバー",
            .packCamera: "カメラ機能パック",
            .packExperiment: "実験用パック",
            .aod: "常時表示（AOD）",
            .aodFlipbook: "AODフリップブック",
            .aodVibrancy: "AOD Vibrancy",
            .aodHighLuminance: "高輝度AOD",
            .dynamicIsland: "Dynamic Island",
            .liquidGlass: "Liquid Glass 低電力",
            .parallaxOff: "視差効果を止める",
            .hdrPhoto: "HDR写真表示",
            .pwm: "PWM調光フラグ",
            .bootChime: "起動・終了音",
            .chargeLimit: "充電上限",
            .tapToWake: "タップでスリープ解除",
            .actionButton: "アクションボタン設定",
            .cameraControl: "カメラコントロール設定",
            .collisionSOS: "衝突検出SOS",
            .stageManager: "ステージマネージャ",
            .ipadApps: "iPadアプリ互換",
            .ai: "AI機能フラグ",
            .generative: "生成モデルシステム",
            .siriAIMode: "Siri AIモード",
            .regionUS: "地域コード 米国（LL）",
            .regionJP: "地域コード 日本（J）",
            .regionHK: "地域コード 香港（ZA）",
            .regionCN: "地域コード 中国本土（CH）",
            .regionTW: "地域コード 台湾（TA）",
            .regionUK: "地域コード 英国（B）",
            .regionCA: "地域コード カナダ（C）",
            .flipbook1: "フリップブック件数 1",
            .flipbook3: "フリップブック件数 3",
            .flipbook5: "フリップブック件数 5",
        ]
    }

    var presetID: String {
        switch self {
        case .flipbook1: return "aodFlipbookCount1"
        case .flipbook3: return "aodFlipbookCount3"
        case .flipbook5: return "aodFlipbookCount5"
        default: return rawValue
        }
    }
}

/// Value kind choices for key editing, by formal name.
enum MoreValueKindChoice: String, AppEnum {
    case string, number, boolean, remove

    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        "値の種類"
    }
    static var caseDisplayRepresentations: [MoreValueKindChoice: DisplayRepresentation] {
        [
            .string: "文字列",
            .number: "数値",
            .boolean: "ブール値",
            .remove: "削除",
        ]
    }
}

struct MoreChooseDynamicIslandIntent: AppIntent {
    static var title: LocalizedStringResource = "Dynamic Islandを選ぶ"
    static var description = IntentDescription(
        "Dynamic Islandの有効化、常に描画、サブタイプを選んで適用します。変更する前に自動でバックアップを作成します。")

    @Parameter(title: "Dynamic Islandの種類")
    var choice: MoreDynamicIslandChoice

    @Parameter(title: "確認済み", default: false)
    var confirm: Bool

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$choice)を適用する（確認済み：\(\.$confirm)）")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        try MoreShortcuts.guardWrite(confirm: confirm)
        let store = await MoreShortcuts.loadedStore()
        switch choice {
        case .alwaysRenderOn:
            try IslandRender.set(true, store: store)
        case .alwaysRenderOff:
            try IslandRender.set(false, store: store)
        default:
            guard let id = choice.presetID,
                  let preset = Presets.all.first(where: { $0.id == id })
            else {
                throw MoreFiles.error("選んだ項目が見つかりませんでした。",
                                      "The chosen item was not found.",
                                      "未找到所选项目。",
                                      "No se encontró el elemento elegido.")
            }
            if !store.isPresetOn(preset) {
                store.togglePreset(preset)
            }
            try await MoreShortcuts.applyAndWait(store)
        }
        store.recordHistory(title: "Dynamic Island",
                            detail: choice.rawValue)
        return .result(dialog: "適用しました。リスプリングすると反映される場合があります。")
    }
}

struct MoreApplyPresetIntent: AppIntent {
    static var title: LocalizedStringResource = "プリセットを適用"
    static var description = IntentDescription(
        "パックやプリセットを選んで、オン、オフ、切り替えのどれかで適用します。変更する前に自動でバックアップを作成します。")

    @Parameter(title: "プリセット")
    var preset: MorePresetChoice

    @Parameter(title: "オン・オフ")
    var action: MoreSwitchAction

    @Parameter(title: "確認済み", default: false)
    var confirm: Bool

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$preset)を\(\.$action)（確認済み：\(\.$confirm)）")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        try MoreShortcuts.guardWrite(confirm: confirm)
        let store = await MoreShortcuts.loadedStore()
        guard let found = Presets.all.first(
            where: { $0.id == preset.presetID }) else {
            throw MoreFiles.error("選んだプリセットが見つかりませんでした。",
                                  "The chosen preset was not found.",
                                  "未找到所选预设。",
                                  "No se encontró el preajuste elegido.")
        }
        let isOn = store.isPresetOn(found)
        switch action {
        case .on where !isOn, .off where isOn, .toggle:
            store.togglePreset(found)
        default:
            break
        }
        try await MoreShortcuts.applyAndWait(store)
        return .result(dialog: "適用しました。リスプリングすると反映される場合があります。")
    }
}

struct MoreToggleIndividualIntent: AppIntent {
    static var title: LocalizedStringResource = "個別設定を切り替える"
    static var description = IntentDescription(
        "Gestaltの項目をキーで指定して切り替えます。変更する前に自動でバックアップを作成します。")

    @Parameter(title: "Gestaltキー")
    var key: String

    @Parameter(title: "オン・オフ")
    var action: MoreSwitchAction

    @Parameter(title: "確認済み", default: false)
    var confirm: Bool

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$key)を\(\.$action)（確認済み：\(\.$confirm)）")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        try MoreShortcuts.guardWrite(confirm: confirm)
        let store = await MoreShortcuts.loadedStore()
        guard store.dangerousEditingEnabled else {
            throw MoreFiles.error(
                "危険な項目が有効化されていません。Pudd1eの設定で「危険な項目の有効化」をオンにしてください。",
                "Dangerous items are not enabled. Turn on “Enable Dangerous Items” in Pudd1e Settings.",
                "尚未启用危险项目。请在 Pudd1e 设置中打开“启用危险项目”。",
                "Los elementos peligrosos no están activados. Activa «Activar elementos peligrosos» en los ajustes de Pudd1e.")
        }
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard store.allGestaltKeys.contains(trimmed) else {
            throw MoreFiles.error(
                "そのGestaltキーは見つかりませんでした。個別設定で確認してください。",
                "That Gestalt key was not found. Check Individual Settings.",
                "未找到该 Gestalt 键。请在个别设置中确认。",
                "No se encontró esa clave de Gestalt. Compruébala en Ajustes individuales.")
        }
        let isOn = store.isKeyOn(trimmed)
        switch action {
        case .on where !isOn, .off where isOn, .toggle:
            store.toggleKey(trimmed)
        default:
            break
        }
        try await MoreShortcuts.applyAndWait(store)
        return .result(dialog: "適用しました。リスプリングすると反映される場合があります。")
    }
}

struct MoreEditKeyIntent: AppIntent {
    static var title: LocalizedStringResource = "キーを編集"
    static var description = IntentDescription(
        "Gestaltのキーを、文字列、数値、ブール値、削除のどれかで編集します。変更する前に自動でバックアップを作成します。")

    @Parameter(title: "Gestaltキー")
    var key: String

    @Parameter(title: "値の種類")
    var kind: MoreValueKindChoice

    @Parameter(title: "値")
    var value: String

    @Parameter(title: "確認済み", default: false)
    var confirm: Bool

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$key)を\(\.$kind)で\(\.$value)に編集する（確認済み：\(\.$confirm)）")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        try MoreShortcuts.guardWrite(confirm: confirm)
        let store = await MoreShortcuts.loadedStore()
        guard store.dangerousEditingEnabled else {
            throw MoreFiles.error(
                "危険な項目が有効化されていません。Pudd1eの設定で「危険な項目の有効化」をオンにしてください。",
                "Dangerous items are not enabled. Turn on “Enable Dangerous Items” in Pudd1e Settings.",
                "尚未启用危险项目。请在 Pudd1e 设置中打开“启用危险项目”。",
                "Los elementos peligrosos no están activados. Activa «Activar elementos peligrosos» en los ajustes de Pudd1e.")
        }
        let trimmedKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedValue = value.trimmingCharacters(
            in: .whitespacesAndNewlines)
        let staged: StagedValue
        switch kind {
        case .string:
            staged = .set(trimmedValue)
        case .number:
            let digits = trimmedValue.filter { $0.isASCII && $0.isNumber }
            guard digits == trimmedValue, let number = Int64(digits) else {
                throw MoreFiles.error(
                    "数値は数字だけで入力してください。",
                    "Enter numbers using digits only.",
                    "数值请只输入数字。",
                    "Introduce el número solo con dígitos.")
            }
            staged = .set(NSNumber(value: number))
        case .boolean:
            staged = .set(NSNumber(value: ["true", "1", "yes", "on"]
                .contains(trimmedValue.lowercased())))
        case .remove:
            staged = .remove
        }
        guard store.stageField(key: trimmedKey, value: staged) else {
            throw MoreFiles.error(
                "予約できませんでした。設定を確認してください。",
                "Could not stage the change. Check Settings.",
                "无法预约更改。请确认设置。",
                "No se pudo preparar el cambio. Comprueba los ajustes.")
        }
        try await MoreShortcuts.applyAndWait(store)
        return .result(dialog: "適用しました。リスプリングすると反映される場合があります。")
    }
}

struct MoreApplyProfileIntent: AppIntent {
    static var title: LocalizedStringResource = "プロファイルを適用"
    static var description = IntentDescription(
        "保存済みプロファイルを名前で選んで適用します。変更する前に自動でバックアップを作成します。")

    @Parameter(title: "プロファイル名")
    var name: String

    @Parameter(title: "確認済み", default: false)
    var confirm: Bool

    static var parameterSummary: some ParameterSummary {
        Summary("プロファイル\(\.$name)を適用する（確認済み：\(\.$confirm)）")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        try MoreShortcuts.guardWrite(confirm: confirm)
        let store = await MoreShortcuts.loadedStore()
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let profile = store.profiles.first(where: {
            $0.name.localizedCaseInsensitiveCompare(trimmed) == .orderedSame
        }) else {
            throw MoreFiles.error(
                "その名前のプロファイルが見つかりませんでした。",
                "No profile with that name was found.",
                "未找到该名称的配置文件。",
                "No se encontró un perfil con ese nombre.")
        }
        store.applyProfile(profile)
        try await MoreShortcuts.applyAndWait(store)
        return .result(dialog: "適用しました。リスプリングすると反映される場合があります。")
    }
}

struct MoreReadGestaltIntent: AppIntent {
    static var title: LocalizedStringResource = "Gestaltの値を読む"
    static var description = IntentDescription(
        "Gestaltの現在の値を、書き換えなしで返します。")

    @Parameter(title: "Gestaltキー")
    var key: String

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$key)の値を読む")
    }

    @MainActor
    func perform() async throws
        -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        let store = await MoreShortcuts.loadedStore()
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        let value = Store.describeWithKind(store.effectiveValue(for: trimmed))
        return .result(value: value, dialog: "\(value)")
    }
}

struct MoreRespringIntent: AppIntent {
    static var title: LocalizedStringResource = "リスプリング"
    static var description = IntentDescription(
        "Pudd1eを開いてSpringBoardを再起動します。")
    static var openAppWhenRun: Bool { true }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        UserDefaults.standard.set(true,
                                  forKey: MoreShortcuts.pendingRespringKey)
        return .result(dialog: "SpringBoardを再起動します。")
    }
}

struct MoreAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: MoreChooseDynamicIslandIntent(),
            phrases: [
                "\(.applicationName)でDynamic Islandを選ぶ",
                "\(.applicationName)のDynamic Islandを変更",
            ],
            shortTitle: "Dynamic Islandを選ぶ",
            systemImageName: "capsule.fill")
        AppShortcut(
            intent: MoreApplyPresetIntent(),
            phrases: [
                "\(.applicationName)でプリセットを適用",
            ],
            shortTitle: "プリセットを適用",
            systemImageName: "slider.horizontal.3")
        AppShortcut(
            intent: MoreRespringIntent(),
            phrases: [
                "\(.applicationName)でリスプリング",
            ],
            shortTitle: "リスプリング",
            systemImageName: "arrow.triangle.2.circlepath")
    }
}
