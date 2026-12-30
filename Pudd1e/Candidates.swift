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
// can be restored from the same screen. Features that have not
// been confirmed on iPhone SE 3 / iOS 27.3 say so in the app.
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
            return CL("CarPlay壁紙の差し替え", "CarPlay Wallpaper", "CarPlay 壁纸", "Fondo de CarPlay")
        case .installedWallpaper:
            return CL("今の壁紙の取り出し", "Installed Wallpaper", "导出当前壁纸", "Fondo instalado")
        case .appArtwork:
            return CL("アプリの起動画面・効果音の差し替え", "App Launch Images and Sounds", "应用启动图与音效", "Imágenes de inicio y sonidos")
        case .profileSwitches:
            return CL("構成プロファイル項目とOTAアップデート停止", "Configuration Profiles and OTA Updates", "配置描述文件与 OTA 更新", "Perfiles de configuración y OTA")
        case .shortcuts:
            return CL("ショートカットのバナー消し・隠しシステムアプリ", "Shortcuts and Hidden System Apps", "快捷指令横幅与隐藏系统应用", "Atajos y apps del sistema ocultas")
        case .liquidGlassApps:
            return CL("他社アプリのLiquid Glass有効化", "Liquid Glass in Other Apps", "其他应用的 Liquid Glass", "Liquid Glass en otras apps")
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
            return CL("ライトとダークの壁紙を変更", "Replace light and dark wallpapers", "更换浅色与深色壁纸", "Cambiar fondos claro y oscuro")
        case .installedWallpaper:
            return CL("元画像と見た目を保存・共有", "Save and share the originals", "保存并分享原图", "Guardar y compartir los originales")
        case .appArtwork:
            return CL("アプリごとの絵と音を変更", "Replace per-app artwork and sounds", "更换每个应用的图案与声音", "Cambiar imagen y sonido por app")
        case .profileSwitches:
            return CL("制限項目とアップデートの停止", "Restrictions and update blocking", "限制项目与停止更新", "Restricciones y bloqueo de actualizaciones")
        case .shortcuts:
            return CL("通知バナーと隠れたアプリ", "Banners and hidden apps", "通知横幅与隐藏应用", "Banners y apps ocultas")
        case .liquidGlassApps:
            return CL("対応アプリ内部の実験設定", "Experimental settings in supported apps", "受支持应用内的实验设置", "Ajustes experimentales en apps compatibles")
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
             .keypadTheme, .appArtwork:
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

    static func checkPath(_ path: String) throws {
        guard path.hasPrefix("/private/var/mobile/")
                || path.hasPrefix("/private/var/containers/")
                || path.hasPrefix("/private/var/preferences/")
        else {
            throw error("対象の場所が確認できないため、何も変更していません。",
                        "The target location could not be confirmed, so nothing was changed.",
                        "无法确认目标位置，因此未做任何更改。",
                        "No se pudo confirmar la ubicación, así que no se cambió nada.")
        }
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
                let data: Data? = try store.withAccessPath(parent) {
                    FileManager.default.contents(atPath: path)
                }
                if let data {
                    let name = "\(index).bin"
                    let url = directory.appendingPathComponent(name)
                    try data.write(to: url, options: .atomic)
                    guard try Data(contentsOf: url) == data else {
                        throw error("変更前のバックアップを確認できなかったため、何も変更していません。",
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
            throw error("変更前のバックアップを作成できなかったため、何も変更していません。",
                        "The pre-change backup could not be created, so nothing was changed.",
                        "无法创建更改前的备份，因此未做任何更改。",
                        "No se pudo crear la copia previa, así que no se cambió nada.")
        }
    }

    static func records(feature: CandidateFeature) -> [CandidateBackupRecord] {
        let directory = root.appendingPathComponent(feature.rawValue)
        let children = (try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: nil)) ?? []
        return children.compactMap { child in
            guard let data = try? Data(contentsOf:
                    child.appendingPathComponent("manifest.json")),
                  var record = try? JSONDecoder().decode(
                    CandidateBackupRecord.self, from: data)
            else { return nil }
            record.directory = child
            return record
        }.sorted { $0.date > $1.date }
    }

    /// Restores the newest change record. The state from before
    /// the restore is kept as a safety record first.
    @discardableResult
    static func restoreLatest(store: Store,
                              feature: CandidateFeature) throws -> Int {
        guard let record = records(feature: feature)
            .first(where: { !$0.safety }) else {
            throw error("戻せるバックアップがまだありません。",
                        "There is no backup to restore yet.",
                        "尚无可恢复的备份。",
                        "Aún no hay una copia para restaurar.")
        }
        _ = try backup(store: store, feature: feature,
                       paths: record.entries.map(\.path), safety: true)
        for entry in record.entries {
            try checkPath(entry.path)
            let parent = (entry.path as NSString).deletingLastPathComponent
            try store.withAccessPath(parent) {
                if entry.existed, let name = entry.fileName {
                    let data = try Data(contentsOf:
                        record.directory.appendingPathComponent(name))
                    try FileManager.default.createDirectory(
                        atPath: parent, withIntermediateDirectories: true)
                    try data.write(to: URL(fileURLWithPath: entry.path))
                    guard FileManager.default.contents(atPath: entry.path) == data
                    else {
                        throw error("復元後の確認ができませんでした。",
                                    "The restored file could not be verified.",
                                    "无法验证恢复后的文件。",
                                    "No se pudo verificar el archivo restaurado.")
                    }
                } else if FileManager.default.fileExists(atPath: entry.path) {
                    try FileManager.default.removeItem(atPath: entry.path)
                }
            }
        }
        return record.entries.count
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
                try store.withAccessPath(parent) {
                    if originals[path] == nil {
                        originals[path] = FileManager.default
                            .contents(atPath: path)
                    }
                    if let data {
                        try FileManager.default.createDirectory(
                            atPath: parent,
                            withIntermediateDirectories: true)
                        try data.write(to: URL(fileURLWithPath: path))
                        guard FileManager.default
                            .contents(atPath: path) == data else {
                            throw error("書き込み後の確認ができませんでした。元の状態に戻します。",
                                        "The write could not be verified. Restoring the previous state.",
                                        "无法验证写入结果。正在恢复原状。",
                                        "No se pudo verificar la escritura. Restaurando el estado anterior.")
                        }
                    } else if FileManager.default.fileExists(atPath: path) {
                        try FileManager.default.removeItem(atPath: path)
                    }
                }
            }
        } catch {
            // Best-effort rollback of everything touched so far.
            for (path, original) in originals {
                let parent = (path as NSString).deletingLastPathComponent
                _ = try? store.withAccessPath(parent) {
                    if let original {
                        try? original.write(to: URL(fileURLWithPath: path))
                    } else {
                        try? FileManager.default.removeItem(atPath: path)
                    }
                }
            }
            throw error
        }
    }

    static func read(store: Store, path: String) throws -> Data? {
        try checkPath(path)
        let parent = (path as NSString).deletingLastPathComponent
        return try store.withAccessPath(parent) {
            FileManager.default.contents(atPath: path)
        }
    }

    static func readPlist(store: Store, path: String) throws -> [String: Any] {
        guard let data = try read(store: store, path: path) else { return [:] }
        guard let object = try? PropertyListSerialization.propertyList(
                from: data, options: [], format: nil),
              let dict = object as? [String: Any] else {
            throw error("対象の設定ファイルが読み取れなかったため、何も変更していません。",
                        "The settings file could not be read, so nothing was changed.",
                        "无法读取设置文件，因此未做任何更改。",
                        "No se pudo leer el archivo de ajustes, así que no se cambió nada.")
        }
        return dict
    }

    /// Edits one plist dictionary in place with backup and
    /// read-back verification. Returning false from the closure
    /// leaves the file untouched.
    static func editPlist(store: Store, feature: CandidateFeature,
                          path: String,
                          _ mutate: (inout [String: Any]) -> Bool) throws {
        var dict = try readPlist(store: store, path: path)
        guard mutate(&dict) else { return }
        guard PropertyListSerialization.propertyList(dict, isValidFor: .binary)
        else {
            throw error("編集後の内容が正しいplistにならなかったため、書き込んでいません。",
                        "The edited content was not a valid plist, so it was not written.",
                        "编辑后的内容不是有效的 plist，因此未写入。",
                        "El contenido editado no era un plist válido, así que no se escribió.")
        }
        let data = try PropertyListSerialization.data(
            fromPropertyList: dict, format: .binary, options: 0)
        try write(store: store, feature: feature, path: path, data: data)
    }

    /// Bounded recursive listing under one granted root.
    static func scan(store: Store, root: String, maxDepth: Int = 5,
                     limit: Int = 4000) throws -> [String] {
        try checkPath(root)
        return try store.withAccessPath(root) {
            var found: [String] = []
            func walk(_ path: String, _ depth: Int) {
                guard depth <= maxDepth, found.count < limit else { return }
                let names = (try? FileManager.default
                    .contentsOfDirectory(atPath: path)) ?? []
                for name in names.sorted() {
                    guard found.count < limit else { return }
                    let child = path + "/" + name
                    var isDirectory: ObjCBool = false
                    guard FileManager.default.fileExists(
                        atPath: child, isDirectory: &isDirectory)
                    else { continue }
                    if isDirectory.boolValue {
                        walk(child, depth + 1)
                    } else {
                        found.append(child)
                    }
                }
            }
            walk(root, 0)
            return found
        }
    }

    static func exists(store: Store, path: String) -> Bool {
        (try? read(store: store, path: path)) != nil
    }
}

// MARK: - Shared screen pieces

struct CandidateLockBanner: View {
    var body: some View {
        HStack(spacing: DS.rowSpacing) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
            Text(CL("危険な編集が有効化されていません。設定で「危険なGestaltキーの編集を有効化」をオンにするまで、この項目は編集できません。",
                    "Dangerous editing is not enabled. Turn on “Enable dangerous Gestalt key editing” in Settings before editing this item.",
                    "尚未启用危险编辑。在设置中打开“启用危险 Gestalt 键编辑”后才能编辑此项目。",
                    "La edición peligrosa no está activada. Activa «Activar la edición de claves Gestalt peligrosas» en Ajustes para editar este elemento."))
                .foregroundStyle(.red)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct CandidateNotice: View {
    let feature: CandidateFeature
    var body: some View {
        VStack(alignment: .leading, spacing: DS.textSpacing) {
            Text(CL("変更する前に自動でバックアップを作成し、この画面から元に戻せます。iPhone SE 3 / iOS 27.3での実機確認はまだのため、効かない場合があります。",
                    "A backup is created automatically before each change and can be restored from this screen. This has not yet been confirmed on iPhone SE 3 / iOS 27.3, so it may not take effect.",
                    "每次更改前都会自动创建备份，并可在此画面恢复。尚未在 iPhone SE 3 / iOS 27.3 上实机确认，可能不会生效。",
                    "Se crea una copia automáticamente antes de cada cambio y se puede restaurar desde esta pantalla. Aún no se ha confirmado en iPhone SE 3 / iOS 27.3, así que puede no surtir efecto."))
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

    func run(store: Store, feature: CandidateFeature,
             success: String,
             _ work: @escaping (Store) throws -> String?) {
        guard !busy else { return }
        busy = true
        message = nil
        Task.detached(priority: .userInitiated) {
            do {
                let extra = try work(store)
                await MainActor.run {
                    self.busy = false
                    self.message = extra ?? success
                    store.appendLog(feature.title + "：" + (extra ?? success))
                    store.recordHistory(title: feature.title,
                                        detail: extra ?? success)
                    store.refreshBackups()
                }
            } catch {
                await MainActor.run {
                    self.busy = false
                    self.message = error.localizedDescription
                    store.appendLog(feature.title + "：" + error.localizedDescription)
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
                "現在の状態も、戻す前に自動で退避されます。危険な編集がロック中でも復元できます。",
                "The current state is also kept automatically before restoring. Restoring works even while dangerous editing is locked.",
                "恢复前也会自动保留当前状态。即使危险编辑被锁定，也可以恢复。",
                "El estado actual también se conserva antes de restaurar. Restaurar funciona aunque la edición peligrosa esté bloqueada."))
        }
    }

    private func reload() {
        latest = CandidateFiles.records(feature: feature)
            .first(where: { !$0.safety })
    }
}

/// One header for every candidate screen: the same icon plate
/// and colour as the hub row, the same explanation button, what
/// the screen can do, the automatic backup, how to restore,
/// the unconfirmed-on-device note, and — for dangerous items —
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
                           message: what + "\n\n" + CL(
                            "変更する前に自動でバックアップを作成し、この画面の「変更前の状態に戻す」から元に戻せます。iPhone SE 3 / iOS 27.3での実機確認はまだのため、効かない場合があります。",
                            "A backup is created automatically before each change and can be restored with “Restore the Previous State” on this screen. This has not yet been confirmed on iPhone SE 3 / iOS 27.3, so it may not take effect.",
                            "每次更改前都会自动创建备份，并可通过此画面的“恢复更改前的状态”恢复。尚未在 iPhone SE 3 / iOS 27.3 上实机确认，可能不会生效。",
                            "Se crea una copia automáticamente antes de cada cambio y se puede restaurar con «Restaurar el estado anterior» en esta pantalla. Aún no se ha confirmado en iPhone SE 3 / iOS 27.3, así que puede no surtir efecto."),
                           caution: feature.dangerous)
            }
            Text(what)
                .fixedSize(horizontal: false, vertical: true)
            Text(CL("変更する前に自動でバックアップを作成します。元に戻すときは、この画面下部の「変更前の状態に戻す」を使ってください。iPhone SE 3 / iOS 27.3での実機確認はまだのため、効かない場合があります。",
                    "A backup is created automatically before each change. To undo, use “Restore the Previous State” at the bottom of this screen. This has not yet been confirmed on iPhone SE 3 / iOS 27.3, so it may not take effect.",
                    "每次更改前都会自动创建备份。需要撤销时，请使用此画面底部的“恢复更改前的状态”。尚未在 iPhone SE 3 / iOS 27.3 上实机确认，可能不会生效。",
                    "Se crea una copia automáticamente antes de cada cambio. Para deshacerlo, usa «Restaurar el estado anterior» al final de esta pantalla. Aún no se ha confirmado en iPhone SE 3 / iOS 27.3, así que puede no surtir efecto."))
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
        List {
            if sections.allSatisfy({ shown($0).isEmpty }) {
                ContentUnavailableView.search(text: query)
                    .listRowBackground(Color.clear)
            }
            ForEach(sections, id: \.self) { section in
                let items = shown(section)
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
                                                + CL("変更する前に自動でバックアップを作成し、各画面から元に戻せます。iPhone SE 3 / iOS 27.3での実機確認はまだのため、効かない場合があります。",
                                                     "A backup is created automatically before each change and can be restored from each screen. This has not yet been confirmed on iPhone SE 3 / iOS 27.3, so it may not take effect.",
                                                     "每次更改前都会自动创建备份，并可在各画面恢复。尚未在 iPhone SE 3 / iOS 27.3 上实机确认，可能不会生效。",
                                                     "Se crea una copia automáticamente antes de cada cambio y se puede restaurar desde cada pantalla. Aún no se ha confirmado en iPhone SE 3 / iOS 27.3, así que puede no surtir efecto."),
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
            case .liquidGlassApps: LiquidGlassAppsCandidateView()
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
private class SBEntry: NSObject, NSCoding {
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
            }
            Section {
                Button { apply() } label: {
                    Label(CL("適用する", "Apply", "应用", "Aplicar"),
                          systemImage: "checkmark.circle.fill")
                }
                .disabled(runner.busy)
                Button(role: .destructive) { clear() } label: {
                    Label(CL("上書きをすべて消す", "Remove All Overrides",
                             "移除全部覆盖", "Quitar todas las sustituciones"),
                          systemImage: "trash")
                }
                .disabled(runner.busy)
            } footer: {
                Text(CL("反映にはリスプリングや再起動が必要な場合があります。",
                        "A respring or restart may be needed for it to take effect.",
                        "可能需要注销或重启才能生效。",
                        "Puede hacer falta un respring o reinicio para que surta efecto."))
            }
            CandidateRestoreSection(runner: runner, feature: .statusBar)
        }
        .listStyle(.insetGrouped)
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
                Button { apply() } label: {
                    Label(CL("適用する", "Apply", "应用", "Aplicar"),
                          systemImage: "checkmark.circle.fill")
                }
                .disabled(selected == nil || runner.busy)
                Button(role: .destructive) { clearAll() } label: {
                    Label(CL("すべてのバッジ上書きを消す",
                             "Remove All Badge Overrides",
                             "移除全部角标覆盖",
                             "Quitar todas las sustituciones de insignias"),
                          systemImage: "trash")
                }
                .disabled(runner.busy)
            } header: {
                Text(CL("バッジの編集", "Badge Editing", "角标编辑",
                        "Edición de insignias"))
            } footer: {
                Text(CL("空欄で適用すると、そのアプリの文字の上書きだけを消します。反映にはリスプリングが必要な場合があります。",
                        "Applying with an empty field removes only that app's text override. A respring may be needed.",
                        "空白应用只会移除该应用的文字覆盖。可能需要注销才能生效。",
                        "Aplicar con el campo vacío quita solo la sustitución de esa app. Puede hacer falta un respring."))
            }
            CandidateRestoreSection(runner: runner, feature: .badges)
        }
        .listStyle(.insetGrouped)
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
                            text: hide ? "" : text)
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
        if let identifier, !text.isEmpty, text != "0" {
            let value = Int64(text).map { String($0) } ?? quoted(text)
            statements = [
                "INSERT OR IGNORE INTO application_identifier_tab(application_identifier) VALUES (\(quoted(identifier)))",
                "INSERT OR IGNORE INTO key_tab(key) VALUES ('SBApplicationBadgeKey')",
                """
                INSERT INTO kvs(application_identifier, key, value)
                SELECT a.id, k.id, \(value)
                FROM application_identifier_tab a, key_tab k
                WHERE a.application_identifier = \(quoted(identifier))
                  AND k.key = 'SBApplicationBadgeKey'
                ON CONFLICT(application_identifier, key)
                DO UPDATE SET value = excluded.value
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
            _ = try MoreSQLite.query(store: store, path: databasePath,
                                     sql: "BEGIN IMMEDIATE TRANSACTION",
                                     readOnly: false)
            for sql in statements {
                _ = try MoreSQLite.query(store: store, path: databasePath,
                                         sql: sql, readOnly: false)
            }
            _ = try MoreSQLite.query(store: store, path: databasePath,
                                     sql: "COMMIT", readOnly: false)
            _ = try MoreSQLite.query(
                store: store, path: databasePath,
                sql: "PRAGMA wal_checkpoint(PASSIVE)", readOnly: false)
        } catch {
            _ = try? MoreSQLite.query(store: store, path: databasePath,
                                      sql: "ROLLBACK", readOnly: false)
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
                Button { apply() } label: {
                    Label(CL("選んだ絵柄を写真に差し替える",
                             "Replace the Selected Artwork with the Photo",
                             "将所选图案换成照片",
                             "Sustituir el diseño elegido por la foto"),
                          systemImage: "wallet.pass.fill")
                }
                .disabled(selected == nil || photoData == nil || runner.busy)
            } header: {
                Text(CL("差し替え", "Replacement", "替换", "Sustitución"))
            } footer: {
                Text(CL("Walletを開き直すと反映される場合があります。",
                        "Reopening Wallet may apply the change.",
                        "重新打开 Wallet 后可能生效。",
                        "Volver a abrir Wallet puede aplicar el cambio."))
            }
            CandidateRestoreSection(runner: runner, feature: .wallet)
        }
        .listStyle(.insetGrouped)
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
                Button { applyOne() } label: {
                    Label(CL("選んだボタンを写真に差し替える",
                             "Replace the Selected Key with the Photo",
                             "将所选按键换成照片",
                             "Sustituir la tecla elegida por la foto"),
                          systemImage: "circle.grid.3x3.fill")
                }
                .disabled(locked || selected == nil
                          || photoData == nil || runner.busy)
                Button { importing = true } label: {
                    Label(CL("ZIPテーマを適用する", "Apply a ZIP Theme",
                             "应用 ZIP 主题", "Aplicar un tema ZIP"),
                          systemImage: "shippingbox.fill")
                }
                .disabled(locked || targets.isEmpty || runner.busy)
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
                Button { applyIcon() } label: {
                    Label(CL("アイコンを写真に差し替える",
                             "Replace the Icon with the Photo",
                             "将图标换成照片",
                             "Sustituir el icono por la foto"),
                          systemImage: "square.grid.3x3.fill")
                }
                .disabled(locked || selected == nil
                          || photoData == nil || runner.busy)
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
                Button { restoreLayout() } label: {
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
        .onAppear(perform: reloadLayout)
        .onChange(of: runner.busy) { if !$0 { reloadLayout() } }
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
    @State private var loading = true

    private var locked: Bool { !store.dangerousEditingEnabled }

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
                        disabled: locked || loading || runner.busy,
                        isOn: Binding(
                            get: { states[item.id] ?? false },
                            set: { set(item, on: $0) }))
                }
            } header: {
                Text(CL("隠し項目", "Hidden Items", "隐藏项目",
                        "Elementos ocultos"))
            } footer: {
                Text(CL("切り替えるたびに、変更前のバックアップを作成します。",
                        "A pre-change backup is created for every switch.",
                        "每次切换都会创建更改前的备份。",
                        "Se crea una copia previa con cada cambio."))
            }
            CandidateRestoreSection(runner: runner,
                                    feature: .hiddenSettings)
        }
        .listStyle(.insetGrouped)
        .onAppear(perform: load)
        .onChange(of: runner.busy) { if !$0 { load() } }
    }

    private func load() {
        loading = true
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
            await MainActor.run { states = result; loading = false }
        }
    }

    private func set(_ item: Item, on: Bool) {
        states[item.id] = on
        runner.run(store: store, feature: .hiddenSettings, success: CL(
            "項目を変更しました。リスプリングやアプリの再起動で反映される場合があります。",
            "Item changed. A respring or app relaunch may apply it.",
            "已更改项目。注销或重新打开应用后可能生效。",
            "Elemento cambiado. Un respring o reabrir la app puede aplicarlo.")) { store in
            try CandidateFiles.editPlist(
                store: store, feature: .hiddenSettings,
                path: item.path) { dict in
                if on {
                    dict[item.key] = NSNumber(value: true)
                } else {
                    dict.removeValue(forKey: item.key)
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
    @State private var loading = true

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
                    disabled: loading || runner.busy,
                    isOn: Binding(get: { alwaysEveryone },
                                  set: { set($0) }))
            } header: {
                Text(CL("受信設定", "Receiving", "接收设置", "Recepción"))
            } footer: {
                Text(CL("オフにすると期限の制限だけを戻します。受信設定そのものは変更しません。知らない人からの受信では確認コードが求められる場合があります。",
                        "Turning it off restores only the timeout; the receiving mode itself is left unchanged. A confirmation code may still be required for people you do not know.",
                        "关闭后只恢复期限限制，不更改接收设置本身。陌生人发送时仍可能需要确认码。",
                        "Al desactivarlo solo vuelve el límite de tiempo; el modo de recepción no cambia. Puede seguir pidiéndose un código para personas desconocidas."))
            }
            CandidateRestoreSection(runner: runner, feature: .airDrop)
        }
        .listStyle(.insetGrouped)
        .onAppear(perform: load)
        .onChange(of: runner.busy) { if !$0 { load() } }
    }

    private func load() {
        let store = self.store
        Task.detached(priority: .userInitiated) {
            let dict = (try? CandidateFiles.readPlist(
                store: store, path: Self.path)) ?? [:]
            let on = (dict["OverrideTimeLimitEveryoneMode"] as? NSNumber)?
                .boolValue == true
            await MainActor.run { alwaysEveryone = on; loading = false }
        }
    }

    private func set(_ on: Bool) {
        alwaysEveryone = on
        runner.run(store: store, feature: .airDrop, success: on ? CL(
            "AirDrop「すべての人」を常時有効にしました。",
            "AirDrop Everyone is now always on.",
            "已将 AirDrop 设为始终允许所有人。",
            "AirDrop para todos está siempre activado.") : CL(
            "AirDropの10分制限を戻しました。",
            "The AirDrop 10-minute timeout is back.",
            "已恢复 AirDrop 的 10 分钟限制。",
            "El límite de 10 minutos de AirDrop ha vuelto.")) { store in
            try CandidateFiles.editPlist(
                store: store, feature: .airDrop, path: Self.path) { dict in
                if on {
                    dict["OverrideTimeLimitEveryoneMode"] = NSNumber(value: true)
                    dict["DiscoverableMode"] = "Everyone"
                } else {
                    dict.removeValue(forKey: "OverrideTimeLimitEveryoneMode")
                }
                return true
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
    @State private var photoData: Data?
    @State private var loading = true

    var body: some View {
        List {
            CandidateHeaderSection(feature: .carPlayWallpaper, what: CL(
                "CarPlayのライトとダークの壁紙キャッシュを探します。形式を安全に作り直す方法が未確認のため、現時点では差し替えず、元のファイルのバックアップと復元だけを行います。",
                "Find the CarPlay light and dark wallpaper caches. Because a safe way to rebuild their format is unconfirmed, they are not replaced yet; only backup and restore of the original files are performed.",
                "查找 CarPlay 的浅色与深色壁纸缓存。由于尚未确认安全重建其格式的方法，目前不替换，只备份和恢复原文件。",
                "Busca las cachés de fondos claro y oscuro de CarPlay. Como no se ha confirmado una forma segura de reconstruir su formato, aún no se sustituyen; solo se hace copia y restauración de los originales."))
            CandidateTargetSection(
                title: CL("CarPlay壁紙", "CarPlay Wallpapers",
                          "CarPlay 壁纸", "Fondos de CarPlay"),
                targets: targets, selected: $selected, loading: loading,
                emptyText: CL("CarPlay壁紙が見つかりませんでした。CarPlayに一度接続して壁紙を選んでから開き直してください。",
                              "No CarPlay wallpapers were found. Connect to CarPlay once and choose a wallpaper, then reopen this screen.",
                              "未找到 CarPlay 壁纸。请先连接一次 CarPlay 并选择壁纸，再重新打开此画面。",
                              "No se encontraron fondos de CarPlay. Conéctate una vez a CarPlay, elige un fondo y vuelve a abrir esta pantalla."))
            Section {
                CandidatePhotoRow(photoData: $photoData,
                                  disabled: runner.busy)
                Button { apply() } label: {
                    Label(CL("選んだ壁紙を写真に差し替える",
                             "Replace the Selected Wallpaper with the Photo",
                             "将所选壁纸换成照片",
                             "Sustituir el fondo elegido por la foto"),
                          systemImage: "car.fill")
                }
                .disabled(selected == nil || photoData == nil || runner.busy)
            } header: {
                Text(CL("差し替え", "Replacement", "替换", "Sustitución"))
            } footer: {
                Text(CL("CarPlayに接続し直すと反映される場合があります。",
                        "Reconnecting to CarPlay may apply the change.",
                        "重新连接 CarPlay 后可能生效。",
                        "Volver a conectar CarPlay puede aplicar el cambio."))
            }
            CandidateRestoreSection(runner: runner,
                                    feature: .carPlayWallpaper)
        }
        .listStyle(.insetGrouped)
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

    private func apply() {
        guard let path = selected, let photo = photoData else { return }
        runner.run(store: store, feature: .carPlayWallpaper, success: CL(
            "CarPlay壁紙を差し替えました。CarPlayに接続し直してください。",
            "CarPlay wallpaper replaced. Reconnect to CarPlay.",
            "已替换 CarPlay 壁纸。请重新连接 CarPlay。",
            "Fondo de CarPlay sustituido. Vuelve a conectar CarPlay.")) { store in
            _ = photo
            _ = try CandidateFiles.backup(
                store: store, feature: .carPlayWallpaper, paths: [path])
            throw CandidateFiles.error(
                "CarPlay壁紙の形式を安全に作り直す方法がまだ確認できていないため、差し替えは行っていません。元のファイルのバックアップだけを作成しました。",
                "A safe way to rebuild the CarPlay wallpaper format has not been confirmed yet, so it was not replaced. Only a backup of the original file was created.",
                "尚未确认安全重建 CarPlay 壁纸格式的方法，因此未替换。只创建了原文件备份。",
                "Aún no se ha confirmado una forma segura de reconstruir el formato del fondo de CarPlay, así que no se sustituyó. Solo se creó una copia del original.")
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
                if let preview {
                    Image(uiImage: preview)
                        .resizable().scaledToFit()
                        .clipShape(RoundedRectangle(
                            cornerRadius: DS.imageRadius, style: .continuous))
                        .listRowInsets(EdgeInsets())
                        .accessibilityHidden(true)
                }
                Button { export() } label: {
                    Label(CL("選んだ壁紙を保存する",
                             "Save the Selected Wallpaper",
                             "保存所选壁纸",
                             "Guardar el fondo elegido"),
                          systemImage: "photo.on.rectangle.angled")
                }
                .disabled(selected == nil || runner.busy)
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
                Text(CL("元の形式のまま保存します。画像として読み取れない形式ではプレビューは表示されません。",
                        "Saved in the original format. Formats that cannot be read as an image have no preview.",
                        "以原格式保存。无法作为图像读取的格式没有预览。",
                        "Se guarda en el formato original. Los formatos que no se puedan leer como imagen no tienen vista previa."))
            }
            CandidateRestoreSection(runner: runner,
                                    feature: .installedWallpaper)
        }
        .listStyle(.insetGrouped)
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
            await MainActor.run { preview = image }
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
                Button { applyImage() } label: {
                    Label(CL("選んだ起動画面を写真に差し替える",
                             "Replace the Selected Launch Image with the Photo",
                             "将所选启动图换成照片",
                             "Sustituir la imagen de inicio por la foto"),
                          systemImage: "play.rectangle.fill")
                }
                .disabled(locked || selected == nil
                          || photoData == nil || runner.busy)
                Button { importingSound = true } label: {
                    Label(CL("選んだ効果音を音声ファイルに差し替える",
                             "Replace the Selected Sound with an Audio File",
                             "将所选音效换成音频文件",
                             "Sustituir el sonido por un archivo de audio"),
                          systemImage: "speaker.wave.2.fill")
                }
                .disabled(locked || selected == nil || runner.busy)
            } header: {
                Text(CL("差し替え", "Replacement", "替换", "Sustitución"))
            } footer: {
                Text(CL("画像として読み取れない起動画面は変更しません。効果音は元の形式と違う音声では鳴らない場合があります。",
                        "Launch images that cannot be read as an image are not changed. A sound in a different format from the original may not play.",
                        "无法作为图像读取的启动图不会更改。与原格式不同的音效可能无法播放。",
                        "Las imágenes de inicio que no se puedan leer como imagen no se cambian. Un sonido en otro formato puede no reproducirse."))
            }
            CandidateRestoreSection(runner: runner, feature: .appArtwork)
        }
        .listStyle(.insetGrouped)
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
            await MainActor.run { targets = result; loading = false }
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
    @State private var profiles: [String] = []
    @State private var loading = true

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
                    disabled: locked || loading || runner.busy,
                    isOn: Binding(get: { otaBlocked },
                                  set: { setOTA($0) }))
            } header: {
                Text(CL("OTAアップデート", "OTA Updates",
                        "OTA 更新", "Actualizaciones OTA"))
            } footer: {
                Text(CL("反映には再起動が必要な場合があります。戻すときはこのスイッチをオフにするか、下の「変更前の状態に戻す」を使ってください。",
                        "A restart may be needed. To undo, turn this switch off or use “Restore the Previous State” below.",
                        "可能需要重启。恢复时请关闭此开关，或使用下方的“恢复更改前的状态”。",
                        "Puede hacer falta reiniciar. Para deshacerlo, desactiva el interruptor o usa «Restaurar el estado anterior»."))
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
        .onAppear(perform: load)
        .onChange(of: runner.busy) { if !$0 { load() } }
    }

    private func load() {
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
                otaBlocked = blocked
                profiles = Array(files.filter {
                    $0.lowercased().hasSuffix(".plist")
                }.sorted().prefix(40))
                loading = false
            }
        }
    }

    private func setOTA(_ block: Bool) {
        otaBlocked = block
        runner.run(store: store, feature: .profileSwitches, success: block ? CL(
            "OTAアップデートを止める設定にしました。再起動すると反映される場合があります。",
            "OTA updates are set to be stopped. A restart may apply it.",
            "已设置停止 OTA 更新。重启后可能生效。",
            "Las actualizaciones OTA quedarán detenidas. Reiniciar puede aplicarlo.") : CL(
            "OTAアップデートの停止を解除しました。再起動すると反映される場合があります。",
            "OTA update blocking was removed. A restart may apply it.",
            "已解除 OTA 更新停止。重启后可能生效。",
            "Se quitó el bloqueo de OTA. Reiniciar puede aplicarlo.")) { store in
            try CandidateFiles.editPlist(
                store: store, feature: .profileSwitches,
                path: Self.mobileAssetPath) { dict in
                for (key, value) in Self.payload {
                    if block {
                        dict[key] = value
                    } else {
                        dict.removeValue(forKey: key)
                    }
                }
                return true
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
                } else if bannerClips.isEmpty {
                    Text(CL("バナーの対象になるショートカットは見つかりませんでした。",
                            "No shortcuts with a banner were found.",
                            "未找到带横幅的快捷指令。",
                            "No se encontraron atajos con banner."))
                        .foregroundStyle(.secondary)
                }
                Button { removeBanners() } label: {
                    Label(CL("ショートカットのバナーを消す",
                             "Remove Shortcut Banners",
                             "移除快捷指令横幅",
                             "Quitar banners de atajos"),
                          systemImage: "bolt.square.fill")
                }
                .disabled(loading || bannerClips.isEmpty || runner.busy)
            } header: {
                Text(CL("通知バナー", "Notification Banner",
                        "通知横幅", "Banner de notificación"))
            } footer: {
                Text(CL("対象はホーム画面に追加したショートカットだけです。自動化の通知すべてが消えるわけではありません。",
                        "Only shortcuts added to the Home Screen are affected. Not every automation notification disappears.",
                        "仅影响已添加到主屏幕的快捷指令。并非所有自动化通知都会消失。",
                        "Solo afecta a atajos añadidos a la pantalla de inicio. No desaparecen todas las notificaciones de automatización."))
            }
            MoreAppPicker(selected: $selected)
            Section {
                Button {
                    if let selected { store.openApp(selected.identifier) }
                } label: {
                    Label(CL("選んだアプリを開く", "Open the Selected App",
                             "打开所选应用", "Abrir la app elegida"),
                          systemImage: "app.fill")
                }
                .disabled(selected == nil || runner.busy)
            } header: {
                Text(CL("隠しシステムアプリ", "Hidden System Apps",
                        "隐藏的系统应用", "Apps del sistema ocultas"))
            } footer: {
                Text(CL("開けないアプリもあります。ホーム画面への追加は、確認済みの方法がないため行いません。",
                        "Some apps cannot be opened. Adding them to the Home Screen is not performed because no confirmed method is available.",
                        "有些应用无法打开。由于没有已确认的方法，不会将其添加到主屏幕。",
                        "Algunas apps no se pueden abrir. No se añaden a la pantalla de inicio porque no hay un método confirmado."))
            }
            CandidateRestoreSection(runner: runner, feature: .shortcuts)
        }
        .listStyle(.insetGrouped)
        .onAppear(perform: load)
        .onChange(of: runner.busy) { if !$0 { load() } }
    }

    private func load() {
        loading = true
        let store = self.store
        Task.detached(priority: .userInitiated) {
            let files = (try? CandidateFiles.scan(
                store: store, root: Self.webClips, maxDepth: 2)) ?? []
            var found: [String] = []
            for path in files where path.hasSuffix("/Info.plist") {
                let dict = (try? CandidateFiles.readPlist(
                    store: store, path: path)) ?? [:]
                if dict["ShortcutIdentifier"] != nil {
                    found.append(path)
                }
            }
            await MainActor.run {
                bannerClips = found.sorted()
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
                var dict = try CandidateFiles.readPlist(
                    store: store, path: path)
                dict.removeValue(forKey: "ShortcutIdentifier")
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

// MARK: - 13. Liquid Glass in other apps

struct LiquidGlassAppsCandidateView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = CandidateRunner()
    @State private var states: [String: Bool] = [:]
    @State private var loading = true

    private static let path =
        "/private/var/mobile/Library/Preferences/.GlobalPreferences.plist"

    private struct Item: Identifiable {
        let key: String
        let title: String
        let detail: String
        var id: String { key }
    }

    private var items: [Item] {
        [
            Item(key: "com.apple.SwiftUI.IgnoreSolariumLinkedOnCheck",
                 title: CL("古いアプリにもLiquid Glassを適用",
                           "Apply Liquid Glass to Older Apps",
                           "让旧版应用也使用 Liquid Glass",
                           "Aplicar Liquid Glass a apps antiguas"),
                 detail: CL("古い作りのアプリでもガラスの見た目を使わせます",
                            "Makes even older apps use the glass look",
                            "让旧版应用也使用玻璃外观",
                            "Hace que incluso apps antiguas usen el cristal")),
            Item(key: "com.apple.SwiftUI.IgnoreSolariumOptOut",
                 title: CL("開発者の無効化設定を上書きする",
                           "Override Developer Opt-Out",
                           "覆盖开发者的停用设置",
                           "Anular la desactivación del desarrollador"),
                 detail: CL("Liquid Glassを止めているアプリにも適用します",
                            "Applies Liquid Glass even where developers opted out",
                            "即使开发者停用也应用 Liquid Glass",
                            "Aplica Liquid Glass aunque el desarrollador lo desactivara")),
            Item(key: "com.apple.SwiftUI.IgnoreSolariumHardwareCheck",
                 title: CL("機種の確認を無視する",
                           "Ignore the Hardware Check",
                           "忽略机型检查",
                           "Ignorar la comprobación de hardware"),
                 detail: CL("機種によるLiquid Glassの制限を外します",
                            "Removes hardware gating for Liquid Glass",
                            "取消机型对 Liquid Glass 的限制",
                            "Quita la limitación de hardware de Liquid Glass")),
        ]
    }

    var body: some View {
        List {
            CandidateHeaderSection(feature: .liquidGlassApps, what: CL(
                "他社アプリ内部のLiquid Glass実験設定を、全体設定で有効化します。アプリの更新で効かなくなる場合があり、表示が崩れることもあります。",
                "Enable the experimental Liquid Glass settings inside other apps through the global preferences. App updates may break this, and layouts may glitch.",
                "通过全局设置启用其他应用内的 Liquid Glass 实验设置。应用更新后可能失效，显示也可能异常。",
                "Activa los ajustes experimentales de Liquid Glass en otras apps mediante las preferencias globales. Las actualizaciones pueden romperlo y los diseños pueden fallar."))
            Section {
                if loading {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("設定を読み込んでいます…", "Loading settings…",
                                "正在读取设置…", "Cargando ajustes…"))
                            .foregroundStyle(.secondary)
                    }
                }
                ForEach(items) { item in
                    CandidateToggleRow(
                        title: item.title, detail: item.detail,
                        symbol: "drop.fill", color: .blue,
                        disabled: loading || runner.busy,
                        isOn: Binding(
                            get: { states[item.key] ?? false },
                            set: { set(item, on: $0) }))
                }
            } header: {
                Text(CL("Liquid Glassの実験設定",
                        "Experimental Liquid Glass Settings",
                        "Liquid Glass 实验设置",
                        "Ajustes experimentales de Liquid Glass"))
            } footer: {
                Text(CL("対象のアプリを閉じて開き直して確認してください。表示が崩れたらオフに戻すか、下の「変更前の状態に戻す」を使ってください。",
                        "Close and reopen the target app to check. If the layout breaks, turn the switch off or use “Restore the Previous State” below.",
                        "请关闭并重新打开目标应用确认。若显示异常，请关闭开关或使用下方的“恢复更改前的状态”。",
                        "Cierra y reabre la app para comprobarlo. Si el diseño se rompe, desactiva el interruptor o usa «Restaurar el estado anterior»."))
            }
            CandidateRestoreSection(runner: runner,
                                    feature: .liquidGlassApps)
        }
        .listStyle(.insetGrouped)
        .onAppear(perform: load)
        .onChange(of: runner.busy) { if !$0 { load() } }
    }

    private func load() {
        loading = true
        let store = self.store
        let keys = items.map(\.key)
        Task.detached(priority: .userInitiated) {
            let dict = (try? CandidateFiles.readPlist(
                store: store, path: Self.path)) ?? [:]
            var result: [String: Bool] = [:]
            for key in keys {
                result[key] = (dict[key] as? NSNumber)?.boolValue ?? false
            }
            await MainActor.run { states = result; loading = false }
        }
    }

    private func set(_ item: Item, on: Bool) {
        states[item.key] = on
        runner.run(store: store, feature: .liquidGlassApps, success: CL(
            "設定を変更しました。対象のアプリを開き直してください。",
            "Setting changed. Reopen the target app.",
            "已更改设置。请重新打开目标应用。",
            "Ajuste cambiado. Reabre la app de destino.")) { store in
            try CandidateFiles.editPlist(
                store: store, feature: .liquidGlassApps,
                path: Self.path) { dict in
                if on {
                    dict[item.key] = NSNumber(value: true)
                } else {
                    dict.removeValue(forKey: item.key)
                }
                return true
            }
            return nil
        }
    }
}
