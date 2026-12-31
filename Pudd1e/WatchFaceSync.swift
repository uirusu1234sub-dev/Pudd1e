// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — Apple Watch face tools: Hermès faces, Apple
// Watch Ultra faces and (RED) faces through the iPhone-side
// NanoTimeKit sync store, and .watchface file import. The store layout, message types and face bundles
// were cross-checked against HermesEnabler's HermesFaceSync
// (pookjw). No source code from that project is copied here;
// the implementation below is original and uses Pudd1e's
// existing hotd0g / worse_query access layer through
// Store.withAccessPath.
//
// Watch changes are kept apart from iPhone changes: backups
// live under WatchBackups/FaceSync inside this app's
// container (never in the iPhone backup, profile or
// setting-code stores), imported files live under
// WatchFaceFiles, and nothing here touches the staged
// iPhone changes or sharing. Every change first keeps a
// verified backup of every file it touches, verifies the
// write by reading it back, rolls back automatically on
// failure, and can be restored from the same screen —
// including while dangerous editing is locked.
import Compression
import Foundation
import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - Sync engine

/// One face that can be added through the sync queue.
private struct WatchFaceAddition {
    var uuid: String
    var style: Int
    var faceJSON: Data
}

private struct WatchFaceManifestEntry {
    var uuid: String
    var style: Int
}

/// A face already in the library, with the identifiers read
/// from its face.json when readable. Used to infer the style
/// of an imported face from a face of the same kind.
private struct WatchFaceExistingFace {
    var uuid: String
    var style: Int
    var bundleID: String?
    var analyticsID: String?
}

private struct WatchFaceSyncState {
    var watchUUID: String
    var entries: [WatchFaceManifestEntry]
    var selectedUUID: String?
    var existingFaces: [WatchFaceExistingFace]

    func contains(_ uuid: String) -> Bool {
        entries.contains { $0.uuid == uuid }
    }
    var selectedIsHermes: Bool {
        guard let selectedUUID else { return false }
        return WatchFaceSyncEngine.isHermesUUID(selectedUUID)
    }
    /// Hermès and Apple Watch Ultra faces are restricted to
    /// their own hardware. Selecting one on other hardware
    /// has been reported to crash the clock face display, so
    /// the selected face is always kept off restricted faces.
    var selectedIsRestricted: Bool {
        guard let selectedUUID else { return false }
        return WatchFaceSyncEngine.isRestrictedUUID(selectedUUID)
    }
}

private enum WatchFaceSyncEngine {
    static let root = "/private/var/mobile/Library/NanoTimeKit"
    static let hermes2025UUID = "F2F3F4F5-2222-4333-8444-555555555555"
    /// watchOS 26 uses a different face bundle identifier
    /// (com.apple.Hermes2025Face) from watchOS 27
    /// (com.apple.NTKHermes2025FaceBundle). Sending the
    /// watchOS 27 identifier to a watchOS 26 watch syncs
    /// nothing, so the watchOS 26 face is a separate entry.
    static let hermes2025WatchOS26UUID =
        "F2F3F4F5-2222-4333-8444-555555555556"
    static let hermes2026UUID = "F1F2F3F4-1111-4222-8333-444444444444"
    static let hermesStyle = 44

    static func isHermesUUID(_ uuid: String) -> Bool {
        uuid == hermes2025UUID || uuid == hermes2026UUID
            || uuid == hermes2025WatchOS26UUID
    }

    // MARK: Preset faces (Apple Watch Ultra and (RED))

    /// One preset face shown on the Ultra / (RED) screens.
    /// The UUIDs are assigned by Pudd1e so a preset added
    /// here can be recognised and removed again; they are
    /// not Apple identifiers. `slug` is the file name of
    /// Apple's official (RED) download, when one exists.
    struct Preset {
        var uuid: String
        var slug: String?
    }

    /// Apple Watch Ultra faces: Wayfinder, Modular Ultra
    /// and Waypoint (watchOS 26). Apple documents all three
    /// as available on Apple Watch Ultra models only, so on
    /// Apple Watch SE 2 / watchOS 26 they may not display
    /// even when they reach the library. No verified bundle
    /// identifier, analytics identifier or style number for
    /// these faces was found in public sources, and none is
    /// guessed here: a guessed identifier could sync a face
    /// that renders black or breaks syncing. Until a
    /// verified identifier is known, these faces can only
    /// be added from a .watchface file through the import
    /// screen, where the style is read from the file itself
    /// or inferred from the library. The toggles here still
    /// remove a preset entry and move the selection off a
    /// restricted face.
    static let ultraPresets: [Preset] = [
        Preset(uuid: "F3F4F5F6-3333-4444-8555-666666666661",
               slug: nil), // Wayfinder
        Preset(uuid: "F3F4F5F6-3333-4444-8555-666666666662",
               slug: nil), // Modular Ultra
        Preset(uuid: "F3F4F5F6-3333-4444-8555-666666666663",
               slug: nil), // Waypoint
    ]

    /// (RED) faces from Apple's (RED) collection. Each one
    /// is a preset of a face already in watchOS, published
    /// by Apple as a .watchface download. Apple states the
    /// requirement as iOS 26 or later and watchOS 11 or
    /// later on Apple Watch SE (2nd generation) or later,
    /// Apple Watch Series 6 or later, or Apple Watch Ultra
    /// or later, so Apple Watch SE 2 / watchOS 26 is
    /// officially supported. Meridian is shown in Apple's
    /// gallery but has no download, so it is not listed.
    /// The Stripes address below was confirmed from Apple's
    /// page; the others follow the same published pattern
    /// and are checked at download time — a failed download
    /// changes nothing and is reported by name.
    static let redPresets: [Preset] = [
        Preset(uuid: "F4F5F6F7-4444-4555-8666-777777777771",
               slug: "exactograph"), // Exactograph
        Preset(uuid: "F4F5F6F7-4444-4555-8666-777777777772",
               slug: "flux"), // Flux
        Preset(uuid: "F4F5F6F7-4444-4555-8666-777777777773",
               slug: "reflections"), // Reflections
        Preset(uuid: "F4F5F6F7-4444-4555-8666-777777777774",
               slug: "world-time"), // World Time
        Preset(uuid: "F4F5F6F7-4444-4555-8666-777777777775",
               slug: "stripes"), // Stripes
        Preset(uuid: "F4F5F6F7-4444-4555-8666-777777777776",
               slug: "metropolitan"), // Metropolitan
        Preset(uuid: "F4F5F6F7-4444-4555-8666-777777777777",
               slug: "typograph"), // Typograph
        Preset(uuid: "F4F5F6F7-4444-4555-8666-777777777778",
               slug: "solar-analog"), // Solar Analog
    ]

    static func isRestrictedUUID(_ uuid: String) -> Bool {
        isHermesUUID(uuid)
            || ultraPresets.contains { $0.uuid == uuid }
    }

    /// Builds the sync addition for one preset face.
    ///
    /// (RED) faces are downloaded from Apple at apply time
    /// and the official face.json is sent unchanged. The
    /// manifest style is never guessed: it is read from the
    /// file when declared there, or inferred from a face of
    /// the same kind (same bundle identifier or analytics
    /// identifier) already in the library. When neither is
    /// possible nothing is changed and the error explains
    /// how to make it possible. Apple Watch Ultra faces
    /// have no verified identifier to build an addition
    /// from, so they report that instead of guessing.
    static func presetAddition(store: Store, preset: Preset,
                               name: String) throws
        -> WatchFaceAddition {
        guard let slug = preset.slug else {
            throw syncError("「\(name)」は、Apple Watch Ultra専用文字盤のため、同期で追加するための識別子が確認できていません。推測した識別子で書き込むと、表示が崩れたり同期が壊れたりする場合があるため、ここでは追加しません。.watchfaceファイルがある場合は「文字盤ファイルの取り込み」から同期キューへ追加できます。Apple Watch SE 2 / watchOS 26では、追加できても表示されない可能性があります。何も変更していません。",
                        "“\(name)” is an Apple Watch Ultra face, and no verified identifier for adding it by sync has been confirmed. Writing a guessed identifier could break the display or syncing, so it is not added here. If you have a .watchface file, it can be added to the sync queue from “Import a Watch Face File”. On Apple Watch SE 2 / watchOS 26 it may not display even when added. Nothing was changed.",
                        "“\(name)”是 Apple Watch Ultra 专用表盘，尚未确认可通过同步添加的标识符。写入推测的标识符可能使显示异常或破坏同步，因此不在此处添加。如果有 .watchface 文件，可从“导入表盘文件”加入同步队列。在 Apple Watch SE 2 / watchOS 26 上，即使添加成功也可能无法显示。未做任何更改。",
                        "«\(name)» es una esfera exclusiva del Apple Watch Ultra y no se ha confirmado ningún identificador verificado para añadirla por sincronización. Escribir un identificador supuesto podría romper la pantalla o la sincronización, así que no se añade aquí. Si tienes un archivo .watchface, puede añadirse a la cola de sincronización desde «Importar un archivo de esfera». En el Apple Watch SE 2 / watchOS 26 puede no mostrarse aunque se añada. No se cambió nada.")
        }
        let data = try downloadRedFace(slug: slug, name: name)
        let temporary = FileManager.default.temporaryDirectory
            .appendingPathComponent(
                "pudd1e-red-face-\(UUID().uuidString).watchface")
        defer { try? FileManager.default.removeItem(at: temporary) }
        do {
            try data.write(to: temporary, options: .atomic)
        } catch {
            throw redDownloadError(name: name)
        }
        let inspection = WatchFaceInspector.inspect(url: temporary)
        guard inspection.kind == .faceJSON,
              let faceJSON = inspection.faceJSON else {
            throw redDownloadError(name: name)
        }
        let style: Int?
        if let declared = inspection.declaredStyle {
            style = declared
        } else {
            let state = try loadState(store: store)
            if let bundleID = inspection.bundleID,
               let match = state.existingFaces.first(where: {
                   $0.bundleID == bundleID
               }) {
                style = match.style
            } else if let analyticsID = inspection.analyticsID,
                      let match = state.existingFaces.first(where: {
                          $0.analyticsID == analyticsID
                      }) {
                style = match.style
            } else {
                style = nil
            }
        }
        guard let style else {
            throw syncError("「\(name)」のスタイルを判定できませんでした。文字盤ライブラリに同じ種類の文字盤があると判定できます。先にWatchアプリの文字盤ギャラリーで同じ文字盤を1つ追加してから、もう一度試してください。何も変更していません。",
                        "The style of “\(name)” could not be determined. It can be determined when a face of the same kind is in the library. Add the same face once from the Face Gallery in the Watch app, then try again. Nothing was changed.",
                        "无法判定“\(name)”的样式。图库中有同类表盘时即可判定。请先在 Watch 应用的表盘图库中添加一次相同表盘，然后重试。未做任何更改。",
                        "No se pudo determinar el estilo de «\(name)». Puede determinarse cuando hay una esfera del mismo tipo en la galería. Añade la misma esfera una vez desde la galería de esferas de la app Watch y vuelve a intentarlo. No se cambió nada.")
        }
        return WatchFaceAddition(uuid: preset.uuid, style: style,
                                 faceJSON: faceJSON)
    }

    private static func redDownloadError(name: String) -> NSError {
        syncError("「\(name)」の公式ファイルをAppleから取得できませんでした。通信状態を確認して、もう一度試してください。何も変更していません。",
                  "The official file for “\(name)” could not be downloaded from Apple. Check your connection and try again. Nothing was changed.",
                  "无法从 Apple 获取“\(name)”的官方文件。请检查网络连接后重试。未做任何更改。",
                  "No se pudo descargar de Apple el archivo oficial de «\(name)». Comprueba tu conexión y vuelve a intentarlo. No se cambió nada.")
    }

    /// Downloads Apple's official (RED) .watchface file.
    /// Runs on the runner's background task, so waiting on a
    /// semaphore here never blocks the interface.
    private static func downloadRedFace(slug: String,
                                        name: String) throws -> Data {
        guard let url = URL(string:
            "https://www.apple.com/v/red/a/watchfaces/"
            + slug + "-red.watchface") else {
            throw redDownloadError(name: name)
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        let semaphore = DispatchSemaphore(value: 0)
        var downloaded: Data?
        var statusCode = 0
        URLSession.shared.dataTask(with: request) { data, response, _ in
            downloaded = data
            statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
            semaphore.signal()
        }.resume()
        _ = semaphore.wait(timeout: .now() + 35)
        guard statusCode == 200, let downloaded,
              downloaded.count > 4,
              downloaded.count <= 32 * 1024 * 1024,
              downloaded.prefix(2) == Data([0x50, 0x4B]) else {
            throw redDownloadError(name: name)
        }
        return downloaded
    }

    static func hermesAddition(uuid: String) -> WatchFaceAddition {
        let json: String
        if uuid == hermes2025WatchOS26UUID {
            json = "{\"bundle id\":\"com.apple.Hermes2025Face\",\"analytics id\":\"hermes2025\",\"face type\":\"bundle\",\"forMigration\":true,\"version\":4}"
        } else if uuid == hermes2025UUID {
            json = "{\"bundle id\":\"com.apple.NTKHermes2025FaceBundle\",\"analytics id\":\"hermes2025\",\"face type\":\"bundle\",\"forMigration\":true,\"version\":4}"
        } else {
            json = "{\"bundle id\":\"com.apple.NTKHermes2026FaceBundle\",\"analytics id\":\"hermes2026\",\"face type\":\"bundle\",\"forMigration\":true,\"version\":4}"
        }
        return WatchFaceAddition(uuid: uuid, style: hermesStyle,
                                 faceJSON: Data(json.utf8))
    }

    static func syncError(_ ja: String, _ en: String,
                      _ zh: String, _ es: String) -> NSError {
        NSError(domain: "Pudd1e", code: -60,
                userInfo: [NSLocalizedDescriptionKey: CL(ja, en, zh, es)])
    }

    static var watchNotFoundError: NSError {
        syncError("Apple Watchの文字盤が読み取れませんでした。Apple Watchがペアリングされていることを確認し、iPhoneでWatchアプリを開いてから、もう一度試してください。",
              "Your Apple Watch faces could not be loaded. Make sure your Apple Watch is paired, open the Watch app on your iPhone, then try again.",
              "无法读取 Apple Watch 表盘。请确认 Apple Watch 已配对，在 iPhone 上打开 Watch 应用后重试。",
              "No se pudieron cargar las esferas del Apple Watch. Comprueba que el Apple Watch está enlazado, abre la app Watch en el iPhone y vuelve a intentarlo.")
    }

    // MARK: Paths

    private static var perDeviceStores: String {
        root + "/CollectionStores/PerDeviceStores"
    }
    private static func libraryFaces(_ watchUUID: String) -> String {
        perDeviceStores + "/" + watchUUID + "/LibraryFaces"
    }
    private static func syncDirectory(_ watchUUID: String) -> String {
        root + "/Sync/" + watchUUID
    }
    private static var messagePayloads: String {
        root + "/Sync/MessagePayloads"
    }

    // MARK: Reading

    /// The paired watch is the per-device store whose
    /// LibraryFaces/manifest.plist was modified most recently.
    private static func findWatchUUID(store: Store) throws -> String {
        let names: [String] = try store.withAccessPath(perDeviceStores) {
            (try? FileManager.default.contentsOfDirectory(
                atPath: perDeviceStores)) ?? []
        }
        var best: String?
        var bestDate = Date.distantPast
        var fallback: String?
        for name in names {
            let manifest = libraryFaces(name) + "/manifest.plist"
            let date: Date? = try? store.withAccessPath(libraryFaces(name)) {
                let attributes = try? FileManager.default.attributesOfItem(
                    atPath: manifest)
                return attributes?[.modificationDate] as? Date
            }
            if let date {
                if best == nil || date > bestDate {
                    best = name
                    bestDate = date
                }
            } else if fallback == nil {
                let hasLibrary: Bool = (try? store.withAccessPath(
                    perDeviceStores + "/" + name) {
                    var isDirectory: ObjCBool = false
                    return FileManager.default.fileExists(
                        atPath: libraryFaces(name),
                        isDirectory: &isDirectory) && isDirectory.boolValue
                }) ?? false
                if hasLibrary { fallback = name }
            }
        }
        guard let watchUUID = best ?? fallback else {
            throw watchNotFoundError
        }
        return watchUUID
    }

    private static func readData(store: Store, path: String) -> Data? {
        let parent = (path as NSString).deletingLastPathComponent
        return try? store.withAccessPath(parent) {
            FileManager.default.contents(atPath: path)
        }
    }

    private static func readManifest(store: Store, watchUUID: String)
        throws -> [[String: Any]] {
        let path = libraryFaces(watchUUID) + "/manifest.plist"
        guard let data = readData(store: store, path: path),
              let object = try? PropertyListSerialization.propertyList(
                from: data, options: [], format: nil),
              let manifest = object as? [[String: Any]] else {
            throw watchNotFoundError
        }
        return manifest
    }

    private static func entries(
        of manifest: [[String: Any]]) -> [WatchFaceManifestEntry] {
        manifest.compactMap { entry in
            guard let uuid = entry["uuid"] as? String else { return nil }
            return WatchFaceManifestEntry(
                uuid: uuid,
                style: (entry["style"] as? NSNumber)?.intValue ?? -1)
        }
    }

    static func loadState(store: Store) throws -> WatchFaceSyncState {
        let watchUUID = try findWatchUUID(store: store)
        let manifest = try readManifest(store: store, watchUUID: watchUUID)
        let manifestEntries = entries(of: manifest)
        let selectedData = readData(
            store: store,
            path: libraryFaces(watchUUID) + "/selected-uuid.string")
        let selected = selectedData
            .flatMap { String(data: $0, encoding: .utf8) }?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        var existing: [WatchFaceExistingFace] = []
        for entry in manifestEntries.prefix(200) {
            var bundleID: String?
            var analyticsID: String?
            let faceJSON = libraryFaces(watchUUID)
                + "/Faces/" + entry.uuid + "/face.json"
            if let data = readData(store: store, path: faceJSON),
               let object = try? JSONSerialization.jsonObject(with: data),
               let dict = object as? [String: Any] {
                bundleID = dict["bundle id"] as? String
                analyticsID = dict["analytics id"] as? String
            }
            existing.append(WatchFaceExistingFace(
                uuid: entry.uuid, style: entry.style,
                bundleID: bundleID, analyticsID: analyticsID))
        }
        return WatchFaceSyncState(
            watchUUID: watchUUID, entries: manifestEntries,
            selectedUUID: (selected?.isEmpty == false) ? selected : nil,
            existingFaces: existing)
    }

    // MARK: Backup and restore (Watch only)

    /// Watch backups only. Deliberately separate from the
    /// iPhone backup, profile and setting-code stores.
    static var backupsRoot: URL {
        Store.supportDirectory
            .appendingPathComponent("WatchBackups", isDirectory: true)
            .appendingPathComponent("FaceSync", isDirectory: true)
    }

    struct BackupEntry: Codable {
        var path: String
        var existed: Bool
        var fileName: String?
    }

    struct BackupDirectory: Codable {
        var path: String
        var existed: Bool
    }

    struct BackupRecord: Codable {
        var date: Date
        var safety: Bool
        var entries: [BackupEntry]
        var directories: [BackupDirectory]
        /// Filled in when listed from disk; not stored.
        var directory: URL = URL(fileURLWithPath: "/")

        private enum CodingKeys: String, CodingKey {
            case date, safety, entries, directories
        }
    }

    static func backupRecords() -> [BackupRecord] {
        let children = (try? FileManager.default.contentsOfDirectory(
            at: backupsRoot, includingPropertiesForKeys: nil)) ?? []
        return children.compactMap { child in
            guard let data = try? Data(contentsOf:
                    child.appendingPathComponent("manifest.json")),
                  var record = try? JSONDecoder().decode(
                    BackupRecord.self, from: data)
            else { return nil }
            record.directory = child
            return record
        }.sorted { $0.date > $1.date }
    }

    static func latestBackup() -> BackupRecord? {
        backupRecords().first { !$0.safety }
    }

    /// Every file under a directory, for backing up a face
    /// directory before it is removed.
    private static func filesUnder(store: Store, directory: String)
        -> [String] {
        let found: [String] = (try? store.withAccessPath(directory) {
            var result: [String] = []
            func walk(_ path: String, _ depth: Int) {
                guard depth <= 6, result.count < 400 else { return }
                let names = (try? FileManager.default
                    .contentsOfDirectory(atPath: path)) ?? []
                for name in names.sorted() {
                    let child = path + "/" + name
                    var isDirectory: ObjCBool = false
                    guard FileManager.default.fileExists(
                        atPath: child, isDirectory: &isDirectory)
                    else { continue }
                    if isDirectory.boolValue {
                        walk(child, depth + 1)
                    } else {
                        result.append(child)
                    }
                }
            }
            walk(directory, 0)
            return result
        }) ?? []
        return found
    }

    private static func directoryExists(store: Store, path: String) -> Bool {
        let parent = (path as NSString).deletingLastPathComponent
        return (try? store.withAccessPath(parent) {
            var isDirectory: ObjCBool = false
            return FileManager.default.fileExists(
                atPath: path, isDirectory: &isDirectory)
                && isDirectory.boolValue
        }) ?? false
    }

    /// Keeps the current bytes of every touched file (or
    /// records that it did not exist, which is how newly
    /// created queue payloads are remembered) plus the
    /// existence of every touched directory, inside the
    /// Watch-only backup store, and verifies the copies by
    /// reading them back. Throws before any change when the
    /// backup cannot be kept.
    @discardableResult
    private static func makeBackup(store: Store, paths: [String],
                                   directories: [String],
                                   safety: Bool) throws -> BackupRecord {
        let uniquePaths = Array(Set(paths)).sorted()
        let stamp = ISO8601DateFormatter().string(from: Date())
            .replacingOccurrences(of: ":", with: "-")
        let directory = backupsRoot.appendingPathComponent(
            stamp + "-" + String(UUID().uuidString.prefix(8)),
            isDirectory: true)
        do {
            try FileManager.default.createDirectory(
                at: directory, withIntermediateDirectories: true)
            var entries: [BackupEntry] = []
            for (index, path) in uniquePaths.enumerated() {
                if let data = readData(store: store, path: path) {
                    let name = "\(index).bin"
                    let url = directory.appendingPathComponent(name)
                    try data.write(to: url, options: .atomic)
                    guard try Data(contentsOf: url) == data else {
                        throw syncError("変更前のバックアップを確認できなかったため、何も変更していません。",
                                    "The pre-change backup could not be verified, so nothing was changed.",
                                    "无法验证更改前的备份，因此未做任何更改。",
                                    "No se pudo verificar la copia previa, así que no se cambió nada.")
                    }
                    entries.append(BackupEntry(
                        path: path, existed: true, fileName: name))
                } else {
                    entries.append(BackupEntry(
                        path: path, existed: false, fileName: nil))
                }
            }
            let directoryRecords = Array(Set(directories)).sorted().map {
                BackupDirectory(
                    path: $0,
                    existed: directoryExists(store: store, path: $0))
            }
            var record = BackupRecord(
                date: Date(), safety: safety, entries: entries,
                directories: directoryRecords)
            record.directory = directory
            let manifest = try JSONEncoder().encode(record)
            try manifest.write(
                to: directory.appendingPathComponent("manifest.json"),
                options: .atomic)
            guard try Data(contentsOf:
                    directory.appendingPathComponent("manifest.json"))
                    == manifest else {
                throw syncError("変更前のバックアップを確認できなかったため、何も変更していません。",
                            "The pre-change backup could not be verified, so nothing was changed.",
                            "无法验证更改前的备份，因此未做任何更改。",
                            "No se pudo verificar la copia previa, así que no se cambió nada.")
            }
            return record
        } catch let failure as NSError where failure.code == -60 {
            try? FileManager.default.removeItem(at: directory)
            throw failure
        } catch {
            try? FileManager.default.removeItem(at: directory)
            throw syncError("変更前のバックアップを作成できなかったため、何も変更していません。",
                        "The pre-change backup could not be created, so nothing was changed.",
                        "无法创建更改前的备份，因此未做任何更改。",
                        "No se pudo crear la copia previa, así que no se cambió nada.")
        }
    }

    /// Puts one backup back exactly: files that existed are
    /// rewritten and verified, files that did not exist
    /// (including queue payloads created by the change) are
    /// removed, and directories created by the change are
    /// removed once their recorded files are gone.
    private static func restoreEntries(store: Store,
                                       record: BackupRecord) throws {
        for entry in record.entries {
            let parent = (entry.path as NSString)
                .deletingLastPathComponent
            try store.withAccessPath(parent) {
                if entry.existed {
                    guard let name = entry.fileName else {
                        throw syncError("バックアップの記録が読み取れなかったため、何も変更していません。",
                                    "The backup record could not be read, so nothing was changed.",
                                    "无法读取备份记录，因此未做任何更改。",
                                    "No se pudo leer el registro de la copia, así que no se cambió nada.")
                    }
                    let data = try Data(contentsOf:
                        record.directory.appendingPathComponent(name))
                    try FileManager.default.createDirectory(
                        atPath: parent, withIntermediateDirectories: true)
                    try data.write(to: URL(fileURLWithPath: entry.path))
                    guard FileManager.default.contents(
                        atPath: entry.path) == data else {
                        throw syncError("復元後の確認ができませんでした。",
                                    "The restored file could not be verified.",
                                    "无法验证恢复后的文件。",
                                    "No se pudo verificar el archivo restaurado.")
                    }
                } else if FileManager.default.fileExists(
                    atPath: entry.path) {
                    try FileManager.default.removeItem(atPath: entry.path)
                }
            }
        }
        for directory in record.directories where !directory.existed {
            let parent = (directory.path as NSString)
                .deletingLastPathComponent
            _ = try? store.withAccessPath(parent) {
                if FileManager.default.fileExists(atPath: directory.path) {
                    try FileManager.default.removeItem(
                        atPath: directory.path)
                }
            }
        }
    }

    /// Restores the newest change backup. The state from
    /// before the restore is kept as its own safety backup
    /// first; if the restore fails part-way, that safety
    /// state is put back. Allowed while dangerous editing
    /// is locked, so a changed state can never trap anyone.
    @discardableResult
    static func restoreLatest(store: Store) throws -> Int {
        guard let record = latestBackup() else {
            throw syncError("戻せるバックアップはまだありません。",
                        "There is no backup to restore yet.",
                        "尚无可恢复的备份。",
                        "Aún no hay una copia para restaurar.")
        }
        var safetyPaths = record.entries.map(\.path)
        for directory in record.directories {
            safetyPaths += filesUnder(store: store,
                                      directory: directory.path)
        }
        let safety = try makeBackup(
            store: store, paths: safetyPaths,
            directories: record.directories.map(\.path), safety: true)
        do {
            try restoreEntries(store: store, record: record)
        } catch {
            _ = try? restoreEntries(store: store, record: safety)
            throw error
        }
        return record.entries.count
    }

    // MARK: Stored ZIP payload

    /// Minimal single-entry, stored (uncompressed) ZIP with
    /// CRC-32, generated here so the AddFace payload needs
    /// no archive library.
    static func zipSingleFile(name: String, content: Data) -> Data {
        let nameData = Data(name.utf8)
        let crc = MoreZip.crc32(content)
        let size = UInt32(content.count)
        let calendar = Calendar(identifier: .gregorian)
        let parts = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: Date())
        let dosTime = UInt16(((parts.hour ?? 0) << 11)
            | ((parts.minute ?? 0) << 5) | ((parts.second ?? 0) / 2))
        let dosDate = UInt16((max(0, (parts.year ?? 1980) - 1980) << 9)
            | ((parts.month ?? 1) << 5) | (parts.day ?? 1))
        var zip = Data()
        func append16(_ value: UInt16) {
            var little = value.littleEndian
            withUnsafeBytes(of: &little) { zip.append(contentsOf: $0) }
        }
        func append32(_ value: UInt32) {
            var little = value.littleEndian
            withUnsafeBytes(of: &little) { zip.append(contentsOf: $0) }
        }
        // Local file header
        append32(0x04034B50)
        append16(20); append16(0x0800); append16(0)
        append16(dosTime); append16(dosDate)
        append32(crc); append32(size); append32(size)
        append16(UInt16(nameData.count)); append16(0)
        zip.append(nameData)
        zip.append(content)
        let centralOffset = UInt32(zip.count)
        // Central directory header
        append32(0x02014B50)
        append16(20); append16(20); append16(0x0800); append16(0)
        append16(dosTime); append16(dosDate)
        append32(crc); append32(size); append32(size)
        append16(UInt16(nameData.count))
        append16(0); append16(0); append16(0); append16(0)
        append32(0); append32(0)
        zip.append(nameData)
        let centralSize = UInt32(zip.count) - centralOffset
        // End of central directory
        append32(0x06054B50)
        append16(0); append16(0); append16(1); append16(1)
        append32(centralSize); append32(centralOffset)
        append16(0)
        return zip
    }

    // MARK: Applying a change

    /// Whether a queued message would install a removed face
    /// or select a restricted (Hermès / Apple Watch Ultra)
    /// face. RemoveFace messages are
    /// kept: they are what removes a face from the watch.
    /// SelectFace payloads are the UTF-8 UUID of the target.
    private static func messageMustDrop(
        store: Store, message: [String: Any],
        removedUUIDs: Set<String>) -> Bool {
        let type = (message["message-type"] as? NSNumber)?.intValue
        if type == 3 { return false }
        if let faceUUID = message["face-uuid"] as? String,
           removedUUIDs.contains(faceUUID) {
            return true
        }
        if type == 4, let payloadID = message["payload-id"] as? String {
            let path = messagePayloads + "/" + payloadID + ".data"
            guard let data = readData(store: store, path: path),
                  let uuid = String(data: data, encoding: .utf8)?
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            else { return false }
            return isRestrictedUUID(uuid) || removedUUIDs.contains(uuid)
        }
        return false
    }

    /// Adds and removes faces in one verified change.
    ///
    /// Selecting a restricted face (Hermès / Apple Watch
    /// Ultra) on other hardware has been reported to crash
    /// ClockFace, so faces are only added to the library and
    /// the selected face is always kept on a face that is
    /// not restricted: when a restricted face (or a face
    /// being removed) is currently selected, a SelectFace
    /// for the first unrestricted, non-style-44 face in the
    /// manifest is queued instead. Nothing is written before the backup
    /// is verified, and a failed verification restores the
    /// backup automatically.
    static func apply(store: Store, additions: [WatchFaceAddition],
                      removals: [String]) throws {
        let watchUUID = try findWatchUUID(store: store)
        let library = libraryFaces(watchUUID)
        let sync = syncDirectory(watchUUID)
        let manifestPath = library + "/manifest.plist"
        let sequencePath = library + "/sequence-id.string"
        let selectedPath = library + "/selected-uuid.string"
        let selectedSequencePath =
            library + "/selected-uuid-sequence-id.string"
        let outgoingPath = sync + "/outgoing-messages.plist"

        let manifest = try readManifest(store: store, watchUUID: watchUUID)
        let currentEntries = entries(of: manifest)
        let present = Set(currentEntries.map(\.uuid))
        let added = additions.filter { !present.contains($0.uuid) }
        let removed = removals.filter { present.contains($0) }
        let removedSet = Set(removed)

        let selected = readData(store: store, path: selectedPath)
            .flatMap { String(data: $0, encoding: .utf8) }?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let selectedStyle = currentEntries
            .first { $0.uuid == selected }?.style
        let selectionMustMove = selected.map {
            isRestrictedUUID($0) || removedSet.contains($0)
                || selectedStyle == hermesStyle
        } ?? false

        guard !added.isEmpty || !removed.isEmpty || selectionMustMove
        else {
            throw syncError("変更する項目がありません。",
                        "There is nothing to change.",
                        "没有需要更改的项目。",
                        "No hay nada que cambiar.")
        }

        var newManifest = manifest.filter { entry in
            guard let uuid = entry["uuid"] as? String else { return true }
            return !removedSet.contains(uuid)
        }
        for face in added {
            newManifest.append(["style": NSNumber(value: face.style),
                                "uuid": face.uuid])
        }
        let newEntries = entries(of: newManifest)

        // The face that stays (or becomes) selected is never
        // a restricted face and never a style-44 face.
        var safeUUID: String?
        if selectionMustMove {
            safeUUID = newEntries.first {
                !isRestrictedUUID($0.uuid) && $0.style != hermesStyle
                    && UUID(uuidString: $0.uuid) != nil
            }?.uuid
            guard safeUUID != nil else {
                throw syncError("安全に選択できる文字盤が見つからなかったため、何も変更していません。先にWatchアプリで、エルメスやApple Watch Ultra専用ではない文字盤を選んでから、もう一度試してください。",
                            "No face that is safe to select was found, so nothing was changed. Choose a face that is neither Hermès nor Apple Watch Ultra only in the Watch app first, then try again.",
                            "未找到可安全选择的表盘，因此未做任何更改。请先在 Watch 应用中选择既非 Hermès 也非 Apple Watch Ultra 专用的表盘，然后重试。",
                            "No se encontró una esfera segura para seleccionar, así que no se cambió nada. Elige primero en la app Watch una esfera que no sea Hermès ni exclusiva del Apple Watch Ultra y vuelve a intentarlo.")
            }
        }

        var sequence = readData(store: store, path: sequencePath)
            .flatMap { String(data: $0, encoding: .utf8) }
            .flatMap { Int64($0.trimmingCharacters(
                in: .whitespacesAndNewlines)) } ?? 1
        if sequence <= 0 { sequence = 1 }

        // Files to write (nil deletes the file) and the
        // directories the change creates or removes.
        var writes: [(path: String, data: Data?)] = []
        var touchedDirectories: [String] = []
        for face in added {
            sequence += 1
            let faceDirectory = library + "/Faces/" + face.uuid
            touchedDirectories.append(faceDirectory)
            writes.append((faceDirectory + "/face.json", face.faceJSON))
            writes.append((faceDirectory + "/added-sequence-id.string",
                           Data("\(sequence)".utf8)))
            writes.append(
                (faceDirectory + "/configuration-sequence-id.string",
                 Data("\(sequence)".utf8)))
        }
        for uuid in removed {
            touchedDirectories.append(library + "/Faces/" + uuid)
        }
        sequence += 1
        let sequenceText = "\(sequence)"

        guard PropertyListSerialization.propertyList(
            newManifest, isValidFor: .xml) else {
            throw syncError("編集後の内容が正しいplistにならなかったため、書き込んでいません。",
                        "The edited content was not a valid plist, so it was not written.",
                        "编辑后的内容不是有效的 plist，因此未写入。",
                        "El contenido editado no era un plist válido, así que no se escribió.")
        }
        writes.append((manifestPath, try PropertyListSerialization.data(
            fromPropertyList: newManifest, format: .xml, options: 0)))
        writes.append((sequencePath, Data(sequenceText.utf8)))
        if let safeUUID {
            writes.append((selectedPath, Data(safeUUID.utf8)))
            writes.append((selectedSequencePath, Data(sequenceText.utf8)))
        }

        // Sync queue: keep what is already queued, drop what
        // would install a removed face or select an Hermès
        // face, then queue AddFace, SelectFace, RemoveFace.
        var messages: [[String: Any]] = []
        if let outgoingData = readData(store: store, path: outgoingPath) {
            guard let object = try? PropertyListSerialization
                    .propertyList(from: outgoingData, options: [],
                                  format: nil),
                  let queued = object as? [[String: Any]] else {
                throw syncError("同期キューが読み取れなかったため、何も変更していません。iPhoneを再起動してから、もう一度試してください。",
                            "The sync queue could not be read, so nothing was changed. Restart your iPhone, then try again.",
                            "无法读取同步队列，因此未做任何更改。请重启 iPhone 后重试。",
                            "No se pudo leer la cola de sincronización, así que no se cambió nada. Reinicia el iPhone y vuelve a intentarlo.")
            }
            messages = queued.filter {
                !messageMustDrop(store: store, message: $0,
                                 removedUUIDs: removedSet)
            }
        }
        var queuedPayloads: [(path: String, data: Data)] = []
        for face in added {
            let payloadID = UUID().uuidString
            let payload = zipSingleFile(name: "face.json",
                                        content: face.faceJSON)
            queuedPayloads.append(
                (messagePayloads + "/" + payloadID + ".data", payload))
            messages.append([
                "message-type": NSNumber(value: 0),
                "face-uuid": face.uuid,
                "payload-id": payloadID,
            ])
        }
        if let safeUUID {
            let payloadID = UUID().uuidString
            queuedPayloads.append(
                (messagePayloads + "/" + payloadID + ".data",
                 Data(safeUUID.uppercased().utf8)))
            messages.append([
                "message-type": NSNumber(value: 4),
                "payload-id": payloadID,
            ])
        }
        for uuid in removed {
            messages.append([
                "message-type": NSNumber(value: 3),
                "face-uuid": uuid,
            ])
        }
        guard PropertyListSerialization.propertyList(
            messages, isValidFor: .xml) else {
            throw syncError("同期キューの内容が正しいplistにならなかったため、書き込んでいません。",
                        "The sync queue content was not a valid plist, so it was not written.",
                        "同步队列内容不是有效的 plist，因此未写入。",
                        "El contenido de la cola de sincronización no era un plist válido, así que no se escribió.")
        }
        writes.append((outgoingPath, try PropertyListSerialization.data(
            fromPropertyList: messages, format: .xml, options: 0)))
        for payload in queuedPayloads {
            writes.append((payload.path, payload.data))
        }

        // Back up everything touched before changing
        // anything: the core store files, every file about
        // to be written (new queue payloads are recorded as
        // not existing), and every file inside a face
        // directory about to be removed.
        var backupPaths = [manifestPath, sequencePath, selectedPath,
                           selectedSequencePath, outgoingPath]
        backupPaths += writes.map(\.path)
        for uuid in removed {
            backupPaths += filesUnder(
                store: store, directory: library + "/Faces/" + uuid)
        }
        let backup = try makeBackup(
            store: store, paths: backupPaths,
            directories: touchedDirectories, safety: false)

        do {
            for write in writes {
                let parent = (write.path as NSString)
                    .deletingLastPathComponent
                try store.withAccessPath(parent) {
                    if let data = write.data {
                        try FileManager.default.createDirectory(
                            atPath: parent,
                            withIntermediateDirectories: true)
                        try data.write(to: URL(fileURLWithPath: write.path))
                    } else if FileManager.default.fileExists(
                        atPath: write.path) {
                        try FileManager.default.removeItem(
                            atPath: write.path)
                    }
                }
            }
            for uuid in removed {
                let faceDirectory = library + "/Faces/" + uuid
                try store.withAccessPath(library + "/Faces") {
                    if FileManager.default.fileExists(atPath: faceDirectory) {
                        try FileManager.default.removeItem(
                            atPath: faceDirectory)
                    }
                }
            }
            try verify(store: store, watchUUID: watchUUID,
                       added: added, removed: removed,
                       safeUUID: safeUUID, sequenceText: sequenceText,
                       messages: messages, payloads: queuedPayloads)
        } catch {
            // Automatic rollback from the verified backup.
            do {
                try restoreEntries(store: store, record: backup)
            } catch {
                throw syncError("変更を確認できず、元の状態への復元もできませんでした。この画面の「変更前の状態に戻す」を試してください。",
                            "The change could not be confirmed, and restoring the previous state also failed. Try “Restore the Previous State” on this screen.",
                            "无法确认更改，恢复原状也失败。请尝试此画面的“恢复更改前的状态”。",
                            "No se pudo confirmar el cambio y tampoco se pudo restaurar el estado anterior. Prueba «Restaurar el estado anterior» en esta pantalla.")
            }
            if (error as NSError).code == -60 {
                throw error
            }
            throw syncError("変更を書き込んだあとに確認できませんでした。元の状態に戻しました。",
                        "The change could not be confirmed after writing. The previous state has been restored.",
                        "写入后无法确认更改。已恢复原状。",
                        "No se pudo confirmar el cambio tras escribirlo. Se restauró el estado anterior.")
        }
    }

    /// Reads the store back and checks every part of the
    /// change landed: manifest, sequence, selection, queue
    /// and payloads, added face files, removed directories.
    private static func verify(
        store: Store, watchUUID: String,
        added: [WatchFaceAddition], removed: [String],
        safeUUID: String?, sequenceText: String,
        messages: [[String: Any]],
        payloads: [(path: String, data: Data)]) throws {
        let library = libraryFaces(watchUUID)
        let failure = syncError("変更を書き込んだあとに確認できませんでした。元の状態に戻しました。",
                            "The change could not be confirmed after writing. The previous state has been restored.",
                            "写入后无法确认更改。已恢复原状。",
                            "No se pudo confirmar el cambio tras escribirlo. Se restauró el estado anterior.")
        let manifest = try readManifest(store: store, watchUUID: watchUUID)
        let current = entries(of: manifest)
        for face in added {
            guard current.contains(where: {
                $0.uuid == face.uuid && $0.style == face.style
            }) else { throw failure }
            guard readData(store: store,
                           path: library + "/Faces/" + face.uuid
                               + "/face.json") == face.faceJSON
            else { throw failure }
        }
        for uuid in removed {
            guard !current.contains(where: { $0.uuid == uuid })
            else { throw failure }
            guard !directoryExists(
                store: store, path: library + "/Faces/" + uuid)
            else { throw failure }
        }
        let sequence = readData(store: store,
                                path: library + "/sequence-id.string")
            .flatMap { String(data: $0, encoding: .utf8) }?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard sequence == sequenceText else { throw failure }
        if let safeUUID {
            let selected = readData(
                store: store, path: library + "/selected-uuid.string")
                .flatMap { String(data: $0, encoding: .utf8) }?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard selected == safeUUID else { throw failure }
        }
        let outgoingPath = syncDirectory(watchUUID)
            + "/outgoing-messages.plist"
        guard let outgoingData = readData(store: store, path: outgoingPath),
              let object = try? PropertyListSerialization.propertyList(
                from: outgoingData, options: [], format: nil),
              let queued = object as? [[String: Any]],
              queued.count == messages.count else { throw failure }
        for payload in payloads {
            guard readData(store: store, path: payload.path) == payload.data
            else { throw failure }
        }
    }
}

// MARK: - Shared screen pieces

/// Runs one Watch face action off the main actor and reports
/// the outcome in plain language. Watch changes are not
/// recorded into the iPhone-side history, backups, profiles
/// or setting codes.
@MainActor
private final class WatchFaceRunner: ObservableObject {
    @Published var busy = false
    @Published var message: String?
    /// Whether the last finished run succeeded. Toggle
    /// screens keep their staged selection as the applied
    /// state after a verified write, instead of reloading
    /// from disk and risking a switch visibly returning.
    @Published var lastSucceeded = false

    func run(success: String,
             _ work: @escaping () throws -> Void) {
        guard !busy else { return }
        busy = true
        message = nil
        lastSucceeded = false
        Task.detached(priority: .userInitiated) {
            do {
                try work()
                await MainActor.run {
                    self.lastSucceeded = true
                    self.message = success
                    self.busy = false
                }
            } catch {
                await MainActor.run {
                    self.lastSucceeded = false
                    self.message = localizedFailureText(error)
                    self.busy = false
                }
            }
        }
    }
}

/// One header for both Watch face screens: icon plate,
/// explanation button, what the screen can do, the
/// automatic Watch-only backup, how to restore, the red
/// warning, and the lock banner while locked.
private struct WatchFaceHeaderSection: View {
    @EnvironmentObject var store: Store
    let title: String
    let detail: String
    let symbol: String
    let color: IconColor
    let what: String

    private var locked: Bool { !store.dangerousEditingEnabled }

    var body: some View {
        Section {
            HStack(spacing: DS.rowSpacing) {
                RowLabel(title: title, detail: detail,
                         symbol: symbol, color: color)
                InfoButton(title: title,
                           message: what + "\n\n" + CL(
                            "変更する前に自動でバックアップを作成し、この画面の「変更前の状態に戻す」から元に戻せます。バックアップはApple Watch専用の場所に置かれ、iPhone側のバックアップやプロファイル、設定コードとは混ざりません。実機確認はまだのため、効かない場合があります。",
                            "A backup is created automatically before each change and can be restored with “Restore the Previous State” on this screen. Backups are kept in a place dedicated to Apple Watch and never mix with iPhone backups, profiles or setting codes. This has not yet been confirmed on a real device, so it may not work.",
                            "每次更改前都会自动创建备份，并可通过此画面的“恢复更改前的状态”恢复。备份存放在 Apple Watch 专用位置，不会与 iPhone 的备份、描述文件或设置代码混在一起。尚未在真机上确认，因此可能无效。",
                            "Se crea una copia automáticamente antes de cada cambio y se puede restaurar con «Restaurar el estado anterior» en esta pantalla. Las copias se guardan en un lugar dedicado al Apple Watch y nunca se mezclan con las copias, perfiles o códigos de ajuste del iPhone. Aún no se ha confirmado en un dispositivo real, por lo que puede no surtir efecto."),
                           caution: true)
            }
            Text(what)
                .fixedSize(horizontal: false, vertical: true)
            Text(CL("変更する前に自動でバックアップを作成します。元に戻すときは、この画面下部の「変更前の状態に戻す」を使ってください。実機確認はまだのため、効かない場合があります。",
                    "A backup is created automatically before each change. To undo, use “Restore the Previous State” at the bottom of this screen. This has not yet been confirmed on a real device, so it may not work.",
                    "每次更改前都会自动创建备份。需要撤销时，请使用此画面底部的“恢复更改前的状态”。尚未在真机上确认，因此可能无效。",
                    "Se crea una copia automáticamente antes de cada cambio. Para deshacerlo, usa «Restaurar el estado anterior» al final de esta pantalla. Aún no se ha confirmado en un dispositivo real, por lo que puede no surtir efecto."))
                .font(.footnote).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: DS.rowSpacing) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.red)
                Text(CL("危険な項目です。文字盤の同期や表示が崩れる場合があります。変更前のバックアップから戻せることを確認してから使ってください。",
                        "This is a dangerous item. Face syncing or display may break. Make sure you can restore from the pre-change backup before using it.",
                        "这是危险项目。表盘同步或显示可能异常。使用前请确认可以从更改前的备份恢复。",
                        "Este es un elemento peligroso. La sincronización o la presentación de esferas puede romperse. Comprueba que puedes restaurar la copia previa antes de usarlo."))
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if locked { CandidateLockBanner() }
        }
    }
}

/// Restore is always allowed, even while dangerous editing
/// is locked: locking must never trap anyone in a changed
/// state. Shows the newest Watch backup's date, asks for
/// confirmation first, and is disabled when none exists.
private struct WatchFaceRestoreSection: View {
    @EnvironmentObject var store: Store
    @ObservedObject var runner: WatchFaceRunner
    @State private var latest: WatchFaceSyncEngine.BackupRecord?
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
        } header: {
            Text(CL("元に戻す", "Restore", "恢复", "Restaurar"))
        } footer: {
            Text(CL("バックアップはApple Watch専用の場所に置かれ、iPhone側のバックアップやプロファイル、設定コードとは混ざりません。",
                    "Backups are kept in a place dedicated to Apple Watch and never mix with iPhone backups, profiles or setting codes.",
                    "备份存放在 Apple Watch 专用位置，不会与 iPhone 的备份、描述文件或设置代码混在一起。",
                    "Las copias se guardan en un lugar dedicado al Apple Watch y nunca se mezclan con las copias, perfiles o códigos de ajuste del iPhone."))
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
                let store = self.store
                runner.run(success: CL(
                    "元に戻しました。iPhoneを再起動してから、Apple Watchを近くに置いてロックを解除し、Watchアプリを開いてください。",
                    "Restored. Restart your iPhone, then keep your Apple Watch nearby and unlocked and open the Watch app.",
                    "已恢复。请重启 iPhone，然后将 Apple Watch 放在附近并解锁，打开 Watch 应用。",
                    "Restaurado. Reinicia el iPhone, mantén el Apple Watch cerca y desbloqueado y abre la app Watch.")) {
                    _ = try WatchFaceSyncEngine.restoreLatest(store: store)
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
        latest = WatchFaceSyncEngine.latestBackup()
    }
}

/// What to do after applying, and what to do when it does
/// not work, up to unpairing as the last resort.
private struct WatchFaceGuideSections: View {
    var body: some View {
        Section {
            Label(CL("iPhoneを再起動してから、Apple Watchを近くに置いてロックを解除し、Watchアプリを開いてください。同期の仕組みが再起動し、変更がApple Watchへ送られます。",
                     "Restart your iPhone, then keep your Apple Watch nearby and unlocked and open the Watch app. The sync service restarts and the change is sent to your Apple Watch.",
                     "请重启 iPhone，然后将 Apple Watch 放在附近并解锁，打开 Watch 应用。同步服务会重新启动，更改会发送到 Apple Watch。",
                     "Reinicia el iPhone, mantén el Apple Watch cerca y desbloqueado y abre la app Watch. El servicio de sincronización se reinicia y el cambio se envía al Apple Watch."),
                  systemImage: "arrow.clockwise")
                .fixedSize(horizontal: false, vertical: true)
            Label(CL("うまく同期しない場合は、iPhoneでiCloud Driveが有効になっているか確認してください。有効化が必要な場合があります。",
                     "If syncing does not work, check that iCloud Drive is turned on on your iPhone. Turning it on may be required.",
                     "如果无法同步，请确认 iPhone 上已打开 iCloud 云盘。可能需要打开它。",
                     "Si la sincronización no funciona, comprueba que iCloud Drive está activado en el iPhone. Puede ser necesario activarlo."),
                  systemImage: "icloud")
                .fixedSize(horizontal: false, vertical: true)
        } header: {
            Text(CL("適用後の手順", "After Applying",
                    "应用后的步骤", "Después de aplicar"))
        }
        Section {
            Label(CL("まず、Watchアプリで別の文字盤を選んでください。表示が戻る場合があります。",
                     "First, choose a different face in the Watch app. The display may recover.",
                     "首先，在 Watch 应用中选择另一个表盘。显示可能会恢复。",
                     "Primero, elige otra esfera en la app Watch. La pantalla puede recuperarse."),
                  systemImage: "applewatch")
                .fixedSize(horizontal: false, vertical: true)
            Label(CL("次に、iPhoneとApple Watchを再起動してください。",
                     "Next, restart both your iPhone and your Apple Watch.",
                     "接下来，重启 iPhone 和 Apple Watch。",
                     "Después, reinicia el iPhone y el Apple Watch."),
                  systemImage: "arrow.clockwise")
                .fixedSize(horizontal: false, vertical: true)
            Label(CL("それでも戻らない場合は、iPhoneのWatchアプリからペアリングを解除してください。Apple Watchは初期化され、データが消えます。ペアリング解除の前にApple Watchのバックアップが自動で作られるので、再ペアリングのときにそのバックアップから復元できます。",
                     "If it still does not recover, unpair from the Watch app on your iPhone. Your Apple Watch is erased and its data is deleted. A backup of your Apple Watch is created automatically before unpairing, so you can restore from it when you pair again.",
                     "如果仍未恢复，请从 iPhone 的 Watch 应用中取消配对。Apple Watch 会被抹掉，数据会消失。取消配对前会自动创建 Apple Watch 的备份，重新配对时可以从该备份恢复。",
                     "Si aun así no se recupera, desenlaza desde la app Watch del iPhone. El Apple Watch se borra y sus datos se eliminan. Antes de desenlazar se crea automáticamente una copia del Apple Watch, así que podrás restaurarla al enlazarlo de nuevo."),
                  systemImage: "exclamationmark.triangle")
                .fixedSize(horizontal: false, vertical: true)
        } header: {
            Text(CL("うまくいかないとき", "If Something Goes Wrong",
                    "出现问题时", "Si algo sale mal"))
        }
    }
}

// MARK: - Hermès faces

struct WatchHermesFacesView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WatchFaceRunner()
    @State private var states: [String: Bool] = [:]
    @State private var appliedStates: [String: Bool] = [:]
    @State private var loading = true
    @State private var reloading = false
    @State private var watchFound = false
    @State private var selectedIsHermes = false
    @State private var loadError: String?
    @State private var loadGeneration = 0
    @State private var awaitingApply = false

    private var locked: Bool { !store.dangerousEditingEnabled }

    private struct Face: Identifiable {
        let uuid: String
        let title: String
        let detail: String
        let explanation: String
        var id: String { uuid }
    }

    private var faces: [Face] {
        [
            Face(uuid: WatchFaceSyncEngine.hermes2025WatchOS26UUID,
                 title: CL("エルメス Faubourg Party（watchOS 26）",
                           "Hermès Faubourg Party (watchOS 26)",
                           "Hermès Faubourg Party（watchOS 26）",
                           "Hermès Faubourg Party (watchOS 26)"),
                 detail: CL("watchOS 26ではこちらを使います",
                            "Use this one on watchOS 26",
                            "watchOS 26 请使用此表盘",
                            "Usa esta en watchOS 26"),
                 explanation: CL("エルメス Faubourg Partyを、watchOS 26用の文字盤としてiPhone側の同期を使ってApple Watchの文字盤ライブラリへ送ります。watchOS 27用の文字盤はwatchOS 26では表示されません。選択中の文字盤にはしません。適用後はiPhoneを再起動し、アナログ文字盤を選んでからこの文字盤を選んでください。実機確認はまだのため、表示されない場合があります。",
                                 "Sends Hermès Faubourg Party to your Apple Watch face library through iPhone-side sync, using the watchOS 26 face. The watchOS 27 face does not appear on watchOS 26. It is not made the selected face. After applying, restart your iPhone, choose an analogue face first, then choose this face. This has not yet been confirmed on a real device, so it may not appear.",
                                 "通过 iPhone 侧同步将 Hermès Faubourg Party 作为 watchOS 26 表盘发送到 Apple Watch 表盘图库。watchOS 27 表盘不会在 watchOS 26 上显示。不会将其设为当前表盘。应用后请重启 iPhone，先选择模拟表盘，再选择此表盘。尚未在真机上确认，因此可能不会显示。",
                                 "Envía Hermès Faubourg Party a la galería de esferas del Apple Watch mediante la sincronización del iPhone, usando la esfera de watchOS 26. La esfera de watchOS 27 no aparece en watchOS 26. No se convierte en la esfera seleccionada. Tras aplicar, reinicia el iPhone, elige primero una esfera analógica y luego esta esfera. Aún no se ha confirmado en un dispositivo real, por lo que puede no aparecer.")),
        ]
    }

    private var toggleChanges: Int {
        faces.filter {
            (states[$0.uuid] ?? false) != (appliedStates[$0.uuid] ?? false)
        }.count
    }

    /// Moving the selection away from an Hermès face is a
    /// change of its own, so it can be applied even when no
    /// switch was flipped.
    private var changeCount: Int {
        guard watchFound, !locked else { return 0 }
        if toggleChanges > 0 { return toggleChanges }
        return selectedIsHermes ? 1 : 0
    }

    var body: some View {
        List {
            WatchFaceHeaderSection(
                title: CL("エルメス文字盤", "Hermès Faces",
                          "Hermès 表盘", "Esferas Hermès"),
                detail: CL("iPhone側の同期でApple Watchへ送ります",
                           "Sent to Apple Watch through iPhone-side sync",
                           "通过 iPhone 侧同步发送到 Apple Watch",
                           "Se envían al Apple Watch desde el iPhone"),
                symbol: "applewatch", color: .orange,
                what: CL("エルメス文字盤を、iPhone側の同期を使ってApple Watchの文字盤ライブラリへ追加したり、ライブラリから外したりします。トグルを選んで、下の「適用する」を押してください。",
                         "Add Hermès faces to your Apple Watch face library, or remove them from it, through iPhone-side sync. Choose switches, then tap Apply below.",
                         "通过 iPhone 侧同步将 Hermès 表盘添加到 Apple Watch 表盘图库，或从中移除。请选择开关，然后点按下方“应用”。",
                         "Añade esferas Hermès a la galería del Apple Watch, o quítalas, mediante la sincronización del iPhone. Elige interruptores y toca Aplicar abajo."))
            Section {
                if loading || reloading {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("文字盤ライブラリを読み込んでいます…",
                                "Loading the face library…",
                                "正在读取表盘图库…",
                                "Cargando la galería de esferas…"))
                            .foregroundStyle(.secondary)
                    }
                }
                if let loadError, !loading {
                    Text(loadError)
                        .foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }
                ForEach(faces) { face in
                    HStack(spacing: DS.rowSpacing) {
                        RowLabel(title: face.title, detail: face.detail,
                                 symbol: "applewatch", color: .orange)
                        InfoButton(
                            title: face.title,
                            message: face.explanation + "\n\n" + CL(
                                "エルメス文字盤を選択すると、文字盤の表示がクラッシュするという報告があります。そのため、選択中の文字盤はエルメス以外に保ちます。",
                                "Selecting an Hermès face has been reported to crash the clock face display, so the selected face is kept on a non-Hermès face.",
                                "有报告称选择 Hermès 表盘会使表盘显示崩溃，因此当前表盘保持为非 Hermès 表盘。",
                                "Se ha informado de que seleccionar una esfera Hermès hace que la pantalla de la esfera se cierre, así que la esfera seleccionada se mantiene en una que no sea Hermès."),
                            caution: true)
                        Toggle(face.title, isOn: Binding(
                            get: { states[face.uuid] ?? false },
                            set: { set(face, on: $0) }))
                            .labelsHidden()
                            .fixedSize()
                            .disabled(locked || loading || reloading
                                      || runner.busy || !watchFound)
                    }
                }
                if selectedIsHermes {
                    HStack(spacing: DS.rowSpacing) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                        Text(CL("現在、エルメス文字盤が選択されています。適用すると、選択中の文字盤はエルメス以外の文字盤へ移されます。",
                                "An Hermès face is currently selected. Applying moves the selection to a non-Hermès face.",
                                "当前选择的是 Hermès 表盘。应用后，当前表盘会切换到非 Hermès 表盘。",
                                "Ahora está seleccionada una esfera Hermès. Al aplicar, la selección pasará a una esfera que no sea Hermès."))
                            .foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            } header: {
                Text(CL("エルメス文字盤", "Hermès Faces",
                        "Hermès 表盘", "Esferas Hermès"))
            } footer: {
                Text(CL("watchOS 26では「エルメス Faubourg Party（watchOS 26）」が表示される可能性があります。エルメス文字盤を選択すると、文字盤の表示がクラッシュするという報告があります。そのため、この画面では文字盤ライブラリへ追加だけを行い、選択中の文字盤はエルメス以外に保ちます。Apple Watch Ultra専用文字盤は「Apple Watch Ultra文字盤」の画面で扱います。",
                        "On watchOS 26, “Hermès Faubourg Party (watchOS 26)” may appear. Selecting an Hermès face has been reported to crash the clock face display. This screen therefore only adds faces to the library and keeps the selected face on a non-Hermès face. Apple Watch Ultra faces are handled on the “Apple Watch Ultra Faces” screen.",
                        "在 watchOS 26 上，“Hermès Faubourg Party（watchOS 26）”可能显示。有报告称选择 Hermès 表盘会使表盘显示崩溃。因此，此画面只将表盘添加到图库，并使当前表盘保持为非 Hermès 表盘。Apple Watch Ultra 专用表盘在“Apple Watch Ultra 表盘”画面处理。",
                        "En watchOS 26, puede aparecer «Hermès Faubourg Party (watchOS 26)». Se ha informado de que seleccionar una esfera Hermès hace que la pantalla de la esfera se cierre. Por eso, esta pantalla solo añade esferas a la galería y mantiene seleccionada una esfera que no sea Hermès. Las esferas exclusivas del Apple Watch Ultra se tratan en la pantalla «Esferas del Apple Watch Ultra»."))
            }
            WatchFaceGuideSections()
            WatchFaceRestoreSection(runner: runner)
        }
        .listStyle(.insetGrouped)
        .navigationTitle(CL("エルメス文字盤", "Hermès Faces",
                            "Hermès 表盘", "Esferas Hermès"))
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                CandidateBarMessage(message: runner.message)
                ToggleApplyBar(changeCount: changeCount,
                               busy: runner.busy,
                               onClear: { states = appliedStates },
                               onApply: apply)
            }
        }
        .onAppear { if loading { load() } }
        .onChange(of: runner.busy) { if !$0 { finished() } }
    }

    /// After a verified apply, the staged selection is the
    /// applied state; reloading from disk could only make a
    /// switch look as if it returned on its own. A failed
    /// apply (or a restore) reloads the real state instead,
    /// with the result shown in the bar above. While
    /// reloading, switches keep their current appearance.
    private func finished() {
        if awaitingApply && runner.lastSucceeded {
            appliedStates = states
            selectedIsHermes = false
        } else {
            load()
        }
        awaitingApply = false
    }

    private func load() {
        reloading = true
        loadGeneration += 1
        let generation = loadGeneration
        let store = self.store
        let uuids = faces.map(\.uuid)
        Task.detached(priority: .userInitiated) {
            do {
                let state = try WatchFaceSyncEngine.loadState(store: store)
                var result: [String: Bool] = [:]
                for uuid in uuids {
                    result[uuid] = state.contains(uuid)
                }
                let selectedIsHermes = state.selectedIsHermes
                await MainActor.run {
                    guard generation == loadGeneration else { return }
                    states = result
                    appliedStates = result
                    watchFound = true
                    self.selectedIsHermes = selectedIsHermes
                    loadError = nil
                    loading = false
                    reloading = false
                }
            } catch {
                await MainActor.run {
                    guard generation == loadGeneration else { return }
                    watchFound = false
                    loadError = localizedFailureText(error)
                    loading = false
                    reloading = false
                }
            }
        }
    }

    /// Switches only stage a selection; nothing is written
    /// until Apply in the bar below is tapped.
    private func set(_ face: Face, on: Bool) {
        guard !runner.busy, !loading, !reloading, !locked else { return }
        states[face.uuid] = on
    }

    private func apply() {
        guard changeCount > 0 else { return }
        var additions: [WatchFaceAddition] = []
        var removals: [String] = []
        for face in faces {
            let wanted = states[face.uuid] ?? false
            let applied = appliedStates[face.uuid] ?? false
            if wanted && !applied {
                additions.append(
                    WatchFaceSyncEngine.hermesAddition(uuid: face.uuid))
            } else if !wanted && applied {
                removals.append(face.uuid)
            }
        }
        awaitingApply = true
        let store = self.store
        runner.run(success: CL(
            "エルメス文字盤の変更を同期キューへ入れました。iPhoneを再起動してから、Apple Watchを近くに置いてロックを解除し、Watchアプリを開いてください。",
            "The Hermès face change is in the sync queue. Restart your iPhone, then keep your Apple Watch nearby and unlocked and open the Watch app.",
            "Hermès 表盘更改已加入同步队列。请重启 iPhone，然后将 Apple Watch 放在附近并解锁，打开 Watch 应用。",
            "El cambio de esferas Hermès está en la cola de sincronización. Reinicia el iPhone, mantén el Apple Watch cerca y desbloqueado y abre la app Watch.")) {
            try WatchFaceSyncEngine.apply(
                store: store, additions: additions, removals: removals)
        }
    }
}

// MARK: - Apple Watch Ultra and (RED) preset faces

/// Preset faces added through the same sync queue as the
/// Hermès faces: Apple Watch Ultra faces (Wayfinder,
/// Modular Ultra, Waypoint) and the (RED) collection.
/// Toggles only stage a selection; the bottom Apply bar
/// writes, with the same automatic Watch-only backup,
/// read-back verification, rollback and restore as every
/// other Watch face change. Faces are added to the library
/// only and are never made the selected face.
struct WatchPresetFacesView: View {
    enum Kind { case ultra, red }
    let kind: Kind

    @EnvironmentObject var store: Store
    @StateObject private var runner = WatchFaceRunner()
    @State private var states: [String: Bool] = [:]
    @State private var appliedStates: [String: Bool] = [:]
    @State private var loading = true
    @State private var reloading = false
    @State private var watchFound = false
    @State private var selectedIsRestricted = false
    @State private var loadError: String?
    @State private var loadGeneration = 0
    @State private var awaitingApply = false

    private var locked: Bool { !store.dangerousEditingEnabled }

    private struct Face: Identifiable {
        let preset: WatchFaceSyncEngine.Preset
        let title: String
        let detail: String
        let explanation: String
        var id: String { preset.uuid }
    }

    private var title: String {
        switch kind {
        case .ultra:
            return CL("Apple Watch Ultra文字盤",
                      "Apple Watch Ultra Faces",
                      "Apple Watch Ultra 表盘",
                      "Esferas del Apple Watch Ultra")
        case .red:
            return CL("(RED)文字盤", "(RED) Faces",
                      "(RED) 表盘", "Esferas (RED)")
        }
    }

    private var color: IconColor {
        switch kind {
        case .ultra: return .indigo
        case .red: return .red
        }
    }

    private var what: String {
        switch kind {
        case .ultra:
            return CL("Apple Watch Ultra専用文字盤（Wayfinder、Modular Ultra、Waypoint）を、iPhone側の同期を使ってApple Watchの文字盤ライブラリへ追加したり、ライブラリから外したりします。トグルを選んで、下の「適用する」を押してください。",
                      "Add Apple Watch Ultra faces (Wayfinder, Modular Ultra and Waypoint) to your Apple Watch face library, or remove them from it, through iPhone-side sync. Choose switches, then tap Apply below.",
                      "通过 iPhone 侧同步将 Apple Watch Ultra 专用表盘（Wayfinder、Modular Ultra、Waypoint）添加到 Apple Watch 表盘图库，或从中移除。请选择开关，然后点按下方“应用”。",
                      "Añade esferas exclusivas del Apple Watch Ultra (Wayfinder, Modular Ultra y Waypoint) a la galería del Apple Watch, o quítalas, mediante la sincronización del iPhone. Elige interruptores y toca Aplicar abajo.")
        case .red:
            return CL("(RED)コレクションの文字盤を、Appleの公式ファイルを取得してiPhone側の同期でApple Watchの文字盤ライブラリへ追加したり、ライブラリから外したりします。トグルを選んで、下の「適用する」を押してください。",
                      "Add faces from the (RED) collection to your Apple Watch face library, or remove them from it, by downloading Apple's official files and sending them through iPhone-side sync. Choose switches, then tap Apply below.",
                      "获取 Apple 官方文件，通过 iPhone 侧同步将 (RED) 系列的表盘添加到 Apple Watch 表盘图库，或从中移除。请选择开关，然后点按下方“应用”。",
                      "Añade esferas de la colección (RED) a la galería del Apple Watch, o quítalas, descargando los archivos oficiales de Apple y enviándolos mediante la sincronización del iPhone. Elige interruptores y toca Aplicar abajo.")
        }
    }

    private var footer: String {
        switch kind {
        case .ultra:
            return CL("Wayfinder、Modular Ultra、WaypointはApple Watch Ultra専用文字盤です。Apple Watch SE 2 / watchOS 26では、文字盤ライブラリへ追加できても表示されない可能性があります。同期で追加するための識別子が確認できていない文字盤は、推測で書き込まず、理由を表示して何も変更しません。.watchfaceファイルがある場合は「文字盤ファイルの取り込み」から同期キューへ追加できます。選択中の文字盤は、エルメスやApple Watch Ultra専用ではない文字盤に保ちます。",
                      "Wayfinder, Modular Ultra and Waypoint are Apple Watch Ultra faces. On Apple Watch SE 2 / watchOS 26 they may not display even when they reach the face library. A face whose identifier for syncing has not been verified is never written from a guess; the reason is shown and nothing is changed. If you have a .watchface file, it can be added to the sync queue from “Import a Watch Face File”. The selected face is kept on a face that is neither Hermès nor Apple Watch Ultra only.",
                      "Wayfinder、Modular Ultra、Waypoint 是 Apple Watch Ultra 专用表盘。在 Apple Watch SE 2 / watchOS 26 上，即使进入表盘图库也可能无法显示。尚未确认同步标识符的表盘不会凭推测写入，而是显示原因且不做任何更改。如果有 .watchface 文件，可从“导入表盘文件”加入同步队列。当前表盘保持为既非 Hermès 也非 Apple Watch Ultra 专用的表盘。",
                      "Wayfinder, Modular Ultra y Waypoint son esferas exclusivas del Apple Watch Ultra. En el Apple Watch SE 2 / watchOS 26 pueden no mostrarse aunque lleguen a la galería. Una esfera cuyo identificador de sincronización no se ha verificado nunca se escribe desde una suposición; se muestra el motivo y no se cambia nada. Si tienes un archivo .watchface, puede añadirse a la cola de sincronización desde «Importar un archivo de esfera». La esfera seleccionada se mantiene en una que no sea Hermès ni exclusiva del Apple Watch Ultra.")
        case .red:
            return CL("(RED)文字盤は、watchOSにある文字盤の色やスタイルを設定した公式プリセットです。Appleの案内では、iOS 26以降と、Apple Watch SE（第2世代）以降・Apple Watch Series 6以降・Apple Watch Ultra以降のwatchOS 11以降が対応しており、Apple Watch SE 2 / watchOS 26でも表示できます。ただし、この画面からの同期追加は実機確認がまだのため、表示されない場合があります。スタイルを判定できない場合は、Watchアプリの文字盤ギャラリーで同じ文字盤を先に1つ追加してください。文字盤ライブラリへ追加だけを行い、選択中の文字盤にはしません。",
                      "(RED) faces are official presets that set the colors and style of faces already in watchOS. Apple states the requirement as iOS 26 or later and watchOS 11 or later on Apple Watch SE (2nd generation) or later, Apple Watch Series 6 or later, or Apple Watch Ultra or later, so they display on Apple Watch SE 2 / watchOS 26. Adding them by sync from this screen has not yet been confirmed on a real device, so they may not appear. If a face's style cannot be determined, add the same face once from the Face Gallery in the Watch app first. Faces are only added to the library and are not made the selected face.",
                      "(RED) 表盘是设置了 watchOS 现有表盘颜色与样式的官方预设。Apple 说明的要求是 iOS 26 或更高版本，以及 Apple Watch SE（第 2 代）或更高、Apple Watch Series 6 或更高、Apple Watch Ultra 或更高机型上的 watchOS 11 或更高版本，因此可在 Apple Watch SE 2 / watchOS 26 上显示。不过，从此画面通过同步添加尚未在真机上确认，可能不会显示。如果无法判定样式，请先在 Watch 应用的表盘图库中添加一次相同表盘。只将表盘添加到图库，不会将其设为当前表盘。",
                      "Las esferas (RED) son preajustes oficiales que fijan los colores y el estilo de esferas ya presentes en watchOS. Apple indica como requisito iOS 26 o posterior y watchOS 11 o posterior en el Apple Watch SE (2.ª generación) o posterior, el Apple Watch Series 6 o posterior o el Apple Watch Ultra o posterior, así que se muestran en el Apple Watch SE 2 / watchOS 26. Añadirlas por sincronización desde esta pantalla aún no se ha confirmado en un dispositivo real, por lo que pueden no aparecer. Si no se puede determinar el estilo de una esfera, añade primero la misma esfera una vez desde la galería de esferas de la app Watch. Las esferas solo se añaden a la galería y no se convierten en la seleccionada.")
        }
    }

    private var faces: [Face] {
        switch kind {
        case .ultra:
            let detail = CL("Apple Watch Ultra専用",
                            "Apple Watch Ultra only",
                            "Apple Watch Ultra 专用",
                            "Solo Apple Watch Ultra")
            let names = ["Wayfinder", "Modular Ultra", "Waypoint"]
            return zip(WatchFaceSyncEngine.ultraPresets, names)
                .map { preset, name in
                    Face(preset: preset, title: name, detail: detail,
                         explanation: CL("\(name)はApple Watch Ultra専用文字盤です。iPhone側の同期を使って文字盤ライブラリへ追加します。Apple Watch SE 2 / watchOS 26では表示されない可能性があります。選択中の文字盤にはしません。実機確認はまだです。",
                                         "\(name) is an Apple Watch Ultra face. It is added to the face library through iPhone-side sync. On Apple Watch SE 2 / watchOS 26 it may not display. It is not made the selected face. This has not yet been confirmed on a real device.",
                                         "\(name) 是 Apple Watch Ultra 专用表盘。通过 iPhone 侧同步添加到表盘图库。在 Apple Watch SE 2 / watchOS 26 上可能无法显示。不会将其设为当前表盘。尚未在真机上确认。",
                                         "\(name) es una esfera exclusiva del Apple Watch Ultra. Se añade a la galería mediante la sincronización del iPhone. En el Apple Watch SE 2 / watchOS 26 puede no mostrarse. No se convierte en la esfera seleccionada. Aún no se ha confirmado en un dispositivo real."))
                }
        case .red:
            let detail = CL("(RED)コレクション",
                            "(RED) collection",
                            "(RED) 系列",
                            "Colección (RED)")
            let names = ["Exactograph", "Flux", "Reflections",
                         "World Time", "Stripes", "Metropolitan",
                         "Typograph", "Solar Analog"]
            return zip(WatchFaceSyncEngine.redPresets, names)
                .map { preset, name in
                    Face(preset: preset,
                         title: "(RED) \(name)", detail: detail,
                         explanation: CL("(RED) \(name)は、\(name)の色やスタイルを設定した公式プリセットです。Appleの公式ファイルを取得し、iPhone側の同期を使って文字盤ライブラリへ追加します。Apple Watch SE 2 / watchOS 26は公式に対応していますが、この画面からの同期追加は実機確認がまだです。選択中の文字盤にはしません。",
                                         "(RED) \(name) is an official preset that sets the colors and style of \(name). Apple's official file is downloaded and added to the face library through iPhone-side sync. Apple Watch SE 2 / watchOS 26 is officially supported, but adding by sync from this screen has not yet been confirmed on a real device. It is not made the selected face.",
                                         "(RED) \(name) 是设置了 \(name) 颜色与样式的官方预设。获取 Apple 官方文件，通过 iPhone 侧同步添加到表盘图库。Apple Watch SE 2 / watchOS 26 官方支持，但从此画面通过同步添加尚未在真机上确认。不会将其设为当前表盘。",
                                         "(RED) \(name) es un preajuste oficial que fija los colores y el estilo de \(name). Se descarga el archivo oficial de Apple y se añade a la galería mediante la sincronización del iPhone. El Apple Watch SE 2 / watchOS 26 tiene soporte oficial, pero añadirlo por sincronización desde esta pantalla aún no se ha confirmado en un dispositivo real. No se convierte en la esfera seleccionada."))
                }
        }
    }

    private var toggleChanges: Int {
        faces.filter {
            (states[$0.preset.uuid] ?? false)
                != (appliedStates[$0.preset.uuid] ?? false)
        }.count
    }

    /// Moving the selection away from a restricted face is
    /// a change of its own on the Ultra screen, so it can be
    /// applied even when no switch was flipped.
    private var changeCount: Int {
        guard watchFound, !locked else { return 0 }
        if toggleChanges > 0 { return toggleChanges }
        return kind == .ultra && selectedIsRestricted ? 1 : 0
    }

    var body: some View {
        List {
            WatchFaceHeaderSection(
                title: title,
                detail: CL("同期でApple Watchへ追加します",
                           "Add to Apple Watch by sync",
                           "通过同步添加到 Apple Watch",
                           "Añadir al Apple Watch por sincronización"),
                symbol: "applewatch", color: color, what: what)
            Section {
                if loading || reloading {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("文字盤ライブラリを読み込んでいます…",
                                "Loading the face library…",
                                "正在读取表盘图库…",
                                "Cargando la galería de esferas…"))
                            .foregroundStyle(.secondary)
                    }
                }
                if let loadError, !loading {
                    Text(loadError)
                        .foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }
                ForEach(faces) { face in
                    HStack(spacing: DS.rowSpacing) {
                        RowLabel(title: face.title, detail: face.detail,
                                 symbol: "applewatch", color: color)
                        InfoButton(title: face.title,
                                   message: face.explanation,
                                   caution: true)
                        Toggle(face.title, isOn: Binding(
                            get: { states[face.preset.uuid] ?? false },
                            set: { set(face, on: $0) }))
                            .labelsHidden()
                            .fixedSize()
                            .disabled(locked || loading || reloading
                                      || runner.busy || !watchFound)
                    }
                }
                if kind == .ultra && selectedIsRestricted {
                    HStack(spacing: DS.rowSpacing) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                        Text(CL("現在、エルメスまたはApple Watch Ultra専用の文字盤が選択されています。適用すると、選択中の文字盤はそれ以外の文字盤へ移されます。",
                                "An Hermès or Apple Watch Ultra face is currently selected. Applying moves the selection to another face.",
                                "当前选择的是 Hermès 或 Apple Watch Ultra 专用表盘。应用后，当前表盘会切换到其他表盘。",
                                "Ahora está seleccionada una esfera Hermès o exclusiva del Apple Watch Ultra. Al aplicar, la selección pasará a otra esfera."))
                            .foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            } header: {
                Text(title)
            } footer: {
                Text(footer)
            }
            WatchFaceGuideSections()
            WatchFaceRestoreSection(runner: runner)
        }
        .listStyle(.insetGrouped)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                CandidateBarMessage(message: runner.message)
                ToggleApplyBar(changeCount: changeCount,
                               busy: runner.busy,
                               onClear: { states = appliedStates },
                               onApply: apply)
            }
        }
        .onAppear { if loading { load() } }
        .onChange(of: runner.busy) { if !$0 { finished() } }
    }

    /// After a verified apply, the staged selection is the
    /// applied state; a failed apply (or a restore) reloads
    /// the real state instead.
    private func finished() {
        if awaitingApply && runner.lastSucceeded {
            appliedStates = states
            selectedIsRestricted = false
        } else {
            load()
        }
        awaitingApply = false
    }

    private func load() {
        reloading = true
        loadGeneration += 1
        let generation = loadGeneration
        let store = self.store
        let uuids = faces.map(\.preset.uuid)
        Task.detached(priority: .userInitiated) {
            do {
                let state = try WatchFaceSyncEngine.loadState(store: store)
                var result: [String: Bool] = [:]
                for uuid in uuids {
                    result[uuid] = state.contains(uuid)
                }
                let selectedIsRestricted = state.selectedIsRestricted
                await MainActor.run {
                    guard generation == loadGeneration else { return }
                    states = result
                    appliedStates = result
                    watchFound = true
                    self.selectedIsRestricted = selectedIsRestricted
                    loadError = nil
                    loading = false
                    reloading = false
                }
            } catch {
                await MainActor.run {
                    guard generation == loadGeneration else { return }
                    watchFound = false
                    loadError = localizedFailureText(error)
                    loading = false
                    reloading = false
                }
            }
        }
    }

    /// Switches only stage a selection; nothing is written
    /// until Apply in the bar below is tapped.
    private func set(_ face: Face, on: Bool) {
        guard !runner.busy, !loading, !reloading, !locked else { return }
        states[face.preset.uuid] = on
    }

    private func apply() {
        guard changeCount > 0 else { return }
        var wanted: [(preset: WatchFaceSyncEngine.Preset,
                      name: String)] = []
        var removals: [String] = []
        for face in faces {
            let on = states[face.preset.uuid] ?? false
            let applied = appliedStates[face.preset.uuid] ?? false
            if on && !applied {
                wanted.append((face.preset, face.title))
            } else if !on && applied {
                removals.append(face.preset.uuid)
            }
        }
        awaitingApply = true
        let store = self.store
        let success: String
        switch kind {
        case .ultra:
            success = CL("Apple Watch Ultra文字盤の変更を同期キューへ入れました。iPhoneを再起動してから、Apple Watchを近くに置いてロックを解除し、Watchアプリを開いてください。Apple Watch SE 2 / watchOS 26では表示されない可能性があります。",
                         "The Apple Watch Ultra face change is in the sync queue. Restart your iPhone, then keep your Apple Watch nearby and unlocked and open the Watch app. On Apple Watch SE 2 / watchOS 26 it may not display.",
                         "Apple Watch Ultra 表盘更改已加入同步队列。请重启 iPhone，然后将 Apple Watch 放在附近并解锁，打开 Watch 应用。在 Apple Watch SE 2 / watchOS 26 上可能无法显示。",
                         "El cambio de esferas del Apple Watch Ultra está en la cola de sincronización. Reinicia el iPhone, mantén el Apple Watch cerca y desbloqueado y abre la app Watch. En el Apple Watch SE 2 / watchOS 26 puede no mostrarse.")
        case .red:
            success = CL("(RED)文字盤の変更を同期キューへ入れました。iPhoneを再起動してから、Apple Watchを近くに置いてロックを解除し、Watchアプリを開いてください。",
                         "The (RED) face change is in the sync queue. Restart your iPhone, then keep your Apple Watch nearby and unlocked and open the Watch app.",
                         "(RED) 表盘更改已加入同步队列。请重启 iPhone，然后将 Apple Watch 放在附近并解锁，打开 Watch 应用。",
                         "El cambio de esferas (RED) está en la cola de sincronización. Reinicia el iPhone, mantén el Apple Watch cerca y desbloqueado y abre la app Watch.")
        }
        runner.run(success: success) {
            // Additions are built first (for (RED) faces this
            // downloads Apple's official file), so a failure
            // here changes nothing at all.
            let additions = try wanted.map {
                try WatchFaceSyncEngine.presetAddition(
                    store: store, preset: $0.preset, name: $0.name)
            }
            try WatchFaceSyncEngine.apply(
                store: store, additions: additions, removals: removals)
        }
    }
}

// MARK: - .watchface import

/// One imported .watchface file, kept in the Watch-only
/// import store inside this app's container.
private struct WatchFaceImportedFile: Codable, Identifiable {
    var id: String
    var name: String
    var date: Date
    var lastQueuedDate: Date?
}

/// What inspection found inside an imported file.
private struct WatchFaceInspection {
    enum Kind {
        case faceJSON
        case zipWithoutFaceJSON
        case notZip
        case unreadable
    }
    var kind: Kind
    var faceJSON: Data?
    var fields: [(label: String, value: String)] = []
    var bundleID: String?
    var analyticsID: String?
    var declaredStyle: Int?
    var entryCount: Int = 0
}

private enum WatchFaceImportStore {
    /// Imported files only. Separate from iPhone backups,
    /// profiles and setting codes.
    static var directory: URL {
        Store.supportDirectory
            .appendingPathComponent("WatchFaceFiles", isDirectory: true)
    }

    static func fileURL(for file: WatchFaceImportedFile) -> URL {
        directory.appendingPathComponent(file.id + ".watchface")
    }

    static func loadIndex() -> [WatchFaceImportedFile] {
        guard let data = try? Data(contentsOf:
                directory.appendingPathComponent("index.json")),
              let files = try? JSONDecoder().decode(
                [WatchFaceImportedFile].self, from: data)
        else { return [] }
        return files.sorted { $0.date > $1.date }
    }

    static func saveIndex(_ files: [WatchFaceImportedFile]) throws {
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(files)
        try data.write(
            to: directory.appendingPathComponent("index.json"),
            options: .atomic)
    }

    /// Copies the picked file into the import store while
    /// its security scope is held, so it stays available
    /// for inspection, sharing and queueing.
    static func importFile(from url: URL) throws -> WatchFaceImportedFile {
        let scoped = url.startAccessingSecurityScopedResource()
        defer {
            if scoped { url.stopAccessingSecurityScopedResource() }
        }
        let data = try Data(contentsOf: url)
        let file = WatchFaceImportedFile(
            id: UUID().uuidString,
            name: url.lastPathComponent,
            date: Date(), lastQueuedDate: nil)
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true)
        try data.write(to: fileURL(for: file), options: .atomic)
        var files = loadIndex()
        files.insert(file, at: 0)
        do {
            try saveIndex(files)
        } catch {
            try? FileManager.default.removeItem(at: fileURL(for: file))
            throw error
        }
        return file
    }

    static func delete(_ file: WatchFaceImportedFile) throws {
        var files = loadIndex()
        files.removeAll { $0.id == file.id }
        try saveIndex(files)
        try? FileManager.default.removeItem(at: fileURL(for: file))
    }

    static func markQueued(_ file: WatchFaceImportedFile) {
        var files = loadIndex()
        for index in files.indices where files[index].id == file.id {
            files[index].lastQueuedDate = Date()
        }
        try? saveIndex(files)
    }
}

/// Reads face.json out of a .watchface file. MoreZip in
/// MoreFeatures.swift already reads stored and deflated
/// entries, so small files go through it first; it walks
/// local headers and extracts every entry, so a minimal
/// central-directory reader below covers files it cannot
/// read (data descriptors, larger archives) by extracting
/// face.json only.
private enum WatchFaceInspector {
    static func inspect(url: URL) -> WatchFaceInspection {
        guard let attributes = try? FileManager.default
                .attributesOfItem(atPath: url.path),
              let size = (attributes[.size] as? NSNumber)?.intValue
        else {
            return WatchFaceInspection(kind: .unreadable)
        }
        if size <= 32 * 1024 * 1024,
           let entries = try? MoreZip.read(url: url) {
            if let face = entries.first(where: {
                ($0.name as NSString).lastPathComponent == "face.json"
            }) {
                return inspection(faceJSON: face.data,
                                  entryCount: entries.count)
            }
            return WatchFaceInspection(
                kind: .zipWithoutFaceJSON, entryCount: entries.count)
        }
        guard let data = try? Data(contentsOf: url) else {
            return WatchFaceInspection(kind: .unreadable)
        }
        guard let central = centralDirectory(data) else {
            return WatchFaceInspection(kind: .notZip)
        }
        guard let face = central.first(where: {
            ($0.name as NSString).lastPathComponent == "face.json"
        }) else {
            return WatchFaceInspection(
                kind: .zipWithoutFaceJSON, entryCount: central.count)
        }
        guard let faceJSON = extract(data, entry: face) else {
            return WatchFaceInspection(kind: .unreadable,
                                       entryCount: central.count)
        }
        return inspection(faceJSON: faceJSON, entryCount: central.count)
    }

    private static func inspection(faceJSON: Data,
                                   entryCount: Int) -> WatchFaceInspection {
        var result = WatchFaceInspection(
            kind: .faceJSON, faceJSON: faceJSON, entryCount: entryCount)
        guard let object = try? JSONSerialization.jsonObject(
                with: faceJSON),
              let dict = object as? [String: Any] else {
            result.kind = .unreadable
            return result
        }
        result.bundleID = dict["bundle id"] as? String
        result.analyticsID = dict["analytics id"] as? String
        result.declaredStyle = (dict["style"] as? NSNumber)?.intValue
        let known: [(key: String, label: String)] = [
            ("bundle id", CL("バンドルID", "Bundle ID",
                             "包 ID", "ID del paquete")),
            ("analytics id", CL("アナリティクスID", "Analytics ID",
                                "分析 ID", "ID de análisis")),
            ("face type", CL("文字盤の種類", "Face Type",
                             "表盘类型", "Tipo de esfera")),
            ("version", CL("バージョン", "Version",
                           "版本", "Versión")),
            ("forMigration", CL("移行用", "For Migration",
                                "用于迁移", "Para migración")),
            ("style", CL("スタイル", "Style", "样式", "Estilo")),
        ]
        for item in known {
            if let value = dict[item.key] {
                result.fields.append(
                    (item.label, describe(value)))
            }
        }
        let otherKeys = dict.keys
            .filter { key in !known.contains { $0.key == key } }
            .sorted()
        if !otherKeys.isEmpty {
            result.fields.append((
                CL("その他の項目", "Other Items",
                   "其他项目", "Otros elementos"),
                otherKeys.joined(separator: ", ")))
        }
        return result
    }

    private static func describe(_ value: Any) -> String {
        if let number = value as? NSNumber {
            if CFGetTypeID(number) == CFBooleanGetTypeID() {
                return number.boolValue ? "true" : "false"
            }
            return number.stringValue
        }
        if let text = value as? String { return text }
        if let array = value as? [Any] {
            return CL("配列 \(array.count) 件", "Array of \(array.count)",
                      "数组 \(array.count) 项",
                      "Lista de \(array.count)")
        }
        if let dict = value as? [String: Any] {
            return CL("辞書 \(dict.count) 件",
                      "Dictionary of \(dict.count)",
                      "字典 \(dict.count) 项",
                      "Diccionario de \(dict.count)")
        }
        return "\(value)"
    }

    // MARK: Minimal central-directory reader

    private struct CentralEntry {
        var name: String
        var method: Int
        var crc: UInt32
        var compressedSize: Int
        var size: Int
        var localOffset: Int
    }

    private static func centralDirectory(_ data: Data)
        -> [CentralEntry]? {
        let bytes = [UInt8](data)
        func u16(_ index: Int) -> Int {
            guard index >= 0, index + 1 < bytes.count else { return 0 }
            return Int(bytes[index]) | Int(bytes[index + 1]) << 8
        }
        func u32(_ index: Int) -> Int {
            guard index >= 0, index + 3 < bytes.count else { return 0 }
            return Int(bytes[index]) | Int(bytes[index + 1]) << 8
                | Int(bytes[index + 2]) << 16 | Int(bytes[index + 3]) << 24
        }
        // End of central directory record, searched from the
        // end so a trailing comment is allowed.
        guard bytes.count >= 22 else { return nil }
        var end = -1
        let earliest = max(0, bytes.count - 22 - 65536)
        var index = bytes.count - 22
        while index >= earliest {
            if u32(index) == 0x06054B50 { end = index; break }
            index -= 1
        }
        guard end >= 0 else { return nil }
        let count = u16(end + 10)
        var offset = u32(end + 16)
        guard count > 0, count <= 10000 else { return nil }
        var entries: [CentralEntry] = []
        for _ in 0..<count {
            guard offset + 46 <= bytes.count,
                  u32(offset) == 0x02014B50 else { return nil }
            let nameLength = u16(offset + 28)
            let extraLength = u16(offset + 30)
            let commentLength = u16(offset + 32)
            let nameStart = offset + 46
            guard nameStart + nameLength <= bytes.count else { return nil }
            let name = String(
                bytes: bytes[nameStart..<(nameStart + nameLength)],
                encoding: .utf8) ?? ""
            entries.append(CentralEntry(
                name: name,
                method: u16(offset + 10),
                crc: UInt32(u32(offset + 16)),
                compressedSize: u32(offset + 20),
                size: u32(offset + 24),
                localOffset: u32(offset + 42)))
            offset = nameStart + nameLength + extraLength + commentLength
        }
        return entries
    }

    private static func extract(_ data: Data,
                                entry: CentralEntry) -> Data? {
        // face.json is small; refuse implausible sizes rather
        // than expanding an archive bomb into memory.
        guard entry.size >= 0, entry.size <= 4 * 1024 * 1024,
              entry.compressedSize >= 0,
              entry.compressedSize <= 64 * 1024 * 1024 else { return nil }
        let bytes = [UInt8](data)
        func u16(_ index: Int) -> Int {
            guard index >= 0, index + 1 < bytes.count else { return 0 }
            return Int(bytes[index]) | Int(bytes[index + 1]) << 8
        }
        func u32(_ index: Int) -> Int {
            guard index >= 0, index + 3 < bytes.count else { return 0 }
            return Int(bytes[index]) | Int(bytes[index + 1]) << 8
                | Int(bytes[index + 2]) << 16 | Int(bytes[index + 3]) << 24
        }
        let local = entry.localOffset
        guard local + 30 <= bytes.count,
              u32(local) == 0x04034B50 else { return nil }
        let dataStart = local + 30 + u16(local + 26) + u16(local + 28)
        guard dataStart + entry.compressedSize <= bytes.count
        else { return nil }
        let payload = Data(
            bytes[dataStart..<(dataStart + entry.compressedSize)])
        let decoded: Data?
        switch entry.method {
        case 0:
            decoded = payload
        case 8:
            decoded = inflate(payload, expected: entry.size)
        default:
            decoded = nil
        }
        guard let decoded, decoded.count == entry.size,
              MoreZip.crc32(decoded) == entry.crc else { return nil }
        return decoded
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
}

struct WatchFaceFileView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = WatchFaceRunner()
    @State private var files: [WatchFaceImportedFile] = []
    @State private var selectedID: String?
    @State private var inspection: WatchFaceInspection?
    @State private var inspecting = false
    @State private var importing = false
    @State private var importError: String?
    @State private var deleting: WatchFaceImportedFile?
    @State private var queueOn = false
    @State private var awaitingApply = false
    @State private var watchState: WatchFaceSyncState?
    @State private var watchLoadError: String?
    @State private var watchLoading = true

    private var locked: Bool { !store.dangerousEditingEnabled }

    private var selectedFile: WatchFaceImportedFile? {
        files.first { $0.id == selectedID }
    }

    /// The style for the sync queue, when it can be
    /// determined: declared in face.json, an exact Hermès
    /// bundle, or the same kind of face already in the
    /// library. Never guessed.
    private var inferredStyle: Int? {
        guard let inspection, inspection.kind == .faceJSON
        else { return nil }
        if let declared = inspection.declaredStyle { return declared }
        if inspection.bundleID == "com.apple.Hermes2025Face"
            || inspection.bundleID == "com.apple.NTKHermes2025FaceBundle"
            || inspection.bundleID == "com.apple.NTKHermes2026FaceBundle" {
            return WatchFaceSyncEngine.hermesStyle
        }
        guard let watchState else { return nil }
        if let bundleID = inspection.bundleID,
           let match = watchState.existingFaces.first(where: {
               $0.bundleID == bundleID
           }) {
            return match.style
        }
        if let analyticsID = inspection.analyticsID,
           let match = watchState.existingFaces.first(where: {
               $0.analyticsID == analyticsID
           }) {
            return match.style
        }
        return nil
    }

    private var canQueue: Bool {
        inspection?.kind == .faceJSON && inferredStyle != nil
            && watchState != nil && !locked
    }

    private var changeCount: Int {
        queueOn && canQueue ? 1 : 0
    }

    var body: some View {
        List {
            WatchFaceHeaderSection(
                title: CL("文字盤ファイルの取り込み",
                          "Import a Face File",
                          "导入表盘文件",
                          "Importar un archivo de esfera"),
                detail: CL(".watchfaceファイルを確認して送ります",
                           "Review and send a .watchface file",
                           "查看并发送 .watchface 文件",
                           "Revisa y envía un archivo .watchface"),
                symbol: "applewatch", color: .cyan,
                what: CL(".watchfaceファイルを取り込んで中身を確認し、共有シートからWatchアプリへ渡したり、同期キューへ追加したりできます。",
                         "Import a .watchface file, review its contents, hand it to the Watch app through the share sheet, or add it to the sync queue.",
                         "导入 .watchface 文件，查看其内容，通过分享表单交给 Watch 应用，或加入同步队列。",
                         "Importa un archivo .watchface, revisa su contenido, pásalo a la app Watch con la hoja de compartir o añádelo a la cola de sincronización."))
            importSection
            if let selectedFile {
                contentsSection(file: selectedFile)
                shareSection(file: selectedFile)
                queueSection
            }
            WatchFaceGuideSections()
            WatchFaceRestoreSection(runner: runner)
        }
        .listStyle(.insetGrouped)
        .navigationTitle(CL("文字盤ファイルの取り込み",
                            "Import a Face File",
                            "导入表盘文件",
                            "Importar un archivo de esfera"))
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                CandidateBarMessage(message: runner.message)
                ToggleApplyBar(changeCount: changeCount,
                               busy: runner.busy,
                               onClear: { queueOn = false },
                               onApply: apply)
            }
        }
        .fileImporter(
            isPresented: $importing,
            allowedContentTypes: [UTType(filenameExtension: "watchface")
                                  ?? .data]) { result in
            handleImport(result)
        }
        .confirmationDialog(
            CL("取り込んだファイルを削除しますか？",
               "Delete the imported file?",
               "要删除导入的文件吗？",
               "¿Eliminar el archivo importado?"),
            isPresented: Binding(
                get: { deleting != nil },
                set: { if !$0 { deleting = nil } }),
            titleVisibility: .visible) {
            Button(CL("削除する", "Delete", "删除", "Eliminar"),
                   role: .destructive) {
                if let deleting { delete(deleting) }
                deleting = nil
            }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) { deleting = nil }
        } message: {
            Text(deleting?.name ?? "")
        }
        .onAppear {
            files = WatchFaceImportStore.loadIndex()
            if selectedID == nil, let first = files.first {
                select(first)
            }
            if watchLoading { loadWatchState() }
        }
        .onChange(of: runner.busy) { if !$0 { finished() } }
    }

    private var importSection: some View {
        Section {
            Button { importing = true } label: {
                HStack(spacing: DS.rowSpacing) {
                    RowLabel(
                        title: CL(".watchfaceファイルを選ぶ",
                                  "Choose a .watchface File",
                                  "选择 .watchface 文件",
                                  "Elegir un archivo .watchface"),
                        detail: CL("取り込んだファイルはこのアプリ内に保持されます",
                                   "Imported files are kept inside this app",
                                   "导入的文件保存在此应用内",
                                   "Los archivos importados se guardan en esta app"),
                        symbol: "square.and.arrow.down.fill", color: .cyan)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if let importError {
                Text(importError)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if files.isEmpty {
                Text(CL("取り込んだファイルはまだありません。",
                        "No files have been imported yet.",
                        "尚未导入任何文件。",
                        "Aún no se ha importado ningún archivo."))
                    .foregroundStyle(.secondary)
            }
            ForEach(files) { file in
                HStack(spacing: DS.rowSpacing) {
                    Button { select(file) } label: {
                        HStack(spacing: DS.rowSpacing) {
                            RowLabel(title: file.name,
                                     detail: detailText(for: file),
                                     symbol: "applewatch", color: .cyan)
                            if file.id == selectedID {
                                Image(systemName: "checkmark")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(Color.accentColor)
                                    .accessibilityHidden(true)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Button(role: .destructive) {
                        deleting = file
                    } label: {
                        Image(systemName: "trash")
                            .frame(width: DS.tapTarget,
                                   height: DS.tapTarget)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(CL(
                        "\(file.name)を削除する",
                        "Delete \(file.name)",
                        "删除 \(file.name)",
                        "Eliminar \(file.name)"))
                }
            }
        } header: {
            Text(CL("取り込んだファイル", "Imported Files",
                    "导入的文件", "Archivos importados"))
        }
    }

    private func detailText(for file: WatchFaceImportedFile) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        switch L10n.resolved {
        case "en": formatter.locale = Locale(identifier: "en_US")
        case "zh": formatter.locale = Locale(identifier: "zh_Hans")
        case "es": formatter.locale = Locale(identifier: "es_ES")
        default: formatter.locale = Locale(identifier: "ja_JP")
        }
        let date = formatter.string(from: file.date)
        guard let queued = file.lastQueuedDate else { return date }
        let queuedDate = formatter.string(from: queued)
        return CL("\(date)・同期キュー追加済み \(queuedDate)",
                  "\(date) · Queued \(queuedDate)",
                  "\(date)・已加入同步队列 \(queuedDate)",
                  "\(date) · En cola \(queuedDate)")
    }

    private func contentsSection(
        file: WatchFaceImportedFile) -> some View {
        Section {
            if inspecting {
                HStack(spacing: DS.rowSpacing) {
                    ProgressView()
                    Text(CL("中身を確認しています…",
                            "Reviewing the contents…",
                            "正在查看内容…",
                            "Revisando el contenido…"))
                        .foregroundStyle(.secondary)
                }
            } else if let inspection {
                switch inspection.kind {
                case .faceJSON:
                    ForEach(Array(inspection.fields.enumerated()),
                            id: \.offset) { _, field in
                        SettingsValueRow(title: field.label,
                                         value: field.value)
                    }
                    Text(CL("ZIPファイルの中にface.jsonが見つかりました（\(inspection.entryCount) 件のファイル）。",
                            "face.json was found inside the ZIP file (\(inspection.entryCount) files).",
                            "在 ZIP 文件中找到了 face.json（\(inspection.entryCount) 个文件）。",
                            "Se encontró face.json dentro del archivo ZIP (\(inspection.entryCount) archivos)."))
                        .font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                case .zipWithoutFaceJSON:
                    Text(CL("ZIPファイルですが、face.jsonが見つかりませんでした（\(inspection.entryCount) 件のファイル）。文字盤ファイルではない可能性があります。",
                            "This is a ZIP file, but no face.json was found (\(inspection.entryCount) files). It may not be a watch face file.",
                            "这是 ZIP 文件，但未找到 face.json（\(inspection.entryCount) 个文件）。它可能不是表盘文件。",
                            "Es un archivo ZIP, pero no se encontró face.json (\(inspection.entryCount) archivos). Puede que no sea un archivo de esfera."))
                        .fixedSize(horizontal: false, vertical: true)
                case .notZip:
                    Text(CL("ZIPファイルではないため、中身を確認できませんでした。文字盤ファイルではない可能性があります。",
                            "This is not a ZIP file, so its contents could not be reviewed. It may not be a watch face file.",
                            "这不是 ZIP 文件，因此无法查看其内容。它可能不是表盘文件。",
                            "No es un archivo ZIP, así que no se pudo revisar su contenido. Puede que no sea un archivo de esfera."))
                        .fixedSize(horizontal: false, vertical: true)
                case .unreadable:
                    Text(CL("中身を読み取れませんでした。ファイルが壊れている可能性があります。",
                            "The contents could not be read. The file may be damaged.",
                            "无法读取内容。文件可能已损坏。",
                            "No se pudo leer el contenido. El archivo puede estar dañado."))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        } header: {
            Text(CL("中身の確認", "Contents", "内容", "Contenido"))
        }
    }

    private func shareSection(file: WatchFaceImportedFile) -> some View {
        Section {
            ShareLink(item: WatchFaceImportStore.fileURL(for: file)) {
                HStack(spacing: DS.rowSpacing) {
                    RowLabel(
                        title: CL("Watchアプリで開く",
                                  "Open in the Watch App",
                                  "在 Watch 应用中打开",
                                  "Abrir en la app Watch"),
                        detail: CL("共有シートから公式の取り込みへ渡します",
                                   "Hand it to the official import through the share sheet",
                                   "通过分享表单交给官方导入",
                                   "Pásalo a la importación oficial con la hoja de compartir"),
                        symbol: "square.and.arrow.up.fill", color: .blue)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
        } header: {
            Text(CL("公式の取り込み", "Official Import",
                    "官方导入", "Importación oficial"))
        } footer: {
            Text(CL("共有シートからWatchアプリへ渡すのが公式の取り込み方法です。エルメスやApple Watch Ultra専用の文字盤は、機種の判定で弾かれる場合があります。",
                    "Handing the file to the Watch app through the share sheet is the official import method. Hermès and Apple Watch Ultra faces may be rejected by the model check.",
                    "通过分享表单将文件交给 Watch 应用是官方导入方法。Hermès 和 Apple Watch Ultra 专用表盘可能被机型判定拒绝。",
                    "Pasar el archivo a la app Watch con la hoja de compartir es el método oficial de importación. Las esferas Hermès y del Apple Watch Ultra pueden ser rechazadas por la comprobación del modelo."))
        }
    }

    private var queueSection: some View {
        Section {
            HStack(spacing: DS.rowSpacing) {
                RowLabel(
                    title: CL("同期キューへ追加する",
                              "Add to the Sync Queue",
                              "加入同步队列",
                              "Añadir a la cola de sincronización"),
                    detail: queueDetail,
                    symbol: "applewatch", color: .orange)
                InfoButton(
                    title: CL("同期キューへ追加する",
                              "Add to the Sync Queue",
                              "加入同步队列",
                              "Añadir a la cola de sincronización"),
                    message: CL("face.jsonを新しい識別子で文字盤ライブラリへ追加し、同期キューへ入れます。選択中の文字盤にはしません。画像などの付属ファイルは送られないため、付属ファイルのある文字盤は公式の取り込みを使ってください。",
                                "Adds face.json to the face library under a new identifier and puts it in the sync queue. It is not made the selected face. Attached files such as images are not sent, so use the official import for faces that have them.",
                                "以新的标识符将 face.json 添加到表盘图库，并加入同步队列。不会将其设为当前表盘。图片等附属文件不会发送，有附属文件的表盘请使用官方导入。",
                                "Añade face.json a la galería de esferas con un identificador nuevo y lo pone en la cola de sincronización. No se convierte en la esfera seleccionada. Los archivos adjuntos, como imágenes, no se envían; usa la importación oficial para esferas que los tengan."),
                    caution: true)
                Toggle(CL("同期キューへ追加する",
                          "Add to the Sync Queue",
                          "加入同步队列",
                          "Añadir a la cola de sincronización"),
                       isOn: Binding(
                        get: { queueOn },
                        set: { if canQueue { queueOn = $0 } }))
                    .labelsHidden()
                    .fixedSize()
                    .disabled(!canQueue || runner.busy)
            }
            if watchLoading {
                HStack(spacing: DS.rowSpacing) {
                    ProgressView()
                    Text(CL("文字盤ライブラリを読み込んでいます…",
                            "Loading the face library…",
                            "正在读取表盘图库…",
                            "Cargando la galería de esferas…"))
                        .foregroundStyle(.secondary)
                }
            } else if let watchLoadError {
                Text(watchLoadError)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
        } header: {
            Text(CL("同期キュー", "Sync Queue",
                    "同步队列", "Cola de sincronización"))
        } footer: {
            Text(queueFooter)
        }
    }

    private var queueDetail: String {
        if let style = inferredStyle {
            return CL("スタイル \(style) で追加します",
                      "Added with style \(style)",
                      "以样式 \(style) 添加",
                      "Se añade con el estilo \(style)")
        }
        return CL("このファイルでは使えません",
                  "Not available for this file",
                  "此文件不可用",
                  "No disponible para este archivo")
    }

    private var queueFooter: String {
        if inspection?.kind != .faceJSON {
            return CL("face.jsonが読めたファイルだけ、同期キューへ追加できます。それ以外は公式の取り込みを使ってください。",
                      "Only files whose face.json can be read can be added to the sync queue. Use the official import for everything else.",
                      "只有能读取 face.json 的文件才能加入同步队列。其他文件请使用官方导入。",
                      "Solo los archivos cuyo face.json se puede leer pueden añadirse a la cola de sincronización. Usa la importación oficial para el resto.")
        }
        if inferredStyle == nil {
            return CL("この文字盤のスタイルが判定できず、文字盤ライブラリ内の同じ種類の文字盤からも推定できないため、同期キューへは追加しません。無理に書くと同期が崩れる場合があります。公式の取り込みを使ってください。",
                      "This face's style could not be determined and cannot be inferred from a face of the same kind in the library, so it is not added to the sync queue. Writing it anyway could break syncing. Use the official import.",
                      "无法判定此表盘的样式，也无法从图库中同类表盘推定，因此不加入同步队列。强行写入可能破坏同步。请使用官方导入。",
                      "No se pudo determinar el estilo de esta esfera ni inferirlo de una esfera del mismo tipo en la galería, así que no se añade a la cola de sincronización. Escribirlo de todos modos podría romper la sincronización. Usa la importación oficial.")
        }
        return CL("トグルを選んで、下の「適用する」を押してください。文字盤ライブラリへ追加だけを行い、選択中の文字盤にはしません。エルメス文字盤を選択すると、文字盤の表示がクラッシュするという報告があります。",
                  "Choose the switch, then tap Apply below. The face is only added to the library and is not made the selected face. Selecting an Hermès face has been reported to crash the clock face display.",
                  "请选择开关，然后点按下方“应用”。只将表盘添加到图库，不会将其设为当前表盘。有报告称选择 Hermès 表盘会使表盘显示崩溃。",
                  "Elige el interruptor y toca Aplicar abajo. La esfera solo se añade a la galería y no se convierte en la seleccionada. Se ha informado de que seleccionar una esfera Hermès hace que la pantalla de la esfera se cierre.")
    }

    // MARK: Actions

    private func select(_ file: WatchFaceImportedFile) {
        selectedID = file.id
        queueOn = false
        inspecting = true
        inspection = nil
        let url = WatchFaceImportStore.fileURL(for: file)
        Task.detached(priority: .userInitiated) {
            let result = WatchFaceInspector.inspect(url: url)
            await MainActor.run {
                guard selectedID == file.id else { return }
                inspection = result
                inspecting = false
            }
        }
    }

    private func handleImport(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            do {
                let file = try WatchFaceImportStore.importFile(from: url)
                files = WatchFaceImportStore.loadIndex()
                importError = nil
                select(file)
            } catch {
                importError = CL(
                    "ファイルを取り込めませんでした。もう一度試してください。",
                    "The file could not be imported. Try again.",
                    "无法导入文件。请重试。",
                    "No se pudo importar el archivo. Vuelve a intentarlo.")
            }
        case .failure:
            importError = CL(
                "ファイルを選べませんでした。もう一度試してください。",
                "The file could not be chosen. Try again.",
                "无法选择文件。请重试。",
                "No se pudo elegir el archivo. Vuelve a intentarlo.")
        }
    }

    private func delete(_ file: WatchFaceImportedFile) {
        do {
            try WatchFaceImportStore.delete(file)
            files = WatchFaceImportStore.loadIndex()
            importError = nil
            if selectedID == file.id {
                selectedID = nil
                inspection = nil
                queueOn = false
                if let first = files.first {
                    select(first)
                }
            }
        } catch {
            importError = CL(
                "ファイルを削除できませんでした。もう一度試してください。",
                "The file could not be deleted. Try again.",
                "无法删除文件。请重试。",
                "No se pudo eliminar el archivo. Vuelve a intentarlo.")
        }
    }

    private func loadWatchState() {
        watchLoading = true
        let store = self.store
        Task.detached(priority: .userInitiated) {
            do {
                let state = try WatchFaceSyncEngine.loadState(store: store)
                await MainActor.run {
                    watchState = state
                    watchLoadError = nil
                    watchLoading = false
                }
            } catch {
                await MainActor.run {
                    watchState = nil
                    watchLoadError = localizedFailureText(error)
                    watchLoading = false
                }
            }
        }
    }

    /// After a verified apply the toggle returns to off, so
    /// the same file is not queued twice by accident; a
    /// failed apply or a restore reloads the library state
    /// used for style inference.
    private func finished() {
        if awaitingApply && runner.lastSucceeded {
            queueOn = false
            if let selectedFile {
                WatchFaceImportStore.markQueued(selectedFile)
                files = WatchFaceImportStore.loadIndex()
            }
        }
        awaitingApply = false
        loadWatchState()
    }

    private func apply() {
        guard changeCount > 0, let inspection,
              let faceJSON = inspection.faceJSON,
              let style = inferredStyle else { return }
        let addition = WatchFaceAddition(
            uuid: UUID().uuidString, style: style, faceJSON: faceJSON)
        awaitingApply = true
        let store = self.store
        runner.run(success: CL(
            "文字盤を同期キューへ入れました。iPhoneを再起動してから、Apple Watchを近くに置いてロックを解除し、Watchアプリを開いてください。",
            "The face is in the sync queue. Restart your iPhone, then keep your Apple Watch nearby and unlocked and open the Watch app.",
            "表盘已加入同步队列。请重启 iPhone，然后将 Apple Watch 放在附近并解锁，打开 Watch 应用。",
            "La esfera está en la cola de sincronización. Reinicia el iPhone, mantén el Apple Watch cerca y desbloqueado y abre la app Watch.")) {
            try WatchFaceSyncEngine.apply(
                store: store, additions: [addition], removals: [])
        }
    }
}
