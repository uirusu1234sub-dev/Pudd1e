// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — workshops and audits. Item 7 from the research list
// (widgets, controls and Live Activity) is deliberately absent:
// it would need an app extension and a second App ID.
// Everything here either uses public APIs inside this app's own
// container, or reads through the existing hotd0g / worse_query
// access layer. Writes outside the container first keep a
// verified backup (MoreFiles) and can be restored from the same
// screen; dangerous items stay behind the same lock and red
// warning as dangerous Gestalt editing. Keychain and TCC are
// not reachable and are never claimed to be.
import AVFoundation
import CoreLocation
import CoreMotion
import Foundation
import Photos
import SQLite3
import SwiftUI
import UIKit

// MARK: - Catalogue

enum WorkshopFeature: String, CaseIterable, Identifiable {
    case partialReset, appLanguage, webData
    case profileWorkshop, alternateIcon
    case lockFootnote, lockBehavior, homeExtras
    case messages, photosAudit, callsVoicemail, mediaStats
    case sensors

    var id: String { rawValue }

    var title: String {
        switch self {
        case .partialReset:
            return CL("アプリごとの部分リセット", "Per-App Partial Reset", "按应用部分重置", "Restablecimiento parcial por app")
        case .appLanguage:
            return CL("アプリごとの強制言語・地域設定", "Per-App Language and Region", "按应用强制语言与地区", "Idioma y región por app")
        case .webData:
            return CL("アプリ内Webデータの監査と削除", "In-App Web Data Audit and Removal", "应用内 Web 数据审计与删除", "Auditoría y borrado de datos web")
        case .profileWorkshop:
            return CL("構成プロファイル工房", "Configuration Profile Workshop", "配置描述文件工坊", "Taller de perfiles de configuración")
        case .alternateIcon:
            return CL("Pudd1e自身の代替アイコン", "Alternate Pudd1e Icon", "Pudd1e 自身的备用图标", "Icono alternativo de Pudd1e")
        case .lockFootnote:
            return CL("ロック画面フットノート文字", "Lock Screen Footnote", "锁定屏幕脚注文字", "Texto al pie de la pantalla bloqueada")
        case .lockBehavior:
            return CL("ロック画面の挙動調整", "Lock Screen Behavior", "锁定屏幕行为调整", "Comportamiento de la pantalla bloqueada")
        case .homeExtras:
            return CL("ホーム画面と通知まわりの小物", "Home Screen and Notification Extras", "主屏幕与通知小调整", "Extras de inicio y notificaciones")
        case .messages:
            return CL("メッセージのアーカイブと書き出し", "Messages Archive and Export", "信息存档与导出", "Archivo y exportación de mensajes")
        case .photosAudit:
            return CL("写真ライブラリの原本監査と書き出し", "Photo Library Originals Audit and Export", "照片图库原图审计与导出", "Auditoría y exportación de originales")
        case .callsVoicemail:
            return CL("留守番電話と通話履歴の書き出し", "Voicemail and Call History Export", "语音信箱与通话记录导出", "Exportar buzón de voz y llamadas")
        case .mediaStats:
            return CL("Podcastとミュージックの統計と書き出し", "Podcast and Music Statistics and Export", "播客与音乐统计与导出", "Estadísticas y exportación de podcasts y música")
        case .sensors:
            return CL("センサー工房", "Sensor Workshop", "传感器工坊", "Taller de sensores")
        }
    }

    var detail: String {
        switch self {
        case .partialReset:
            return CL("消さずに設定や書類だけ初期化", "Reset settings or documents without deleting", "不删除应用，只重置设置或文稿", "Restablecer ajustes o documentos sin borrar")
        case .appLanguage:
            return CL("そのアプリだけ言語と地域を変更", "Change language and region for one app", "只更改该应用的语言与地区", "Cambiar idioma y región de una app")
        case .webData:
            return CL("Cookieの値は表示せずファイル単位で削除", "Remove by file without showing cookie values", "不显示 Cookie 值，按文件删除", "Borrar por archivo sin mostrar cookies")
        case .profileWorkshop:
            return CL("Web Clip、Wi-Fi、暗号化DNSなどを作成", "Create Web Clips, Wi-Fi, encrypted DNS and more", "创建 Web Clip、Wi-Fi、加密 DNS 等", "Crear Web Clips, Wi-Fi, DNS cifrado y más")
        case .alternateIcon:
            return CL("ライトとダークのみ、色合いなし", "Light and dark only, no tinted variant", "仅浅色与深色，无色调版本", "Solo claro y oscuro, sin variante tintada")
        case .lockFootnote:
            return CL("ロック画面下部の文字列と表示", "Footnote text and lock screen display items", "锁定屏幕底部文字与显示项", "Texto inferior y elementos de bloqueo")
        case .lockBehavior:
            return CL("自動消灯、充電中、低バッテリー警告", "Idle time, charging dimming, low battery alerts", "自动熄屏、充电变暗、低电量提醒", "Apagado, atenuación al cargar y batería baja")
        case .homeExtras:
            return CL("検索、視差効果、ブレッドクラムなど", "Search, parallax, breadcrumbs and more", "搜索、视差、面包屑等", "Búsqueda, paralaje, migas de pan y más")
        case .messages:
            return CL("検索、HTMLとCSVで書き出し", "Search and export as HTML and CSV", "搜索并导出为 HTML 与 CSV", "Buscar y exportar en HTML y CSV")
        case .photosAudit:
            return CL("原本のまま書き出し、書き換えない", "Export originals without rewriting the library", "导出原图，不改写图库", "Exportar originales sin reescribir la fototeca")
        case .callsVoicemail:
            return CL("音声、文字起こし、履歴を保存", "Save audio, transcripts and history", "保存音频、转写与记录", "Guardar audio, transcripciones e historial")
        case .mediaStats:
            return CL("購読、再生回数、プレイリスト", "Subscriptions, play counts and playlists", "订阅、播放次数与播放列表", "Suscripciones, reproducciones y listas")
        case .sensors:
            return CL("水準器、コンパス、気圧、GPS、騒音", "Level, compass, pressure, GPS and noise", "水平仪、指南针、气压、GPS 与噪声", "Nivel, brújula, presión, GPS y ruido")
        }
    }

    var symbol: String {
        switch self {
        case .partialReset: return "arrow.counterclockwise.circle.fill"
        case .appLanguage: return "character.bubble.fill"
        case .webData: return "globe"
        case .profileWorkshop: return "doc.badge.plus"
        case .alternateIcon: return "app.badge.fill"
        case .lockFootnote: return "lock.rectangle.fill"
        case .lockBehavior: return "lock.rotation"
        case .homeExtras: return "house.fill"
        case .messages: return "message.fill"
        case .photosAudit: return "photo.stack.fill"
        case .callsVoicemail: return "phone.badge.waveform"
        case .mediaStats: return "music.note.list"
        case .sensors: return "gauge.with.dots.needle.33percent"
        }
    }

    var color: IconColor {
        switch self {
        case .profileWorkshop: return .blue
        case .partialReset, .webData, .lockBehavior: return .orange
        case .appLanguage, .messages: return .green
        case .alternateIcon, .photosAudit, .mediaStats: return .pink
        case .lockFootnote, .homeExtras, .sensors: return .purple
        case .callsVoicemail: return .cyan
        }
    }

    var dangerous: Bool {
        switch self {
        case .partialReset, .appLanguage, .webData,
             .lockFootnote, .lockBehavior, .homeExtras:
            return true
        default:
            return false
        }
    }

    /// Which notice a screen shows. Only screens that change data
    /// outside this app (and keep a backup) may promise a restore;
    /// read-only and local-only screens must not.
    var noticeKind: WorkshopNoticeKind {
        switch self {
        case .partialReset, .appLanguage, .webData, .lockFootnote,
             .lockBehavior, .homeExtras:
            return .restore
        case .messages, .photosAudit, .callsVoicemail, .mediaStats:
            return .readOnly
        case .profileWorkshop, .alternateIcon, .sensors:
            return .localOnly
        }
    }

    var noticeText: String {
        switch noticeKind {
        case .restore:
            return CL("変更する前に自動でバックアップを作成し、この画面から元に戻せます。実機確認はまだのため、効かない場合があります。",
                      "A backup is created automatically before each change and can be restored from this screen. This has not yet been confirmed on a real device, so it may not work.",
                      "每次更改前都会自动创建备份，并可在此画面恢复。尚未在真机上确认，因此可能无效。",
                      "Se crea una copia automáticamente antes de cada cambio y se puede restaurar desde esta pantalla. Aún no se ha confirmado en un dispositivo real, por lo que puede no surtir efecto.")
        case .readOnly:
            return CL("読み取り専用です。対象のデータは変更しません。書き出したファイルはこのアプリ内に残ります。実機確認はまだのため、読めない場合があります。",
                      "Read-only. The target data is never changed. Exported files remain inside this app. This has not yet been confirmed on a real device, so it may not be readable.",
                      "只读。不会更改目标数据。导出的文件会保留在本应用内。尚未在真机上确认，因此可能无法读取。",
                      "Solo lectura. Los datos de destino nunca se cambian. Los archivos exportados quedan dentro de esta app. Aún no se ha confirmado en un dispositivo real, por lo que puede no poder leerse.")
        case .localOnly:
            return CL("この画面の操作はPudd1e内と書き出したファイルだけに反映され、バックアップからの復元はありません。実機確認はまだのため、効かない場合があります。",
                      "This screen only affects Pudd1e itself and files it exports; there is no restore from a backup. This has not yet been confirmed on a real device, so it may not work.",
                      "此画面的操作仅影响 Pudd1e 本身与导出的文件，没有从备份恢复的功能。尚未在真机上确认，因此可能无效。",
                      "Esta pantalla solo afecta a Pudd1e y a los archivos que exporta; no hay restauración desde una copia. Aún no se ha confirmado en un dispositivo real, por lo que puede no surtir efecto.")
        }
    }

    var section: String {
        switch self {
        case .partialReset, .appLanguage, .webData, .lockFootnote,
             .lockBehavior, .homeExtras, .alternateIcon:
            return CL("カスタマイズ", "Customization", "自定义", "Personalización")
        case .messages, .photosAudit, .callsVoicemail, .mediaStats:
            return CL("書き出し", "Export", "导出", "Exportación")
        case .profileWorkshop, .sensors:
            return CL("工房", "Workshops", "工坊", "Talleres")
        }
    }
}

enum WorkshopNoticeKind {
    case restore, readOnly, localOnly
}

// MARK: - Shared pieces

@MainActor
final class WorkshopRunner: ObservableObject {
    @Published var busy = false
    @Published var message: String?
    @Published var exportURL: URL?

    func run(store: Store, feature: WorkshopFeature, success: String,
             onFinish: ((Bool) -> Void)? = nil,
             _ work: @escaping (Store) async throws -> (String?, URL?)) {
        guard !busy else { return }
        busy = true
        message = nil
        exportURL = nil
        Task.detached(priority: .userInitiated) {
            do {
                let (extra, url) = try await work(store)
                await MainActor.run {
                    self.busy = false
                    self.message = extra ?? success
                    if let url { self.exportURL = url }
                    // Log and history keep only the summary the
                    // caller supplied; the full result (which can
                    // contain message text or extracted content)
                    // stays on this screen.
                    store.appendLog(feature.title + "：" + success)
                    store.recordHistory(title: feature.title,
                                        detail: success)
                    store.refreshBackups()
                    onFinish?(true)
                }
            } catch {
                await MainActor.run {
                    self.busy = false
                    self.message = localizedFailureText(error)
                    let summary = String(error.localizedDescription
                        .split(separator: "\n").first ?? "")
                    store.appendLog(feature.title + "："
                                    + String(summary.prefix(120)))
                    onFinish?(false)
                }
            }
        }
    }
}

struct WorkshopNotice: View {
    let feature: WorkshopFeature
    var body: some View {
        VStack(alignment: .leading, spacing: DS.textSpacing) {
            Text(feature.noticeText)
                .font(.footnote).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(CL("他のアプリのKeychainとプライバシー権限のデータベースには届きません。パスワード一覧や権限変更はできません。",
                    "Other apps' Keychain items and the privacy-permissions database are not reachable. Passwords cannot be listed and permissions cannot be changed.",
                    "无法访问其他应用的 Keychain 与隐私权限数据库。不能列出密码，也不能更改权限。",
                    "No se puede acceder al Keychain de otras apps ni a la base de datos de permisos. No se pueden listar contraseñas ni cambiar permisos."))
                .font(.footnote).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct WorkshopRestoreSection: View {
    @EnvironmentObject var store: Store
    @ObservedObject var runner: WorkshopRunner
    let feature: WorkshopFeature
    var onRestoreFinished: ((Bool) -> Void)? = nil
    @State private var confirming = false
    @State private var hasBackup = false

    private func refreshBackupState() {
        hasBackup = MoreFiles.records(
            feature: "workshop-\(feature.rawValue)")
            .contains { !$0.safety }
    }

    var body: some View {
        Section {
            // Restoring is always allowed, even while the
            // dangerous-editing lock is on: the lock gates making
            // changes, never undoing them. It still asks first,
            // and stays disabled until a backup actually exists,
            // so the button never looks usable when it is not.
            Button {
                confirming = true
            } label: {
                Label(CL("変更前の状態に戻す", "Restore the Previous State",
                         "恢复更改前的状态", "Restaurar el estado anterior"),
                      systemImage: "arrow.uturn.backward")
            }
            .disabled(runner.busy || !hasBackup)
            if !hasBackup {
                Text(CL("戻せるバックアップはまだありません。変更を適用すると、変更前の状態がここから戻せるようになります。",
                        "There is no backup to restore yet. After a change is applied, the previous state can be restored from here.",
                        "尚无可恢复的备份。应用更改后，即可在此恢复更改前的状态。",
                        "Aún no hay copia para restaurar. Tras aplicar un cambio, el estado anterior se podrá restaurar desde aquí."))
                    .font(.footnote).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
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
                    .textSelection(.enabled)
            }
            if let url = runner.exportURL {
                ShareLink(item: url) {
                    Label(CL("書き出したファイルを共有", "Share the Exported File",
                             "共享导出的文件", "Compartir el archivo exportado"),
                          systemImage: "square.and.arrow.up")
                }
            }
        } header: {
            Text(CL("元に戻す", "Restore", "恢复", "Restaurar"))
        } footer: {
            VStack(alignment: .leading, spacing: DS.textSpacing) {
                if feature.dangerous {
                    Label(CL("危険な変更です。「危険な項目の有効化」がオフの間は変更できません。",
                             "This is a dangerous change. It cannot be made while “Enable Dangerous Items” is off.",
                             "这是危险更改。“启用危险项目”关闭时无法更改。",
                             "Es un cambio peligroso. No se puede hacer mientras «Activar elementos peligrosos» esté desactivado."),
                          systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote).foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }
                WorkshopNotice(feature: feature)
            }
        }
        .onAppear(perform: refreshBackupState)
        .onChange(of: runner.busy) { _, busy in
            if !busy { refreshBackupState() }
        }
        .confirmationDialog(
            CL("変更前の状態に戻しますか？", "Restore the Previous State?",
               "要恢复更改前的状态吗？", "¿Restaurar el estado anterior?"),
            isPresented: $confirming, titleVisibility: .visible) {
            Button(CL("元に戻す", "Restore", "恢复", "Restaurar"),
                   role: .destructive) {
                runner.run(store: store, feature: feature,
                           success: CL("元に戻しました。反映にはリスプリングや再起動が必要な場合があります。",
                                       "Restored. A respring or restart may be needed for it to take effect.",
                                       "已恢复。可能需要注销或重启才能生效。",
                                       "Restaurado. Puede hacer falta un respring o reinicio para que surta efecto."),
                           onFinish: onRestoreFinished) { store in
                    _ = try MoreFiles.restoreLatest(
                        store: store, feature: "workshop-\(feature.rawValue)")
                    return (nil, nil)
                }
            }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
        } message: {
            Text(CL("現在の状態も退避してから、直近の変更前のバックアップに戻します。反映にはリスプリングや再起動が必要な場合があります。",
                    "The current state is kept aside first, then the most recent pre-change backup is restored. A respring or restart may be needed.",
                    "会先保留当前状态，再恢复最近一次更改前的备份。可能需要注销或重启才能生效。",
                    "Primero se guarda el estado actual y luego se restaura la copia previa más reciente. Puede hacer falta un respring o reinicio."))
        }
    }
}

/// Result-only section for read-only and public-API screens.
struct WorkshopResultSection: View {
    @ObservedObject var runner: WorkshopRunner
    let feature: WorkshopFeature
    var body: some View {
        Section {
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
                    .textSelection(.enabled)
            }
            if let url = runner.exportURL {
                ShareLink(item: url) {
                    Label(CL("書き出したファイルを共有", "Share the Exported File",
                             "共享导出的文件", "Compartir el archivo exportado"),
                          systemImage: "square.and.arrow.up")
                }
            }
        } header: {
            Text(CL("結果", "Result", "结果", "Resultado"))
        } footer: {
            WorkshopNotice(feature: feature)
        }
    }
}

enum WorkshopFiles {
    static var exportsDirectory: URL {
        let documents = FileManager.default.urls(
            for: .documentDirectory, in: .userDomainMask)[0]
        let directory = documents.appendingPathComponent(
            "Exports", isDirectory: true)
        try? FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true)
        return directory
    }

    static func writeExport(name: String, data: Data) throws -> URL {
        let stamp = ISO8601DateFormatter().string(from: Date())
            .replacingOccurrences(of: ":", with: "-")
        let safe = name.replacingOccurrences(of: "/", with: "-")
        let url = exportsDirectory.appendingPathComponent(
            "\(stamp)-\(safe)")
        try data.write(to: url, options: .atomic)
        return url
    }

    static func writeExport(name: String, text: String) throws -> URL {
        try writeExport(name: name, data: Data(text.utf8))
    }

    /// Removes one file outside this app's container. A
    /// preference plist is flushed after removal as well, so
    /// cfprefsd cannot write its cached copy back and silently
    /// undo the deletion (the same reason MoreFiles flushes
    /// after every write and restore).
    @discardableResult
    static func remove(store: Store, path: String) throws -> Bool {
        let parent = (path as NSString).deletingLastPathComponent
        return try store.withAccessPath(parent) {
            guard FileManager.default.fileExists(atPath: path) else {
                return false
            }
            try FileManager.default.removeItem(atPath: path)
            PreferencesCache.flush(path: path)
            return true
        }
    }

    static func container(for app: AppEntry) throws -> String {
        guard let container = GXCustomizationAccess.launchContainer(
            for: app.identifier) else {
            throw MoreFiles.error(
                "アプリのデータ領域が見つかりませんでした。",
                "The app data container could not be found.",
                "找不到应用数据容器。",
                "No se encontró el contenedor de datos de la app.")
        }
        return container
    }

    static func csvEscape(_ value: String) -> String {
        "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }

    static func htmlEscape(_ value: String) -> String {
        value.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    static func cocoaDate(_ value: Double) -> Date {
        // Messages uses nanoseconds since 2001 on modern iOS;
        // call history uses seconds. Accept either.
        let seconds = value > 10_000_000_000 ? value / 1_000_000_000 : value
        return Date(timeIntervalSinceReferenceDate: seconds)
    }
}

// MARK: - SQLite (read-only copies)

enum WorkshopSQLite {
    /// Copies a database (with -wal / -shm when present) into
    /// this app's container and opens the copy read-only, so the
    /// original is never modified or locked by us.
    static func openCopy(store: Store, path: String) throws -> OpaquePointer {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("workshop-sqlite-\(UUID().uuidString)",
                                    isDirectory: true)
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true)
        let local = directory.appendingPathComponent(
            (path as NSString).lastPathComponent)
        guard let data = try MoreFiles.read(store: store, path: path) else {
            throw MoreFiles.error(
                "対象のデータベースが見つかりませんでした。実機で読めるか確認が必要です。",
                "The database was not found. Confirmation on a real device is needed to know whether it can be read.",
                "找不到目标数据库。需要在真机上确认是否可读取。",
                "No se encontró la base de datos. Hace falta confirmarlo en un dispositivo real para saber si puede leerse.")
        }
        try data.write(to: local, options: .atomic)
        for suffix in ["-wal", "-shm"] {
            if let extra = try? MoreFiles.read(store: store, path: path + suffix) {
                try? extra.write(
                    to: URL(fileURLWithPath: local.path + suffix),
                    options: .atomic)
            }
        }
        var db: OpaquePointer?
        let flags = SQLITE_OPEN_READONLY | SQLITE_OPEN_FULLMUTEX
        guard sqlite3_open_v2(local.path, &db, flags, nil) == SQLITE_OK,
              let db else {
            if let db { sqlite3_close(db) }
            throw MoreFiles.error(
                "データベースを開けませんでした。実機で読めるか確認が必要です。",
                "The database could not be opened. Confirmation on a real device is needed to know whether it can be read.",
                "无法打开数据库。需要在真机上确认是否可读取。",
                "No se pudo abrir la base de datos. Hace falta confirmarlo en un dispositivo real para saber si puede leerse.")
        }
        return db
    }

    static func query(_ db: OpaquePointer, _ sql: String,
                      limit: Int = 5000) -> [[String]] {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK,
              let statement else { return [] }
        defer { sqlite3_finalize(statement) }
        var rows: [[String]] = []
        while sqlite3_step(statement) == SQLITE_ROW, rows.count < limit {
            let columns = sqlite3_column_count(statement)
            var row: [String] = []
            for index in 0..<columns {
                if let text = sqlite3_column_text(statement, index) {
                    row.append(String(cString: text))
                } else if sqlite3_column_type(statement, index) == SQLITE_BLOB {
                    let bytes = sqlite3_column_bytes(statement, index)
                    row.append("[\(bytes) bytes]")
                } else {
                    row.append("")
                }
            }
            rows.append(row)
        }
        return rows
    }

    static func tables(_ db: OpaquePointer) -> [String] {
        query(db, "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name")
            .compactMap(\.first)
    }

    static func columns(_ db: OpaquePointer, table: String) -> [String] {
        let safe = table.replacingOccurrences(of: "'", with: "''")
        return query(db, "PRAGMA table_info('\(safe)')").compactMap {
            $0.count > 1 ? $0[1] : nil
        }
    }
}

// MARK: - Hub

struct WorkshopsView: View {
    @State private var query = ""

    private var sections: [String] {
        [CL("カスタマイズ", "Customization", "自定义", "Personalización"),
         CL("書き出し", "Export", "导出", "Exportación"),
         CL("工房", "Workshops", "工坊", "Talleres")]
    }

    private func shown(_ section: String) -> [WorkshopFeature] {
        WorkshopFeature.allCases.filter {
            $0.section == section
                && (query.isEmpty
                    || $0.title.localizedCaseInsensitiveContains(query)
                    || $0.detail.localizedCaseInsensitiveContains(query))
        }
    }

    var body: some View {
        // Filter once per pass instead of once per section
        // check while scrolling.
        let shownBySection: [String: [WorkshopFeature]] = Dictionary(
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
                                WorkshopDetailView(feature: feature)
                            } label: {
                                HStack(spacing: DS.rowSpacing) {
                                    RowLabel(title: feature.title,
                                             detail: feature.detail,
                                             symbol: feature.symbol,
                                             color: feature.color)
                                    InfoButton(title: feature.title,
                                               message: feature.detail + "\n\n"
                                                + feature.noticeText,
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
        .navigationTitle(CL("工房と監査", "Workshops and Audit",
                            "工坊与审计", "Talleres y auditoría"))
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query,
                    prompt: CL("ツールを検索", "Search tools",
                               "搜索工具", "Buscar herramientas"))
    }
}

struct WorkshopDetailView: View {
    let feature: WorkshopFeature
    var body: some View {
        Group {
            switch feature {
            case .partialReset: WorkshopPartialResetView()
            case .appLanguage: WorkshopAppLanguageView()
            case .webData: WorkshopWebDataView()
            case .profileWorkshop: WorkshopProfileView()
            case .alternateIcon: WorkshopAlternateIconView()
            case .lockFootnote: WorkshopLockFootnoteView()
            case .lockBehavior: WorkshopLockBehaviorView()
            case .homeExtras: WorkshopHomeExtrasView()
            case .messages: WorkshopMessagesView()
            case .photosAudit: WorkshopPhotosView()
            case .callsVoicemail: WorkshopCallsView()
            case .mediaStats: WorkshopMediaStatsView()
            case .sensors: WorkshopSensorsView()
            }
        }
        .navigationTitle(feature.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 1. Partial reset

struct WorkshopPartialResetView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    @State private var selected: AppEntry?
    @State private var scope = "Library/Preferences"
    @State private var confirming = false

    private var locked: Bool { !store.dangerousEditingEnabled }
    private let scopes = ["Library/Preferences", "Documents",
                          "Library/WebKit", "tmp", "Library/Caches"]

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            MoreAppPicker(selected: $selected)
            Section {
                Picker(CL("初期化する範囲", "Scope to Reset",
                          "要重置的范围", "Alcance a restablecer"),
                       selection: $scope) {
                    ForEach(scopes, id: \.self) { Text($0).tag($0) }
                }
            } footer: {
                Text(CL("Keychainは触れないため、ログインが残る場合もあれば、設定側にトークンがあればログアウトする場合もあります。変更前に退避し、この画面から戻せます。",
                        "Keychain cannot be touched, so sign-in may remain, or may be lost if a token lived in settings. A copy is kept first and can be restored from this screen.",
                        "无法触及 Keychain，因此登录可能保留；若令牌在设置中，也可能退出登录。会先保留副本，可在此画面恢复。",
                        "No se puede tocar Keychain: la sesión puede permanecer o perderse si el token estaba en ajustes. Se guarda una copia y se puede restaurar aquí."))
            }
            WorkshopRestoreSection(runner: runner, feature: .partialReset)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                visible: selected != nil,
                status: locked
                    ? CL("危険な項目がロックされています",
                         "Dangerous Items Are Locked",
                         "危险项目已锁定",
                         "Los elementos peligrosos están bloqueados")
                    : (selected?.name ?? CL("アプリを選んでください",
                                            "Choose an App",
                                            "请选择应用", "Elige una app")),
                primaryTitle: CL("初期化する", "Reset",
                                 "重置", "Restablecer"),
                primarySymbol: "arrow.counterclockwise",
                destructive: true,
                disabled: locked || selected == nil,
                busy: runner.busy,
                onPrimary: { confirming = true })
        }
        .alert(CL("初期化しますか？", "Reset this scope?",
                  "要重置吗？", "¿Restablecer este alcance?"),
               isPresented: $confirming) {
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
            Button(CL("初期化", "Reset", "重置", "Restablecer"),
                   role: .destructive) { reset() }
        } message: {
            Text(CL("「\(selected?.name ?? "")」の \(scope) だけを初期化します。変更前に自動でバックアップを作成し、この画面から元に戻せます。対象のアプリは閉じてから実行してください。",
                    "Only \(scope) of “\(selected?.name ?? "")” is reset. A backup is created first and can be restored from this screen. Close the target app before running this.",
                    "仅重置“\(selected?.name ?? "")”的 \(scope)。会先创建备份，可在此画面恢复。执行前请关闭目标应用。",
                    "Solo se restablece \(scope) de «\(selected?.name ?? "")». Se crea una copia antes y se puede restaurar aquí. Cierra la app de destino antes de ejecutarlo."))
        }
    }

    private func reset() {
        guard !locked, let selected else { return }
        let scope = self.scope
        runner.run(store: store, feature: .partialReset,
                   success: CL("初期化しました。", "Reset complete.",
                               "重置完成。", "Restablecimiento completo.")) { store in
            let container = try WorkshopFiles.container(for: selected)
            let target = container + "/" + scope
            let files = try MoreFiles.scan(store: store, root: target,
                                           maxDepth: 8, limit: 8000)
            guard !files.isEmpty else {
                return (CL("対象のファイルがありませんでした。",
                           "There were no files in the chosen scope.",
                           "所选范围内没有文件。",
                           "No había archivos en el alcance elegido."), nil)
            }
            // Back up every file first (verified), then remove.
            _ = try MoreFiles.backup(
                store: store, feature: "workshop-partialReset",
                paths: files.map(\.path))
            var removed = 0
            for file in files {
                if try WorkshopFiles.remove(store: store, path: file.path) {
                    removed += 1
                }
            }
            return (CL("削除したファイル", "Files removed",
                       "已删除文件", "Archivos eliminados")
                    + ": \(removed)", nil)
        }
    }
}

// MARK: - 2. Per-app language and region

struct WorkshopAppLanguageView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    @State private var selected: AppEntry?
    @State private var language = "en"
    @State private var region = "US"
    @State private var confirming = false

    private var locked: Bool { !store.dangerousEditingEnabled }
    private let languages = ["ja", "en", "zh-Hans", "zh-Hant", "es",
                             "fr", "de", "ko"]
    private let regions = ["JP", "US", "GB", "CN", "TW", "ES", "FR", "DE", "KR"]

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            MoreAppPicker(selected: $selected)
            Section {
                Picker(CL("言語", "Language", "语言", "Idioma"),
                       selection: $language) {
                    ForEach(languages, id: \.self) { Text($0).tag($0) }
                }
                Picker(CL("地域", "Region", "地区", "Región"),
                       selection: $region) {
                    ForEach(regions, id: \.self) { Text($0).tag($0) }
                }
            } footer: {
                Text(CL("アプリ内にその言語が入っていなければ変わりません。システムの言語はそのままです。",
                        "If the app does not contain that language, nothing changes. The system language stays as it is.",
                        "如果应用内没有该语言，则不会改变。系统语言保持不变。",
                        "Si la app no contiene ese idioma, no cambia nada. El idioma del sistema no se toca."))
            }
            WorkshopRestoreSection(runner: runner, feature: .appLanguage)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                visible: selected != nil,
                status: locked
                    ? CL("危険な項目がロックされています",
                         "Dangerous Items Are Locked",
                         "危险项目已锁定",
                         "Los elementos peligrosos están bloqueados")
                    : (selected?.name ?? CL("アプリを選んでください",
                                            "Choose an App",
                                            "请选择应用", "Elige una app")),
                primaryTitle: CL("変更する", "Change",
                                 "更改", "Cambiar"),
                primarySymbol: "character.bubble",
                disabled: locked || selected == nil,
                busy: runner.busy,
                onPrimary: { confirming = true })
        }
        .confirmationDialog(
            CL("このアプリだけ変更しますか？", "Change Only This App?",
               "仅更改此应用吗？", "¿Cambiar solo esta app?"),
            isPresented: $confirming, titleVisibility: .visible) {
            Button(CL("変更する", "Change", "更改", "Cambiar")) { apply() }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
        } message: {
            Text(CL("「\(selected?.name ?? "")」の言語を \(language)、地域を \(region) にします。変更前に自動でバックアップを作成し、この画面から元に戻せます。対象のアプリは閉じてから実行してください。",
                    "The language of “\(selected?.name ?? "")” becomes \(language) and the region \(region). A backup is created first and can be restored from this screen. Close the target app before running this.",
                    "将“\(selected?.name ?? "")”的语言改为 \(language)，地区改为 \(region)。会先创建备份，可在此画面恢复。执行前请关闭目标应用。",
                    "El idioma de «\(selected?.name ?? "")» pasa a \(language) y la región a \(region). Se crea una copia antes y se puede restaurar aquí. Cierra la app de destino antes de ejecutarlo."))
        }
    }

    private func apply() {
        guard !locked, let selected else { return }
        let language = self.language
        let region = self.region
        runner.run(store: store, feature: .appLanguage,
                   success: CL("変更しました。アプリを開き直してください。",
                               "Changed. Reopen the app.",
                               "已更改。请重新打开应用。",
                               "Cambiado. Vuelve a abrir la app.")) { store in
            let container = try WorkshopFiles.container(for: selected)
            let path = container + "/Library/Preferences/"
                + selected.identifier + ".plist"
            try MoreFiles.editPlist(
                store: store, feature: "workshop-appLanguage",
                path: path) { dict in
                dict["AppleLanguages"] = [language]
                dict["AppleLocale"] = "\(language)_\(region)"
                return true
            }
            let check = try MoreFiles.readPlist(store: store, path: path)
            guard (check["AppleLanguages"] as? [String]) == [language],
                  (check["AppleLocale"] as? String)
                    == "\(language)_\(region)" else {
                throw MoreFiles.error(
                    "設定を書き込んだあとに確認できませんでした。この画面から元に戻せます。",
                    "The setting could not be confirmed after writing. It can be restored from this screen.",
                    "写入后无法确认设置。可在此画面恢复。",
                    "No se pudo confirmar el ajuste tras escribirlo. Se puede restaurar desde esta pantalla.")
            }
            return (nil, nil)
        }
    }
}

// MARK: - 3. In-app web data

struct WorkshopWebDataView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    @State private var selected: AppEntry?
    @State private var domains: [String] = []
    @State private var domain = ""
    @State private var confirmingDelete = false

    private var locked: Bool { !store.dangerousEditingEnabled }

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            MoreAppPicker(selected: $selected)
            Section {
                if domains.isEmpty {
                    Text(CL("対象のアプリを選んで、下のボタンでサイトを集計してください。集計してから、削除するサイトを選べます。",
                            "Choose the target app and collect its sites with the button below. After collecting, a site can be chosen for removal.",
                            "选择目标应用，使用下方按钮汇总站点。汇总后即可选择要删除的站点。",
                            "Elige la app de destino y recopila sus sitios con el botón inferior. Después podrás elegir un sitio para borrar."))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Picker(CL("サイト", "Site", "站点", "Sitio"),
                           selection: $domain) {
                        ForEach(domains, id: \.self) { Text($0).tag($0) }
                    }
                }
            } footer: {
                Text(CL("Cookieの値は表示しません。削除はサイト単位ではなくファイル単位です。そのサイト名を含むファイルごと消えるため、同じファイルにある他のサイトのデータも一緒に消えます。保存場所はiOSの版で変わることがあるため、実機確認が必要です。削除前に自動でバックアップを作成します。",
                        "Cookie values are never shown. Removal works per file, not per site: whole files containing the site name are removed, so other sites' data in the same file goes with them. Storage locations can change between iOS versions, so confirmation on a real device is needed. A backup is created before removal.",
                        "不会显示 Cookie 值。删除按文件进行，而非按站点：包含该站点名的整个文件都会被删除，同一文件中其他站点的数据也会一并消失。存储位置可能随 iOS 版本变化，因此需要在真机上确认。删除前会自动创建备份。",
                        "Nunca se muestran los valores de las cookies. El borrado es por archivo, no por sitio: se borran archivos enteros que contienen el nombre, así que los datos de otros sitios en el mismo archivo también desaparecen. Las ubicaciones pueden cambiar entre versiones de iOS, por lo que hace falta confirmarlo en un dispositivo real. Se crea una copia antes de borrar."))
            }
            WorkshopRestoreSection(runner: runner, feature: .webData) {
                success in
                if success {
                    // The restored files are back; the old site
                    // list no longer describes the device.
                    domains = []
                    domain = ""
                }
            }
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            if domains.isEmpty {
                MoreActionBar(
                    visible: selected != nil,
                    status: selected?.name ?? CL("アプリを選んでください",
                                                 "Choose an App",
                                                 "请选择应用", "Elige una app"),
                    primaryTitle: CL("サイトを集計", "Collect Sites",
                                     "汇总站点", "Recopilar sitios"),
                    primarySymbol: "globe",
                    disabled: selected == nil,
                    busy: runner.busy,
                    onPrimary: audit)
            } else {
                MoreActionBar(
                    status: locked
                        ? CL("危険な項目がロックされています",
                             "Dangerous Items Are Locked",
                             "危险项目已锁定",
                             "Los elementos peligrosos están bloqueados")
                        : domain,
                    primaryTitle: CL("削除する", "Remove",
                                     "删除", "Borrar"),
                    primarySymbol: "trash",
                    destructive: true,
                    disabled: locked || domain.isEmpty,
                    busy: runner.busy,
                    onPrimary: { confirmingDelete = true },
                    secondaryTitle: CL("再集計", "Collect Again",
                                       "重新汇总", "Recopilar de nuevo"),
                    secondarySymbol: "arrow.clockwise",
                    secondaryDisabled: selected == nil,
                    onSecondary: audit)
            }
        }
        .onChange(of: selected?.identifier) { _, _ in
            // The site list belongs to the previously selected
            // app; never offer it for a different target.
            domains = []
            domain = ""
        }
        .alert(CL("削除しますか？", "Remove these files?",
                  "要删除吗？", "¿Borrar estos archivos?"),
               isPresented: $confirmingDelete) {
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
            Button(CL("削除", "Remove", "删除", "Borrar"),
                   role: .destructive) { remove() }
        } message: {
            Text(CL("「\(domain)」を含むファイルをファイル単位で削除します。同じファイルにある他のサイトのデータも一緒に消えます。削除前にバックアップを作成し、この画面から元に戻せます。対象のアプリは閉じてから実行してください。",
                    "Files containing “\(domain)” are removed whole, file by file. Other sites' data in the same file is removed too. A backup is created first and can be restored from this screen. Close the target app before running this.",
                    "将按文件删除包含“\(domain)”的整个文件。同一文件中其他站点的数据也会一并消失。会先创建备份，可在此画面恢复。执行前请关闭目标应用。",
                    "Los archivos que contienen «\(domain)» se borran enteros, archivo por archivo. Los datos de otros sitios en el mismo archivo también se borran. Se crea una copia antes y se puede restaurar aquí. Cierra la app de destino antes de ejecutarlo."))
        }
    }

    private static func webFiles(store: Store, app: AppEntry) throws
        -> [(path: String, size: Int64)] {
        let container = try WorkshopFiles.container(for: app)
        var found: [(path: String, size: Int64)] = []
        for sub in ["Library/WebKit", "Library/Cookies",
                    "Library/Preferences"] {
            let root = container + "/" + sub
            if let files = try? MoreFiles.scan(
                store: store, root: root, maxDepth: 7, limit: 4000) {
                found += files
            }
        }
        return found
    }

    private func audit() {
        guard let selected else { return }
        runner.run(store: store, feature: .webData,
                   success: CL("集計しました。", "Collection complete.",
                               "汇总完成。", "Recopilación completa.")) { store in
            let files = try Self.webFiles(store: store, app: selected)
            var found = Set<String>()
            let pattern = "[A-Za-z0-9-]+(\\.[A-Za-z0-9-]+)+"
            let regex = try NSRegularExpression(pattern: pattern)
            for file in files where file.size <= 2_000_000 {
                let name = (file.path as NSString).lastPathComponent
                for text in [name] {
                    let range = NSRange(text.startIndex..., in: text)
                    for match in regex.matches(in: text, range: range) {
                        if let range = Range(match.range, in: text) {
                            let candidate = String(text[range]).lowercased()
                            if candidate.contains(".")
                                && !candidate.hasSuffix(".plist")
                                && !candidate.hasSuffix(".db")
                                && !candidate.hasSuffix(".sqlite") {
                                found.insert(candidate)
                            }
                        }
                    }
                }
                if file.path.lowercased().contains("cookie")
                    || file.path.lowercased().contains("webkit") {
                    guard let data = try? MoreFiles.read(
                        store: store, path: file.path) else {
                        continue
                    }
                    let text = String(decoding: data, as: UTF8.self)
                    let range = NSRange(text.startIndex..., in: text)
                    for match in regex.matches(in: text, range: range)
                        .prefix(200) {
                        if let range = Range(match.range, in: text) {
                            let candidate = String(text[range]).lowercased()
                            if candidate.split(separator: ".").count >= 2,
                               candidate.count <= 80 {
                                found.insert(candidate)
                            }
                        }
                    }
                }
            }
            let sorted = found.sorted()
            await MainActor.run {
                domains = sorted
                domain = sorted.first ?? ""
            }
            return (CL("見つかったサイト", "Sites found",
                       "找到的站点", "Sitios encontrados")
                    + ": \(sorted.count)\n"
                    + sorted.prefix(40).joined(separator: "\n"), nil)
        }
    }

    private func remove() {
        guard !locked, let selected, !domain.isEmpty else { return }
        let domain = self.domain
        runner.run(store: store, feature: .webData,
                   success: CL("削除しました。", "Removed.",
                               "已删除。", "Borrado.")) { store in
            let files = try Self.webFiles(store: store, app: selected)
            var targets: [String] = []
            for file in files {
                if file.path.lowercased().contains(domain) {
                    targets.append(file.path)
                    continue
                }
                guard file.size <= 2_000_000,
                      file.path.lowercased().contains("cookie")
                        || file.path.lowercased().contains("webkit"),
                      let data = try? MoreFiles.read(
                        store: store, path: file.path) else {
                    continue
                }
                if String(decoding: data, as: UTF8.self)
                    .lowercased().contains(domain) {
                    targets.append(file.path)
                }
            }
            guard !targets.isEmpty else {
                return (CL("対象のファイルが見つかりませんでした。実機で読めるか確認が必要です。",
                           "No matching files were found. Confirmation on a real device is needed to know whether they can be read.",
                           "找不到匹配的文件。需要在真机上确认是否可读取。",
                           "No se encontraron archivos coincidentes. Hace falta confirmarlo en un dispositivo real para saber si pueden leerse."), nil)
            }
            _ = try MoreFiles.backup(
                store: store, feature: "workshop-webData", paths: targets)
            for path in targets {
                _ = try WorkshopFiles.remove(store: store, path: path)
            }
            await MainActor.run {
                domains = []
                self.domain = ""
            }
            return (CL("削除したファイル", "Files removed",
                       "已删除文件", "Archivos eliminados")
                    + ": \(targets.count)", nil)
        }
    }
}

// MARK: - 4. Configuration profile workshop

struct WorkshopProfileView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    @State private var kind = "webclip"
    @State private var name = ""
    @State private var value1 = ""
    @State private var value2 = ""
    @State private var value3 = ""

    private let kinds = ["webclip", "wifi", "doh", "dot",
                         "mail", "caldav", "lockmessage"]

    private func kindTitle(_ kind: String) -> String {
        switch kind {
        case "webclip": return "Web Clip"
        case "wifi": return "Wi-Fi"
        case "doh": return CL("暗号化DNS（DoH）", "Encrypted DNS (DoH)",
                              "加密 DNS（DoH）", "DNS cifrado (DoH)")
        case "dot": return CL("暗号化DNS（DoT）", "Encrypted DNS (DoT)",
                              "加密 DNS（DoT）", "DNS cifrado (DoT)")
        case "mail": return CL("メールアカウント", "Mail Account",
                               "邮件账户", "Cuenta de correo")
        case "caldav": return "CalDAV"
        default:
            return CL("ロック画面メッセージ", "Lock Screen Message",
                      "锁定屏幕信息", "Mensaje de pantalla bloqueada")
        }
    }

    private var labels: (String, String, String) {
        switch kind {
        case "webclip":
            return ("URL", CL("表示名", "Display Name", "显示名称", "Nombre visible"), "")
        case "wifi":
            return ("SSID", CL("パスワード", "Password", "密码", "Contraseña"),
                    CL("セキュリティ（WPA2など）", "Security (WPA2 and so on)",
                       "安全性（WPA2 等）", "Seguridad (WPA2, etc.)"))
        case "doh":
            return (CL("サーバーURL", "Server URL", "服务器 URL", "URL del servidor"),
                    CL("サーバー名（任意）", "Server Name (optional)",
                       "服务器名称（可选）", "Nombre del servidor (opcional)"), "")
        case "dot":
            return (CL("サーバー名", "Server Name", "服务器名称", "Nombre del servidor"),
                    CL("サーバーアドレス（任意）", "Server Address (optional)",
                       "服务器地址（可选）", "Dirección del servidor (opcional)"), "")
        case "mail":
            return (CL("メールアドレス", "Email Address", "电子邮件地址", "Correo electrónico"),
                    CL("受信サーバー", "Incoming Server", "接收服务器", "Servidor entrante"),
                    CL("送信サーバー", "Outgoing Server", "发送服务器", "Servidor saliente"))
        case "caldav":
            return (CL("サーバー", "Server", "服务器", "Servidor"),
                    CL("ユーザー名", "User Name", "用户名", "Nombre de usuario"),
                    CL("ポート", "Port", "端口", "Puerto"))
        default:
            return (CL("フットノート文字", "Footnote Text", "脚注文字", "Texto al pie"),
                    CL("資産タグ（任意）", "Asset Tag (optional)",
                       "资产标签（可选）", "Etiqueta de activo (opcional)"), "")
        }
    }

    /// Why the profile cannot be created yet, or nil when the
    /// input is complete. The create button stays disabled
    /// with this reason in the bottom bar instead of producing
    /// a profile Settings would reject.
    private var validationMessage: String? {
        let required = CL("必須項目を入力してください",
                          "Fill In the Required Fields",
                          "请填写必填项", "Completa los campos obligatorios")
        let validURL = CL("有効なURLを入力してください",
                          "Enter a Valid URL",
                          "请输入有效的 URL", "Introduce una URL válida")
        func urlOK(_ text: String, schemes: [String]) -> Bool {
            guard let url = URL(string: text),
                  let scheme = url.scheme?.lowercased(),
                  schemes.contains(scheme),
                  let host = url.host, !host.isEmpty else { return false }
            return true
        }
        switch kind {
        case "webclip":
            return urlOK(value1, schemes: ["http", "https"])
                ? nil : validURL
        case "wifi":
            if value1.isEmpty { return required }
            let allowed = ["", "WEP", "WPA", "WPA2", "WPA3", "ANY", "NONE"]
            return allowed.contains(value3.uppercased())
                ? nil
                : CL("セキュリティはWPA2などから選んでください",
                     "Security Must Be WPA2 or Similar",
                     "安全性须为 WPA2 等",
                     "La seguridad debe ser WPA2 o similar")
        case "doh":
            return urlOK(value1, schemes: ["https"]) ? nil : validURL
        case "dot":
            return !value1.isEmpty && !value1.contains(" ")
                ? nil : required
        case "mail":
            return value1.contains("@") && value1.contains(".")
                && !value2.isEmpty && !value3.isEmpty ? nil : required
        case "caldav":
            if value1.isEmpty || value2.isEmpty { return required }
            if value3.isEmpty { return nil }
            return (Int(value3).map { (1...65535).contains($0) } ?? false)
                ? nil
                : CL("ポートは1から65535で入力してください",
                     "Port Must Be Between 1 and 65535",
                     "端口须在 1 到 65535 之间",
                     "El puerto debe estar entre 1 y 65535")
        default:
            return value1.isEmpty ? required : nil
        }
    }

    var body: some View {
        List {
            Section {
                Picker(CL("種類", "Kind", "类型", "Tipo"), selection: $kind) {
                    ForEach(kinds, id: \.self) { Text(kindTitle($0)).tag($0) }
                }
                TextField(CL("プロファイル名", "Profile Name",
                             "描述文件名称", "Nombre del perfil"), text: $name)
                TextField(labels.0, text: $value1)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                if !labels.1.isEmpty {
                    if kind == "wifi" {
                        SecureField(labels.1, text: $value2)
                    } else {
                        TextField(labels.1, text: $value2)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                }
                if !labels.2.isEmpty {
                    TextField(labels.2, text: $value3)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            } footer: {
                Text(CL("未署名の警告と、設定アプリでのパスコード入力は避けられません。作成したファイルは「ファイル」アプリで見える書き出し先に残ります。Wi-Fiパスワードはそのファイルに平文で含まれます。インストール後はファイルを削除してください。ロック画面メッセージは監督対象端末でのみ表示される場合があります。",
                        "The unsigned warning and passcode entry in Settings cannot be avoided. The created file remains in the export location visible in the Files app. A Wi-Fi password is included in that file in plain text. Delete the file after installing. The lock screen message may only appear on supervised devices.",
                        "无法避免未签名警告和在设置中输入密码。创建的文件会保留在“文件”应用可见的导出位置。Wi-Fi 密码以明文包含在该文件中。安装后请删除该文件。锁定屏幕信息可能仅在受监督设备上显示。",
                        "No se puede evitar el aviso sin firmar ni el código en Ajustes. El archivo creado queda en la ubicación de exportación visible en la app Archivos. La contraseña de Wi-Fi va en ese archivo en texto plano. Borra el archivo después de instalar. El mensaje de bloqueo puede aparecer solo en dispositivos supervisados."))
            }
            WorkshopResultSection(runner: runner, feature: .profileWorkshop)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                status: validationMessage ?? kindTitle(kind),
                primaryTitle: CL("作成する", "Create",
                                 "创建", "Crear"),
                primarySymbol: "doc.badge.plus",
                disabled: validationMessage != nil,
                busy: runner.busy,
                onPrimary: create)
        }
        .onChange(of: kind) { _, _ in
            // Never carry values across kinds: a Wi-Fi password
            // must not reappear in another kind's plain-text field.
            value1 = ""
            value2 = ""
            value3 = ""
        }
    }

    private func create() {
        let kind = self.kind
        let name = self.name
        let v1 = value1, v2 = value2, v3 = value3
        runner.run(store: store, feature: .profileWorkshop,
                   success: CL("作成しました。共有して設定アプリで入れてください。",
                               "Created. Share it and install it in Settings.",
                               "已创建。共享后在设置中安装。",
                               "Creado. Compártelo e instálalo en Ajustes.")) { _ in
            let displayName = name.isEmpty
                ? CL("Pudd1e構成プロファイル", "Pudd1e Configuration Profile",
                     "Pudd1e 配置描述文件", "Perfil de configuración de Pudd1e")
                : name
            var payload: [String: Any] = [
                "PayloadDisplayName": displayName,
                "PayloadIdentifier": "com.poth0le.app.profile."
                    + UUID().uuidString.lowercased(),
                "PayloadUUID": UUID().uuidString,
                "PayloadVersion": 1,
                "PayloadOrganization": "Pudd1e",
            ]
            switch kind {
            case "webclip":
                payload["PayloadType"] = "com.apple.webClip.managed"
                payload["URL"] = v1
                payload["Label"] = v2.isEmpty ? displayName : v2
                payload["IsRemovable"] = true
                payload["FullScreen"] = false
            case "wifi":
                payload["PayloadType"] = "com.apple.wifi.managed"
                payload["SSID_STR"] = v1
                switch v3.uppercased() {
                case "", "WPA2": payload["EncryptionType"] = "WPA2"
                case "ANY": payload["EncryptionType"] = "Any"
                case "NONE": payload["EncryptionType"] = "None"
                default: payload["EncryptionType"] = v3.uppercased()
                }
                payload["AutoJoin"] = true
                if !v2.isEmpty { payload["Password"] = v2 }
            case "doh":
                payload["PayloadType"] = "com.apple.dnsSettings.managed"
                var settings: [String: Any] = [
                    "DNSProtocol": "HTTPS",
                    "ServerURL": v1,
                ]
                if !v2.isEmpty { settings["ServerName"] = v2 }
                payload["DNSSettings"] = settings
            case "dot":
                payload["PayloadType"] = "com.apple.dnsSettings.managed"
                var settings: [String: Any] = [
                    "DNSProtocol": "TLS",
                    "ServerName": v1,
                ]
                if !v2.isEmpty { settings["ServerAddresses"] = [v2] }
                payload["DNSSettings"] = settings
            case "mail":
                payload["PayloadType"] = "com.apple.mail.managed"
                payload["EmailAccountType"] = "EmailTypeIMAP"
                payload["EmailAddress"] = v1
                payload["IncomingMailServerHostName"] = v2
                payload["IncomingMailServerPortNumber"] = 993
                payload["IncomingMailServerUseSSL"] = true
                payload["IncomingMailServerAuthentication"] =
                    "EmailAuthPassword"
                payload["OutgoingMailServerHostName"] = v3
                payload["OutgoingMailServerPortNumber"] = 587
                payload["OutgoingMailServerUseSSL"] = true
                payload["OutgoingMailServerAuthentication"] =
                    "EmailAuthPassword"
            case "caldav":
                payload["PayloadType"] = "com.apple.caldav.account"
                payload["CalDAVHostName"] = v1
                payload["CalDAVUsername"] = v2
                payload["CalDAVPort"] = Int(v3) ?? 443
                payload["CalDAVUseSSL"] = true
            default:
                payload["PayloadType"] = "com.apple.shareddeviceconfiguration"
                payload["LockScreenFootnote"] = v1
                if !v2.isEmpty { payload["AssetTagInformation"] = v2 }
            }
            let root: [String: Any] = [
                "PayloadContent": [payload],
                "PayloadDisplayName": displayName,
                "PayloadIdentifier": "com.poth0le.app.profile."
                    + UUID().uuidString.lowercased(),
                "PayloadRemovalDisallowed": false,
                "PayloadType": "Configuration",
                "PayloadUUID": UUID().uuidString,
                "PayloadVersion": 1,
                "PayloadOrganization": "Pudd1e",
            ]
            let data = try PropertyListSerialization.data(
                fromPropertyList: root, format: .xml, options: 0)
            let url = try WorkshopFiles.writeExport(
                name: "pudd1e.mobileconfig", data: data)
            return (nil, url)
        }
        if kind == "wifi" { value2 = "" }
    }
}

// MARK: - 5. Alternate icon (light and dark only, no tinted)

struct WorkshopAlternateIconView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    @State private var current = UIApplication.shared.alternateIconName ?? ""
    @State private var selected = UIApplication.shared.alternateIconName ?? ""
    @State private var confirming = false

    private var supported: Bool {
        UIApplication.shared.supportsAlternateIcons
    }

    private let choices: [(String, String)] = [
        ("", "standard"),
        ("AppIcon-Blue", "blue"),
        ("AppIcon-Pink", "pink"),
    ]

    /// Choice names in the current language, for the beta
    /// automatic tests: the blue-named icon is purple and
    /// the pink-named one is yellow, and the names say so.
    static var choiceTitles: [String] {
        [CL("標準", "Standard", "标准", "Estándar"),
         CL("紫", "Purple", "紫色", "Morado"),
         CL("黄色", "Yellow", "黄色", "Amarillo")]
    }

    private func title(_ key: String) -> String {
        switch key {
        case "blue":
            return Self.choiceTitles[1]
        case "pink":
            return Self.choiceTitles[2]
        default:
            return Self.choiceTitles[0]
        }
    }

    var body: some View {
        List {
            Section {
                ForEach(choices, id: \.0) { choice in
                    Button {
                        // Tapping only stages the choice; the
                        // icon changes after confirmation below.
                        selected = choice.0
                    } label: {
                        HStack(spacing: DS.rowSpacing) {
                            RowLabel(title: title(choice.1),
                                     symbol: "app.fill",
                                     color: choice.1 == "blue" ? .purple
                                         : choice.1 == "pink" ? .yellow
                                         : .blue)
                            Spacer()
                            if current == choice.0 {
                                Text(CL("現在", "Current",
                                        "当前", "Actual"))
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            if selected == choice.0 {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(runner.busy || !supported)
                }
            } footer: {
                VStack(alignment: .leading, spacing: DS.textSpacing) {
                    Text(CL("色を選んで、下の「適用する」で確認してから変更します。ライトとダークのみで、色合い用のアイコンはありません。切り替えると確認の案内が表示される場合があります。",
                            "Choose a colour, then confirm with Apply below before anything changes. Light and dark only; there is no tinted icon. A confirmation notice may appear when switching.",
                            "选择颜色后，使用下方“应用”确认才会更改。仅浅色与深色，没有色调图标。切换时可能出现确认提示。",
                            "Elige un color y confirma con Aplicar abajo antes de que cambie nada. Solo claro y oscuro; no hay icono tintado. Al cambiar puede aparecer un aviso de confirmación."))
                    if !supported {
                        Text(CL("この端末では代替アイコンを使えません。",
                                "Alternate icons are not available on this device.",
                                "此设备无法使用备用图标。",
                                "Los iconos alternativos no están disponibles en este dispositivo."))
                            .foregroundStyle(.red)
                    }
                }
            }
            WorkshopResultSection(runner: runner, feature: .alternateIcon)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                visible: selected != current,
                status: selected == current
                    ? CL("現在のアイコンです", "This Is the Current Icon",
                         "这是当前图标", "Este es el icono actual")
                    : title(choices.first { $0.0 == selected }?.1 ?? ""),
                primaryTitle: CL("適用する", "Apply",
                                 "应用", "Aplicar"),
                primarySymbol: "checkmark",
                disabled: selected == current || !supported,
                busy: runner.busy,
                onPrimary: { confirming = true })
        }
        .confirmationDialog(
            CL("アイコンを変更しますか？", "Change the Icon?",
               "要更改图标吗？", "¿Cambiar el icono?"),
            isPresented: $confirming, titleVisibility: .visible) {
            Button(CL("変更する", "Change", "更改", "Cambiar")) {
                setIcon(selected)
            }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
        } message: {
            Text(CL("「\(title(choices.first { $0.0 == selected }?.1 ?? ""))」に変更します。あとからこの画面でいつでも戻せます。",
                    "The icon becomes “\(title(choices.first { $0.0 == selected }?.1 ?? ""))”. It can be changed back here at any time.",
                    "图标将改为“\(title(choices.first { $0.0 == selected }?.1 ?? ""))”。之后可随时在此画面改回。",
                    "El icono pasa a «\(title(choices.first { $0.0 == selected }?.1 ?? ""))». Se puede volver a cambiar aquí en cualquier momento."))
        }
        .onAppear {
            current = UIApplication.shared.alternateIconName ?? ""
            if !runner.busy { selected = current }
        }
    }

    private func setIcon(_ name: String) {
        guard supported, name != current else { return }
        runner.run(store: store, feature: .alternateIcon,
                   success: CL("アイコンを変更しました。",
                               "Icon changed.",
                               "图标已更改。", "Icono cambiado.")) { _ in
            try await UIApplication.shared.setAlternateIconName(
                name.isEmpty ? nil : name)
            await MainActor.run {
                current = UIApplication.shared.alternateIconName ?? ""
                selected = current
            }
            return (nil, nil)
        }
    }
}

// MARK: - Plist toggle screens (6, 7, 8)

struct WorkshopPlistItem: Identifiable {
    let path: String
    let key: String
    let title: String
    let detail: String
    var id: String { path + "|" + key }
}

struct WorkshopToggleRow: View {
    let feature: WorkshopFeature
    let item: WorkshopPlistItem
    @Binding var isOn: Bool
    var disabled = false

    var body: some View {
        HStack(spacing: DS.rowSpacing) {
            RowLabel(title: item.title, detail: item.detail,
                     symbol: feature.symbol, color: feature.color)
            InfoButton(title: item.title,
                       message: item.detail + "\n\n" + item.key,
                       caution: true)
            Toggle(item.title, isOn: $isOn)
                .labelsHidden()
                .disabled(disabled)
        }
    }
}

/// Bottom bar for toggle screens. While dangerous editing is
/// locked, Apply is shown disabled with the reason instead of
/// looking usable and then doing nothing.
struct WorkshopToggleBottomBar: View {
    let locked: Bool
    let changeCount: Int
    let busy: Bool
    let onClear: () -> Void
    let onApply: () -> Void

    var body: some View {
        if locked {
            // The lock banner in the list already explains the
            // lock; the bar only appears if a selection was
            // staged before locking, like the Gestalt bar.
            if changeCount > 0 {
            MoreActionBar(
                status: CL("危険な項目がロックされています",
                           "Dangerous Items Are Locked",
                           "危险项目已锁定",
                           "Los elementos peligrosos están bloqueados"),
                primaryTitle: CL("適用する", "Apply",
                                 "应用", "Aplicar"),
                primarySymbol: "checkmark",
                disabled: true,
                busy: busy,
                onPrimary: {})
            }
        } else {
            ToggleApplyBar(changeCount: changeCount, busy: busy,
                           onClear: onClear, onApply: onApply)
        }
    }
}

struct WorkshopPlistToggleView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    let feature: WorkshopFeature
    let items: [WorkshopPlistItem]
    @State private var values: [String: Bool] = [:]
    @State private var appliedValues: [String: Bool] = [:]
    @State private var loaded = false
    @State private var loadGeneration = 0

    private var changeCount: Int {
        items.filter { (values[$0.id] ?? false) != (appliedValues[$0.id] ?? false) }.count
    }

    private var locked: Bool { !store.dangerousEditingEnabled }

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            Section {
                ForEach(items) { item in
                    WorkshopToggleRow(
                        feature: feature, item: item,
                        isOn: Binding(
                            get: { values[item.id] ?? false },
                            set: { set(item, $0) }),
                        disabled: locked || runner.busy || !loaded)
                }
            } footer: {
                Text(CL("トグルを選んで、下の「適用する」を押してください。反映にはリスプリングや再起動が必要な場合があります。効かない項目はオフに戻して適用してください。項目をオフに戻して適用すると元に戻ります。",
                        "Choose switches, then tap Apply below. A respring or restart may be needed. Turn items that do not work back off and apply. Turning an item back off and applying restores it.",
                        "请选择开关，然后点按下方“应用”。可能需要注销或重启才能生效。请将无效的项目关回去并应用。将项目关回去并应用即可恢复。",
                        "Elige interruptores y toca Aplicar abajo. Puede hacer falta un respring o reinicio. Apaga los elementos que no surtan efecto y aplica. Al apagar un elemento y aplicar, se restaura."))
            }
            WorkshopRestoreSection(runner: runner, feature: feature) {
                success in
                // Only a successful restore reloads the switches
                // from disk. A failed apply or restore keeps the
                // staged selection exactly as chosen, so a switch
                // never appears to return on its own.
                if success { load() }
            }
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            WorkshopToggleBottomBar(
                locked: locked, changeCount: changeCount,
                busy: runner.busy,
                onClear: { values = appliedValues },
                onApply: apply)
        }
        .onAppear { if !loaded { load() } }
    }

    private func load() {
        loadGeneration += 1
        let generation = loadGeneration
        let store = self.store
        let items = self.items
        Task.detached(priority: .userInitiated) {
            var found: [String: Bool] = [:]
            for item in items {
                let dict = (try? MoreFiles.readPlist(
                    store: store, path: item.path)) ?? [:]
                found[item.id] = (dict[item.key] as? NSNumber)?.boolValue
                    ?? false
            }
            await MainActor.run {
                guard generation == loadGeneration else { return }
                values = found
                appliedValues = found
                loaded = true
            }
        }
    }

    private func set(_ item: WorkshopPlistItem, _ on: Bool) {
        guard !runner.busy, loaded else { return }
        values[item.id] = on
    }

    private func apply() {
        guard !locked, !runner.busy else { return }
        let changed = items.filter {
            (values[$0.id] ?? false) != (appliedValues[$0.id] ?? false)
        }
        guard !changed.isEmpty else { return }
        let selection = values
        runner.run(store: store, feature: feature,
                   success: CL("変更しました。リスプリングしてください。",
                               "Changed. Please respring.",
                               "已更改。请注销。", "Cambiado. Haz un respring.")) { store in
            // Build every edited file first, then write them
            // through writeMany: one backup record covers all
            // files (so one restore undoes the whole apply),
            // and each write is flushed for cfprefsd and
            // verified by MoreFiles itself.
            var files: [(String, Data?)] = []
            for path in Set(changed.map(\.path)) {
                var dict = try MoreFiles.readPlist(store: store, path: path)
                for item in changed where item.path == path {
                    if selection[item.id] ?? false {
                        dict[item.key] = true
                    } else {
                        dict.removeValue(forKey: item.key)
                    }
                }
                guard PropertyListSerialization.propertyList(
                    dict, isValidFor: .binary) else {
                    throw MoreFiles.error(
                        "編集後の内容が正しいplistにならなかったため、書き込んでいません。",
                        "The edited content was not a valid plist, so it was not written.",
                        "编辑后的内容不是有效的 plist，因此未写入。",
                        "El contenido editado no era un plist válido, así que no se escribió.")
                }
                files.append((path, try PropertyListSerialization.data(
                    fromPropertyList: dict, format: .binary, options: 0)))
            }
            try MoreFiles.writeMany(
                store: store, feature: "workshop-\(feature.rawValue)",
                files: files)
            for item in changed {
                let check = try MoreFiles.readPlist(
                    store: store, path: item.path)
                guard ((check[item.key] as? NSNumber)?.boolValue ?? false)
                        == (selection[item.id] ?? false) else {
                    throw MoreFiles.error(
                        "設定を書き込んだあとに確認できませんでした。この画面から元に戻せます。",
                        "The setting could not be confirmed after writing. It can be restored from this screen.",
                        "写入后无法确认设置。可在此画面恢复。",
                        "No se pudo confirmar el ajuste tras escribirlo. Se puede restaurar desde esta pantalla.")
                }
            }
            await MainActor.run { appliedValues = selection }
            return (nil, nil)
        }
    }
}

private let workshopSpringBoardPath =
    "/private/var/mobile/Library/Preferences/com.apple.springboard.plist"
private let workshopGlobalPath =
    "/private/var/mobile/Library/Preferences/.GlobalPreferences.plist"

// MARK: - 6. Lock screen footnote

struct WorkshopLockFootnoteView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    @State private var footnote = ""
    @State private var assetTag = ""
    @State private var appliedFootnote = ""
    @State private var appliedAssetTag = ""
    @State private var values: [String: Bool] = [:]
    @State private var appliedValues: [String: Bool] = [:]
    @State private var loaded = false
    @State private var loadGeneration = 0

    private var locked: Bool { !store.dangerousEditingEnabled }

    private var items: [WorkshopPlistItem] {
        [
            WorkshopPlistItem(
                path: workshopSpringBoardPath,
                key: "SBShowSupervisionTextOnLockScreen",
                title: CL("監督対象テキストを表示",
                          "Show Supervision Text",
                          "显示监督文本",
                          "Mostrar texto de supervisión"),
                detail: CL("ロック画面の監督対象の表示",
                           "Supervision notice on the lock screen",
                           "锁定屏幕的监督提示",
                           "Aviso de supervisión al bloquear")),
            WorkshopPlistItem(
                path: workshopSpringBoardPath,
                key: "SBHideACPower",
                title: CL("充電中表示を隠す",
                          "Hide Charging Display",
                          "隐藏充电显示",
                          "Ocultar la carga"),
                detail: CL("ロック画面の充電中の表示",
                           "Charging display on the lock screen",
                           "锁定屏幕的充电显示",
                           "Indicador de carga al bloquear")),
            WorkshopPlistItem(
                path: workshopSpringBoardPath,
                key: "SBShowRedGreenAuthenticationLine",
                title: CL("赤と緑の認証ラインを表示",
                          "Show Red and Green Authentication Line",
                          "显示红绿认证线",
                          "Mostrar la línea de autenticación"),
                detail: CL("ロック画面の認証ライン",
                           "Authentication line on the lock screen",
                           "锁定屏幕的认证线",
                           "Línea de autenticación al bloquear")),
        ]
    }

    private var changeCount: Int {
        (footnote != appliedFootnote ? 1 : 0)
            + (assetTag != appliedAssetTag ? 1 : 0)
            + items.filter {
                (values[$0.id] ?? false) != (appliedValues[$0.id] ?? false)
            }.count
    }

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            Section {
                TextField(CL("フットノート文字", "Footnote Text",
                             "脚注文字", "Texto al pie"), text: $footnote)
                    .disabled(locked || runner.busy || !loaded)
                TextField(CL("資産タグ（任意）", "Asset Tag (optional)",
                             "资产标签（可选）", "Etiqueta de activo (opcional)"),
                          text: $assetTag)
                    .disabled(locked || runner.busy || !loaded)
            } header: {
                Text(CL("フットノート文字", "Footnote Text",
                        "脚注文字", "Texto al pie"))
            } footer: {
                Text(CL("紛失時の連絡先や名前などを入れられます。文字と下の表示小物を選んで、下の「適用する」を1回押すとまとめて変更します。空欄にするとその項目を消して元に戻ります。",
                        "A contact for a lost device or a name can go here. Edit the text and the display items below, then tap Apply once to change everything together. Clearing a field removes that item and restores the default.",
                        "可填写遗失时的联系方式或姓名。编辑文字与下方显示小项后，点按一次下方“应用”即可一并更改。清空字段可删除该项并恢复默认。",
                        "Aquí puede ir un contacto por pérdida o un nombre. Edita el texto y los elementos de abajo y toca Aplicar una vez para cambiarlo todo junto. Vaciar un campo elimina ese elemento y restaura el valor por defecto."))
            }
            Section {
                ForEach(items) { item in
                    WorkshopToggleRow(
                        feature: .lockFootnote, item: item,
                        isOn: Binding(
                            get: { values[item.id] ?? false },
                            set: { values[item.id] = $0 }),
                        disabled: locked || runner.busy || !loaded)
                }
            } header: {
                Text(CL("ロック画面の表示小物",
                        "Lock Screen Display Items",
                        "锁定屏幕显示小项",
                        "Elementos de la pantalla bloqueada"))
            } footer: {
                Text(CL("反映にはリスプリングや再起動が必要な場合があります。項目をオフに戻して適用すると元に戻ります。",
                        "A respring or restart may be needed. Turning an item back off and applying restores it.",
                        "可能需要注销或重启才能生效。将项目关回去并应用即可恢复。",
                        "Puede hacer falta un respring o reinicio. Al apagar un elemento y aplicar, se restaura."))
            }
            WorkshopRestoreSection(runner: runner, feature: .lockFootnote) {
                success in
                if success { load() }
            }
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            WorkshopToggleBottomBar(
                locked: locked, changeCount: changeCount,
                busy: runner.busy,
                onClear: {
                    footnote = appliedFootnote
                    assetTag = appliedAssetTag
                    values = appliedValues
                },
                onApply: apply)
        }
        .onAppear { if !loaded { load() } }
    }

    private func load() {
        loadGeneration += 1
        let generation = loadGeneration
        let store = self.store
        let items = self.items
        Task.detached(priority: .userInitiated) {
            let dict = (try? MoreFiles.readPlist(
                store: store, path: workshopSpringBoardPath)) ?? [:]
            let footnote = dict["LockScreenFootnote"] as? String ?? ""
            let asset = dict["AssetTagInformation"] as? String ?? ""
            var found: [String: Bool] = [:]
            for item in items {
                found[item.id] = (dict[item.key] as? NSNumber)?.boolValue
                    ?? false
            }
            await MainActor.run {
                guard generation == loadGeneration else { return }
                self.footnote = footnote
                appliedFootnote = footnote
                assetTag = asset
                appliedAssetTag = asset
                values = found
                appliedValues = found
                loaded = true
            }
        }
    }

    private func apply() {
        guard !locked, !runner.busy, changeCount > 0 else { return }
        let footnote = self.footnote
        let assetTag = self.assetTag
        let selection = values
        let items = self.items
        runner.run(store: store, feature: .lockFootnote,
                   success: CL("変更しました。リスプリングしてください。",
                               "Changed. Please respring.",
                               "已更改。请注销。", "Cambiado. Haz un respring.")) { store in
            // Text and switches live in the same file, so one
            // editPlist write (one backup, flushed for cfprefsd
            // by MoreFiles) applies the whole screen at once.
            try MoreFiles.editPlist(
                store: store, feature: "workshop-lockFootnote",
                path: workshopSpringBoardPath) { dict in
                if footnote.isEmpty {
                    dict.removeValue(forKey: "LockScreenFootnote")
                } else {
                    dict["LockScreenFootnote"] = footnote
                }
                if assetTag.isEmpty {
                    dict.removeValue(forKey: "AssetTagInformation")
                } else {
                    dict["AssetTagInformation"] = assetTag
                }
                for item in items {
                    if selection[item.id] ?? false {
                        dict[item.key] = true
                    } else {
                        dict.removeValue(forKey: item.key)
                    }
                }
                return true
            }
            let check = try MoreFiles.readPlist(
                store: store, path: workshopSpringBoardPath)
            let textOK = (check["LockScreenFootnote"] as? String ?? "")
                == footnote
                && (check["AssetTagInformation"] as? String ?? "")
                == assetTag
            let switchesOK = items.allSatisfy {
                ((check[$0.key] as? NSNumber)?.boolValue ?? false)
                    == (selection[$0.id] ?? false)
            }
            guard textOK, switchesOK else {
                throw MoreFiles.error(
                    "設定を書き込んだあとに確認できませんでした。この画面から元に戻せます。",
                    "The setting could not be confirmed after writing. It can be restored from this screen.",
                    "写入后无法确认设置。可在此画面恢复。",
                    "No se pudo confirmar el ajuste tras escribirlo. Se puede restaurar desde esta pantalla.")
            }
            await MainActor.run {
                appliedFootnote = footnote
                appliedAssetTag = assetTag
                appliedValues = selection
            }
            return (nil, nil)
        }
    }
}

// MARK: - 7. Lock screen behavior

struct WorkshopLockBehaviorView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    @State private var seconds = ""
    @State private var appliedSeconds = ""
    @State private var values: [String: Bool] = [:]
    @State private var appliedValues: [String: Bool] = [:]
    @State private var loaded = false
    @State private var loadGeneration = 0

    private var locked: Bool { !store.dangerousEditingEnabled }

    private var items: [WorkshopPlistItem] {
        [
            WorkshopPlistItem(
                path: workshopSpringBoardPath,
                key: "SBDontLockAfterCrash",
                title: CL("リスプリング後にロックしない",
                          "Do Not Lock After Respring",
                          "注销后不锁定",
                          "No bloquear tras el respring"),
                detail: CL("SpringBoard再起動後のロック",
                           "Locking after SpringBoard restarts",
                           "SpringBoard 重启后的锁定",
                           "Bloqueo tras reiniciar SpringBoard")),
            WorkshopPlistItem(
                path: workshopSpringBoardPath,
                key: "SBDontDimOrLockOnAC",
                title: CL("充電中の画面暗転を無効化",
                          "Disable Dimming While Charging",
                          "禁用充电时变暗",
                          "Desactivar atenuación al cargar"),
                detail: CL("充電中の暗転とロック",
                           "Dimming and locking while charging",
                           "充电时变暗与锁定",
                           "Atenuación y bloqueo al cargar")),
            WorkshopPlistItem(
                path: workshopSpringBoardPath,
                key: "SBHideLowPowerAlerts",
                title: CL("低バッテリー警告を無効化",
                          "Disable Low Battery Alerts",
                          "禁用低电量警告",
                          "Desactivar avisos de batería baja"),
                detail: CL("低バッテリーの警告表示",
                           "Low battery alert display",
                           "低电量警告显示",
                           "Avisos de batería baja")),
        ]
    }

    private var changeCount: Int {
        (seconds != appliedSeconds ? 1 : 0)
            + items.filter {
                (values[$0.id] ?? false) != (appliedValues[$0.id] ?? false)
            }.count
    }

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            Section {
                HStack(spacing: DS.rowSpacing) {
                    Text(CL("自動消灯までの秒数", "Seconds Before Dimming",
                            "自动熄屏秒数", "Segundos antes de atenuar"))
                    Spacer()
                    TextField(CL("未設定", "Not Set", "未设置", "Sin definir"),
                              text: $seconds)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 90)
                        .disabled(locked || runner.busy || !loaded)
                        .onChange(of: seconds) { _, newValue in
                            seconds = String(newValue.filter(\.isNumber).prefix(6))
                        }
                }
            } footer: {
                Text(CL("現在の値を読み込んで表示します。秒数と下の項目を選んで、下の「適用する」を1回押すとまとめて変更します。空欄または0のまま適用すると設定を消して元に戻ります。長くすると電池を使います。",
                        "The current value is loaded and shown. Edit the seconds and the items below, then tap Apply once to change everything together. Applying an empty field or 0 removes the setting and restores the default. Longer times use more battery.",
                        "会读取并显示当前值。编辑秒数与下方项目后，点按一次下方“应用”即可一并更改。留空或填 0 应用可删除设置并恢复默认。时间越长越耗电。",
                        "Se carga y se muestra el valor actual. Edita los segundos y los elementos de abajo y toca Aplicar una vez para cambiarlo todo junto. Aplicar el campo vacío o 0 elimina el ajuste y restaura el valor por defecto. Tiempos largos gastan más batería."))
            }
            Section {
                ForEach(items) { item in
                    WorkshopToggleRow(
                        feature: .lockBehavior, item: item,
                        isOn: Binding(
                            get: { values[item.id] ?? false },
                            set: { values[item.id] = $0 }),
                        disabled: locked || runner.busy || !loaded)
                }
            } header: {
                Text(CL("ロック画面の挙動",
                        "Lock Screen Behavior Items",
                        "锁定屏幕行为项目",
                        "Elementos de comportamiento"))
            } footer: {
                Text(CL("反映にはリスプリングや再起動が必要な場合があります。項目をオフに戻して適用すると元に戻ります。",
                        "A respring or restart may be needed. Turning an item back off and applying restores it.",
                        "可能需要注销或重启才能生效。将项目关回去并应用即可恢复。",
                        "Puede hacer falta un respring o reinicio. Al apagar un elemento y aplicar, se restaura."))
            }
            WorkshopRestoreSection(runner: runner, feature: .lockBehavior) {
                success in
                if success { load() }
            }
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            WorkshopToggleBottomBar(
                locked: locked, changeCount: changeCount,
                busy: runner.busy,
                onClear: {
                    seconds = appliedSeconds
                    values = appliedValues
                },
                onApply: apply)
        }
        .onAppear { if !loaded { load() } }
    }

    private func load() {
        loadGeneration += 1
        let generation = loadGeneration
        let store = self.store
        let items = self.items
        Task.detached(priority: .userInitiated) {
            let dict = (try? MoreFiles.readPlist(
                store: store, path: workshopSpringBoardPath)) ?? [:]
            let current = (dict["SBMinimumLockscreenIdleTime"]
                           as? NSNumber)?.intValue
            var found: [String: Bool] = [:]
            for item in items {
                found[item.id] = (dict[item.key] as? NSNumber)?.boolValue
                    ?? false
            }
            await MainActor.run {
                guard generation == loadGeneration else { return }
                seconds = current.map(String.init) ?? ""
                appliedSeconds = seconds
                values = found
                appliedValues = found
                loaded = true
            }
        }
    }

    private func apply() {
        guard !locked, !runner.busy, changeCount > 0 else { return }
        // Empty or 0 means "remove the setting"; normalize so
        // the screen, the change count and the file all agree
        // after a successful apply.
        let normalized = (Int(seconds) ?? 0) > 0 ? seconds : ""
        let selection = values
        let items = self.items
        runner.run(store: store, feature: .lockBehavior,
                   success: CL("変更しました。リスプリングしてください。",
                               "Changed. Please respring.",
                               "已更改。请注销。", "Cambiado. Haz un respring.")) { store in
            try MoreFiles.editPlist(
                store: store, feature: "workshop-lockBehavior",
                path: workshopSpringBoardPath) { dict in
                if let value = Int(normalized), value > 0 {
                    dict["SBMinimumLockscreenIdleTime"] = value
                } else {
                    dict.removeValue(forKey: "SBMinimumLockscreenIdleTime")
                }
                for item in items {
                    if selection[item.id] ?? false {
                        dict[item.key] = true
                    } else {
                        dict.removeValue(forKey: item.key)
                    }
                }
                return true
            }
            let check = try MoreFiles.readPlist(
                store: store, path: workshopSpringBoardPath)
            let secondsOK = (check["SBMinimumLockscreenIdleTime"]
                             as? NSNumber)?.intValue == Int(normalized)
            let switchesOK = items.allSatisfy {
                ((check[$0.key] as? NSNumber)?.boolValue ?? false)
                    == (selection[$0.id] ?? false)
            }
            guard secondsOK, switchesOK else {
                throw MoreFiles.error(
                    "設定を書き込んだあとに確認できませんでした。この画面から元に戻せます。",
                    "The setting could not be confirmed after writing. It can be restored from this screen.",
                    "写入后无法确认设置。可在此画面恢复。",
                    "No se pudo confirmar el ajuste tras escribirlo. Se puede restaurar desde esta pantalla.")
            }
            await MainActor.run {
                seconds = normalized
                appliedSeconds = normalized
                appliedValues = selection
            }
            return (nil, nil)
        }
    }
}

// MARK: - 8. Home screen and notification extras

struct WorkshopHomeExtrasView: View {
    var body: some View {
        WorkshopPlistToggleView(
            feature: .homeExtras,
            items: [
                WorkshopPlistItem(
                    path: workshopSpringBoardPath,
                    key: "SBHideHomeScreenSearch",
                    title: CL("ホーム画面の検索ボタンを隠す",
                              "Hide the Home Screen Search Button",
                              "隐藏主屏幕搜索按钮",
                              "Ocultar el botón de búsqueda"),
                    detail: CL("ホーム画面下部の検索",
                               "Search at the bottom of the Home Screen",
                               "主屏幕底部的搜索",
                               "Búsqueda al pie de la pantalla de inicio")),
                WorkshopPlistItem(
                    path: workshopGlobalPath,
                    key: "SBDisableIconParallax",
                    title: CL("アイコンの視差効果を無効化",
                              "Disable Icon Parallax",
                              "禁用图标视差效果",
                              "Desactivar el paralaje de iconos"),
                    detail: CL("傾きに合わせたアイコンの動き",
                               "Icon movement with device tilt",
                               "随倾斜移动的图标",
                               "Movimiento de iconos al inclinar")),
                WorkshopPlistItem(
                    path: workshopSpringBoardPath,
                    key: "SBNeverBreadcrumb",
                    title: CL("ブレッドクラムを無効化",
                              "Disable Breadcrumbs",
                              "禁用面包屑",
                              "Desactivar las migas de pan"),
                    detail: CL("前のアプリへ戻る表示",
                               "Back-to-previous-app indicator",
                               "返回上一个应用的提示",
                               "Indicador para volver a la app anterior")),
                WorkshopPlistItem(
                    path: workshopGlobalPath,
                    key: "SBDisableClockIconSecondsHand",
                    title: CL("時計アイコンの秒針を停止",
                              "Stop the Clock Icon Seconds Hand",
                              "停止时钟图标秒针",
                              "Detener el segundero del reloj"),
                    detail: CL("ホーム画面の時計アイコン",
                               "Clock icon on the Home Screen",
                               "主屏幕的时钟图标",
                               "Icono del reloj en inicio")),
                WorkshopPlistItem(
                    path: workshopGlobalPath,
                    key: "UIPasteboardNotificationsEnabled",
                    title: CL("ペースト時の通知",
                              "Paste Notifications",
                              "粘贴时通知",
                              "Avisos al pegar"),
                    detail: CL("貼り付け時の通知と音",
                               "Notification and sound when pasting",
                               "粘贴时的通知与声音",
                               "Aviso y sonido al pegar")),
                WorkshopPlistItem(
                    path: workshopSpringBoardPath,
                    key: "SBRaiseToWakeVibration",
                    title: CL("持ち上げてスリープ解除時の振動",
                              "Vibration on Raise to Wake",
                              "抬起唤醒时振动",
                              "Vibración al levantar para activar"),
                    detail: CL("持ち上げたときの振動",
                               "Vibration when the device is raised",
                               "抬起设备时的振动",
                               "Vibración al levantar el dispositivo")),
                WorkshopPlistItem(
                    path: workshopGlobalPath,
                    key: "SBShowTouchLocations",
                    title: CL("タッチ位置表示",
                              "Show Touch Locations",
                              "显示触摸位置",
                              "Mostrar ubicaciones táctiles"),
                    detail: CL("触れた場所の表示",
                               "Display of touched locations",
                               "触摸位置的显示",
                               "Visualización de toques")),
                WorkshopPlistItem(
                    path: workshopGlobalPath,
                    key: "MetalForceHudEnabled",
                    title: "Metal HUD",
                    detail: CL("Metalの性能表示",
                               "Metal performance overlay",
                               "Metal 性能显示",
                               "Superposición de rendimiento Metal")),
                WorkshopPlistItem(
                    path: workshopGlobalPath,
                    key: "SBShowSecondsInStatusBarTime",
                    title: CL("システム時刻への秒表示",
                              "Show Seconds in the System Time",
                              "系统时间显示秒",
                              "Mostrar segundos en la hora"),
                    detail: CL("ステータスバーの時刻",
                               "Time in the status bar",
                               "状态栏的时间",
                               "Hora en la barra de estado")),
            ])
    }
}

// MARK: - 9. Messages archive and export

struct WorkshopMessagesView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    @State private var query = ""

    var body: some View {
        List {
            Section {
                TextField(CL("検索する言葉（任意）", "Search Text (optional)",
                             "搜索词（可选）", "Texto de búsqueda (opcional)"),
                          text: $query)
            } footer: {
                Text(CL("読み取り専用です。データベースのコピーを開くため、元のメッセージは変更しません。最近削除した項目の一覧も、表がある場合だけ含めます。実機で読めるか確認が必要です。",
                        "Read-only. A copy of the database is opened, so the original messages are never changed. Recently Deleted is included only when its table exists. Confirmation on a real device is needed to know whether it can be read.",
                        "只读。打开的是数据库副本，不会更改原信息。最近删除项目仅在表存在时包含。需要在真机上确认是否可读取。",
                        "Solo lectura. Se abre una copia, así que los mensajes originales no cambian. Eliminados recientes solo si existe su tabla. Hace falta confirmarlo en un dispositivo real para saber si puede leerse."))
            }
            WorkshopResultSection(runner: runner, feature: .messages)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                status: query.isEmpty
                    ? CL("すべてのメッセージ", "All Messages",
                         "全部信息", "Todos los mensajes")
                    : query,
                primaryTitle: CL("書き出し", "Export",
                                 "导出", "Exportación"),
                primarySymbol: "message",
                busy: runner.busy,
                onPrimary: export)
        }
    }

    private func export() {
        let query = self.query
        runner.run(store: store, feature: .messages,
                   success: CL("書き出しました。", "Export complete.",
                               "导出完成。", "Exportación completa.")) { store in
            let db = try WorkshopSQLite.openCopy(
                store: store,
                path: "/private/var/mobile/Library/SMS/sms.db")
            defer { sqlite3_close(db) }
            let tables = WorkshopSQLite.tables(db)
            var lines: [String] = []
            var csv = ["date,handle,is_from_me,text"]
            var html = ["<!doctype html><meta charset=\"utf-8\">"
                        + "<title>Messages</title>"]
            var count = 0
            if tables.contains("message") {
                let columns = WorkshopSQLite.columns(db, table: "message")
                let textColumn = columns.contains("text") ? "text" : "''"
                let dateColumn = columns.contains("date") ? "date" : "0"
                let fromColumn = columns.contains("is_from_me")
                    ? "is_from_me" : "0"
                var sql = """
                SELECT \(dateColumn), COALESCE(h.id, ''), \(fromColumn), \
                COALESCE(\(textColumn), '') FROM message m \
                LEFT JOIN handle h ON h.ROWID = m.handle_id
                """
                if !query.isEmpty {
                    let safe = query.replacingOccurrences(of: "'", with: "''")
                    sql += " WHERE COALESCE(\(textColumn), '') LIKE '%\(safe)%'"
                }
                sql += " ORDER BY \(dateColumn) DESC LIMIT 5000"
                for row in WorkshopSQLite.query(db, sql) where row.count >= 4 {
                    let date = WorkshopFiles.cocoaDate(Double(row[0]) ?? 0)
                    let stamp = ISO8601DateFormatter().string(from: date)
                    csv.append([stamp, row[1], row[2], row[3]]
                        .map(WorkshopFiles.csvEscape).joined(separator: ","))
                    html.append("<p><small>\(stamp) "
                                + "\(WorkshopFiles.htmlEscape(row[1]))</small><br>"
                                + WorkshopFiles.htmlEscape(row[3]) + "</p>")
                    count += 1
                }
            }
            if tables.contains("chat") {
                let chats = WorkshopSQLite.query(
                    db, "SELECT COUNT(*) FROM chat")
                lines.append(CL("会話", "Conversations", "对话", "Conversaciones")
                             + ": " + (chats.first?.first ?? "0"))
            }
            if tables.contains("attachment") {
                let attachments = WorkshopSQLite.query(
                    db, "SELECT COUNT(*) FROM attachment")
                lines.append(CL("添付", "Attachments", "附件", "Adjuntos")
                             + ": " + (attachments.first?.first ?? "0"))
            }
            for table in tables where table.lowercased().contains("recover")
                || table.lowercased().contains("deleted") {
                let rows = WorkshopSQLite.query(
                    db, "SELECT COUNT(*) FROM \"\(table)\"")
                lines.append(CL("最近削除した項目", "Recently Deleted",
                                "最近删除", "Eliminados recientes")
                             + " (\(table)): " + (rows.first?.first ?? "0"))
            }
            lines.append(CL("書き出したメッセージ", "Messages exported",
                            "已导出信息", "Mensajes exportados")
                         + ": \(count)")
            _ = try WorkshopFiles.writeExport(
                name: "messages.csv", text: csv.joined(separator: "\n"))
            let url = try WorkshopFiles.writeExport(
                name: "messages.html", text: html.joined(separator: "\n"))
            return (lines.joined(separator: "\n"), url)
        }
    }
}

// MARK: - 10. Photo library originals

struct WorkshopPhotosView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    @State private var filter = "all"

    private let filters = ["all", "favorites", "hidden", "location"]

    private func filterTitle(_ filter: String) -> String {
        switch filter {
        case "favorites":
            return CL("お気に入りだけ", "Favorites Only",
                      "仅收藏", "Solo favoritos")
        case "hidden":
            return CL("非表示だけ", "Hidden Only", "仅隐藏", "Solo ocultas")
        case "location":
            return CL("位置情報付きだけ", "With Location Only",
                      "仅带位置信息", "Solo con ubicación")
        default:
            return CL("すべて", "All", "全部", "Todo")
        }
    }

    var body: some View {
        List {
            Section {
                Picker(CL("対象", "Scope", "范围", "Alcance"),
                       selection: $filter) {
                    ForEach(filters, id: \.self) {
                        Text(filterTitle($0)).tag($0)
                    }
                }
            } footer: {
                Text(CL("読み取り中心です。ライブラリは書き換えません。撮影日時と追加日時の両方、保存元、編集前と編集後、位置情報付きの件数を確認します。最近削除した項目は公式の方法では読めない場合があります。",
                        "Mostly read-only; the library is never rewritten. Capture and added dates, sources, before-and-after edits and location counts are checked. Recently Deleted may not be readable through public APIs.",
                        "以只读为主，不改写图库。会确认拍摄与添加日期、来源、编辑前后和带位置信息的件数。最近删除可能无法通过公开方法读取。",
                        "Principalmente lectura; la fototeca no se reescribe. Se revisan fechas, orígenes, ediciones y ubicaciones. Eliminados recientes puede no leerse con API públicas."))
            }
            WorkshopResultSection(runner: runner, feature: .photosAudit)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                status: filterTitle(filter),
                primaryTitle: CL("監査と書き出し", "Audit and Export",
                                 "审计与导出", "Auditar y exportar"),
                primarySymbol: "photo.stack",
                busy: runner.busy,
                onPrimary: audit)
        }
    }

    private func audit() {
        let filter = self.filter
        runner.run(store: store, feature: .photosAudit,
                   success: CL("書き出しました。", "Export complete.",
                               "导出完成。", "Exportación completa.")) { store in
            let status = await PHPhotoLibrary.requestAuthorization(
                for: .readWrite)
            guard status == .authorized || status == .limited else {
                throw MoreFiles.error(
                    "写真へのアクセスが許可されていません。",
                    "Photo access has not been granted.",
                    "未授予照片访问权限。",
                    "No se ha concedido acceso a Fotos.")
            }
            let options = PHFetchOptions()
            options.includeHiddenAssets = true
            options.sortDescriptors = [
                NSSortDescriptor(key: "creationDate", ascending: false)]
            let assets = PHAsset.fetchAssets(with: options)
            var lines = ["localIdentifier,creationDate,modificationDate,favorite,hidden,location,source,resources"]
            var exported = 0
            var locationCount = 0
            var hiddenCount = 0
            var favoriteCount = 0
            let directory = WorkshopFiles.exportsDirectory
                .appendingPathComponent(
                    "photo-originals-\(UUID().uuidString.prefix(8))",
                    isDirectory: true)
            try FileManager.default.createDirectory(
                at: directory, withIntermediateDirectories: true)
            let formatter = ISO8601DateFormatter()
            assets.enumerateObjects { asset, _, stop in
                if exported >= 200 && filter == "all" {
                    // Still count the rest below via totals.
                }
                if asset.location != nil { locationCount += 1 }
                if asset.isHidden { hiddenCount += 1 }
                if asset.isFavorite { favoriteCount += 1 }
                let matches: Bool
                switch filter {
                case "favorites": matches = asset.isFavorite
                case "hidden": matches = asset.isHidden
                case "location": matches = asset.location != nil
                default: matches = true
                }
                guard matches else { return }
                let resources = PHAssetResource.assetResources(for: asset)
                let source = asset.sourceType == .typeCloudShared
                    ? "cloudShared" : "userLibrary"
                lines.append([
                    asset.localIdentifier,
                    asset.creationDate.map(formatter.string(from:)) ?? "",
                    asset.modificationDate.map(formatter.string(from:)) ?? "",
                    asset.isFavorite ? "1" : "0",
                    asset.isHidden ? "1" : "0",
                    asset.location == nil ? "0" : "1",
                    source,
                    resources.map { "\($0.type.rawValue):\($0.originalFilename)" }
                        .joined(separator: ";"),
                ].map(WorkshopFiles.csvEscape).joined(separator: ","))
                guard exported < 100 else { return }
                for resource in resources {
                    let name = resource.originalFilename.isEmpty
                        ? "\(asset.localIdentifier).bin"
                        : resource.originalFilename
                    let destination = directory.appendingPathComponent(
                        "\(exported)-\(name)")
                    let semaphore = DispatchSemaphore(value: 0)
                    PHAssetResourceManager.default().writeData(
                        for: resource, toFile: destination,
                        options: nil) { _ in semaphore.signal() }
                    semaphore.wait()
                }
                exported += 1
                if lines.count > 5000 { stop.pointee = true }
            }
            let csvURL = try WorkshopFiles.writeExport(
                name: "photo-library-audit.csv",
                text: lines.joined(separator: "\n"))
            _ = store
            let summary = [
                CL("合計", "Total", "合计", "Total") + ": \(assets.count)",
                CL("お気に入り", "Favorites", "收藏", "Favoritos")
                    + ": \(favoriteCount)",
                CL("非表示", "Hidden", "隐藏", "Ocultas")
                    + ": \(hiddenCount)",
                CL("位置情報付き", "With location", "带位置信息", "Con ubicación")
                    + ": \(locationCount)",
                CL("原本を書き出した件数", "Originals exported",
                   "已导出原图件数", "Originales exportados")
                    + ": \(exported)",
            ].joined(separator: "\n")
            return (summary, csvURL)
        }
    }
}

// MARK: - 11. Voicemail and call history

struct WorkshopCallsView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()

    var body: some View {
        List {
            Section {
                Text(CL("下のボタンで留守番電話と通話履歴を書き出します。",
                        "Export voicemail and call history with the button below.",
                        "使用下方按钮导出语音信箱与通话记录。",
                        "Exporta el buzón de voz y las llamadas con el botón inferior."))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } footer: {
                Text(CL("読み取り専用です。キャリアにより留守番電話ファイルが端末に残らない場合があります。実機で読めるか確認が必要です。",
                        "Read-only. Depending on the carrier, voicemail files may not remain on the device. Confirmation on a real device is needed to know whether it can be read.",
                        "只读。视运营商而定，语音信箱文件可能不留在设备上。需要在真机上确认是否可读取。",
                        "Solo lectura. Según el operador, el buzón de voz puede no quedar en el dispositivo. Hace falta confirmarlo en un dispositivo real para saber si puede leerse."))
            }
            WorkshopResultSection(runner: runner, feature: .callsVoicemail)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                status: CL("留守番電話と通話履歴", "Voicemail and Calls",
                           "语音信箱与通话", "Buzón de voz y llamadas"),
                primaryTitle: CL("書き出し", "Export",
                                 "导出", "Exportación"),
                primarySymbol: "phone.badge.waveform",
                busy: runner.busy,
                onPrimary: export)
        }
    }

    private func export() {
        runner.run(store: store, feature: .callsVoicemail,
                   success: CL("書き出しました。", "Export complete.",
                               "导出完成。", "Exportación completa.")) { store in
            var lines: [String] = []
            var lastURL: URL?
            // Call history
            do {
                let db = try WorkshopSQLite.openCopy(
                    store: store,
                    path: "/private/var/mobile/Library/CallHistoryDB/CallHistory.storedata")
                defer { sqlite3_close(db) }
                var csv = ["date,address,duration,answered,originated"]
                let tables = WorkshopSQLite.tables(db)
                let table = tables.first {
                    $0.lowercased().contains("callrecord")
                } ?? tables.first ?? ""
                if !table.isEmpty {
                    let columns = WorkshopSQLite.columns(db, table: table)
                    func pick(_ names: [String]) -> String {
                        for name in names where columns.contains(name) {
                            return "\"\(name)\""
                        }
                        return "''"
                    }
                    let sql = """
                    SELECT \(pick(["ZDATE", "date"])), \
                    \(pick(["ZADDRESS", "address", "ZDISPLAYNAME"])), \
                    \(pick(["ZDURATION", "duration"])), \
                    \(pick(["ZANSWERED", "answered"])), \
                    \(pick(["ZORIGINATED", "originated"])) \
                    FROM "\(table)" LIMIT 5000
                    """
                    for row in WorkshopSQLite.query(db, sql) where row.count >= 5 {
                        let date = WorkshopFiles.cocoaDate(
                            Double(row[0]) ?? 0)
                        csv.append([
                            ISO8601DateFormatter().string(from: date),
                            row[1], row[2], row[3], row[4],
                        ].map(WorkshopFiles.csvEscape).joined(separator: ","))
                    }
                }
                lastURL = try WorkshopFiles.writeExport(
                    name: "call-history.csv",
                    text: csv.joined(separator: "\n"))
                lines.append(CL("通話履歴", "Call history",
                                "通话记录", "Historial de llamadas")
                             + ": \(max(csv.count - 1, 0))")
            } catch {
                lines.append(CL("通話履歴は読めませんでした。",
                                "Call history could not be read.",
                                "无法读取通话记录。",
                                "No se pudo leer el historial de llamadas."))
            }
            // Voicemail metadata, transcripts and audio
            do {
                let db = try WorkshopSQLite.openCopy(
                    store: store,
                    path: "/private/var/mobile/Library/Voicemail/voicemail.db")
                defer { sqlite3_close(db) }
                var csv = ["date,sender,duration,transcript"]
                let tables = WorkshopSQLite.tables(db)
                let table = tables.first {
                    $0.lowercased().contains("voicemail")
                } ?? tables.first ?? ""
                if !table.isEmpty {
                    let columns = WorkshopSQLite.columns(db, table: table)
                    func pick(_ names: [String]) -> String {
                        for name in names where columns.contains(name) {
                            return "\"\(name)\""
                        }
                        return "''"
                    }
                    let sql = """
                    SELECT \(pick(["date", "ZDATE"])), \
                    \(pick(["sender", "ZSENDER", "remote_uid"])), \
                    \(pick(["duration", "ZDURATION"])), \
                    \(pick(["transcript", "ZTRANSCRIPT", "transcription"])) \
                    FROM "\(table)" LIMIT 1000
                    """
                    for row in WorkshopSQLite.query(db, sql) where row.count >= 4 {
                        let date = WorkshopFiles.cocoaDate(
                            Double(row[0]) ?? 0)
                        csv.append([
                            ISO8601DateFormatter().string(from: date),
                            row[1], row[2], row[3],
                        ].map(WorkshopFiles.csvEscape).joined(separator: ","))
                    }
                }
                _ = try WorkshopFiles.writeExport(
                    name: "voicemail.csv",
                    text: csv.joined(separator: "\n"))
                lines.append(CL("留守番電話", "Voicemail",
                                "语音信箱", "Buzón de voz")
                             + ": \(max(csv.count - 1, 0))")
            } catch {
                lines.append(CL("留守番電話は読めませんでした。",
                                "Voicemail could not be read.",
                                "无法读取语音信箱。",
                                "No se pudo leer el buzón de voz."))
            }
            if let files = try? MoreFiles.scan(
                store: store,
                root: "/private/var/mobile/Library/Voicemail",
                maxDepth: 4, limit: 1000) {
                var copied = 0
                for file in files where file.size > 0
                    && file.size <= 50_000_000 {
                    let lower = file.path.lowercased()
                    guard lower.hasSuffix(".amr") || lower.hasSuffix(".m4a")
                            || lower.hasSuffix(".wav")
                            || lower.hasSuffix(".transcript") else {
                        continue
                    }
                    if let data = try? MoreFiles.read(
                        store: store, path: file.path) {
                        _ = try? WorkshopFiles.writeExport(
                            name: (file.path as NSString).lastPathComponent,
                            data: data)
                        copied += 1
                    }
                }
                lines.append(CL("音声と文字起こしファイル",
                                "Audio and transcript files",
                                "音频与转写文件",
                                "Archivos de audio y transcripción")
                             + ": \(copied)")
            }
            return (lines.joined(separator: "\n"), lastURL)
        }
    }
}

// MARK: - 12. Podcast and music statistics

struct WorkshopMediaStatsView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()

    var body: some View {
        List {
            Section {
                Text(CL("下のボタンでPodcastとミュージックの統計を書き出します。",
                        "Export podcast and music statistics with the button below.",
                        "使用下方按钮导出播客与音乐统计。",
                        "Exporta las estadísticas de podcasts y música con el botón inferior."))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } footer: {
                Text(CL("統計と書き出しまでです。音声ファイルを置くだけで標準ミュージックAppへ取り込むことはできません。",
                        "Statistics and export only. Placing audio files alone cannot import them into the Music app.",
                        "仅统计与导出。仅放置音频文件无法导入到音乐应用。",
                        "Solo estadísticas y exportación. Colocar archivos de audio no los importa a Música."))
            }
            WorkshopResultSection(runner: runner, feature: .mediaStats)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                status: CL("Podcastとミュージック", "Podcasts and Music",
                           "播客与音乐", "Podcasts y música"),
                primaryTitle: CL("書き出し", "Export",
                                 "导出", "Exportación"),
                primarySymbol: "music.note.list",
                busy: runner.busy,
                onPrimary: export)
        }
    }

    private func export() {
        runner.run(store: store, feature: .mediaStats,
                   success: CL("書き出しました。", "Export complete.",
                               "导出完成。", "Exportación completa.")) { store in
            var lines: [String] = []
            var lastURL: URL?
            let candidates = [
                "/private/var/mobile/Media/iTunes_Control/iTunes/MediaLibrary.sqlitedb",
            ]
            var feedURLs = Set<String>()
            for path in candidates {
                do {
                    let db = try WorkshopSQLite.openCopy(store: store, path: path)
                    defer { sqlite3_close(db) }
                    let tables = WorkshopSQLite.tables(db)
                    lines.append(CL("表", "Tables", "表", "Tablas")
                                 + ": " + tables.prefix(30)
                                    .joined(separator: ", "))
                    var csv = ["title,artist,album,play_count,rating,last_played"]
                    for table in tables {
                        let columns = WorkshopSQLite.columns(db, table: table)
                        let lower = columns.map { $0.lowercased() }
                        guard lower.contains(where: {
                            $0.contains("title") || $0.contains("name")
                        }) else { continue }
                        func pick(_ fragments: [String]) -> String {
                            for (index, column) in columns.enumerated()
                            where fragments.contains(where: {
                                lower[index].contains($0)
                            }) {
                                return "\"\(column)\""
                            }
                            return "''"
                        }
                        let sql = """
                        SELECT \(pick(["title", "name"])), \
                        \(pick(["artist"])), \(pick(["album"])), \
                        \(pick(["play_count", "playcount"])), \
                        \(pick(["rating"])), \
                        \(pick(["last_played", "lastplayed", "date_played"])) \
                        FROM "\(table)" LIMIT 5000
                        """
                        let rows = WorkshopSQLite.query(db, sql)
                        if rows.count > 1 {
                            for row in rows where row.count >= 6 {
                                csv.append(row.prefix(6)
                                    .map(WorkshopFiles.csvEscape)
                                    .joined(separator: ","))
                            }
                            lines.append(table + ": \(rows.count)")
                            break
                        }
                    }
                    lastURL = try WorkshopFiles.writeExport(
                        name: "music-statistics.csv",
                        text: csv.joined(separator: "\n"))
                    // Playlist M3U from titles when available.
                    let titles = csv.dropFirst().prefix(500).map {
                        "#EXTINF:-1," + $0
                    }
                    _ = try WorkshopFiles.writeExport(
                        name: "playlist.m3u",
                        text: "#EXTM3U\n" + titles.joined(separator: "\n"))
                } catch {
                    lines.append(CL("ミュージックのデータベースは読めませんでした。",
                                    "The music database could not be read.",
                                    "无法读取音乐数据库。",
                                    "No se pudo leer la base de datos de música."))
                }
            }
            // Podcast feeds: scan the shared app-group databases and
            // Media/Podcasts for feed URLs, then emit OPML.
            let roots = [
                "/private/var/mobile/Media/Podcasts",
                "/private/var/mobile/Containers/Shared/AppGroup",
            ]
            for root in roots {
                guard let files = try? MoreFiles.scan(
                    store: store, root: root, maxDepth: 5, limit: 4000)
                else { continue }
                for file in files where file.size > 0
                    && file.size <= 20_000_000 {
                    let lower = file.path.lowercased()
                    guard lower.hasSuffix(".sqlite")
                            || lower.hasSuffix(".db")
                            || lower.hasSuffix(".plist")
                            || lower.contains("mtlibrary") else { continue }
                    guard let data = try? MoreFiles.read(
                        store: store, path: file.path) else {
                        continue
                    }
                    let text = String(decoding: data, as: UTF8.self)
                    if let regex = try? NSRegularExpression(
                        pattern: "https?://[^\\s\"'<>]+") {
                        let range = NSRange(text.startIndex..., in: text)
                        for match in regex.matches(in: text, range: range)
                            .prefix(300) {
                            if let range = Range(match.range, in: text) {
                                let url = String(text[range])
                                if url.lowercased().contains("feed")
                                    || url.lowercased().contains("rss")
                                    || url.lowercased().contains("podcast") {
                                    feedURLs.insert(url)
                                }
                            }
                        }
                    }
                }
            }
            var opml = ["<?xml version=\"1.0\" encoding=\"UTF-8\"?>",
                        "<opml version=\"1.0\"><head><title>Podcasts</title></head><body>"]
            for url in feedURLs.sorted() {
                let escaped = WorkshopFiles.htmlEscape(url)
                opml.append("<outline text=\"\(escaped)\" type=\"rss\" xmlUrl=\"\(escaped)\"/>")
            }
            opml.append("</body></opml>")
            let opmlURL = try WorkshopFiles.writeExport(
                name: "podcasts.opml", text: opml.joined(separator: "\n"))
            lines.append(CL("Podcast購読", "Podcast subscriptions",
                            "播客订阅", "Suscripciones de podcasts")
                         + ": \(feedURLs.count)")
            return (lines.joined(separator: "\n"), lastURL ?? opmlURL)
        }
    }
}

// MARK: - 13. Sensor workshop

@MainActor
final class WorkshopSensors: NSObject, ObservableObject,
    CLLocationManagerDelegate {
    @Published var pitch = 0.0
    @Published var roll = 0.0
    @Published var heading = 0.0
    @Published var pressure = 0.0
    @Published var relativeAltitude = 0.0
    @Published var coordinate = ""
    @Published var speed = 0.0
    @Published var noise = 0.0
    @Published var vibration = 0.0

    private let motion = CMMotionManager()
    private let altimeter = CMAltimeter()
    private let locationManager = CLLocationManager()
    private var recorder: AVAudioRecorder?
    /// Bumped on stop, so a microphone permission answer
    /// that arrives after stopping cannot start the
    /// recorder again behind the user's back.
    private var noiseGeneration = 0
    private var noiseURL: URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("workshop-noise.caf")
    }

    func start() {
        if motion.isDeviceMotionAvailable {
            motion.deviceMotionUpdateInterval = 0.1
            motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
                guard let self, let data else { return }
                pitch = data.attitude.pitch * 180 / .pi
                roll = data.attitude.roll * 180 / .pi
                let acceleration = data.userAcceleration
                vibration = sqrt(acceleration.x * acceleration.x
                                 + acceleration.y * acceleration.y
                                 + acceleration.z * acceleration.z)
            }
        }
        if CMAltimeter.isRelativeAltitudeAvailable() {
            altimeter.startRelativeAltitudeUpdates(to: .main) {
                [weak self] data, _ in
                guard let self, let data else { return }
                pressure = data.pressure.doubleValue * 10
                relativeAltitude = data.relativeAltitude.doubleValue
            }
        }
        locationManager.delegate = self
        locationManager.requestWhenInUseAuthorization()
        locationManager.startUpdatingLocation()
        locationManager.startUpdatingHeading()
        startNoise()
    }

    func stop() {
        noiseGeneration += 1
        motion.stopDeviceMotionUpdates()
        altimeter.stopRelativeAltitudeUpdates()
        locationManager.stopUpdatingLocation()
        locationManager.stopUpdatingHeading()
        recorder?.stop()
        recorder = nil
        // The recording only feeds the noise meter; do
        // not leave it behind after stopping.
        try? FileManager.default.removeItem(at: noiseURL)
    }

    private func startNoise() {
        let generation = noiseGeneration
        AVAudioApplication.requestRecordPermission { [weak self] granted in
            guard granted else { return }
            DispatchQueue.main.async {
                guard let self,
                      self.noiseGeneration == generation else { return }
                let session = AVAudioSession.sharedInstance()
                try? session.setCategory(.playAndRecord,
                                         mode: .measurement)
                try? session.setActive(true)
                let url = self.noiseURL
                let settings: [String: Any] = [
                    AVFormatIDKey: Int(kAudioFormatAppleIMA4),
                    AVSampleRateKey: 44_100,
                    AVNumberOfChannelsKey: 1,
                ]
                self.recorder = try? AVAudioRecorder(url: url, settings: settings)
                self.recorder?.isMeteringEnabled = true
                self.recorder?.record()
                Timer.scheduledTimer(withTimeInterval: 0.25,
                                     repeats: true) { [weak self] timer in
                    guard let self, let recorder = self.recorder else {
                        timer.invalidate()
                        return
                    }
                    recorder.updateMeters()
                    noise = Double(recorder.averagePower(forChannel: 0))
                }
            }
        }
    }

    func locationManager(_ manager: CLLocationManager,
                         didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        coordinate = String(format: "%.6f, %.6f",
                            location.coordinate.latitude,
                            location.coordinate.longitude)
        speed = max(location.speed, 0) * 3.6
    }

    func locationManager(_ manager: CLLocationManager,
                         didUpdateHeading newHeading: CLHeading) {
        heading = newHeading.magneticHeading
    }
}

struct WorkshopSensorsView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    @StateObject private var sensors = WorkshopSensors()
    @State private var torchPattern = false
    @State private var keepAwake = false
    @State private var torchTask: Task<Void, Never>?

    private var hasTorch: Bool {
        AVCaptureDevice.default(for: .video)?.hasTorch ?? false
    }

    var body: some View {
        List {
            Section {
                valueRow(CL("水準器（ピッチ）", "Level (Pitch)",
                            "水平仪（俯仰）", "Nivel (inclinación)"),
                         String(format: "%.1f°", sensors.pitch))
                valueRow(CL("水準器（ロール）", "Level (Roll)",
                            "水平仪（横滚）", "Nivel (balanceo)"),
                         String(format: "%.1f°", sensors.roll))
                valueRow(CL("コンパス", "Compass", "指南针", "Brújula"),
                         String(format: "%.0f°", sensors.heading))
                valueRow(CL("気圧", "Pressure", "气压", "Presión"),
                         String(format: "%.1f hPa", sensors.pressure))
                valueRow(CL("相対高度", "Relative Altitude",
                            "相对高度", "Altitud relativa"),
                         String(format: "%.1f m", sensors.relativeAltitude))
                valueRow("GPS", sensors.coordinate.isEmpty
                         ? CL("取得中…", "Locating…", "定位中…", "Localizando…")
                         : sensors.coordinate)
                valueRow(CL("速度", "Speed", "速度", "Velocidad"),
                         String(format: "%.1f km/h", sensors.speed))
                valueRow(CL("騒音レベル", "Noise Level",
                            "噪声水平", "Nivel de ruido"),
                         String(format: "%.0f dB", sensors.noise))
                valueRow(CL("振動", "Vibration", "振动", "Vibración"),
                         String(format: "%.2f g", sensors.vibration))
                if !sensors.coordinate.isEmpty {
                    Button {
                        UIPasteboard.general.string = sensors.coordinate
                    } label: {
                        Label(CL("GPS座標をコピー", "Copy GPS Coordinates",
                                 "复制 GPS 坐标", "Copiar coordenadas GPS"),
                              systemImage: "doc.on.doc")
                    }
                }
            } header: {
                Text(CL("センサー", "Sensors", "传感器", "Sensores"))
            } footer: {
                Text(CL("照度は数値として取得できません。コンパスは磁石や金属の影響を受けます。騒音レベルは校正された音圧ではなく相対値です。気圧・高度・GPS・速度は目安です。位置情報とマイクの許可がない項目は更新されません。",
                        "Illuminance cannot be read as a number. The compass is affected by magnets and metal. The noise level is a relative value, not calibrated sound pressure. Pressure, altitude, GPS and speed are approximate. Items without location or microphone permission do not update.",
                        "照度无法以数值读取。指南针会受磁铁与金属影响。噪声水平是相对值，并非校正后的声压。气压、高度、GPS 与速度仅供参考。没有位置或麦克风权限的项目不会更新。",
                        "La iluminancia no se puede leer como número. La brújula se ve afectada por imanes y metal. El nivel de ruido es relativo, no presión sonora calibrada. Presión, altitud, GPS y velocidad son aproximados. Sin permiso de ubicación o micrófono, esos valores no se actualizan."))
            }
            Section {
                Toggle(CL("懐中電灯パターン", "Flashlight Pattern",
                          "手电筒模式", "Patrón de linterna"),
                       isOn: $torchPattern)
                    .disabled(!hasTorch)
                    .onChange(of: torchPattern) { _, on in
                        setTorchPattern(on)
                    }
                Toggle(CL("画面常時点灯", "Keep Screen Awake",
                          "保持屏幕常亮", "Mantener pantalla encendida"),
                       isOn: $keepAwake)
                    .onChange(of: keepAwake) { _, on in
                        UIApplication.shared.isIdleTimerDisabled = on
                    }
            } footer: {
                VStack(alignment: .leading, spacing: DS.textSpacing) {
                    Text(CL("懐中電灯パターンは6回点滅して、自動でオフに戻ります。画面常時点灯と合わせて、この画面を離れると自動でオフになります。設定として残るものではありません。",
                            "The flashlight pattern flashes six times and turns itself back off. Together with Keep Screen Awake, it turns off automatically when this screen is left. Nothing is kept as a setting.",
                            "手电筒模式会闪烁 6 次并自动关闭。与保持屏幕常亮一样，离开此画面时会自动关闭。不会作为设置保留。",
                            "El patrón de linterna parpadea seis veces y se apaga solo. Junto con mantener la pantalla encendida, se apaga automáticamente al salir de esta pantalla. No queda guardado como ajuste."))
                    if !hasTorch {
                        Text(CL("この端末では懐中電灯を使えません。",
                                "The flashlight is not available on this device.",
                                "此设备无法使用手电筒。",
                                "La linterna no está disponible en este dispositivo."))
                            .foregroundStyle(.red)
                    }
                }
            }
            WorkshopResultSection(runner: runner, feature: .sensors)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                status: sensors.coordinate.isEmpty
                    ? CL("センサー", "Sensors", "传感器", "Sensores")
                    : sensors.coordinate,
                primaryTitle: CL("現在の値を記録", "Record Readings",
                                 "记录当前值", "Registrar valores"),
                primarySymbol: "gauge.medium",
                busy: runner.busy,
                onPrimary: recordReadings)
        }
        .onAppear { sensors.start() }
        .onDisappear {
            sensors.stop()
            // Reset the switches themselves as well, so they
            // never show on while the effect is already off.
            torchPattern = false
            keepAwake = false
            setTorchPattern(false)
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    private func recordReadings() {
        let snapshot = [
            CL("水準器（ピッチ）", "Level (Pitch)",
               "水平仪（俯仰）", "Nivel (inclinación)")
                + ": " + String(format: "%.1f°", sensors.pitch),
            CL("水準器（ロール）", "Level (Roll)",
               "水平仪（横滚）", "Nivel (balanceo)")
                + ": " + String(format: "%.1f°", sensors.roll),
            CL("コンパス", "Compass", "指南针", "Brújula")
                + ": " + String(format: "%.0f°", sensors.heading),
            CL("気圧", "Pressure", "气压", "Presión")
                + ": " + String(format: "%.1f hPa", sensors.pressure),
            CL("相対高度", "Relative Altitude",
               "相对高度", "Altitud relativa")
                + ": " + String(format: "%.1f m", sensors.relativeAltitude),
            "GPS: " + (sensors.coordinate.isEmpty
                       ? CL("取得中…", "Locating…", "定位中…", "Localizando…")
                       : sensors.coordinate),
            CL("速度", "Speed", "速度", "Velocidad")
                + ": " + String(format: "%.1f km/h", sensors.speed),
            CL("騒音レベル", "Noise Level",
               "噪声水平", "Nivel de ruido")
                + ": " + String(format: "%.0f dB", sensors.noise),
            CL("振動", "Vibration", "振动", "Vibración")
                + ": " + String(format: "%.2f g", sensors.vibration),
        ].joined(separator: "\n")
        runner.run(store: store, feature: .sensors,
                   success: CL("現在の値を記録しました。",
                               "Current readings recorded.",
                               "已记录当前值。",
                               "Valores actuales registrados.")) { _ in
            (snapshot, nil)
        }
    }

    private func valueRow(_ title: String, _ value: String) -> some View {
        SettingsValueRow(title: title, symbol: "gauge.medium",
                         color: .purple, value: value)
    }

    private func setTorchPattern(_ on: Bool) {
        torchTask?.cancel()
        torchTask = nil
        guard let device = AVCaptureDevice.default(for: .video),
              device.hasTorch else { return }
        if on {
            torchTask = Task { @MainActor in
                for _ in 0..<6 {
                    if Task.isCancelled { break }
                    try? device.lockForConfiguration()
                    device.torchMode = .on
                    device.unlockForConfiguration()
                    try? await Task.sleep(for: .milliseconds(180))
                    try? device.lockForConfiguration()
                    device.torchMode = .off
                    device.unlockForConfiguration()
                    try? await Task.sleep(for: .milliseconds(180))
                }
                // The pattern ends by itself; turn its switch
                // off too so the screen matches the torch.
                if !Task.isCancelled { torchPattern = false }
            }
        } else {
            try? device.lockForConfiguration()
            device.torchMode = .off
            device.unlockForConfiguration()
        }
    }
}

