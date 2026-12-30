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
// not reachable and are never claimed to be. Anything not
// confirmed on iPhone SE 3 / iOS 27.3 says so in the app.
import AVFoundation
import Contacts
import CoreImage
import CoreLocation
import CoreMotion
import CryptoKit
import EventKit
import Foundation
import ImageIO
import PDFKit
import Photos
import PhotosUI
import Security
import SQLite3
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import Vision
import VisionKit

// MARK: - Catalogue

enum WorkshopFeature: String, CaseIterable, Identifiable {
    case ipaScan, secretAudit, partialReset, appLanguage, webData
    case profileWorkshop, filesInbox, alternateIcon
    case lockFootnote, lockBehavior, homeExtras
    case messages, photosAudit, callsVoicemail, mediaStats
    case accountsAudit, interactionHistory, snapshots
    case scanWorkshop, imagePDF, sensors, textWorkshop, contactsCalendar

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ipaScan:
            return CL("IPA事前スキャンと検査", "IPA Pre-Scan and Inspection", "IPA 预扫描与检查", "Escaneo e inspección de IPA")
        case .secretAudit:
            return CL("平文シークレット露出監査", "Plaintext Secret Audit", "明文秘密泄露审计", "Auditoría de secretos en texto plano")
        case .partialReset:
            return CL("アプリごとの部分リセット", "Per-App Partial Reset", "按应用部分重置", "Restablecimiento parcial por app")
        case .appLanguage:
            return CL("アプリごとの強制言語・地域設定", "Per-App Language and Region", "按应用强制语言与地区", "Idioma y región por app")
        case .webData:
            return CL("アプリ内Webデータの監査と削除", "In-App Web Data Audit and Removal", "应用内 Web 数据审计与删除", "Auditoría y borrado de datos web")
        case .profileWorkshop:
            return CL("構成プロファイル工房", "Configuration Profile Workshop", "配置描述文件工坊", "Taller de perfiles de configuración")
        case .filesInbox:
            return CL("受信箱と「ファイル」アプリ公開", "Inbox and Files App Sharing", "收件箱与“文件”应用共享", "Bandeja de entrada y app Archivos")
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
        case .accountsAudit:
            return CL("アカウントと構成プロファイルの棚卸し", "Accounts and Profiles Inventory", "账户与配置描述文件清点", "Inventario de cuentas y perfiles")
        case .interactionHistory:
            return CL("連絡相手とのやり取り履歴", "Contact Interaction History", "联系人往来记录", "Historial de interacciones")
        case .snapshots:
            return CL("アプリのスナップショット点検と削除", "App Snapshot Inspection and Removal", "应用快照检查与删除", "Inspección y borrado de instantáneas")
        case .scanWorkshop:
            return CL("スキャン工房", "Scan Workshop", "扫描工坊", "Taller de escaneo")
        case .imagePDF:
            return CL("画像とPDFの工房", "Image and PDF Workshop", "图片与 PDF 工坊", "Taller de imágenes y PDF")
        case .sensors:
            return CL("センサー工房", "Sensor Workshop", "传感器工坊", "Taller de sensores")
        case .textWorkshop:
            return CL("テキストとクリップボード工房", "Text and Clipboard Workshop", "文本与剪贴板工坊", "Taller de texto y portapapeles")
        case .contactsCalendar:
            return CL("連絡先とカレンダーの書き出し", "Contacts and Calendar Export", "通讯录与日历导出", "Exportar contactos y calendario")
        }
    }

    var detail: String {
        switch self {
        case .ipaScan:
            return CL("入れる前に中身と期限を検査", "Inspect contents and expiry before installing", "安装前检查内容与期限", "Inspeccionar contenido y caducidad")
        case .secretAudit:
            return CL("値はマスクして読み取り専用で走査", "Read-only scan with masked values", "只读扫描，值已掩码", "Escaneo de solo lectura con valores ocultos")
        case .partialReset:
            return CL("消さずに設定や書類だけ初期化", "Reset settings or documents without deleting", "不删除应用，只重置设置或文稿", "Restablecer ajustes o documentos sin borrar")
        case .appLanguage:
            return CL("そのアプリだけ言語と地域を変更", "Change language and region for one app", "只更改该应用的语言与地区", "Cambiar idioma y región de una app")
        case .webData:
            return CL("Cookieの値は表示せずファイル単位で削除", "Remove by file without showing cookie values", "不显示 Cookie 值，按文件删除", "Borrar por archivo sin mostrar cookies")
        case .profileWorkshop:
            return CL("Web Clip、Wi-Fi、暗号化DNSなどを作成", "Create Web Clips, Wi-Fi, encrypted DNS and more", "创建 Web Clip、Wi-Fi、加密 DNS 等", "Crear Web Clips, Wi-Fi, DNS cifrado y más")
        case .filesInbox:
            return CL("拡張なしで受け取りと公開", "Receive and share without an extension", "无需扩展即可接收与共享", "Recibir y compartir sin extensión")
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
        case .accountsAudit:
            return CL("マスク表示で危険な項目を警告", "Masked inventory with warnings", "掩码清点并警告危险项", "Inventario enmascarado con avisos")
        case .interactionHistory:
            return CL("本文なしで相手と日時だけ", "People and times only, no message bodies", "仅联系人与时间，无正文", "Solo personas y horas, sin textos")
        case .snapshots:
            return CL("画面写真の残りを点検して削除", "Inspect and remove leftover screen snapshots", "检查并删除残留的屏幕快照", "Inspeccionar y borrar instantáneas")
        case .scanWorkshop:
            return CL("QR、バーコード、書類、文字認識", "QR, barcodes, documents and text recognition", "二维码、条码、文稿与文字识别", "QR, códigos de barras, documentos y texto")
        case .imagePDF:
            return CL("EXIF、変換、圧縮、結合と分割", "EXIF, conversion, compression, merge and split", "EXIF、转换、压缩、合并与拆分", "EXIF, conversión, compresión, unir y dividir")
        case .sensors:
            return CL("水準器、コンパス、気圧、GPS、騒音", "Level, compass, pressure, GPS and noise", "水平仪、指南针、气压、GPS 与噪声", "Nivel, brújula, presión, GPS y ruido")
        case .textWorkshop:
            return CL("定型文、QR、ハッシュ、パスワード、TOTP", "Snippets, QR, hashes, passwords and TOTP", "常用文本、二维码、哈希、密码与 TOTP", "Textos, QR, hashes, contraseñas y TOTP")
        case .contactsCalendar:
            return CL("vCard、ICS、重複連絡先の検出", "vCard, ICS and duplicate detection", "vCard、ICS 与重复联系人检测", "vCard, ICS y duplicados")
        }
    }

    var symbol: String {
        switch self {
        case .ipaScan: return "doc.badge.gearshape.fill"
        case .secretAudit: return "key.viewfinder"
        case .partialReset: return "arrow.counterclockwise.circle.fill"
        case .appLanguage: return "character.bubble.fill"
        case .webData: return "globe"
        case .profileWorkshop: return "doc.badge.plus"
        case .filesInbox: return "tray.and.arrow.down.fill"
        case .alternateIcon: return "app.badge.fill"
        case .lockFootnote: return "lock.rectangle.fill"
        case .lockBehavior: return "lock.rotation"
        case .homeExtras: return "house.fill"
        case .messages: return "message.fill"
        case .photosAudit: return "photo.stack.fill"
        case .callsVoicemail: return "phone.badge.waveform"
        case .mediaStats: return "music.note.list"
        case .accountsAudit: return "person.crop.circle.badge.checkmark"
        case .interactionHistory: return "person.2.wave.2.fill"
        case .snapshots: return "rectangle.on.rectangle.slash.fill"
        case .scanWorkshop: return "qrcode.viewfinder"
        case .imagePDF: return "photo.badge.plus.fill"
        case .sensors: return "gauge.with.dots.needle.33percent"
        case .textWorkshop: return "text.badge.plus"
        case .contactsCalendar: return "person.crop.rectangle.stack.fill"
        }
    }

    var color: IconColor {
        switch self {
        case .ipaScan, .profileWorkshop, .scanWorkshop: return .blue
        case .secretAudit, .accountsAudit, .snapshots: return .red
        case .partialReset, .webData, .lockBehavior: return .orange
        case .appLanguage, .messages, .interactionHistory: return .green
        case .filesInbox, .imagePDF, .contactsCalendar: return .indigo
        case .alternateIcon, .photosAudit, .mediaStats: return .pink
        case .lockFootnote, .homeExtras, .sensors: return .purple
        case .callsVoicemail, .textWorkshop: return .cyan
        }
    }

    var dangerous: Bool {
        switch self {
        case .partialReset, .appLanguage, .webData,
             .lockFootnote, .lockBehavior, .homeExtras, .snapshots:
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
             .lockBehavior, .homeExtras, .snapshots:
            return .restore
        case .ipaScan, .secretAudit, .messages, .photosAudit,
             .callsVoicemail, .mediaStats, .accountsAudit,
             .interactionHistory, .contactsCalendar:
            return .readOnly
        case .profileWorkshop, .filesInbox, .alternateIcon,
             .scanWorkshop, .imagePDF, .sensors, .textWorkshop:
            return .localOnly
        }
    }

    var noticeText: String {
        switch noticeKind {
        case .restore:
            return CL("変更する前に自動でバックアップを作成し、この画面から元に戻せます。iPhone SE 3 / iOS 27.3での実機確認はまだのため、効かない場合があります。",
                      "A backup is created automatically before each change and can be restored from this screen. This has not yet been confirmed on iPhone SE 3 / iOS 27.3, so it may not take effect.",
                      "每次更改前都会自动创建备份，并可在此画面恢复。尚未在 iPhone SE 3 / iOS 27.3 上实机确认，可能不会生效。",
                      "Se crea una copia automáticamente antes de cada cambio y se puede restaurar desde esta pantalla. Aún no se ha confirmado en iPhone SE 3 / iOS 27.3, así que puede no surtir efecto.")
        case .readOnly:
            return CL("読み取り専用です。対象のデータは変更しません。書き出したファイルはこのアプリ内に残ります。iPhone SE 3 / iOS 27.3での実機確認はまだのため、読めない場合があります。",
                      "Read-only. The target data is never changed. Exported files remain inside this app. This has not yet been confirmed on iPhone SE 3 / iOS 27.3, so reading may fail.",
                      "只读。不会更改目标数据。导出的文件会保留在本应用内。尚未在 iPhone SE 3 / iOS 27.3 上实机确认，可能无法读取。",
                      "Solo lectura. Los datos de destino nunca se cambian. Los archivos exportados quedan dentro de esta app. Aún no se ha confirmado en iPhone SE 3 / iOS 27.3, así que la lectura puede fallar.")
        case .localOnly:
            return CL("この画面の操作はPudd1e内と書き出したファイルだけに反映され、バックアップからの復元はありません。iPhone SE 3 / iOS 27.3での実機確認はまだのため、効かない場合があります。",
                      "This screen only affects Pudd1e itself and files it exports; there is no restore from a backup. This has not yet been confirmed on iPhone SE 3 / iOS 27.3, so it may not take effect.",
                      "此画面的操作仅影响 Pudd1e 本身与导出的文件，没有从备份恢复的功能。尚未在 iPhone SE 3 / iOS 27.3 上实机确认，可能不会生效。",
                      "Esta pantalla solo afecta a Pudd1e y a los archivos que exporta; no hay restauración desde una copia. Aún no se ha confirmado en iPhone SE 3 / iOS 27.3, así que puede no surtir efecto.")
        }
    }

    var section: String {
        switch self {
        case .ipaScan, .secretAudit, .accountsAudit, .snapshots:
            return CL("監査", "Audit", "审计", "Auditoría")
        case .partialReset, .appLanguage, .webData, .lockFootnote,
             .lockBehavior, .homeExtras, .alternateIcon:
            return CL("カスタマイズ", "Customization", "自定义", "Personalización")
        case .messages, .photosAudit, .callsVoicemail, .mediaStats,
             .interactionHistory, .contactsCalendar:
            return CL("書き出し", "Export", "导出", "Exportación")
        case .profileWorkshop, .filesInbox, .scanWorkshop,
             .imagePDF, .sensors, .textWorkshop:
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
                }
            } catch {
                await MainActor.run {
                    self.busy = false
                    self.message = error.localizedDescription
                    let summary = String(error.localizedDescription
                        .split(separator: "\n").first ?? "")
                    store.appendLog(feature.title + "："
                                    + String(summary.prefix(120)))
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

    var body: some View {
        Section {
            // Restoring is always allowed, even while the
            // dangerous-editing lock is on: the lock gates making
            // changes, never undoing them.
            Button {
                runner.run(store: store, feature: feature,
                           success: CL("元に戻しました。反映にはリスプリングや再起動が必要な場合があります。",
                                       "Restored. A respring or restart may be needed for it to take effect.",
                                       "已恢复。可能需要注销或重启才能生效。",
                                       "Restaurado. Puede hacer falta un respring o reinicio para que surta efecto.")) { store in
                    _ = try MoreFiles.restoreLatest(
                        store: store, feature: "workshop-\(feature.rawValue)")
                    return (nil, nil)
                }
            } label: {
                Label(CL("変更前の状態に戻す", "Restore the Previous State",
                         "恢复更改前的状态", "Restaurar el estado anterior"),
                      systemImage: "arrow.uturn.backward")
            }
            .disabled(runner.busy)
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
            WorkshopNotice(feature: feature)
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

    static func masked(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count > 4 else { return "••••" }
        return String(trimmed.prefix(2)) + "••••" + String(trimmed.suffix(2))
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
                "The database was not found. Whether it can be read on device needs confirmation.",
                "找不到目标数据库。需要确认实机是否可读。",
                "No se encontró la base de datos. Hay que confirmar si se puede leer en el dispositivo.")
        }
        try data.write(to: local, options: .atomic)
        for suffix in ["-wal", "-shm"] {
            if let extra = try? MoreFiles.read(store: store, path: path + suffix),
               let extra {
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
                "The database could not be opened. Whether it can be read on device needs confirmation.",
                "无法打开数据库。需要确认实机是否可读。",
                "No se pudo abrir la base de datos. Hay que confirmar si se puede leer en el dispositivo.")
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
        [CL("監査", "Audit", "审计", "Auditoría"),
         CL("カスタマイズ", "Customization", "自定义", "Personalización"),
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
            case .ipaScan: WorkshopIPAScanView()
            case .secretAudit: WorkshopSecretAuditView()
            case .partialReset: WorkshopPartialResetView()
            case .appLanguage: WorkshopAppLanguageView()
            case .webData: WorkshopWebDataView()
            case .profileWorkshop: WorkshopProfileView()
            case .filesInbox: WorkshopFilesInboxView()
            case .alternateIcon: WorkshopAlternateIconView()
            case .lockFootnote: WorkshopLockFootnoteView()
            case .lockBehavior: WorkshopLockBehaviorView()
            case .homeExtras: WorkshopHomeExtrasView()
            case .messages: WorkshopMessagesView()
            case .photosAudit: WorkshopPhotosView()
            case .callsVoicemail: WorkshopCallsView()
            case .mediaStats: WorkshopMediaStatsView()
            case .accountsAudit: WorkshopAccountsView()
            case .interactionHistory: WorkshopInteractionsView()
            case .snapshots: WorkshopSnapshotsView()
            case .scanWorkshop: WorkshopScanView()
            case .imagePDF: WorkshopImagePDFView()
            case .sensors: WorkshopSensorsView()
            case .textWorkshop: WorkshopTextView()
            case .contactsCalendar: WorkshopContactsCalendarView()
            }
        }
        .navigationTitle(feature.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 1. IPA pre-scan

struct WorkshopIPAScanView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    @State private var importing = false

    var body: some View {
        List {
            Section {
                Button {
                    importing = true
                } label: {
                    Label(CL("IPAを選んで検査", "Choose an IPA to Inspect",
                             "选择 IPA 进行检查", "Elegir un IPA para inspeccionar"),
                          systemImage: "doc.badge.gearshape")
                }
                .disabled(runner.busy)
            } footer: {
                Text(CL("痕跡がないことは安全の証明にはなりません。App Store版IPAは暗号化されていて判定が弱くなります。",
                        "No traces found does not prove an IPA is safe. App Store IPAs are encrypted, which weakens the inspection.",
                        "没有痕迹并不证明 IPA 安全。App Store 版 IPA 已加密，检查会较弱。",
                        "Que no haya rastros no prueba que un IPA sea seguro. Los IPA de App Store están cifrados y la inspección es más débil."))
            }
            WorkshopResultSection(runner: runner, feature: .ipaScan)
        }
        .listStyle(.insetGrouped)
        .fileImporter(isPresented: $importing,
                      allowedContentTypes: [.data]) { result in
            guard case .success(let url) = result else { return }
            runner.run(store: store, feature: .ipaScan,
                       success: CL("検査しました。", "Inspection complete.",
                                   "检查完成。", "Inspección completa.")) { _ in
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                let data = try Data(contentsOf: url)
                let report = try Self.inspect(data: data, name: url.lastPathComponent)
                let export = try WorkshopFiles.writeExport(
                    name: "ipa-inspection.txt", text: report)
                return (report, export)
            }
        }
    }

    private static func plist(_ data: Data) -> [String: Any]? {
        (try? PropertyListSerialization.propertyList(
            from: data, options: [], format: nil)) as? [String: Any]
    }

    private static func inspect(data: Data, name: String) throws -> String {
        let temporary = FileManager.default.temporaryDirectory
            .appendingPathComponent("workshop-ipa-\(UUID().uuidString).ipa")
        try data.write(to: temporary, options: .atomic)
        defer { try? FileManager.default.removeItem(at: temporary) }
        let entries = try MoreZip.read(url: temporary)
        let digest = SHA256.hash(data: data)
            .map { String(format: "%02x", $0) }.joined()
        var lines = [
            CL("ファイル", "File", "文件", "Archivo") + ": \(name)",
            "SHA-256: \(digest)",
            CL("サイズ", "Size", "大小", "Tamaño") + ": "
                + ByteCountFormatter.string(
                    fromByteCount: Int64(data.count), countStyle: .file),
        ]
        let appInfo = entries.first {
            $0.name.hasPrefix("Payload/")
                && $0.name.hasSuffix(".app/Info.plist")
                && $0.name.components(separatedBy: "/").count == 3
        }
        if let appInfo, let info = plist(appInfo.data) {
            let keys = ["CFBundleDisplayName", "CFBundleName",
                        "CFBundleIdentifier", "CFBundleShortVersionString",
                        "CFBundleVersion", "MinimumOSVersion",
                        "DTPlatformVersion", "CFBundleExecutable"]
            for key in keys {
                if let value = info[key] {
                    lines.append("\(key): \(value)")
                }
            }
            if let icons = info["CFBundleIcons"] as? [String: Any],
               let primary = icons["CFBundlePrimaryIcon"] as? [String: Any],
               let files = primary["CFBundleIconFiles"] as? [String] {
                lines.append(CL("アイコン", "Icons", "图标", "Iconos")
                             + ": " + files.joined(separator: ", "))
            }
        } else {
            lines.append(CL("アプリのInfo.plistが見つかりませんでした。",
                            "The app Info.plist was not found.",
                            "找不到应用的 Info.plist。",
                            "No se encontró el Info.plist de la app."))
        }
        let extensions = entries.filter {
            $0.name.contains(".appex/Info.plist")
        }
        lines.append(CL("拡張", "Extensions", "扩展", "Extensiones")
                     + ": \(extensions.count)")
        for entry in extensions {
            if let info = plist(entry.data) {
                let identifier = info["CFBundleIdentifier"] as? String ?? entry.name
                let point = ((info["NSExtension"] as? [String: Any])?[
                    "NSExtensionPointIdentifier"] as? String) ?? ""
                lines.append("- \(identifier) \(point)")
            }
        }
        if let provision = entries.first(where: {
            $0.name.hasSuffix("embedded.mobileprovision")
        }) {
            if let profile = provisionPlist(provision.data) {
                for key in ["Name", "TeamName", "AppIDName",
                            "ExpirationDate", "CreationDate"] {
                    if let value = profile[key] {
                        lines.append("\(key): \(value)")
                    }
                }
                if let teams = profile["TeamIdentifier"] as? [String] {
                    lines.append("TeamIdentifier: "
                                 + teams.joined(separator: ", "))
                }
                if let entitlements = profile["Entitlements"]
                    as? [String: Any] {
                    lines.append(CL("エンタイトルメント", "Entitlements",
                                    "权益", "Derechos") + ":")
                    for key in entitlements.keys.sorted() {
                        lines.append("- \(key): \(entitlements[key] ?? "")")
                    }
                }
                if let expiry = profile["ExpirationDate"] as? Date {
                    let days = Calendar.current.dateComponents(
                        [.day], from: Date(), to: expiry).day ?? 0
                    lines.append(CL("期限まで", "Days until expiry",
                                    "距到期天数", "Días hasta caducar")
                                 + ": \(days)")
                }
            } else {
                lines.append(CL("プロビジョニングを読み取れませんでした。",
                                "The provisioning profile could not be read.",
                                "无法读取配置文件。",
                                "No se pudo leer el perfil de aprovisionamiento."))
            }
        } else {
            lines.append(CL("embedded.mobileprovisionがありません。",
                            "No embedded.mobileprovision is present.",
                            "没有 embedded.mobileprovision。",
                            "No hay embedded.mobileprovision."))
        }
        let markers = ["siriactionsd", "hotd0g", "worse_query",
                       "bad_query", "containermanagerd",
                       "MobileGestalt", "com.apple.private."]
        var found: [String] = []
        for entry in entries where entry.data.count <= 64_000_000 {
            let text = String(decoding: entry.data, as: UTF8.self)
            for marker in markers where text.contains(marker)
                && !found.contains(marker) {
                found.append(marker)
            }
        }
        let verdict: String
        if found.contains("siriactionsd") || found.contains("hotd0g") {
            verdict = CL("強い痕跡あり", "Strong traces found",
                         "有明显痕迹", "Rastros claros")
        } else if found.isEmpty {
            verdict = CL("痕跡なし", "No traces found",
                         "无痕迹", "Sin rastros")
        } else {
            verdict = CL("要確認", "Needs a closer look",
                         "需要确认", "Revisar con atención")
        }
        lines.append(CL("hotd0g利用の痕跡", "hotd0g traces",
                        "hotd0g 使用痕迹", "Rastros de hotd0g")
                     + ": " + verdict
                     + (found.isEmpty ? "" : " (" + found.joined(separator: ", ") + ")"))
        return lines.joined(separator: "\n")
    }

    private static func provisionPlist(_ data: Data) -> [String: Any]? {
        if let direct = plist(data) { return direct }
        guard let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8)) else {
            return nil
        }
        return plist(data[start.lowerBound..<end.upperBound])
    }
}

// MARK: - 2. Plaintext secret audit

struct WorkshopSecretAuditView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    @State private var selected: AppEntry?

    var body: some View {
        List {
            MoreAppPicker(selected: $selected)
            Section {
                Button {
                    guard let selected else { return }
                    runner.run(store: store, feature: .secretAudit,
                               success: CL("監査しました。", "Audit complete.",
                                           "审计完成。", "Auditoría completa.")) { store in
                        let report = try Self.audit(store: store, app: selected)
                        let export = try WorkshopFiles.writeExport(
                            name: "secret-audit.txt", text: report)
                        return (report, export)
                    }
                } label: {
                    Label(CL("読み取り専用で走査", "Scan Read-Only",
                             "只读扫描", "Escanear en solo lectura"),
                          systemImage: "key.viewfinder")
                }
                .disabled(selected == nil || runner.busy)
            } footer: {
                Text(CL("値そのものは表示しません。暗号化されたものは判定できず、誤検出もあります。",
                        "Values themselves are never shown. Encrypted values cannot be judged, and false positives occur.",
                        "不会显示值本身。加密内容无法判断，也会有误报。",
                        "Nunca se muestran los valores. Los cifrados no se pueden juzgar y hay falsos positivos."))
            }
            WorkshopResultSection(runner: runner, feature: .secretAudit)
        }
        .listStyle(.insetGrouped)
    }

    private static func audit(store: Store, app: AppEntry) throws -> String {
        let container = try WorkshopFiles.container(for: app)
        let files = try MoreFiles.scan(store: store, root: container,
                                       maxDepth: 7, limit: 8000)
        let patterns: [(String, String)] = [
            (CL("アクセストークンらしき値", "Possible access token",
                "疑似访问令牌", "Posible token de acceso"),
             "(?i)(access[_-]?token|refresh[_-]?token|id[_-]?token)[\"' ]*[:=][\"' ]*([A-Za-z0-9._~+/=-]{16,})"),
            (CL("APIキーらしき値", "Possible API key",
                "疑似 API 密钥", "Posible clave de API"),
             "(?i)(api[_-]?key|client[_-]?secret|secret[_-]?key)[\"' ]*[:=][\"' ]*([A-Za-z0-9._~+/=-]{12,})"),
            (CL("セッションCookieらしき値", "Possible session cookie",
                "疑似会话 Cookie", "Posible cookie de sesión"),
             "(?i)(sessionid|session[_-]?cookie|auth[_-]?cookie)[\"' ]*[:=][\"' ]*([A-Za-z0-9._~+/=-]{12,})"),
            ("JWT", "eyJ[A-Za-z0-9_-]{10,}\\.[A-Za-z0-9_-]{10,}\\.[A-Za-z0-9_-]{6,}"),
            (CL("Bearerトークン", "Bearer token",
                "Bearer 令牌", "Token Bearer"),
             "(?i)bearer[ ]+([A-Za-z0-9._~+/=-]{16,})"),
        ]
        var lines = [app.name + " (" + app.identifier + ")"]
        var total = 0
        for file in files where file.size > 0 && file.size <= 2_000_000 {
            let lower = file.path.lowercased()
            guard lower.hasSuffix(".plist") || lower.hasSuffix(".json")
                    || lower.hasSuffix(".txt") || lower.hasSuffix(".db")
                    || lower.hasSuffix(".sqlite") || lower.hasSuffix(".cookies")
                    || !lower.contains(".") else { continue }
            guard let data = try? MoreFiles.read(store: store, path: file.path),
                  let data else { continue }
            let text = String(decoding: data, as: UTF8.self)
            for (label, pattern) in patterns {
                guard let regex = try? NSRegularExpression(pattern: pattern)
                else { continue }
                let range = NSRange(text.startIndex..., in: text)
                let matches = regex.matches(in: text, range: range)
                guard !matches.isEmpty else { continue }
                total += matches.count
                let relative = file.path.replacingOccurrences(
                    of: container + "/", with: "")
                lines.append("- \(label): \(matches.count) · \(relative)")
            }
        }
        if total == 0 {
            lines.append(CL("平文らしき値は見つかりませんでした。",
                            "No plaintext-looking values were found.",
                            "未发现疑似明文的值。",
                            "No se encontraron valores en texto plano."))
        } else {
            lines.append(CL("合計", "Total", "合计", "Total") + ": \(total)")
        }
        return lines.joined(separator: "\n")
    }
}

// MARK: - 3. Partial reset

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
                Button(role: .destructive) {
                    confirming = true
                } label: {
                    Label(CL("選んだ範囲だけ初期化", "Reset Only the Chosen Scope",
                             "仅重置所选范围", "Restablecer solo el alcance elegido"),
                          systemImage: "arrow.counterclockwise")
                }
                .disabled(locked || selected == nil || runner.busy)
            } footer: {
                Text(CL("Keychainは触れないため、ログインが残る場合もあれば、設定側にトークンがあればログアウトする場合もあります。変更前に退避し、この画面から戻せます。",
                        "Keychain cannot be touched, so sign-in may remain, or may be lost if a token lived in settings. A copy is kept first and can be restored from this screen.",
                        "无法触及 Keychain，因此登录可能保留；若令牌在设置中，也可能退出登录。会先保留副本，可在此画面恢复。",
                        "No se puede tocar Keychain: la sesión puede permanecer o perderse si el token estaba en ajustes. Se guarda una copia y se puede restaurar aquí."))
            }
            WorkshopRestoreSection(runner: runner, feature: .partialReset)
        }
        .listStyle(.insetGrouped)
        .alert(CL("初期化しますか？", "Reset this scope?",
                  "要重置吗？", "¿Restablecer este alcance?"),
               isPresented: $confirming) {
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
            Button(CL("初期化", "Reset", "重置", "Restablecer"),
                   role: .destructive) { reset() }
        } message: {
            Text(CL("対象のアプリは閉じてから実行してください。",
                    "Close the target app before running this.",
                    "执行前请关闭目标应用。",
                    "Cierra la app de destino antes de ejecutarlo."))
        }
    }

    private func reset() {
        guard let selected else { return }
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
                let parent = (file.path as NSString).deletingLastPathComponent
                try store.withAccessPath(parent) {
                    if FileManager.default.fileExists(atPath: file.path) {
                        try FileManager.default.removeItem(atPath: file.path)
                        removed += 1
                    }
                }
            }
            return (CL("削除したファイル", "Files removed",
                       "已删除文件", "Archivos eliminados")
                    + ": \(removed)", nil)
        }
    }
}

// MARK: - 4. Per-app language and region

struct WorkshopAppLanguageView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    @State private var selected: AppEntry?
    @State private var language = "en"
    @State private var region = "US"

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
                Button {
                    apply()
                } label: {
                    Label(CL("このアプリだけ変更", "Change Only This App",
                             "仅更改此应用", "Cambiar solo esta app"),
                          systemImage: "character.bubble")
                }
                .disabled(locked || selected == nil || runner.busy)
            } footer: {
                Text(CL("アプリ内にその言語が入っていなければ変わりません。システムの言語はそのままです。",
                        "If the app does not contain that language, nothing changes. The system language stays as it is.",
                        "如果应用内没有该语言，则不会改变。系统语言保持不变。",
                        "Si la app no contiene ese idioma, no cambia nada. El idioma del sistema no se toca."))
            }
            WorkshopRestoreSection(runner: runner, feature: .appLanguage)
        }
        .listStyle(.insetGrouped)
    }

    private func apply() {
        guard let selected else { return }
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
            return (nil, nil)
        }
    }
}

// MARK: - 5. In-app web data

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
                Button {
                    audit()
                } label: {
                    Label(CL("サイトを集計", "Collect Sites",
                             "汇总站点", "Recopilar sitios"),
                          systemImage: "globe")
                }
                .disabled(selected == nil || runner.busy)
                if !domains.isEmpty {
                    Picker(CL("サイト", "Site", "站点", "Sitio"),
                           selection: $domain) {
                        ForEach(domains, id: \.self) { Text($0).tag($0) }
                    }
                    Button(role: .destructive) {
                        confirmingDelete = true
                    } label: {
                        Label(CL("このサイトを含むファイルを削除",
                                 "Remove Files Containing This Site",
                                 "删除包含此站点的文件",
                                 "Borrar archivos con este sitio"),
                              systemImage: "trash")
                    }
                    .disabled(locked || domain.isEmpty || runner.busy)
                }
            } footer: {
                Text(CL("Cookieの値は表示しません。削除はサイト単位ではなくファイル単位です。そのサイト名を含むファイルごと消えるため、同じファイルにある他のサイトのデータも一緒に消えます。保存場所はiOSの版で変わることがあるため、実機確認が必要です。削除前に自動でバックアップを作成します。",
                        "Cookie values are never shown. Removal works per file, not per site: whole files containing the site name are removed, so other sites' data in the same file goes with them. Storage locations can change between iOS versions, so on-device confirmation is needed. A backup is created before removal.",
                        "不会显示 Cookie 值。删除按文件进行，而非按站点：包含该站点名的整个文件都会被删除，同一文件中其他站点的数据也会一并消失。存储位置可能随 iOS 版本变化，需要实机确认。删除前会自动创建备份。",
                        "Nunca se muestran los valores de las cookies. El borrado es por archivo, no por sitio: se borran archivos enteros que contienen el nombre, así que los datos de otros sitios en el mismo archivo también desaparecen. Las ubicaciones pueden cambiar entre versiones de iOS; hace falta confirmarlo en el dispositivo. Se crea una copia antes de borrar."))
            }
            WorkshopRestoreSection(runner: runner, feature: .webData)
        }
        .listStyle(.insetGrouped)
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
                        store: store, path: file.path), let data else {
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
        guard let selected, !domain.isEmpty else { return }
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
                        store: store, path: file.path), let data else {
                    continue
                }
                if String(decoding: data, as: UTF8.self)
                    .lowercased().contains(domain) {
                    targets.append(file.path)
                }
            }
            guard !targets.isEmpty else {
                return (CL("対象のファイルが見つかりませんでした。",
                           "No matching files were found.",
                           "找不到匹配的文件。",
                           "No se encontraron archivos coincidentes."), nil)
            }
            _ = try MoreFiles.backup(
                store: store, feature: "workshop-webData", paths: targets)
            for path in targets {
                let parent = (path as NSString).deletingLastPathComponent
                try store.withAccessPath(parent) {
                    if FileManager.default.fileExists(atPath: path) {
                        try FileManager.default.removeItem(atPath: path)
                    }
                }
            }
            await MainActor.run {
                domains = []
                domain = ""
            }
            return (CL("削除したファイル", "Files removed",
                       "已删除文件", "Archivos eliminados")
                    + ": \(targets.count)", nil)
        }
    }
}

// MARK: - 6. Configuration profile workshop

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
                Button {
                    create()
                } label: {
                    Label(CL("構成プロファイルを作成",
                             "Create Configuration Profile",
                             "创建配置描述文件", "Crear perfil de configuración"),
                          systemImage: "doc.badge.plus")
                }
                .disabled(value1.isEmpty || runner.busy)
            } footer: {
                Text(CL("未署名の警告と、設定アプリでのパスコード入力は避けられません。作成したファイルは「ファイル」アプリで見える書き出し先に残ります。Wi-Fiパスワードはそのファイルに平文で含まれます。インストール後はファイルを削除してください。ロック画面メッセージは監督対象端末でのみ表示される場合があります。",
                        "The unsigned warning and passcode entry in Settings cannot be avoided. The created file remains in the export location visible in the Files app. A Wi-Fi password is included in that file in plain text. Delete the file after installing. The lock screen message may only appear on supervised devices.",
                        "无法避免未签名警告和在设置中输入密码。创建的文件会保留在“文件”应用可见的导出位置。Wi-Fi 密码以明文包含在该文件中。安装后请删除该文件。锁定屏幕信息可能仅在受监督设备上显示。",
                        "No se puede evitar el aviso sin firmar ni el código en Ajustes. El archivo creado queda en la ubicación de exportación visible en la app Archivos. La contraseña de Wi-Fi va en ese archivo en texto plano. Borra el archivo después de instalar. El mensaje de bloqueo puede aparecer solo en dispositivos supervisados."))
            }
            WorkshopResultSection(runner: runner, feature: .profileWorkshop)
        }
        .listStyle(.insetGrouped)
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
                payload["EncryptionType"] = v3.isEmpty ? "WPA2" : v3
                payload["AutoJoin"] = true
                if !v2.isEmpty { payload["Password"] = v2 }
            case "doh":
                payload["PayloadType"] = "com.apple.dnsSettings.managed"
                payload["DNSSettings"] = [
                    "DNSProtocol": "HTTPS",
                    "ServerURL": v1,
                    "ServerName": v2,
                ]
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

// MARK: - 8. Files inbox (no share extension)

struct WorkshopFilesInboxView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    @State private var importing = false
    @State private var files: [URL] = []

    private var documents: URL {
        FileManager.default.urls(for: .documentDirectory,
                                 in: .userDomainMask)[0]
    }
    private var inbox: URL {
        let directory = documents.appendingPathComponent(
            "Inbox", isDirectory: true)
        try? FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true)
        return directory
    }

    var body: some View {
        List {
            Section {
                Button {
                    importing = true
                } label: {
                    Label(CL("ファイルを受け取る", "Receive a File",
                             "接收文件", "Recibir un archivo"),
                          systemImage: "tray.and.arrow.down")
                }
                ForEach(files, id: \.path) { url in
                    HStack(spacing: DS.rowSpacing) {
                        RowLabel(title: url.lastPathComponent,
                                 symbol: "doc.fill", color: .gray)
                        ShareLink(item: url) {
                            Image(systemName: "square.and.arrow.up")
                        }
                        .accessibilityLabel(
                            CL("共有", "Share", "共享", "Compartir"))
                    }
                    .swipeActions {
                        Button(role: .destructive) {
                            try? FileManager.default.removeItem(at: url)
                            refresh()
                        } label: {
                            Label(CL("削除", "Delete", "删除", "Eliminar"),
                                  systemImage: "trash")
                        }
                    }
                }
            } header: {
                Text(CL("受信箱", "Inbox", "收件箱", "Bandeja de entrada"))
            } footer: {
                Text(CL("共有拡張はApp IDが増えるため入れていません。代わりに、この画面でファイルを受け取り、書類は「ファイル」アプリから見えるように公開しています。",
                        "No share extension is included because it would consume another App ID. Instead, files are received here and documents are exposed to the Files app.",
                        "未加入共享扩展，因为会多占用一个 App ID。改为在此画面接收文件，并将文稿公开给“文件”应用。",
                        "No se incluye extensión de compartir porque consumiría otro App ID. En su lugar, los archivos se reciben aquí y los documentos se exponen a Archivos."))
            }
            WorkshopResultSection(runner: runner, feature: .filesInbox)
        }
        .listStyle(.insetGrouped)
        .onAppear(perform: refresh)
        .fileImporter(isPresented: $importing,
                      allowedContentTypes: [.data],
                      allowsMultipleSelection: true) { result in
            guard case .success(let urls) = result else { return }
            runner.run(store: store, feature: .filesInbox,
                       success: CL("受け取りました。", "Received.",
                                   "已接收。", "Recibido.")) { _ in
                var count = 0
                for url in urls {
                    let accessed = url.startAccessingSecurityScopedResource()
                    defer {
                        if accessed { url.stopAccessingSecurityScopedResource() }
                    }
                    let destination = inbox.appendingPathComponent(
                        url.lastPathComponent)
                    if FileManager.default.fileExists(atPath: destination.path) {
                        try FileManager.default.removeItem(at: destination)
                    }
                    try FileManager.default.copyItem(at: url, to: destination)
                    count += 1
                }
                await MainActor.run { refresh() }
                return (CL("受け取ったファイル", "Files received",
                           "已接收文件", "Archivos recibidos")
                        + ": \(count)", nil)
            }
        }
    }

    private func refresh() {
        let inboxFiles = (try? FileManager.default.contentsOfDirectory(
            at: inbox, includingPropertiesForKeys: nil)) ?? []
        let exportFiles = (try? FileManager.default.contentsOfDirectory(
            at: WorkshopFiles.exportsDirectory,
            includingPropertiesForKeys: nil)) ?? []
        files = (inboxFiles + exportFiles)
            .filter { !$0.hasDirectoryPath }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }
}

// MARK: - 9. Alternate icon (light and dark only, no tinted)

struct WorkshopAlternateIconView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    @State private var current = UIApplication.shared.alternateIconName ?? ""

    private let choices: [(String, String)] = [
        ("", "standard"),
        ("AppIcon-Blue", "blue"),
        ("AppIcon-Pink", "pink"),
    ]

    private func title(_ key: String) -> String {
        switch key {
        case "blue":
            return CL("青", "Blue", "蓝色", "Azul")
        case "pink":
            return CL("桃色", "Pink", "粉色", "Rosa")
        default:
            return CL("標準", "Standard", "标准", "Estándar")
        }
    }

    var body: some View {
        List {
            Section {
                ForEach(choices, id: \.0) { choice in
                    Button {
                        setIcon(choice.0)
                    } label: {
                        HStack(spacing: DS.rowSpacing) {
                            RowLabel(title: title(choice.1),
                                     symbol: "app.fill", color: .blue)
                            Spacer()
                            if current == choice.0 {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(runner.busy)
                }
            } footer: {
                Text(CL("ライトとダークのみで、色合い用のアイコンはありません。切り替えると確認の案内が表示される場合があります。",
                        "Light and dark only; there is no tinted icon. A confirmation notice may appear when switching.",
                        "仅浅色与深色，没有色调图标。切换时可能出现确认提示。",
                        "Solo claro y oscuro; no hay icono tintado. Al cambiar puede aparecer un aviso de confirmación."))
            }
            WorkshopResultSection(runner: runner, feature: .alternateIcon)
        }
        .listStyle(.insetGrouped)
    }

    private func setIcon(_ name: String) {
        runner.run(store: store, feature: .alternateIcon,
                   success: CL("アイコンを変更しました。",
                               "Icon changed.",
                               "图标已更改。", "Icono cambiado.")) { _ in
            try await UIApplication.shared.setAlternateIconName(
                name.isEmpty ? nil : name)
            await MainActor.run {
                current = UIApplication.shared.alternateIconName ?? ""
            }
            return (nil, nil)
        }
    }
}

// MARK: - Plist toggle screens (10, 11, 12)

struct WorkshopPlistItem: Identifiable {
    let path: String
    let key: String
    let title: String
    let detail: String
    var id: String { path + "|" + key }
}

struct WorkshopPlistToggleView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    let feature: WorkshopFeature
    let items: [WorkshopPlistItem]
    @State private var values: [String: Bool] = [:]
    @State private var loaded = false

    private var locked: Bool { !store.dangerousEditingEnabled }

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            Section {
                ForEach(items) { item in
                    HStack(spacing: DS.rowSpacing) {
                        RowLabel(title: item.title, detail: item.detail,
                                 symbol: feature.symbol, color: feature.color)
                        InfoButton(title: item.title,
                                   message: item.detail + "\n\n" + item.key,
                                   caution: true)
                        Toggle(item.title, isOn: Binding(
                            get: { values[item.id] ?? false },
                            set: { set(item, $0) }))
                            .labelsHidden()
                            .disabled(locked || runner.busy || !loaded)
                    }
                }
            } footer: {
                Text(CL("反映にはリスプリングや再起動が必要な場合があります。効かない項目はオフに戻してください。",
                        "A respring or restart may be needed. Turn items that do not take effect back off.",
                        "可能需要注销或重启才能生效。无效的项目请关回去。",
                        "Puede hacer falta un respring o reinicio. Apaga los elementos que no surtan efecto."))
            }
            WorkshopRestoreSection(runner: runner, feature: feature)
        }
        .listStyle(.insetGrouped)
        .onAppear(perform: load)
    }

    private func load() {
        guard !loaded else { return }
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
                values = found
                loaded = true
            }
        }
    }

    private func set(_ item: WorkshopPlistItem, _ on: Bool) {
        values[item.id] = on
        runner.run(store: store, feature: feature,
                   success: CL("変更しました。リスプリングしてください。",
                               "Changed. Please respring.",
                               "已更改。请注销。", "Cambiado. Haz un respring.")) { store in
            try MoreFiles.editPlist(
                store: store, feature: "workshop-\(feature.rawValue)",
                path: item.path) { dict in
                if on {
                    dict[item.key] = true
                } else {
                    dict.removeValue(forKey: item.key)
                }
                return true
            }
            return (nil, nil)
        }
    }
}

private let workshopSpringBoardPath =
    "/private/var/mobile/Library/Preferences/com.apple.springboard.plist"
private let workshopGlobalPath =
    "/private/var/mobile/Library/Preferences/.GlobalPreferences.plist"

// MARK: - 10. Lock screen footnote

struct WorkshopLockFootnoteView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    @State private var footnote = ""
    @State private var assetTag = ""

    private var locked: Bool { !store.dangerousEditingEnabled }

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            Section {
                TextField(CL("フットノート文字", "Footnote Text",
                             "脚注文字", "Texto al pie"), text: $footnote)
                TextField(CL("資産タグ（任意）", "Asset Tag (optional)",
                             "资产标签（可选）", "Etiqueta de activo (opcional)"),
                          text: $assetTag)
                Button {
                    apply()
                } label: {
                    Label(CL("ロック画面に表示", "Show on the Lock Screen",
                             "显示在锁定屏幕", "Mostrar en la pantalla bloqueada"),
                          systemImage: "lock.rectangle")
                }
                .disabled(locked || runner.busy)
            } footer: {
                Text(CL("紛失時の連絡先や名前などを入れられます。監督対象テキストや充電中表示などの小物は下の項目で切り替えます。",
                        "A contact for a lost device or a name can go here. Supervision text, charging display and similar items are switched below.",
                        "可填写遗失时的联系方式或姓名。监督文本、充电显示等小项在下方切换。",
                        "Aquí puede ir un contacto por pérdida o un nombre. El texto de supervisión, la carga y similares se cambian abajo."))
            }
            Section {
                NavigationLink {
                    WorkshopPlistToggleView(
                        feature: .lockFootnote,
                        items: [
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
                        ])
                } label: {
                    RowLabel(title: CL("ロック画面の表示小物",
                                       "Lock Screen Display Items",
                                       "锁定屏幕显示小项",
                                       "Elementos de la pantalla bloqueada"),
                             detail: CL("監督対象、充電中、認証ライン",
                                        "Supervision, charging, authentication line",
                                        "监督、充电、认证线",
                                        "Supervisión, carga y línea"),
                             symbol: "lock.rectangle.fill", color: .purple)
                }
            }
            WorkshopRestoreSection(runner: runner, feature: .lockFootnote)
        }
        .listStyle(.insetGrouped)
        .onAppear(perform: load)
    }

    private func load() {
        let store = self.store
        Task.detached(priority: .userInitiated) {
            let dict = (try? MoreFiles.readPlist(
                store: store, path: workshopSpringBoardPath)) ?? [:]
            let footnote = dict["LockScreenFootnote"] as? String ?? ""
            let asset = dict["AssetTagInformation"] as? String ?? ""
            await MainActor.run {
                self.footnote = footnote
                self.assetTag = asset
            }
        }
    }

    private func apply() {
        let footnote = self.footnote
        let assetTag = self.assetTag
        runner.run(store: store, feature: .lockFootnote,
                   success: CL("変更しました。リスプリングしてください。",
                               "Changed. Please respring.",
                               "已更改。请注销。", "Cambiado. Haz un respring.")) { store in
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
                return true
            }
            return (nil, nil)
        }
    }
}

// MARK: - 11. Lock screen behavior

struct WorkshopLockBehaviorView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    @State private var seconds = ""

    private var locked: Bool { !store.dangerousEditingEnabled }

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
                        .onChange(of: seconds) { _, newValue in
                            seconds = String(newValue.filter(\.isNumber).prefix(6))
                        }
                }
                Button {
                    applySeconds()
                } label: {
                    Label(CL("秒数を変更", "Change the Seconds",
                             "更改秒数", "Cambiar los segundos"),
                          systemImage: "timer")
                }
                .disabled(locked || runner.busy)
            } footer: {
                Text(CL("現在の値を読み込んで表示します。空欄のまま適用すると設定を消して元に戻ります。長くすると電池を使います。",
                        "The current value is loaded and shown. Applying an empty field removes the setting and restores the default. Longer times use more battery.",
                        "会读取并显示当前值。留空应用可删除设置并恢复默认。时间越长越耗电。",
                        "Se carga y se muestra el valor actual. Aplicar el campo vacío elimina el ajuste y restaura el valor por defecto. Tiempos largos gastan más batería."))
            }
            Section {
                NavigationLink {
                    WorkshopPlistToggleView(
                        feature: .lockBehavior,
                        items: [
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
                        ])
                } label: {
                    RowLabel(title: CL("ロック画面の挙動",
                                       "Lock Screen Behavior Items",
                                       "锁定屏幕行为项目",
                                       "Elementos de comportamiento"),
                             detail: CL("リスプリング後、充電中、低バッテリー",
                                        "After respring, charging, low battery",
                                        "注销后、充电、低电量",
                                        "Tras respring, carga y batería baja"),
                             symbol: "lock.rotation", color: .orange)
                }
            }
            WorkshopRestoreSection(runner: runner, feature: .lockBehavior)
        }
        .listStyle(.insetGrouped)
        .onAppear(perform: loadSeconds)
    }

    private func loadSeconds() {
        let store = self.store
        Task.detached(priority: .userInitiated) {
            let dict = (try? MoreFiles.readPlist(
                store: store, path: workshopSpringBoardPath)) ?? [:]
            let current = (dict["SBMinimumLockscreenIdleTime"]
                           as? NSNumber)?.intValue
            await MainActor.run {
                seconds = current.map(String.init) ?? ""
            }
        }
    }

    private func applySeconds() {
        let value = Int(seconds)
        runner.run(store: store, feature: .lockBehavior,
                   success: CL("変更しました。リスプリングしてください。",
                               "Changed. Please respring.",
                               "已更改。请注销。", "Cambiado. Haz un respring.")) { store in
            try MoreFiles.editPlist(
                store: store, feature: "workshop-lockBehavior",
                path: workshopSpringBoardPath) { dict in
                if let value, value > 0 {
                    dict["SBMinimumLockscreenIdleTime"] = value
                } else {
                    dict.removeValue(forKey: "SBMinimumLockscreenIdleTime")
                }
                return true
            }
            return (nil, nil)
        }
    }
}

// MARK: - 12. Home screen and notification extras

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

// MARK: - 13. Messages archive and export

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
                Button {
                    export()
                } label: {
                    Label(CL("HTMLとCSVで書き出し",
                             "Export as HTML and CSV",
                             "导出为 HTML 与 CSV",
                             "Exportar en HTML y CSV"),
                          systemImage: "message")
                }
                .disabled(runner.busy)
            } footer: {
                Text(CL("読み取り専用です。データベースのコピーを開くため、元のメッセージは変更しません。実機で読めるか確認が必要です。最近削除した項目の一覧も、表がある場合だけ含めます。",
                        "Read-only. A copy of the database is opened, so the original messages are never changed. Whether it can be read on device needs confirmation. Recently Deleted is included only when its table exists.",
                        "只读。打开的是数据库副本，不会更改原信息。需要确认实机是否可读。最近删除项目仅在表存在时包含。",
                        "Solo lectura. Se abre una copia, así que los mensajes originales no cambian. Hay que confirmar si se puede leer en el dispositivo. Eliminados recientes solo si existe su tabla."))
            }
            WorkshopResultSection(runner: runner, feature: .messages)
        }
        .listStyle(.insetGrouped)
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

// MARK: - 14. Photo library originals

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
                Button {
                    audit()
                } label: {
                    Label(CL("原本を監査して書き出し",
                             "Audit and Export Originals",
                             "审计并导出原图",
                             "Auditar y exportar originales"),
                          systemImage: "photo.stack")
                }
                .disabled(runner.busy)
            } footer: {
                Text(CL("読み取り中心です。ライブラリは書き換えません。撮影日時と追加日時の両方、保存元、編集前と編集後、位置情報付きの件数を確認します。最近削除した項目は公式の方法では読めない場合があります。",
                        "Mostly read-only; the library is never rewritten. Capture and added dates, sources, before-and-after edits and location counts are checked. Recently Deleted may not be readable through public APIs.",
                        "以只读为主，不改写图库。会确认拍摄与添加日期、来源、编辑前后和带位置信息的件数。最近删除可能无法通过公开方法读取。",
                        "Principalmente lectura; la fototeca no se reescribe. Se revisan fechas, orígenes, ediciones y ubicaciones. Eliminados recientes puede no leerse con API públicas."))
            }
            WorkshopResultSection(runner: runner, feature: .photosAudit)
        }
        .listStyle(.insetGrouped)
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

// MARK: - 15. Voicemail and call history

struct WorkshopCallsView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()

    var body: some View {
        List {
            Section {
                Button {
                    export()
                } label: {
                    Label(CL("留守番電話と通話履歴を書き出し",
                             "Export Voicemail and Call History",
                             "导出语音信箱与通话记录",
                             "Exportar buzón de voz y llamadas"),
                          systemImage: "phone.badge.waveform")
                }
                .disabled(runner.busy)
            } footer: {
                Text(CL("読み取り専用です。キャリアにより留守番電話ファイルが端末に残らない場合があります。実機で読めるか確認が必要です。",
                        "Read-only. Depending on the carrier, voicemail files may not remain on the device. Whether they can be read needs on-device confirmation.",
                        "只读。视运营商而定，语音信箱文件可能不留在设备上。需要实机确认是否可读。",
                        "Solo lectura. Según el operador, el buzón de voz puede no quedar en el dispositivo. Hay que confirmar si se puede leer."))
            }
            WorkshopResultSection(runner: runner, feature: .callsVoicemail)
        }
        .listStyle(.insetGrouped)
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
                        store: store, path: file.path), let data {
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

// MARK: - 16. Podcast and music statistics

struct WorkshopMediaStatsView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()

    var body: some View {
        List {
            Section {
                Button {
                    export()
                } label: {
                    Label(CL("統計と書き出し", "Statistics and Export",
                             "统计与导出", "Estadísticas y exportación"),
                          systemImage: "music.note.list")
                }
                .disabled(runner.busy)
            } footer: {
                Text(CL("統計と書き出しまでです。音声ファイルを置くだけで標準ミュージックAppへ取り込むことはできません。",
                        "Statistics and export only. Placing audio files alone cannot import them into the Music app.",
                        "仅统计与导出。仅放置音频文件无法导入到音乐应用。",
                        "Solo estadísticas y exportación. Colocar archivos de audio no los importa a Música."))
            }
            WorkshopResultSection(runner: runner, feature: .mediaStats)
        }
        .listStyle(.insetGrouped)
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
                        store: store, path: file.path), let data else {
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

// MARK: - 17. Accounts and profiles inventory

struct WorkshopAccountsView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()

    var body: some View {
        List {
            Section {
                Button {
                    audit()
                } label: {
                    Label(CL("棚卸しする", "Take Inventory",
                             "清点", "Hacer inventario"),
                          systemImage: "person.crop.circle.badge.checkmark")
                }
                .disabled(runner.busy)
            } footer: {
                Text(CL("アカウント名はマスク表示します。パスワードやトークンはKeychain側で読めません。覚えのない構成プロファイル、VPN、ルート証明書、MDM登録があれば警告します。",
                        "Account names are masked. Passwords and tokens live in Keychain and cannot be read. Unknown profiles, VPNs, root certificates and MDM enrollment are flagged.",
                        "账户名会掩码显示。密码与令牌在 Keychain 中，无法读取。陌生的描述文件、VPN、根证书与 MDM 注册会警告。",
                        "Los nombres de cuenta se enmascaran. Contraseñas y tokens están en Keychain y no se pueden leer. Se avisa de perfiles, VPN, certificados raíz y MDM desconocidos."))
            }
            WorkshopResultSection(runner: runner, feature: .accountsAudit)
        }
        .listStyle(.insetGrouped)
    }

    private func audit() {
        runner.run(store: store, feature: .accountsAudit,
                   success: CL("棚卸ししました。", "Inventory complete.",
                               "清点完成。", "Inventario completo.")) { store in
            var lines: [String] = []
            var warnings: [String] = []
            let roots = [
                "/private/var/mobile/Library/Preferences",
                "/private/var/mobile/Library/UserConfigurationProfiles",
                "/private/var/preferences",
            ]
            var seen = Set<String>()
            for root in roots {
                guard let files = try? MoreFiles.scan(
                    store: store, root: root, maxDepth: 4, limit: 4000)
                else { continue }
                for file in files {
                    let name = (file.path as NSString).lastPathComponent
                    let lower = name.lowercased()
                    let interesting = lower.contains("account")
                        || lower.contains("profile")
                        || lower.contains("vpn")
                        || lower.contains("mdm")
                        || lower.contains("certificate")
                        || lower.contains("managedconfiguration")
                        || lower.contains("configurationprofiles")
                    guard interesting, !seen.contains(file.path) else {
                        continue
                    }
                    seen.insert(file.path)
                    lines.append("- " + name)
                    if lower.contains("vpn") {
                        warnings.append(CL("VPN設定", "VPN settings",
                                           "VPN 设置", "Ajustes de VPN")
                                        + ": " + name)
                    }
                    if lower.contains("mdm")
                        || lower.contains("managedconfiguration") {
                        warnings.append(CL("MDM登録の可能性",
                                           "Possible MDM enrollment",
                                           "可能有 MDM 注册",
                                           "Posible registro MDM")
                                        + ": " + name)
                    }
                    if lower.contains("certificate")
                        || lower.contains("trust") {
                        warnings.append(CL("証明書", "Certificate",
                                           "证书", "Certificado")
                                        + ": " + name)
                    }
                    if file.path.lowercased().hasSuffix(".plist"),
                       let dict = try? MoreFiles.readPlist(
                        store: store, path: file.path) {
                        for key in dict.keys.sorted() {
                            let lowerKey = key.lowercased()
                            if lowerKey.contains("username")
                                || lowerKey.contains("account")
                                || lowerKey.contains("email")
                                || lowerKey.contains("displayname") {
                                if let value = dict[key] as? String {
                                    lines.append("  \(key): "
                                                 + WorkshopFiles.masked(value))
                                }
                            }
                        }
                    }
                }
            }
            if lines.isEmpty {
                lines.append(CL("対象は見つかりませんでした。実機で読めるか確認が必要です。",
                                "Nothing was found. Whether it can be read on device needs confirmation.",
                                "未找到目标。需要确认实机是否可读。",
                                "No se encontró nada. Hay que confirmar si se puede leer en el dispositivo."))
            }
            if !warnings.isEmpty {
                lines.append("")
                lines.append(CL("警告", "Warnings", "警告", "Avisos") + ":")
                lines += warnings.map { "- " + $0 }
            }
            let report = lines.joined(separator: "\n")
            let url = try WorkshopFiles.writeExport(
                name: "accounts-inventory.txt", text: report)
            return (report, url)
        }
    }
}

// MARK: - 18. Interaction history (no bodies)

struct WorkshopInteractionsView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()

    var body: some View {
        List {
            Section {
                Button {
                    export()
                } label: {
                    Label(CL("やり取り履歴を書き出し",
                             "Export Interaction History",
                             "导出往来记录",
                             "Exportar historial de interacciones"),
                          systemImage: "person.2.wave.2")
                }
                .disabled(runner.busy)
            } footer: {
                Text(CL("本文は含めません。誰と、いつ、どのアプリで、送信か受信かだけを一覧化します。",
                        "No message bodies are included: only who, when, which app, and sent or received.",
                        "不包含正文：仅谁、何时、哪个应用、发送还是接收。",
                        "Sin textos: solo quién, cuándo, qué app y enviado o recibido."))
            }
            WorkshopResultSection(runner: runner, feature: .interactionHistory)
        }
        .listStyle(.insetGrouped)
    }

    private func export() {
        runner.run(store: store, feature: .interactionHistory,
                   success: CL("書き出しました。", "Export complete.",
                               "导出完成。", "Exportación completa.")) { store in
            var csv = ["date,person,app,direction"]
            var lines: [String] = []
            do {
                let db = try WorkshopSQLite.openCopy(
                    store: store,
                    path: "/private/var/mobile/Library/SMS/sms.db")
                defer { sqlite3_close(db) }
                let rows = WorkshopSQLite.query(db, """
                SELECT m.date, COALESCE(h.id, ''), \
                COALESCE(m.service, 'Messages'), m.is_from_me \
                FROM message m LEFT JOIN handle h ON h.ROWID = m.handle_id \
                ORDER BY m.date DESC LIMIT 5000
                """)
                for row in rows where row.count >= 4 {
                    let date = WorkshopFiles.cocoaDate(Double(row[0]) ?? 0)
                    csv.append([
                        ISO8601DateFormatter().string(from: date),
                        WorkshopFiles.masked(row[1]),
                        row[2],
                        row[3] == "1" ? "sent" : "received",
                    ].map(WorkshopFiles.csvEscape).joined(separator: ","))
                }
                lines.append(CL("メッセージ", "Messages", "信息", "Mensajes")
                             + ": \(rows.count)")
            } catch {
                lines.append(CL("メッセージ履歴は読めませんでした。",
                                "Message history could not be read.",
                                "无法读取信息记录。",
                                "No se pudo leer el historial de mensajes."))
            }
            do {
                let db = try WorkshopSQLite.openCopy(
                    store: store,
                    path: "/private/var/mobile/Library/CallHistoryDB/CallHistory.storedata")
                defer { sqlite3_close(db) }
                let tables = WorkshopSQLite.tables(db)
                let table = tables.first {
                    $0.lowercased().contains("callrecord")
                } ?? ""
                if !table.isEmpty {
                    let columns = WorkshopSQLite.columns(db, table: table)
                    func pick(_ names: [String]) -> String {
                        for name in names where columns.contains(name) {
                            return "\"\(name)\""
                        }
                        return "''"
                    }
                    let rows = WorkshopSQLite.query(db, """
                    SELECT \(pick(["ZDATE", "date"])), \
                    \(pick(["ZADDRESS", "address"])), \
                    \(pick(["ZORIGINATED", "originated"])) \
                    FROM "\(table)" LIMIT 5000
                    """)
                    for row in rows where row.count >= 3 {
                        let date = WorkshopFiles.cocoaDate(
                            Double(row[0]) ?? 0)
                        csv.append([
                            ISO8601DateFormatter().string(from: date),
                            WorkshopFiles.masked(row[1]),
                            "Phone",
                            row[2] == "1" ? "sent" : "received",
                        ].map(WorkshopFiles.csvEscape).joined(separator: ","))
                    }
                    lines.append(CL("通話", "Calls", "通话", "Llamadas")
                                 + ": \(rows.count)")
                }
            } catch {
                lines.append(CL("通話履歴は読めませんでした。",
                                "Call history could not be read.",
                                "无法读取通话记录。",
                                "No se pudo leer el historial de llamadas."))
            }
            let url = try WorkshopFiles.writeExport(
                name: "interaction-history.csv",
                text: csv.joined(separator: "\n"))
            return (lines.joined(separator: "\n"), url)
        }
    }
}

// MARK: - 19. App snapshots

struct WorkshopSnapshotsView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    @State private var confirming = false

    private var locked: Bool { !store.dangerousEditingEnabled }

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            Section {
                Button {
                    inspect()
                } label: {
                    Label(CL("スナップショットを点検",
                             "Inspect Snapshots",
                             "检查快照", "Inspeccionar instantáneas"),
                          systemImage: "rectangle.on.rectangle")
                }
                .disabled(runner.busy)
                Button(role: .destructive) {
                    confirming = true
                } label: {
                    Label(CL("一括削除", "Remove All",
                             "全部删除", "Borrar todo"),
                          systemImage: "trash")
                }
                .disabled(locked || runner.busy)
            } footer: {
                Text(CL("各アプリがバックグラウンド移行時に残す画面写真を点検します。削除前に自動でバックアップを作成し、この画面から戻せます。削除しても次回また作られます。",
                        "Screen snapshots left when apps move to the background are inspected. A backup is created before removal and can be restored here. They are created again next time.",
                        "检查应用进入后台时残留的屏幕快照。删除前会自动备份，可在此恢复。下次还会再生成。",
                        "Se inspeccionan las instantáneas al pasar a segundo plano. Se crea una copia antes de borrar y se puede restaurar aquí. Se vuelven a crear la próxima vez."))
            }
            WorkshopRestoreSection(runner: runner, feature: .snapshots)
        }
        .listStyle(.insetGrouped)
        .alert(CL("一括削除しますか？", "Remove all snapshots?",
                  "要全部删除吗？", "¿Borrar todas las instantáneas?"),
               isPresented: $confirming) {
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
            Button(CL("削除", "Remove", "删除", "Borrar"),
                   role: .destructive) { remove() }
        }
    }

    private static func snapshotFiles(store: Store) throws
        -> [(path: String, size: Int64)] {
        var found: [(path: String, size: Int64)] = []
        for root in ["/private/var/mobile/Containers/Data/Application",
                     "/private/var/mobile/Library/SplashBoard"] {
            guard let files = try? MoreFiles.scan(
                store: store, root: root, maxDepth: 7, limit: 12000)
            else { continue }
            found += files.filter {
                let lower = $0.path.lowercased()
                return lower.contains("splashboard")
                    || lower.contains("snapshot")
            }
        }
        return found
    }

    private func inspect() {
        runner.run(store: store, feature: .snapshots,
                   success: CL("点検しました。", "Inspection complete.",
                               "检查完成。", "Inspección completa.")) { store in
            let files = try Self.snapshotFiles(store: store)
            let total = files.reduce(Int64(0)) { $0 + $1.size }
            var lines = [
                CL("スナップショット", "Snapshots", "快照", "Instantáneas")
                    + ": \(files.count)",
                CL("合計サイズ", "Total size", "总大小", "Tamaño total")
                    + ": " + ByteCountFormatter.string(
                        fromByteCount: total, countStyle: .file),
            ]
            lines += files.prefix(40).map {
                "- " + $0.path + " ("
                    + ByteCountFormatter.string(
                        fromByteCount: $0.size, countStyle: .file) + ")"
            }
            let report = lines.joined(separator: "\n")
            let url = try WorkshopFiles.writeExport(
                name: "snapshots.txt", text: report)
            return (report, url)
        }
    }

    private func remove() {
        runner.run(store: store, feature: .snapshots,
                   success: CL("削除しました。", "Removed.",
                               "已删除。", "Borrado.")) { store in
            let files = try Self.snapshotFiles(store: store)
            guard !files.isEmpty else {
                return (CL("対象がありませんでした。",
                           "There was nothing to remove.",
                           "没有可删除的对象。",
                           "No había nada que borrar."), nil)
            }
            _ = try MoreFiles.backup(
                store: store, feature: "workshop-snapshots",
                paths: files.map(\.path))
            var removed = 0
            for file in files {
                let parent = (file.path as NSString).deletingLastPathComponent
                try store.withAccessPath(parent) {
                    if FileManager.default.fileExists(atPath: file.path) {
                        try FileManager.default.removeItem(atPath: file.path)
                        removed += 1
                    }
                }
            }
            return (CL("削除したファイル", "Files removed",
                       "已删除文件", "Archivos eliminados")
                    + ": \(removed)", nil)
        }
    }
}

// MARK: - QR helpers

enum WorkshopQR {
    static func image(text: String) -> UIImage? {
        guard let filter = CIFilter(name: "CIQRCodeGenerator") else {
            return nil
        }
        filter.setValue(Data(text.utf8), forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")
        guard let output = filter.outputImage else { return nil }
        let scaled = output.transformed(
            by: CGAffineTransform(scaleX: 12, y: 12))
        let context = CIContext()
        guard let cgImage = context.createCGImage(
            scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }

    static func wifiPayload(ssid: String, password: String,
                            security: String) -> String {
        func escape(_ value: String) -> String {
            value.replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: ";", with: "\\;")
                .replacingOccurrences(of: ",", with: "\\,")
                .replacingOccurrences(of: ":", with: "\\:")
        }
        return "WIFI:T:\(security);S:\(escape(ssid));P:\(escape(password));;"
    }

    static func parseWiFi(_ text: String) -> String? {
        guard text.uppercased().hasPrefix("WIFI:") else { return nil }
        var fields: [String: String] = [:]
        for part in text.dropFirst(5).split(separator: ";") {
            let pieces = part.split(separator: ":", maxSplits: 1)
            if pieces.count == 2 {
                fields[String(pieces[0]).uppercased()] = String(pieces[1])
            }
        }
        return "SSID: \(fields["S"] ?? "")\n"
            + CL("セキュリティ", "Security", "安全性", "Seguridad")
            + ": \(fields["T"] ?? "")"
    }
}

struct WorkshopDataScanner: UIViewControllerRepresentable {
    @Binding var result: String
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let controller = DataScannerViewController(
            recognizedDataTypes: [.barcode(), .text()],
            qualityLevel: .balanced,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false,
            isPinchToZoomEnabled: true,
            isGuidanceEnabled: true,
            isHighlightingEnabled: true)
        controller.delegate = context.coordinator
        try? controller.startScanning()
        return controller
    }

    func updateUIViewController(
        _ controller: DataScannerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let parent: WorkshopDataScanner
        init(parent: WorkshopDataScanner) { self.parent = parent }

        func dataScanner(_ dataScanner: DataScannerViewController,
                         didTapOn item: RecognizedItem) {
            switch item {
            case .barcode(let barcode):
                parent.result = barcode.payloadStringValue ?? ""
            case .text(let text):
                parent.result = text.transcript
            @unknown default:
                break
            }
            parent.dismiss()
        }
    }
}

struct WorkshopDocumentScanner: UIViewControllerRepresentable {
    var onFinish: ([UIImage]) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(
        context: Context) -> VNDocumentCameraViewController {
        let controller = VNDocumentCameraViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(
        _ controller: VNDocumentCameraViewController,
        context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    final class Coordinator: NSObject,
        VNDocumentCameraViewControllerDelegate {
        let parent: WorkshopDocumentScanner
        init(parent: WorkshopDocumentScanner) { self.parent = parent }

        func documentCameraViewController(
            _ controller: VNDocumentCameraViewController,
            didFinishWith scan: VNDocumentCameraScan) {
            let images = (0..<scan.pageCount).map { scan.imageOfPage(at: $0) }
            parent.onFinish(images)
            parent.dismiss()
        }

        func documentCameraViewControllerDidCancel(
            _ controller: VNDocumentCameraViewController) {
            parent.dismiss()
        }

        func documentCameraViewController(
            _ controller: VNDocumentCameraViewController,
            didFailWithError error: Error) {
            parent.dismiss()
        }
    }
}

// MARK: - 20. Scan workshop

struct WorkshopScanView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    @State private var scanning = false
    @State private var documentScanning = false
    @State private var result = ""
    @State private var photoItem: PhotosPickerItem?
    @State private var ssid = ""
    @State private var wifiPassword = ""
    @State private var qrText = ""

    var body: some View {
        List {
            Section {
                Button {
                    scanning = true
                } label: {
                    Label(CL("QR・バーコード・文字を読み取る",
                             "Scan QR, Barcodes and Text",
                             "扫描二维码、条码与文字",
                             "Escanear QR, códigos y texto"),
                          systemImage: "qrcode.viewfinder")
                }
                .disabled(!DataScannerViewController.isSupported)
                Button {
                    documentScanning = true
                } label: {
                    Label(CL("書類をスキャンしてPDF化",
                             "Scan Documents to PDF",
                             "扫描文稿为 PDF",
                             "Escanear documentos a PDF"),
                          systemImage: "doc.viewfinder")
                }
                PhotosPicker(selection: $photoItem, matching: .images) {
                    Label(CL("画像やPDFから文字を抽出",
                             "Extract Text from an Image or PDF",
                             "从图片或 PDF 提取文字",
                             "Extraer texto de una imagen o PDF"),
                          systemImage: "text.viewfinder")
                }
                if !result.isEmpty {
                    Text(result)
                        .font(.footnote)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                    if let wifi = WorkshopQR.parseWiFi(result) {
                        Text(wifi).font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Button {
                        UIPasteboard.general.string = result
                    } label: {
                        Label(CL("結果をコピー", "Copy Result",
                                 "复制结果", "Copiar resultado"),
                              systemImage: "doc.on.doc")
                    }
                }
            } header: {
                Text(CL("読み取り", "Scanning", "扫描", "Escaneo"))
            }
            Section {
                TextField(CL("QRにする文字", "Text for the QR Code",
                             "二维码文字", "Texto para el QR"),
                          text: $qrText)
                if !qrText.isEmpty, let image = WorkshopQR.image(text: qrText) {
                    Image(uiImage: image)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 220, maxHeight: 220)
                        .frame(maxWidth: .infinity)
                    ShareLink(item: Image(uiImage: image),
                              preview: SharePreview("QR")) {
                        Label(CL("QR画像を共有", "Share QR Image",
                                 "共享二维码图片", "Compartir imagen QR"),
                              systemImage: "square.and.arrow.up")
                    }
                }
                TextField("SSID", text: $ssid)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                SecureField(CL("Wi-Fiパスワード", "Wi-Fi Password",
                               "Wi-Fi 密码", "Contraseña de Wi-Fi"),
                            text: $wifiPassword)
                if !ssid.isEmpty {
                    let payload = WorkshopQR.wifiPayload(
                        ssid: ssid, password: wifiPassword, security: "WPA")
                    if let image = WorkshopQR.image(text: payload) {
                        Image(uiImage: image)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: 220, maxHeight: 220)
                            .frame(maxWidth: .infinity)
                    }
                }
            } header: {
                Text(CL("QR生成とWi-Fi QR", "QR and Wi-Fi QR Generation",
                        "二维码与 Wi-Fi 二维码生成",
                        "Generación de QR y Wi-Fi"))
            } footer: {
                Text(CL("Wi-Fiパスワードは保存しません。",
                        "The Wi-Fi password is not stored.",
                        "不会保存 Wi-Fi 密码。",
                        "La contraseña de Wi-Fi no se guarda."))
            }
            WorkshopResultSection(runner: runner, feature: .scanWorkshop)
        }
        .listStyle(.insetGrouped)
        .sheet(isPresented: $scanning) {
            WorkshopDataScanner(result: $result)
                .ignoresSafeArea()
        }
        .sheet(isPresented: $documentScanning) {
            WorkshopDocumentScanner { images in
                makePDF(images: images)
            }
            .ignoresSafeArea()
        }
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            extractText(item: item)
        }
    }

    private func makePDF(images: [UIImage]) {
        runner.run(store: store, feature: .scanWorkshop,
                   success: CL("PDFを作成しました。", "PDF created.",
                               "PDF 已创建。", "PDF creado.")) { _ in
            let document = PDFDocument()
            for (index, image) in images.enumerated() {
                if let page = PDFPage(image: image) {
                    document.insert(page, at: index)
                }
            }
            guard let data = document.dataRepresentation() else {
                throw MoreFiles.error(
                    "PDFを作成できませんでした。",
                    "The PDF could not be created.",
                    "无法创建 PDF。",
                    "No se pudo crear el PDF.")
            }
            let url = try WorkshopFiles.writeExport(
                name: "scan.pdf", data: data)
            return (CL("ページ", "Pages", "页数", "Páginas")
                    + ": \(images.count)", url)
        }
    }

    private func extractText(item: PhotosPickerItem) {
        runner.run(store: store, feature: .scanWorkshop,
                   success: CL("抽出しました。", "Extraction complete.",
                               "提取完成。", "Extracción completa.")) { _ in
            guard let data = try await item.loadTransferable(
                type: Data.self) else {
                throw MoreFiles.error(
                    "画像を読み込めませんでした。",
                    "The image could not be loaded.",
                    "无法加载图片。",
                    "No se pudo cargar la imagen.")
            }
            var text = ""
            if let document = PDFDocument(data: data) {
                for index in 0..<document.pageCount {
                    text += (document.page(at: index)?.string ?? "") + "\n"
                }
            }
            if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               let image = UIImage(data: data),
               let cgImage = image.cgImage {
                let request = VNRecognizeTextRequest()
                request.recognitionLevel = .accurate
                request.recognitionLanguages = ["ja-JP", "en-US",
                                                "zh-Hans", "es-ES"]
                request.usesLanguageCorrection = true
                let handler = VNImageRequestHandler(
                    cgImage: cgImage, options: [:])
                try handler.perform([request])
                text = (request.results ?? []).compactMap {
                    $0.topCandidates(1).first?.string
                }.joined(separator: "\n")
            }
            await MainActor.run { result = text }
            let url = try WorkshopFiles.writeExport(
                name: "extracted-text.txt", text: text)
            return (text, url)
        }
    }
}

// MARK: - 21. Image and PDF workshop

struct WorkshopImagePDFView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    @State private var photoItem: PhotosPickerItem?
    @State private var imageData: Data?
    @State private var importingPDF = false
    @State private var pdfURLs: [URL] = []
    @State private var quality = 0.8
    @State private var maxWidth = "1600"

    var body: some View {
        List {
            Section {
                PhotosPicker(selection: $photoItem, matching: .images) {
                    Label(CL("画像を選ぶ", "Choose an Image",
                             "选择图片", "Elegir una imagen"),
                          systemImage: "photo")
                }
                if let imageData, let image = UIImage(data: imageData) {
                    Image(uiImage: image)
                        .resizable().scaledToFit()
                        .frame(maxHeight: 220)
                        .frame(maxWidth: .infinity)
                    Text(exifSummary(imageData))
                        .font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
                HStack(spacing: DS.rowSpacing) {
                    Text(CL("最大幅", "Maximum Width", "最大宽度", "Ancho máximo"))
                    Spacer()
                    TextField("1600", text: $maxWidth)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 90)
                        .onChange(of: maxWidth) { _, newValue in
                            maxWidth = String(newValue.filter(\.isNumber).prefix(5))
                        }
                }
                VStack(alignment: .leading) {
                    Text(CL("JPEG品質", "JPEG Quality",
                            "JPEG 质量", "Calidad JPEG")
                         + ": \(Int(quality * 100))%")
                    Slider(value: $quality, in: 0.1...1)
                }
                Button {
                    convert(format: "jpeg", stripEXIF: true)
                } label: {
                    Label(CL("EXIFを消してJPEGへ変換・圧縮",
                             "Strip EXIF, Convert and Compress to JPEG",
                             "删除 EXIF 并转换压缩为 JPEG",
                             "Quitar EXIF, convertir y comprimir a JPEG"),
                          systemImage: "photo.badge.minus")
                }
                .disabled(imageData == nil || runner.busy)
                Button {
                    convert(format: "png", stripEXIF: true)
                } label: {
                    Label(CL("EXIFを消してPNGへ変換",
                             "Strip EXIF and Convert to PNG",
                             "删除 EXIF 并转换为 PNG",
                             "Quitar EXIF y convertir a PNG"),
                          systemImage: "photo.badge.plus")
                }
                .disabled(imageData == nil || runner.busy)
                Button {
                    mosaic()
                } label: {
                    Label(CL("モザイクをかける", "Apply Mosaic",
                             "打马赛克", "Aplicar mosaico"),
                          systemImage: "checkerboard.rectangle")
                }
                .disabled(imageData == nil || runner.busy)
            } header: {
                Text(CL("画像", "Image", "图片", "Imagen"))
            }
            Section {
                Button {
                    importingPDF = true
                } label: {
                    Label(CL("PDFを選ぶ", "Choose PDFs",
                             "选择 PDF", "Elegir PDF"),
                          systemImage: "doc.richtext")
                }
                if !pdfURLs.isEmpty {
                    Text(pdfURLs.map(\.lastPathComponent)
                        .joined(separator: "\n"))
                        .font(.footnote).foregroundStyle(.secondary)
                    Button {
                        mergePDFs()
                    } label: {
                        Label(CL("結合", "Merge", "合并", "Unir"),
                              systemImage: "doc.on.doc")
                    }
                    .disabled(runner.busy)
                    Button {
                        splitPDF()
                    } label: {
                        Label(CL("分割・ページ抽出",
                                 "Split and Extract Pages",
                                 "拆分与提取页面",
                                 "Dividir y extraer páginas"),
                              systemImage: "doc.on.clipboard")
                    }
                    .disabled(runner.busy)
                    Button {
                        rotatePDF()
                    } label: {
                        Label(CL("回転", "Rotate", "旋转", "Girar"),
                              systemImage: "rotate.right")
                    }
                    .disabled(runner.busy)
                }
            } header: {
                Text("PDF")
            }
            WorkshopResultSection(runner: runner, feature: .imagePDF)
        }
        .listStyle(.insetGrouped)
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task {
                imageData = try? await item.loadTransferable(type: Data.self)
            }
        }
        .fileImporter(isPresented: $importingPDF,
                      allowedContentTypes: [.pdf],
                      allowsMultipleSelection: true) { result in
            if case .success(let urls) = result {
                pdfURLs = urls
            }
        }
    }

    private func exifSummary(_ data: Data) -> String {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(
                source, 0, nil) as? [String: Any] else {
            return CL("EXIFは読み取れませんでした。",
                      "EXIF could not be read.",
                      "无法读取 EXIF。", "No se pudo leer EXIF.")
        }
        var lines: [String] = []
        if let width = properties[kCGImagePropertyPixelWidth as String],
           let height = properties[kCGImagePropertyPixelHeight as String] {
            lines.append("\(width) × \(height)")
        }
        if let exif = properties[kCGImagePropertyExifDictionary as String]
            as? [String: Any] {
            for key in exif.keys.sorted().prefix(12) {
                lines.append("\(key): \(exif[key] ?? "")")
            }
        }
        if properties[kCGImagePropertyGPSDictionary as String] != nil {
            lines.append(CL("位置情報があります。",
                            "Location information is present.",
                            "包含位置信息。", "Hay información de ubicación."))
        }
        return lines.isEmpty
            ? CL("EXIFはありません。", "No EXIF is present.",
                 "没有 EXIF。", "No hay EXIF.")
            : lines.joined(separator: "\n")
    }

    private func resized(_ image: UIImage) -> UIImage {
        let limit = CGFloat(Int(maxWidth) ?? 1600)
        guard limit > 0, image.size.width > limit else { return image }
        let scale = limit / image.size.width
        let size = CGSize(width: limit, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }

    private func convert(format: String, stripEXIF: Bool) {
        guard let imageData, let image = UIImage(data: imageData) else {
            return
        }
        let quality = self.quality
        runner.run(store: store, feature: .imagePDF,
                   success: CL("変換しました。", "Converted.",
                               "转换完成。", "Convertido.")) { _ in
            // Re-encoding through UIImage drops EXIF and GPS.
            let resized = await MainActor.run { self.resized(image) }
            let data: Data?
            if format == "png" {
                data = resized.pngData()
            } else {
                data = resized.jpegData(compressionQuality: quality)
            }
            guard let data else {
                throw MoreFiles.error(
                    "変換できませんでした。",
                    "Conversion failed.",
                    "转换失败。", "La conversión falló.")
            }
            let url = try WorkshopFiles.writeExport(
                name: "image.\(format == "png" ? "png" : "jpg")", data: data)
            return (ByteCountFormatter.string(
                fromByteCount: Int64(data.count), countStyle: .file), url)
        }
    }

    private func mosaic() {
        guard let imageData, let image = UIImage(data: imageData),
              let cgImage = image.cgImage else { return }
        runner.run(store: store, feature: .imagePDF,
                   success: CL("モザイクをかけました。", "Mosaic applied.",
                               "已打马赛克。", "Mosaico aplicado.")) { _ in
            let input = CIImage(cgImage: cgImage)
            guard let filter = CIFilter(name: "CIPixellate") else {
                throw MoreFiles.error(
                    "モザイクをかけられませんでした。",
                    "Mosaic could not be applied.",
                    "无法打马赛克。", "No se pudo aplicar el mosaico.")
            }
            filter.setValue(input, forKey: kCIInputImageKey)
            filter.setValue(24, forKey: kCIInputScaleKey)
            filter.setValue(CIVector(x: input.extent.midX,
                                     y: input.extent.midY),
                            forKey: kCIInputCenterKey)
            guard let output = filter.outputImage,
                  let rendered = CIContext().createCGImage(
                    output, from: input.extent),
                  let data = UIImage(cgImage: rendered).jpegData(
                    compressionQuality: 0.9) else {
                throw MoreFiles.error(
                    "モザイクをかけられませんでした。",
                    "Mosaic could not be applied.",
                    "无法打马赛克。", "No se pudo aplicar el mosaico.")
            }
            let url = try WorkshopFiles.writeExport(
                name: "mosaic.jpg", data: data)
            return (nil, url)
        }
    }

    private func loadPDFs() throws -> [PDFDocument] {
        try pdfURLs.map { url in
            let accessed = url.startAccessingSecurityScopedResource()
            defer {
                if accessed { url.stopAccessingSecurityScopedResource() }
            }
            guard let document = PDFDocument(url: url) else {
                throw MoreFiles.error(
                    "PDFを開けませんでした。",
                    "A PDF could not be opened.",
                    "无法打开 PDF。", "No se pudo abrir un PDF.")
            }
            return document
        }
    }

    private func mergePDFs() {
        runner.run(store: store, feature: .imagePDF,
                   success: CL("結合しました。", "Merged.",
                               "合并完成。", "Unido.")) { _ in
            let documents = try await MainActor.run { try self.loadPDFs() }
            let merged = PDFDocument()
            var index = 0
            for document in documents {
                for pageIndex in 0..<document.pageCount {
                    if let page = document.page(at: pageIndex) {
                        merged.insert(page, at: index)
                        index += 1
                    }
                }
            }
            guard let data = merged.dataRepresentation() else {
                throw MoreFiles.error(
                    "PDFを作成できませんでした。",
                    "The PDF could not be created.",
                    "无法创建 PDF。", "No se pudo crear el PDF.")
            }
            let url = try WorkshopFiles.writeExport(
                name: "merged.pdf", data: data)
            return (CL("ページ", "Pages", "页数", "Páginas")
                    + ": \(index)", url)
        }
    }

    private func splitPDF() {
        runner.run(store: store, feature: .imagePDF,
                   success: CL("分割しました。", "Split complete.",
                               "拆分完成。", "División completa.")) { _ in
            let documents = try await MainActor.run { try self.loadPDFs() }
            guard let document = documents.first else {
                throw MoreFiles.error(
                    "PDFが選ばれていません。",
                    "No PDF is selected.",
                    "未选择 PDF。", "No hay PDF seleccionado.")
            }
            var lastURL: URL?
            for index in 0..<document.pageCount {
                let single = PDFDocument()
                if let page = document.page(at: index) {
                    single.insert(page, at: 0)
                }
                if let data = single.dataRepresentation() {
                    lastURL = try WorkshopFiles.writeExport(
                        name: "page-\(index + 1).pdf", data: data)
                }
            }
            return (CL("ページ", "Pages", "页数", "Páginas")
                    + ": \(document.pageCount)", lastURL)
        }
    }

    private func rotatePDF() {
        runner.run(store: store, feature: .imagePDF,
                   success: CL("回転しました。", "Rotated.",
                               "旋转完成。", "Girado.")) { _ in
            let documents = try await MainActor.run { try self.loadPDFs() }
            guard let document = documents.first else {
                throw MoreFiles.error(
                    "PDFが選ばれていません。",
                    "No PDF is selected.",
                    "未选择 PDF。", "No hay PDF seleccionado.")
            }
            for index in 0..<document.pageCount {
                if let page = document.page(at: index) {
                    page.rotation = (page.rotation + 90) % 360
                }
            }
            guard let data = document.dataRepresentation() else {
                throw MoreFiles.error(
                    "PDFを作成できませんでした。",
                    "The PDF could not be created.",
                    "无法创建 PDF。", "No se pudo crear el PDF.")
            }
            let url = try WorkshopFiles.writeExport(
                name: "rotated.pdf", data: data)
            return (nil, url)
        }
    }
}

// MARK: - 22. Sensor workshop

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
        motion.stopDeviceMotionUpdates()
        altimeter.stopRelativeAltitudeUpdates()
        locationManager.stopUpdatingLocation()
        locationManager.stopUpdatingHeading()
        recorder?.stop()
        recorder = nil
    }

    private func startNoise() {
        AVAudioApplication.requestRecordPermission { [weak self] granted in
            guard granted else { return }
            DispatchQueue.main.async {
                guard let self else { return }
                let session = AVAudioSession.sharedInstance()
                try? session.setCategory(.playAndRecord,
                                         mode: .measurement)
                try? session.setActive(true)
                let url = FileManager.default.temporaryDirectory
                    .appendingPathComponent("workshop-noise.caf")
                let settings: [String: Any] = [
                    AVFormatIDKey: Int(kAudioFormatAppleIMA4),
                    AVSampleRateKey: 44_100,
                    AVNumberOfChannelsKey: 1,
                ]
                recorder = try? AVAudioRecorder(url: url, settings: settings)
                recorder?.isMeteringEnabled = true
                recorder?.record()
                Timer.scheduledTimer(withTimeInterval: 0.25,
                                     repeats: true) { [weak self] timer in
                    guard let self, let recorder else {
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
                Button {
                    recordReadings()
                } label: {
                    Label(CL("現在の値を結果に記録",
                             "Record Current Readings as the Result",
                             "将当前值记录为结果",
                             "Registrar los valores actuales"),
                          systemImage: "gauge.medium")
                }
                .disabled(runner.busy)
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
                    .onChange(of: torchPattern) { _, on in
                        setTorchPattern(on)
                    }
                Toggle(CL("画面常時点灯", "Keep Screen Awake",
                          "保持屏幕常亮", "Mantener pantalla encendida"),
                       isOn: $keepAwake)
                    .onChange(of: keepAwake) { _, on in
                        UIApplication.shared.isIdleTimerDisabled = on
                    }
            }
            WorkshopResultSection(runner: runner, feature: .sensors)
        }
        .listStyle(.insetGrouped)
        .onAppear { sensors.start() }
        .onDisappear {
            sensors.stop()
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
        guard let device = AVCaptureDevice.default(for: .video),
              device.hasTorch else { return }
        if on {
            Task.detached {
                for _ in 0..<6 {
                    try? device.lockForConfiguration()
                    device.torchMode = .on
                    device.unlockForConfiguration()
                    try? await Task.sleep(for: .milliseconds(180))
                    try? device.lockForConfiguration()
                    device.torchMode = .off
                    device.unlockForConfiguration()
                    try? await Task.sleep(for: .milliseconds(180))
                }
            }
        } else {
            try? device.lockForConfiguration()
            device.torchMode = .off
            device.unlockForConfiguration()
        }
    }
}

// MARK: - 23. Text and clipboard workshop, passwords, TOTP

enum WorkshopKeychain {
    private static let service = "com.poth0le.app.totp"

    static func save(account: String, secret: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
        var attributes = query
        attributes[kSecValueData as String] = Data(secret.utf8)
        attributes[kSecAttrAccessible as String] =
            kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        let status = SecItemAdd(attributes as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw MoreFiles.error(
                "秘密鍵を保存できませんでした。",
                "The secret could not be saved.",
                "无法保存秘密密钥。",
                "No se pudo guardar el secreto.")
        }
    }

    static func accounts() -> [String] {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecReturnAttributes as String: true,
            kSecMatchLimit as String: kSecMatchLimitAll,
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result)
                == errSecSuccess,
              let items = result as? [[String: Any]] else { return [] }
        return items.compactMap {
            $0[kSecAttrAccount as String] as? String
        }.sorted()
    }

    static func secret(account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result)
                == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func delete(account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
    }
}

enum WorkshopTOTP {
    static func code(secretBase32: String, date: Date = Date()) -> String? {
        guard let key = base32Decode(secretBase32) else { return nil }
        let counter = UInt64(date.timeIntervalSince1970 / 30)
        var counterBytes = counter.bigEndian
        let message = withUnsafeBytes(of: &counterBytes) { Data($0) }
        let mac = HMAC<Insecure.SHA1>.authenticationCode(
            for: message, using: SymmetricKey(data: key))
        let bytes = [UInt8](mac)
        guard bytes.count >= 20 else { return nil }
        let offset = Int(bytes[19] & 0x0F)
        let value = (UInt32(bytes[offset]) & 0x7F) << 24
            | UInt32(bytes[offset + 1]) << 16
            | UInt32(bytes[offset + 2]) << 8
            | UInt32(bytes[offset + 3])
        return String(format: "%06d", value % 1_000_000)
    }

    private static func base32Decode(_ text: String) -> Data? {
        let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ234567")
        var bits = 0
        var value = 0
        var output = Data()
        for character in text.uppercased()
        where character != " " && character != "-" && character != "=" {
            guard let index = alphabet.firstIndex(of: character) else {
                return nil
            }
            value = (value << 5) | index
            bits += 5
            if bits >= 8 {
                output.append(UInt8((value >> (bits - 8)) & 0xFF))
                bits -= 8
            }
        }
        return output.isEmpty ? nil : output
    }
}

struct WorkshopTextView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()
    @AppStorage("pudd1e.workshop.snippets") private var snippetsText = ""
    @State private var snippetInput = ""
    @State private var hashInput = ""
    @State private var clipboardSnapshots: [String] = []
    @State private var passwordLength = 20.0
    @State private var password = ""
    @State private var totpAccount = ""
    @State private var totpSecret = ""
    @State private var totpAccounts: [String] = []
    @State private var now = Date()

    private var snippets: [String] {
        snippetsText.split(separator: "\n").map(String.init)
            .filter { !$0.isEmpty }
    }

    var body: some View {
        List {
            Section {
                TextField(CL("定型文を追加", "Add a Snippet",
                             "添加常用文本", "Añadir texto frecuente"),
                          text: $snippetInput)
                Button {
                    guard !snippetInput.isEmpty else { return }
                    snippetsText = (snippets + [snippetInput])
                        .joined(separator: "\n")
                    snippetInput = ""
                } label: {
                    Label(CL("追加", "Add", "添加", "Añadir"),
                          systemImage: "plus")
                }
                ForEach(snippets, id: \.self) { snippet in
                    Button {
                        UIPasteboard.general.string = snippet
                    } label: {
                        RowLabel(title: snippet, symbol: "text.quote",
                                 color: .cyan)
                    }
                    .buttonStyle(.plain)
                    .swipeActions {
                        Button(role: .destructive) {
                            snippetsText = snippets
                                .filter { $0 != snippet }
                                .joined(separator: "\n")
                        } label: {
                            Label(CL("削除", "Delete", "删除", "Eliminar"),
                                  systemImage: "trash")
                        }
                    }
                }
            } header: {
                Text(CL("定型文", "Snippets", "常用文本", "Textos frecuentes"))
            }
            Section {
                Button {
                    if let text = UIPasteboard.general.string,
                       !text.isEmpty,
                       !clipboardSnapshots.contains(text) {
                        clipboardSnapshots.insert(text, at: 0)
                    }
                } label: {
                    Label(CL("今のクリップボードを記録",
                             "Record the Current Clipboard",
                             "记录当前剪贴板",
                             "Registrar el portapapeles actual"),
                          systemImage: "doc.on.clipboard")
                }
                ForEach(clipboardSnapshots, id: \.self) { snapshot in
                    Button {
                        UIPasteboard.general.string = snapshot
                    } label: {
                        RowLabel(title: snapshot, symbol: "clipboard.fill",
                                 color: .gray)
                    }
                    .buttonStyle(.plain)
                }
            } header: {
                Text(CL("クリップボード", "Clipboard",
                        "剪贴板", "Portapapeles"))
            } footer: {
                Text(CL("前面で実行中しか記録できません。バックグラウンドの履歴は監視しません。",
                        "Recording only works while the app is in the foreground. Background history is not monitored.",
                        "仅在前台运行时可记录。不监控后台历史。",
                        "Solo se registra en primer plano. No se vigila el historial en segundo plano."))
            }
            Section {
                TextField(CL("ハッシュやQRにする文字",
                             "Text to Hash or Encode",
                             "要哈希或编码的文字",
                             "Texto para hash o QR"), text: $hashInput)
                if !hashInput.isEmpty {
                    Text("SHA-256: " + SHA256.hash(data: Data(hashInput.utf8))
                        .map { String(format: "%02x", $0) }.joined())
                        .font(.system(.footnote, design: .monospaced))
                        .textSelection(.enabled)
                    Text("MD5: " + Insecure.MD5.hash(data: Data(hashInput.utf8))
                        .map { String(format: "%02x", $0) }.joined())
                        .font(.system(.footnote, design: .monospaced))
                        .textSelection(.enabled)
                    if let image = WorkshopQR.image(text: hashInput) {
                        Image(uiImage: image)
                            .interpolation(.none)
                            .resizable().scaledToFit()
                            .frame(maxWidth: 200, maxHeight: 200)
                            .frame(maxWidth: .infinity)
                    }
                }
                Button {
                    hashInput = UUID().uuidString
                } label: {
                    Label("UUID", systemImage: "number")
                }
            } header: {
                Text(CL("QR、ハッシュ、UUID", "QR, Hashes and UUID",
                        "二维码、哈希与 UUID", "QR, hashes y UUID"))
            }
            Section {
                VStack(alignment: .leading) {
                    Text(CL("長さ", "Length", "长度", "Longitud")
                         + ": \(Int(passwordLength))")
                    Slider(value: $passwordLength, in: 8...64, step: 1)
                }
                Button {
                    password = Self.generatePassword(
                        length: Int(passwordLength))
                } label: {
                    Label(CL("パスワードを生成", "Generate Password",
                             "生成密码", "Generar contraseña"),
                          systemImage: "key.fill")
                }
                if !password.isEmpty {
                    Text(password)
                        .font(.system(.body, design: .monospaced))
                        .textSelection(.enabled)
                    Button {
                        UIPasteboard.general.string = password
                    } label: {
                        Label(CL("コピー", "Copy", "复制", "Copiar"),
                              systemImage: "doc.on.doc")
                    }
                }
            } header: {
                Text(CL("パスワード生成", "Password Generation",
                        "密码生成", "Generación de contraseñas"))
            }
            Section {
                TextField(CL("アカウント名", "Account Name",
                             "账户名称", "Nombre de cuenta"),
                          text: $totpAccount)
                SecureField(CL("秘密鍵（Base32）", "Secret Key (Base32)",
                               "秘密密钥（Base32）", "Clave secreta (Base32)"),
                            text: $totpSecret)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button {
                    saveTOTP()
                } label: {
                    Label(CL("Keychainに保存", "Save in Keychain",
                             "保存到 Keychain", "Guardar en Keychain"),
                          systemImage: "lock.fill")
                }
                .disabled(totpAccount.isEmpty || totpSecret.isEmpty)
                ForEach(totpAccounts, id: \.self) { account in
                    HStack(spacing: DS.rowSpacing) {
                        RowLabel(title: account, symbol: "timer",
                                 color: .orange)
                        Spacer()
                        Text(WorkshopKeychain.secret(account: account)
                             .flatMap { WorkshopTOTP.code(
                                secretBase32: $0, date: now) } ?? "------")
                            .font(.system(.title3, design: .monospaced))
                            .textSelection(.enabled)
                    }
                    .swipeActions {
                        Button(role: .destructive) {
                            WorkshopKeychain.delete(account: account)
                            totpAccounts = WorkshopKeychain.accounts()
                        } label: {
                            Label(CL("削除", "Delete", "删除", "Eliminar"),
                                  systemImage: "trash")
                        }
                    }
                }
            } header: {
                Text(CL("2段階認証コード（TOTP）",
                        "Two-Factor Codes (TOTP)",
                        "双重认证代码（TOTP）",
                        "Códigos de dos factores (TOTP)"))
            } footer: {
                Text(CL("秘密鍵はKeychainに、この端末のみ・ロック解除時のみ読める形で保存します。設定やファイルには保存しません。",
                        "Secrets are stored in Keychain, on this device only and readable only while unlocked. They are never stored in settings or files.",
                        "秘密密钥保存在 Keychain 中，仅限此设备且解锁时可读。不会保存到设置或文件中。",
                        "Los secretos se guardan en Keychain, solo en este dispositivo y legibles solo desbloqueado. Nunca en ajustes ni archivos."))
            }
            WorkshopResultSection(runner: runner, feature: .textWorkshop)
        }
        .listStyle(.insetGrouped)
        .onAppear {
            totpAccounts = WorkshopKeychain.accounts()
        }
        .task {
            while !Task.isCancelled {
                now = Date()
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private func saveTOTP() {
        runner.run(store: store, feature: .textWorkshop,
                   success: CL("保存しました。", "Saved.",
                               "已保存。", "Guardado.")) { _ in
            guard WorkshopTOTP.code(secretBase32: totpSecret) != nil else {
                throw MoreFiles.error(
                    "秘密鍵の形式が正しくありません。",
                    "The secret key format is not valid.",
                    "秘密密钥格式不正确。",
                    "El formato de la clave secreta no es válido.")
            }
            try WorkshopKeychain.save(account: totpAccount,
                                      secret: totpSecret)
            await MainActor.run {
                totpSecret = ""
                totpAccounts = WorkshopKeychain.accounts()
            }
            return (nil, nil)
        }
    }

    private static func generatePassword(length: Int) -> String {
        let alphabet = Array(
            "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789!@#$%^&*()-_=+")
        var bytes = [UInt8](repeating: 0, count: length)
        _ = SecRandomCopyBytes(kSecRandomDefault, length, &bytes)
        return String(bytes.map {
            alphabet[Int($0) % alphabet.count]
        })
    }
}

// MARK: - 24. Contacts and calendar export

struct WorkshopContactsCalendarView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WorkshopRunner()

    var body: some View {
        List {
            Section {
                Button {
                    exportContacts()
                } label: {
                    Label(CL("連絡先をvCardで書き出し",
                             "Export Contacts as vCard",
                             "将通讯录导出为 vCard",
                             "Exportar contactos como vCard"),
                          systemImage: "person.crop.rectangle.stack")
                }
                .disabled(runner.busy)
                Button {
                    exportCalendar()
                } label: {
                    Label(CL("カレンダーをICSで書き出し",
                             "Export Calendar as ICS",
                             "将日历导出为 ICS",
                             "Exportar calendario como ICS"),
                          systemImage: "calendar")
                }
                .disabled(runner.busy)
            } footer: {
                Text(CL("連絡先写真は名前付きで書き出し、重複連絡先も検出します。許可制の公式の方法を使います。",
                        "Contact photos are exported with names, and duplicates are detected. Permission-based public APIs are used.",
                        "联系人照片会带名称导出，并检测重复联系人。使用需许可的公开方法。",
                        "Las fotos de contactos se exportan con nombre y se detectan duplicados. Se usan API públicas con permiso."))
            }
            WorkshopResultSection(runner: runner,
                                  feature: .contactsCalendar)
        }
        .listStyle(.insetGrouped)
    }

    private func exportContacts() {
        runner.run(store: store, feature: .contactsCalendar,
                   success: CL("書き出しました。", "Export complete.",
                               "导出完成。", "Exportación completa.")) { _ in
            let contactStore = CNContactStore()
            let granted = try await contactStore.requestAccess(for: .contacts)
            guard granted else {
                throw MoreFiles.error(
                    "連絡先へのアクセスが許可されていません。",
                    "Contacts access has not been granted.",
                    "未授予通讯录访问权限。",
                    "No se ha concedido acceso a Contactos.")
            }
            let keys = [
                CNContactGivenNameKey, CNContactFamilyNameKey,
                CNContactOrganizationNameKey, CNContactPhoneNumbersKey,
                CNContactEmailAddressesKey, CNContactImageDataKey,
                CNContactThumbnailImageDataKey,
            ] as [CNKeyDescriptor]
            let request = CNContactFetchRequest(keysToFetch: keys)
            var contacts: [CNContact] = []
            try contactStore.enumerateContacts(with: request) {
                contact, _ in contacts.append(contact)
            }
            let vcard = try CNContactVCardSerialization.data(
                with: contacts)
            let url = try WorkshopFiles.writeExport(
                name: "contacts.vcf", data: vcard)
            var photoCount = 0
            for contact in contacts {
                guard let data = contact.imageData
                        ?? contact.thumbnailImageData else { continue }
                let name = [contact.familyName, contact.givenName]
                    .filter { !$0.isEmpty }.joined(separator: "-")
                _ = try? WorkshopFiles.writeExport(
                    name: "contact-photo-\(name.isEmpty ? contact.identifier : name).jpg",
                    data: data)
                photoCount += 1
            }
            var seen: [String: Int] = [:]
            for contact in contacts {
                let key = (contact.familyName + contact.givenName)
                    .lowercased()
                    + (contact.phoneNumbers.first?.value.stringValue ?? "")
                if !key.isEmpty { seen[key, default: 0] += 1 }
            }
            let duplicates = seen.values.filter { $0 > 1 }.count
            let summary = [
                CL("連絡先", "Contacts", "联系人", "Contactos")
                    + ": \(contacts.count)",
                CL("連絡先写真", "Contact photos",
                   "联系人照片", "Fotos de contactos")
                    + ": \(photoCount)",
                CL("重複の可能性", "Possible duplicates",
                   "可能的重复", "Posibles duplicados")
                    + ": \(duplicates)",
            ].joined(separator: "\n")
            return (summary, url)
        }
    }

    private func exportCalendar() {
        runner.run(store: store, feature: .contactsCalendar,
                   success: CL("書き出しました。", "Export complete.",
                               "导出完成。", "Exportación completa.")) { _ in
            let eventStore = EKEventStore()
            let granted = try await eventStore.requestFullAccessToEvents()
            guard granted else {
                throw MoreFiles.error(
                    "カレンダーへのアクセスが許可されていません。",
                    "Calendar access has not been granted.",
                    "未授予日历访问权限。",
                    "No se ha concedido acceso al calendario.")
            }
            let start = Date().addingTimeInterval(-365 * 24 * 3600)
            let end = Date().addingTimeInterval(365 * 24 * 3600)
            let predicate = eventStore.predicateForEvents(
                withStart: start, end: end, calendars: nil)
            let events = eventStore.events(matching: predicate)
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
            formatter.timeZone = TimeZone(secondsFromGMT: 0)
            func escape(_ value: String) -> String {
                value.replacingOccurrences(of: "\\", with: "\\\\")
                    .replacingOccurrences(of: ";", with: "\\;")
                    .replacingOccurrences(of: ",", with: "\\,")
                    .replacingOccurrences(of: "\n", with: "\\n")
            }
            var lines = ["BEGIN:VCALENDAR", "VERSION:2.0",
                         "PRODID:-//Pudd1e//Calendar Export//EN"]
            for event in events {
                lines.append("BEGIN:VEVENT")
                lines.append("UID:\(event.eventIdentifier ?? UUID().uuidString)")
                lines.append("DTSTAMP:\(formatter.string(from: Date()))")
                if let startDate = event.startDate {
                    lines.append("DTSTART:\(formatter.string(from: startDate))")
                }
                if let endDate = event.endDate {
                    lines.append("DTEND:\(formatter.string(from: endDate))")
                }
                lines.append("SUMMARY:\(escape(event.title ?? ""))")
                if let location = event.location, !location.isEmpty {
                    lines.append("LOCATION:\(escape(location))")
                }
                if let notes = event.notes, !notes.isEmpty {
                    lines.append("DESCRIPTION:\(escape(notes))")
                }
                lines.append("END:VEVENT")
            }
            lines.append("END:VCALENDAR")
            let url = try WorkshopFiles.writeExport(
                name: "calendar.ics",
                text: lines.joined(separator: "\r\n"))
            return (CL("予定", "Events", "日程", "Eventos")
                    + ": \(events.count)", url)
        }
    }
}
