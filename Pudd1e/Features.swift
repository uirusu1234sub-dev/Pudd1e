// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — history, profiles, backups, favorites, file/app tools.
// Everything here runs on-device. File access goes through the same
// hotd0g / worse_query access layer as the MobileGestalt editor, so it
// reaches /private/var/mobile/{Containers,Media,Library} on iOS 27.3.
import Foundation
import UIKit

// MARK: - Models

struct HistoryEntry: Codable, Identifiable {
    var id = UUID()
    var date: Date
    var title: String
    var detail: String
}

enum BackupKind {
    case mobileGestalt
    case globalPreferences
    var label: String {
        switch self {
        case .mobileGestalt: return L("MobileGestalt")
        case .globalPreferences:
            return L("Dynamic Islandを常に描画の設定")
        }
    }
    var directory: URL {
        switch self {
        case .mobileGestalt: return Store.backupsDirectory
        case .globalPreferences:
            return Store.globalPreferencesBackupsDirectory
        }
    }
}

struct BackupInfo: Identifiable {
    var id: String { "\(kind)-\(name)" }
    let name: String
    let date: Date
    let size: Int64
    let kind: BackupKind
}

/// A Gestalt value as stored in a profile. Every property-list
/// kind is representable — boolean, integer, unsigned integer,
/// double, string, array, dictionary, data and date — so saving
/// a profile never silently drops a value for its kind. Only a
/// value that is not a property-list value at all (for example
/// JSON null) cannot be stored; `init?` returns nil for it and
/// the caller reports the keys it could not include.
enum ProfileValue: Codable {
    case bool(Bool)
    case int(Int64)
    case uint(UInt64)
    case double(Double)
    case string(String)
    case ints([Int])
    case array([ProfileValue])
    case dictionary([String: ProfileValue])
    case data(Data)
    case date(Date)
    case remove

    private enum CodingKeys: String, CodingKey { case type, value }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        switch try c.decode(String.self, forKey: .type) {
        case "bool": self = .bool(try c.decode(Bool.self, forKey: .value))
        case "int": self = .int(try c.decode(Int64.self, forKey: .value))
        case "uint": self = .uint(try c.decode(UInt64.self, forKey: .value))
        case "double": self = .double(try c.decode(Double.self, forKey: .value))
        case "string": self = .string(try c.decode(String.self, forKey: .value))
        case "ints": self = .ints(try c.decode([Int].self, forKey: .value))
        case "array":
            let values = try c.decode([ProfileValue].self, forKey: .value)
            // "remove" is only meaningful for a whole key, never
            // inside a value; reject it instead of dropping it.
            guard values.allSatisfy({ $0.anyValue != nil }) else {
                throw DecodingError.dataCorruptedError(
                    forKey: .value, in: c,
                    debugDescription: "Array element is not a value.")
            }
            self = .array(values)
        case "dictionary":
            let values = try c.decode([String: ProfileValue].self, forKey: .value)
            guard values.values.allSatisfy({ $0.anyValue != nil }) else {
                throw DecodingError.dataCorruptedError(
                    forKey: .value, in: c,
                    debugDescription: "Dictionary entry is not a value.")
            }
            self = .dictionary(values)
        case "data": self = .data(try c.decode(Data.self, forKey: .value))
        case "date": self = .date(try c.decode(Date.self, forKey: .value))
        case "remove": self = .remove
        default:
            // An unknown kind must fail the whole import rather
            // than silently turn into a removal.
            throw DecodingError.dataCorruptedError(
                forKey: .type, in: c,
                debugDescription: "Unknown profile value kind.")
        }
    }
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .bool(let v): try c.encode("bool", forKey: .type); try c.encode(v, forKey: .value)
        case .int(let v): try c.encode("int", forKey: .type); try c.encode(v, forKey: .value)
        case .uint(let v): try c.encode("uint", forKey: .type); try c.encode(v, forKey: .value)
        case .double(let v): try c.encode("double", forKey: .type); try c.encode(v, forKey: .value)
        case .string(let v): try c.encode("string", forKey: .type); try c.encode(v, forKey: .value)
        case .ints(let v): try c.encode("ints", forKey: .type); try c.encode(v, forKey: .value)
        case .array(let v): try c.encode("array", forKey: .type); try c.encode(v, forKey: .value)
        case .dictionary(let v): try c.encode("dictionary", forKey: .type); try c.encode(v, forKey: .value)
        case .data(let v): try c.encode("data", forKey: .type); try c.encode(v, forKey: .value)
        case .date(let v): try c.encode("date", forKey: .type); try c.encode(v, forKey: .value)
        case .remove: try c.encode("remove", forKey: .type)
        }
    }

    var anyValue: Any? {
        switch self {
        case .bool(let v): return NSNumber(value: v)
        case .int(let v): return NSNumber(value: v)
        case .uint(let v): return NSNumber(value: v)
        case .double(let v): return NSNumber(value: v)
        case .string(let v): return v
        case .ints(let v): return v
        case .array(let v):
            var values: [Any] = []
            for element in v {
                guard let any = element.anyValue else { return nil }
                values.append(any)
            }
            return values
        case .dictionary(let v):
            var values: [String: Any] = [:]
            for (key, element) in v {
                guard let any = element.anyValue else { return nil }
                values[key] = any
            }
            return values
        case .data(let v): return v
        case .date(let v): return v
        case .remove: return nil
        }
    }

    init?(_ any: Any) {
        if let n = any as? NSNumber {
            if CFGetTypeID(n) == CFBooleanGetTypeID() { self = .bool(n.boolValue) }
            else if CFNumberGetType(n as CFNumber) == .float32Type
                        || CFNumberGetType(n as CFNumber) == .float64Type
                        || CFNumberGetType(n as CFNumber) == .floatType
                        || CFNumberGetType(n as CFNumber) == .doubleType
                        || CFNumberGetType(n as CFNumber) == .cgFloatType {
                self = .double(n.doubleValue)
            } else if n.uint64Value > UInt64(Int64.max),
                      n.doubleValue == Double(n.uint64Value) {
                self = .uint(n.uint64Value)
            } else { self = .int(n.int64Value) }
        } else if let s = any as? String { self = .string(s) }
        else if let d = any as? Date { self = .date(d) }
        else if let d = any as? Data { self = .data(d) }
        else if let a = any as? [Any] {
            // Plain integer arrays keep the compact form; booleans
            // and every other kind keep their own kind per element.
            let ints = a.compactMap { element -> Int? in
                guard let n = element as? NSNumber,
                      CFGetTypeID(n) != CFBooleanGetTypeID(),
                      n.doubleValue == Double(n.intValue) else { return nil }
                return n.intValue
            }
            if ints.count == a.count {
                self = .ints(ints)
            } else {
                var values: [ProfileValue] = []
                for element in a {
                    guard let value = ProfileValue(element) else { return nil }
                    values.append(value)
                }
                self = .array(values)
            }
        } else if let d = any as? [String: Any] {
            var values: [String: ProfileValue] = [:]
            for (key, element) in d {
                guard let value = ProfileValue(element) else { return nil }
                values[key] = value
            }
            self = .dictionary(values)
        } else { return nil }
    }
}

struct Profile: Codable, Identifiable {
    var id = UUID()
    var name: String
    var date: Date
    var values: [String: ProfileValue]
}

/// One successfully read set of settings, kept for Home.
/// `presetIDs` is nil when the form that was read carried no
/// preset state at all (a profile on its own); an empty array
/// means the all-off preset state was read. Only the changed
/// profile values are kept, never device-identity keys.
struct LastReadSettings: Codable {
    var date: Date
    var presetIDs: [String]?
    var profileName: String?
    var values: [String: ProfileValue]
}

struct FileEntry: Identifiable {
    var id: String { path }
    let name: String
    let path: String
    let isDirectory: Bool
    let size: Int64
    let modified: Date?
}

struct AppEntry: Identifiable, Codable, Equatable {
    var id: String { identifier }
    let identifier: String
    /// Display name. Falls back to the identifier only when
    /// neither LaunchServices nor the bundle names the app.
    let name: String
    /// Developer (vendor) name, derived from the identifier
    /// when LaunchServices does not provide one.
    var developer: String = ""
    /// When the app was installed, when known.
    var installedDate: Date? = nil
    var isSystem: Bool = false
    var bundlePath: String? = nil
}

/// How the app list is ordered. Shared by the app list and
/// every per-app picker so the choice sticks between screens.
enum AppSort: String, CaseIterable, Identifiable {
    case name, developer, installedDate

    var id: String { rawValue }

    var title: String {
        switch self {
        case .name:
            return CL("名前順", "Name", "按名称", "Por nombre")
        case .developer:
            return CL("デベロッパ別", "By Developer",
                      "按开发者", "Por desarrollador")
        case .installedDate:
            return CL("入れた日時", "Install Date",
                      "安装日期", "Fecha de instalación")
        }
    }

    func sorted(_ apps: [AppEntry]) -> [AppEntry] {
        switch self {
        case .name:
            return apps.sorted {
                let order = $0.name.localizedStandardCompare($1.name)
                if order != .orderedSame { return order == .orderedAscending }
                return $0.identifier < $1.identifier
            }
        case .developer:
            return apps.sorted {
                let order = $0.developer
                    .localizedStandardCompare($1.developer)
                if order != .orderedSame { return order == .orderedAscending }
                let names = $0.name.localizedStandardCompare($1.name)
                if names != .orderedSame { return names == .orderedAscending }
                return $0.identifier < $1.identifier
            }
        case .installedDate:
            return apps.sorted {
                switch ($0.installedDate, $1.installedDate) {
                case let (a?, b?) where a != b: return a > b
                case (_?, nil): return true
                case (nil, _?): return false
                default:
                    return $0.name.localizedStandardCompare($1.name)
                        == .orderedAscending
                }
            }
        }
    }

    /// Developer groups in display order, for section headers.
    func developerGroups(_ apps: [AppEntry])
        -> [(developer: String, apps: [AppEntry])] {
        var groups: [(developer: String, apps: [AppEntry])] = []
        for app in sorted(apps) {
            if groups.last?.developer == app.developer {
                groups[groups.count - 1].apps.append(app)
            } else {
                groups.append((app.developer, [app]))
            }
        }
        return groups
    }
}

// MARK: - Known keys (Japanese names for search/display)

enum KnownKeys {
    private static let lock = NSLock()
    private nonisolated(unsafe) static var cachedLanguage = ""
    private nonisolated(unsafe) static var cachedNames:
        [String: String] = [:]

    static var names: [String: String] {
        // Read from the UI and from automatic tests on other
        // threads; the cache swap is locked.
        lock.lock()
        defer { lock.unlock() }
        let language = L10n.resolved
        if language != cachedLanguage {
            cachedLanguage = language
            cachedNames = makeNames()
        }
        return cachedNames
    }

    private static func makeNames() -> [String: String] { [
        "2OOJf1VhaM7NxfRok3HbWQ": L("常時表示（AOD）"),
        "j8/Omm6s1lsmTDFsXjsBfA": L("常時表示（AOD）補助"),
        "aoJSd/MXk7M40NgXTM6x+g": L("AODフリップブック"),
        "qqrspu7CpuPdZwSDxNY+Fg": L("フリップブック件数"),
        "ykpu7qyhqFweVMKtxNylWA": "AOD Vibrancy",
        "7brdL5xrEUWnlF9C0kdg5A": L("高輝度AOD"),
        "YlEtTtHlNesRBMal1CqRaA": "Dynamic Island",
        "SAGvsp6O6kAQ4fEfDJpC4Q": L("Liquid Glass低電力"),
        "mmu76v66k1dAtghToInT8g": L("壁紙の視差効果"),
        "a1r7npIrhXsZ7SmKRKC1eA": L("HDR写真表示"),
        "6IejgN+1Fmu5/QrZFOIeNw": L("PWM調光フラグ"),
        "QHxt+hGLaBPbQJbXiUJX3w": L("起動・終了音"),
        "37NVydb//GP/GrhuTN+exg": L("充電上限"),
        "yZf3GTRMGTuwSV/lD7Cagw": L("タップしてスリープ解除"),
        "cT44WE1EohiwRzhsZ8xEsw": L("アクションボタン"),
        "CwvKxM2cEogD3p+HYgaW0Q": L("カメラコントロール"),
        "oOV1jhJbdV3AddkcCg0AEA": L("カメラコントロール補助"),
        "HCzWusHQwZDea6nNhaKndw": L("衝突事故検出SOS"),
        "qeaj75wk3HF4DwQ8qbIi7g": L("ステージマネージャ"),
        "9MZ5AdH43csAUajl/dU+IQ": L("iPadアプリ互換タイプ"),
        "A62OafQ85EJAiiqKn4agtg": L("Apple Intelligence機能フラグ"),
        "I3lidq+FVH2CeOi/ARa0tg": L("生成モデルシステム"),
        "a3n5T9sFtlyQ74NEp9ESxg": L("Siri AIモード"),
        "h63QSdBCiT/z0WU6rdQv6Q": L("地域コード"),
        "EqrsVvjcYDdxHBiQmGhAWw": L("Apple内部機能"),
        "LBJfwOEzExRxzlAnSuI7eg": "InternalBuild",
        "XYlJKKkj2hztRP1NWWnhlw": "Security Research Device",
        "oPeik/9e8lQWMszEjbPzng": L("ArtworkTraits（外観・サブタイプ）"),
        "h9jDsbgj7xIVeIQ8S3/X3Q": L("ProductType（機種）"),
        "97JDvERpVwO+GHtthIh7hA": L("規制モデル番号"),
        "Z/dqyWS6OZTRy10UcmUAhw": L("機種名"),
        "bbtR9jQx50Fv5Af/affNtA": L("機種名（補助）"),
        "oYicEKzVTz4/CxxE05pEgQ": L("ボードID"),
        "5pYKlGnYYBzGvAlIU8RjEQ": L("CPU名"),
        "yK+xavymRGZ3xWc1tb8XDg": L("販売地域サフィックス"),
        "+1TeoctsaQC55zwHZ6MESg": L("オーディオ構成"),
        "+3Uf0Pm5F8Xy7Onyvko0vA": L("デバイス区分"),
        "po+GVxlZvPQi8BE6RHBDHQ": "DisplayPort",
        "rb2tKZxlj0Gm2tBmUQSLqQ": CL("オーディオインテリジェンス", "Audio Intelligence", "音频智能", "Inteligencia de audio"),
        "XNCjqOupLM/S8fNyxRNQTA": CL("写真のクリーンアップ", "Photos Clean Up", "照片清理", "Limpiar en Fotos"),
        "Oji6HRoPi7rH7HPdWVakuw": CL("内部設定バンドル", "Internal Settings Bundle", "内部设置包", "Paquete de ajustes internos"),
        "K/R1GfGfCkXvEhaPS2Vrng": CL("端末内Siri理解（列挙値）", "On-Device Siri Understanding (enum)", "设备端 Siri 理解（枚举值）", "Comprensión de Siri en el dispositivo (enum)"),
        "iyfxmLogGVIaH7aEgqwcIA": "green-tea",
        "4snMZS8LJkSctKypt2m+xA": "not-green-tea",
        "hiHut/WR+B9Lx/vd0WyeNg": "WAPI",
        "CoWnN4xo783YGn4wLrUatA": L("DisplayPort出力"),
        "aVL5GE3tx0LSCI/ErfrJGA": L("オーディオミックス"),
        "/EVOCjM/Nmb2roP5ebtEFA": L("FaceTimeの空間オーディオ"),
        "yhHcB0iH0d1XzPO/CFd3ow": "Apple Pencil",
        "uKc7FPnEO++lVhHWHFlGbQ": L("iPadとして扱う"),
        "mG0AnH/Vy1veoqoLRAIgTA": L("Medusaフローティング"),
        "UCG5MkVahJxG1YULbbd5Bg": L("Medusaオーバーレイ"),
        "ZYqko/XM5zD3XBfN5RmaXA": L("Medusa固定"),
        "nVh/gwNpy7Jv1NOk00CMrw": L("Medusaピクチャ・イン・ピクチャ"),
        "M1n2sAqf33NAOgZRGxQYBA": L("パーソナル翻訳"),
        "YgYIIViDt1kgzyIsIV61vA": L("手書き合成"),
        "TusANsf9Lfe3P/9fIXXSrQ": L("常時待ち受けのHey Siri"),
        "aadL+4GFBDe6DdsUD2HGGw": L("ストアデモモード"),
        "zHeENZu+wbg7PUprwNwBWg": L("販売地域サフィックス（RegionInfo）"),
        ]
    }
}

// MARK: - Store extensions

extension Store {
    // History
    private var historyURL: URL { Self.supportDirectory.appendingPathComponent("history.json") }
    private var profilesURL: URL { Self.supportDirectory.appendingPathComponent("profiles.json") }
    private var lastReadSettingsURL: URL {
        Self.supportDirectory.appendingPathComponent("last-read-settings.json")
    }

    func recordHistory(title: String, detail: String) {
        history.insert(HistoryEntry(date: Date(), title: title, detail: detail), at: 0)
        if history.count > 200 { history.removeLast(history.count - 200) }
        saveJSON(history, to: historyURL)
    }

    func clearHistory() {
        history.removeAll()
        saveJSON(history, to: historyURL)
    }

    /// Saves profiles, history and the received settings.
    /// Written atomically so an interrupted save cannot
    /// leave a half-written file that the next launch
    /// would fail to read; a failure is recorded in the
    /// log instead of passing silently.
    @discardableResult
    private func saveJSON<T: Encodable>(_ value: T, to url: URL) -> Bool {
        do {
            let dir = url.deletingLastPathComponent()
            try FileManager.default.createDirectory(
                at: dir, withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(value)
            try data.write(to: url, options: .atomic)
            return true
        } catch {
            appendLog(CL("保存できませんでした：\(url.lastPathComponent)",
                         "Could not save: \(url.lastPathComponent)",
                         "无法保存：\(url.lastPathComponent)",
                         "No se pudo guardar: \(url.lastPathComponent)"))
            return false
        }
    }

    func loadExtras() {
        if let data = try? Data(contentsOf: historyURL),
           let decoded = try? JSONDecoder().decode([HistoryEntry].self, from: data) {
            history = decoded
        }
        if let data = try? Data(contentsOf: profilesURL),
           let decoded = try? JSONDecoder().decode([Profile].self, from: data) {
            profiles = decoded
        }
        if let data = try? Data(contentsOf: lastReadSettingsURL),
           let decoded = try? JSONDecoder().decode(
               LastReadSettings.self, from: data) {
            lastReadSettings = decoded
        }
        refreshBackups()
    }

    // Backups. Listing the backup folders runs off the main
    // actor so opening Home or the backup tab never waits for
    // the scan; the list is replaced as soon as it finishes.
    func refreshBackups() {
        Task.detached(priority: .userInitiated) { [weak self] in
            guard let self else { return }
            var found: [BackupInfo] = []
            for kind in [BackupKind.mobileGestalt,
                         .globalPreferences] {
                let files = (try? FileManager.default
                    .contentsOfDirectory(
                        at: kind.directory,
                        includingPropertiesForKeys: [
                            .contentModificationDateKey,
                            .fileSizeKey])) ?? []
                found += files
                    .filter { $0.pathExtension == "plist" }
                    .map { url in
                        let v = try? url.resourceValues(forKeys: [
                            .contentModificationDateKey,
                            .fileSizeKey])
                        return BackupInfo(
                            name: url.lastPathComponent,
                            date: v?.contentModificationDate
                                ?? .distantPast,
                            size: Int64(v?.fileSize ?? 0),
                            kind: kind)
                    }
            }
            let sorted = found.sorted { $0.date > $1.date }
            await MainActor.run { self.backups = sorted }
        }
    }

    func restoreBackup(_ backup: BackupInfo) {
        guard !busy else { return }
        busy = true; message = nil
        Task.detached(priority: .userInitiated) { [weak self] in
            guard let self else { return }
            do {
                let data = try Data(contentsOf:
                    backup.kind.directory.appendingPathComponent(backup.name))
                switch backup.kind {
                case .mobileGestalt:
                    try self.restoreMobileGestaltData(data)
                case .globalPreferences:
                    try IslandRender.restore(data: data, store: self)
                }
                let root = try self.readRootPublic()
                await MainActor.run {
                    self.rootItems = root
                    self.extra = root["CacheExtra"] as? [String: Any] ?? [:]
                    self.loaded = true
                    self.staged.removeAll()
                    self.busy = false
                    self.offerRespring(L("戻しました"), L("リスプリングすると反映される場合があります。反映されない場合は、端末を再起動してください。"))
                    self.recordHistory(title: L("復元"), detail: backup.name)
                    self.refreshBackups()
                }
            } catch {
                await MainActor.run {
                    self.busy = false
                    self.show(L("戻せませんでした"), localizedFailureText(error))
                }
            }
        }
    }

    /// Manual backup of the current MobileGestalt, in addition to
    /// the automatic backup taken before every apply. Saved in
    /// this app's container; export is via the share sheet in
    /// BackupsView (the plist contains device identifiers, so the
    /// UI warns never to share it externally).
    func createManualBackup() {
        guard !busy else { return }
        busy = true; message = nil
        Task.detached(priority: .userInitiated) { [weak self] in
            guard let self else { return }
            do {
                let name = try self.withAccess { () throws -> String in
                    let data = try Data(contentsOf: URL(fileURLWithPath: Self.devicePath))
                    guard (try? PropertyListSerialization.propertyList(
                        from: data, options: [], format: nil)) is [String: Any] else {
                        throw NSError(domain: "Pudd1e", code: -9, userInfo: [
                            NSLocalizedDescriptionKey: L("現在のMobileGestaltが読み取れなかったため、バックアップを作成していません。")])
                    }
                    return try Self.writePreChangeBackup(
                        data: data, prefix: "manual-backup-",
                        directory: Self.backupsDirectory)
                }
                await MainActor.run {
                    self.busy = false
                    self.refreshBackups()
                    self.recordHistory(title: L("バックアップ作成"), detail: name)
                    self.show(L("バックアップを作成しました"),
                              L("現在のMobileGestaltを保存しました。バックアップタブから復元や書き出しができます。"))
                }
            } catch {
                await MainActor.run {
                    self.busy = false
                    self.show(L("バックアップを作成できませんでした"), localizedFailureText(error))
                }
            }
        }
    }

    func backupURL(for backup: BackupInfo) -> URL {
        backup.kind.directory.appendingPathComponent(backup.name)
    }

    func deleteBackup(_ backup: BackupInfo) {
        try? FileManager.default.removeItem(at: backupURL(for: backup))
        refreshBackups()
        recordHistory(title: L("バックアップ削除"), detail: backup.name)
    }

    nonisolated func readRootPublic() throws -> [String: Any] {
        try withAccess {
            let data = try Data(contentsOf: URL(fileURLWithPath: Self.devicePath))
            guard let root = try PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any],
                  root["CacheExtra"] is [String: Any] else {
                throw NSError(domain: "Pudd1e", code: -8, userInfo: [
                    NSLocalizedDescriptionKey: L("MobileGestalt plistが読み取れませんでした。")])
            }
            return root
        }
    }

    // Favorites
    func toggleFavorite(_ key: String) {
        if favoriteKeys.contains(key) { favoriteKeys.remove(key) } else { favoriteKeys.insert(key) }
        UserDefaults.standard.set(Array(favoriteKeys), forKey: "poth0le.favorites")
    }

    // Profiles

    /// The staged changes as a profile, for saving and for the
    /// unified sharing forms (JSON, string, Pudd1eShare).
    func currentProfile(name: String) -> Profile {
        var values: [String: ProfileValue] = [:]
        for (key, change) in staged {
            switch change {
            case .set(let v): if let pv = ProfileValue(v) { values[key] = pv }
            case .remove: values[key] = .remove
            }
        }
        return Profile(name: name, date: Date(), values: values)
    }

    /// Staged keys whose value cannot be stored in a profile
    /// (not a property-list value). Saving reports these instead
    /// of dropping them silently.
    var profileDroppedKeys: [String] {
        staged.compactMap { key, change in
            if case .set(let v) = change, ProfileValue(v) == nil { return key }
            return nil
        }.sorted()
    }

    /// A copy safe to share: device-identity keys are stripped.
    func shareableProfile(_ profile: Profile) -> Profile {
        var copy = profile
        copy.values = profile.values.filter { !Self.identityKeys.contains($0.key) }
        return copy
    }

    func saveProfile(name: String) {
        let profile = currentProfile(name: name)
        let dropped = profileDroppedKeys
        guard !profile.values.isEmpty else {
            if dropped.isEmpty {
                show(L("保存できません"), L("先に変更を予約してください。"))
            } else {
                show(L("保存できません"),
                     CL("プロファイルに含められない値が \(dropped.count) 件あります：\(dropped.joined(separator: ", "))",
                        "\(dropped.count) value(s) cannot be included in a profile: \(dropped.joined(separator: ", "))",
                        "有 \(dropped.count) 个值无法包含在配置文件中：\(dropped.joined(separator: ", "))",
                        "\(dropped.count) valor(es) no se pueden incluir en un perfil: \(dropped.joined(separator: ", "))"))
            }
            return
        }
        profiles.insert(profile, at: 0)
        saveJSON(profiles, to: profilesURL)
        recordHistory(title: L("プロファイル保存"),
                      detail: CL("\(name)（\(profile.values.count) 件）",
                                 "\(name) (\(profile.values.count) items)",
                                 "\(name)（\(profile.values.count) 项）",
                                 "\(name) (\(profile.values.count) elementos)"))
        if dropped.isEmpty {
            show(L("保存しました"), L("プロファイル「\(name)」"))
        } else {
            show(L("保存しました"),
                 L("プロファイル「\(name)」") + "\n"
                     + CL("含められなかった値が \(dropped.count) 件あります：\(dropped.joined(separator: ", "))",
                          "\(dropped.count) value(s) could not be included: \(dropped.joined(separator: ", "))",
                          "有 \(dropped.count) 个值未能包含：\(dropped.joined(separator: ", "))",
                          "\(dropped.count) valor(es) no se pudieron incluir: \(dropped.joined(separator: ", "))"))
        }
    }

    func applyProfile(_ profile: Profile) {
        var dropped: [String] = []
        for (key, value) in profile.values {
            switch value {
            case .remove:
                setStaged(.remove, for: key)
            default:
                if let any = value.anyValue {
                    // Profiles and setting codes saved by
                    // earlier versions may carry the subtype
                    // under its misspelled subkey; rename it
                    // so the saved subtype actually applies.
                    setStaged(.set(Self.normalizingLegacySubtypeSpelling(
                        any, for: key)), for: key)
                } else {
                    // Never turn an unreadable value into a removal.
                    dropped.append(key)
                }
            }
        }
        appendLog(L("プロファイルを予約：") + profile.name)
        recordHistory(title: L("プロファイル予約"), detail: profile.name)
        if !dropped.isEmpty {
            let keys = dropped.sorted().joined(separator: ", ")
            show(CL("一部の値を予約できませんでした", "Some Values Could Not Be Queued",
                    "部分值无法暂存", "Algunos valores no se pudieron poner en espera"),
                 CL("読み取れない値が \(dropped.count) 件あります：\(keys)",
                    "\(dropped.count) value(s) could not be read: \(keys)",
                    "有 \(dropped.count) 个值无法读取：\(keys)",
                    "\(dropped.count) valor(es) no se pudieron leer: \(keys)"))
        }
    }

    func deleteProfile(_ profile: Profile) {
        profiles.removeAll { $0.id == profile.id }
        saveJSON(profiles, to: profilesURL)
    }

    /// JSON for sharing. Device-identity keys are stripped out.
    func exportData(for profile: Profile) -> Data? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try? encoder.encode(shareableProfile(profile))
    }

    /// Decodes profile JSON, or returns nil when the data is
    /// something else. The unified restore entry uses this to
    /// tell profile JSON apart from a settings code string.
    func importedProfile(from data: Data) -> Profile? {
        guard var profile = try? JSONDecoder().decode(Profile.self, from: data)
        else { return nil }
        // An imported profile must never stage another device's
        // identity keys, even if the file contains them.
        profile = shareableProfile(profile)
        profile.id = UUID()
        profile.date = Date()
        return profile
    }

    /// Keeps an imported profile and, when restoring, also
    /// stages its values.
    func addProfile(_ imported: Profile, applying: Bool) {
        // Imported profiles (file, string or photo) never carry
        // device-identity keys into this device.
        let profile = shareableProfile(imported)
        profiles.insert(profile, at: 0)
        saveJSON(profiles, to: profilesURL)
        recordHistory(title: L("プロファイル読み込み"), detail: profile.name)
        if applying { applyProfile(profile) }
    }

    /// Remembers one successfully read set of settings for
    /// Home, replacing the previous set. The display matches
    /// what restoring staged: device-identity presets and
    /// keys are left out, and the legacy subtype spelling is
    /// shown under the spelling iOS reads. `persist` is off
    /// only for the beta automatic tests, so a test run never
    /// replaces what Home shows on the device.
    func recordLastReadSettings(presetIDs: [String]?,
                                profile: Profile?,
                                persist: Bool = true) {
        let identifierPresetIDs: Set<String> = [
            "spoofDuo", "salesSuffixLLA",
        ]
        var seen: Set<String> = []
        let keptPresetIDs = presetIDs?.filter {
            !identifierPresetIDs.contains($0)
                && seen.insert($0).inserted
        }
        var values: [String: ProfileValue] = [:]
        if let profile {
            for (key, value) in shareableProfile(profile).values {
                if case .remove = value {
                    values[key] = .remove
                } else if let any = value.anyValue {
                    let normalized = Self.normalizingLegacySubtypeSpelling(
                        any, for: key)
                    values[key] = ProfileValue(normalized) ?? value
                } else {
                    values[key] = value
                }
            }
        }
        let name = profile?.name.trimmingCharacters(
            in: .whitespacesAndNewlines)
        lastReadSettings = LastReadSettings(
            date: Date(),
            presetIDs: keptPresetIDs,
            profileName: name?.isEmpty == false ? name : nil,
            values: values)
        if persist, let lastReadSettings {
            saveJSON(lastReadSettings, to: lastReadSettingsURL)
        }
    }

    // Access route / diagnostics
    var accessRoute: Int {
        get { GXCustomizationAccess.selectedAccessRoute() }
        set { GXCustomizationAccess.setSelectedAccessRoute(newValue); objectWillChange.send() }
    }

    func diagnosticsText() -> String {
        var lines: [String] = []
        lines.append(L("経路：") + GXCustomizationAccess.accessRouteName(forValue: accessRoute))
        lines.append(L("hotd0g対応：") + (GXHotd0gAccess.supported() ? L("はい") : L("いいえ")))
        lines.append(L("hotd0g接続：") + (GXHotd0gAccess.available() ? "OK" : L("未接続")))
        lines.append(L("バックエンド：") + GXHotd0gAccess.backendTag())
        for (k, v) in GXHotd0gAccess.diagnostics().sorted(by: { $0.key < $1.key }) {
            lines.append("\(k)：\(v)")
        }
        return lines.joined(separator: "\n")
    }

    // File browser
    nonisolated func listDirectory(_ path: String) throws -> [FileEntry] {
        try withAccessPath(path) {
            let urls = try FileManager.default.contentsOfDirectory(
                at: URL(fileURLWithPath: path),
                includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey, .contentModificationDateKey])
            return urls.map { url in
                let v = try? url.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey, .contentModificationDateKey])
                return FileEntry(name: url.lastPathComponent, path: url.path,
                                 isDirectory: v?.isDirectory ?? false,
                                 size: Int64(v?.fileSize ?? 0),
                                 modified: v?.contentModificationDate)
            }.sorted {
                if $0.isDirectory != $1.isDirectory { return $0.isDirectory }
                return $0.name.localizedStandardCompare($1.name) == .orderedAscending
            }
        }
    }

    nonisolated func directorySize(_ path: String) -> Int64 {
        var total: Int64 = 0
        guard let walker = FileManager.default.enumerator(
            at: URL(fileURLWithPath: path), includingPropertiesForKeys: [.fileSizeKey]) else { return 0 }
        for case let url as URL in walker {
            total += Int64((try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0)
        }
        return total
    }

    // Apps + cache cleaner. Building the list walks the
    // launch-services database and every app proxy, which made
    // each app-picker screen wait for it again. The list is
    // kept for a minute; installing or deleting an app shows
    // up on the next visit after that, and no current value
    // (cache size, container) is ever taken from this cache.
    private nonisolated static let installedAppsCondition =
        NSCondition()
    private nonisolated(unsafe) static var installedAppsCache:
        (date: Date, apps: [AppEntry])?
    private nonisolated(unsafe) static var installedAppsBuilding =
        false

    /// Last built list, kept on disk so the app screens can
    /// show it instantly and refresh behind it instead of
    /// waiting for the full LaunchServices inventory (which
    /// can take many seconds on device) before anything
    /// appears. Names, developers, dates and bundle paths
    /// only; no current value is ever taken from it.
    nonisolated static var appListCacheURL: URL {
        supportDirectory.appendingPathComponent("app-list-cache.json")
    }

    nonisolated func installedAppsCached() -> [AppEntry] {
        Self.installedAppsCondition.lock()
        let memory = Self.installedAppsCache?.apps
        Self.installedAppsCondition.unlock()
        if let memory, !memory.isEmpty { return memory }
        guard let data = try? Data(contentsOf: Self.appListCacheURL),
              let apps = try? JSONDecoder().decode(
                  [AppEntry].self, from: data)
        else { return [] }
        return apps
    }

    nonisolated func installedApps() -> [AppEntry] {
        // One builder at a time: other callers wait for the
        // same result instead of each walking LaunchServices
        // (and the discovery scan) in parallel.
        Self.installedAppsCondition.lock()
        while Self.installedAppsBuilding {
            Self.installedAppsCondition.wait()
        }
        if let cache = Self.installedAppsCache,
           Date().timeIntervalSince(cache.date) < 60 {
            let apps = cache.apps
            Self.installedAppsCondition.unlock()
            return apps
        }
        Self.installedAppsBuilding = true
        Self.installedAppsCondition.unlock()
        // The inventory reads the LaunchServices database, so
        // every installed app appears with its display name,
        // developer and install date — not only the apps whose
        // data container could be discovered, and never with a
        // bare bundle identifier when a name is known. The
        // older container scan stays as a fallback.
        var apps: [AppEntry] = []
        let inventory = GXCustomizationAccess
            .launchApplicationInventory(true)
        let complete = (inventory["complete"] as? NSNumber)?
            .boolValue == true
        if let items = inventory["applications"]
            as? [[String: Any]] {
            var seen: Set<String> = []
            for item in items {
                guard let id = item["identifier"] as? String,
                      seen.insert(id).inserted,
                      (item["installed"] as? NSNumber)?.boolValue
                        != false
                else { continue }
                let epoch = (item["installedDate"] as? NSNumber)?
                    .doubleValue
                apps.append(AppEntry(
                    identifier: id,
                    name: (item["name"] as? String) ?? id,
                    developer: (item["developer"] as? String) ?? "",
                    installedDate: epoch.map {
                        Date(timeIntervalSince1970: $0)
                    },
                    isSystem: (item["system"] as? NSNumber)?
                        .boolValue ?? false,
                    bundlePath: item["bundle"] as? String))
            }
        }
        if apps.isEmpty {
            apps = GXCustomizationAccess.launchApplications()
                .compactMap { dict in
                    guard let id = dict["identifier"] else {
                        return nil
                    }
                    return AppEntry(identifier: id,
                                    name: dict["name"] ?? id)
                }
        }
        apps = AppSort.name.sorted(apps)
        Self.installedAppsCondition.lock()
        // Only a complete roster is kept. An incomplete or
        // empty result may be missing apps (or still list
        // removed ones), so the next visit tries again
        // instead of serving it as the full list for a minute.
        if complete && apps.count > 1 {
            Self.installedAppsCache = (Date(), apps)
        }
        if apps.count > 1,
           let data = try? JSONEncoder().encode(apps) {
            try? FileManager.default.createDirectory(
                at: Self.supportDirectory,
                withIntermediateDirectories: true)
            try? data.write(to: Self.appListCacheURL,
                            options: .atomic)
        }
        Self.installedAppsBuilding = false
        Self.installedAppsCondition.broadcast()
        Self.installedAppsCondition.unlock()
        return apps
    }

    /// Opens any installed app through LaunchServices.
    /// Returns false for apps that cannot be opened (some
    /// system apps), so the caller can say so plainly.
    @discardableResult
    func openApp(_ identifier: String) -> Bool {
        GXCustomizationAccess.openApplication(identifier)
    }

    /// Empties only Library/Caches and tmp inside the app's data container.
    func cleanCache(for app: AppEntry, completion: @escaping (String) -> Void) {
        Task.detached(priority: .userInitiated) { [weak self] in
            guard let self else { return }
            let result: String
            var didDelete = false
            do {
                guard let container = GXCustomizationAccess.launchContainer(for: app.identifier) else {
                    throw NSError(domain: "Pudd1e", code: -9, userInfo: [
                        NSLocalizedDescriptionKey: L("アプリのデータ領域が見つかりませんでした。")])
                }
                var freed: Int64 = 0
                var failed = 0
                for sub in ["Library/Caches", "tmp"] {
                    let dir = container + "/" + sub
                    let outcome = try self.withAccessPath(dir)
                        { () -> (Int64, Int) in
                        var removed: Int64 = 0
                        var failures = 0
                        let items = (try? FileManager.default
                            .contentsOfDirectory(atPath: dir)) ?? []
                        for item in items {
                            let path = dir + "/" + item
                            let size = self.directorySize(path)
                            do {
                                try FileManager.default
                                    .removeItem(atPath: path)
                                removed += size
                            } catch {
                                failures += 1
                            }
                        }
                        return (removed, failures)
                    }
                    freed += outcome.0
                    failed += outcome.1
                }
                didDelete = freed > 0 || failed == 0
                let freedText = ByteCountFormatter.string(
                    fromByteCount: freed, countStyle: .file)
                if failed > 0 {
                    result = CL("\(app.name) のキャッシュを一部削除しました（約 \(freedText)）。\(failed) 件は削除できませんでした。",
                                "Deleted part of \(app.name)'s cache (approx. \(freedText)). \(failed) items could not be deleted.",
                                "已删除 \(app.name) 的部分缓存（约 \(freedText)）。\(failed) 项无法删除。",
                                "Se eliminó parte de la caché de \(app.name) (aprox. \(freedText)). \(failed) elementos no se pudieron eliminar.")
                } else {
                    result = CL("\(app.name) のキャッシュを削除しました（約 \(freedText)）。",
                                "Deleted \(app.name)'s cache (approx. \(freedText)).",
                                "已删除 \(app.name) 的缓存（约 \(freedText)）。",
                                "Se eliminó la caché de \(app.name) (aprox. \(freedText)).")
                }
            } catch {
                result = CL("キャッシュを削除できませんでした。", "Couldn't delete the cache. ", "无法删除缓存。", "No se pudo eliminar la caché. ")
                    + localizedFailureText(error)
            }
            let record = didDelete
            await MainActor.run {
                if record {
                    self.recordHistory(title: L("キャッシュ整理"),
                                       detail: app.name)
                }
                completion(result)
            }
        }
    }

    func cacheSize(for app: AppEntry, completion: @escaping (Int64?) -> Void) {
        Task.detached(priority: .utility) { [weak self] in
            guard let self, let container = GXCustomizationAccess.launchContainer(for: app.identifier) else {
                await MainActor.run { completion(nil) }
                return
            }
            var total: Int64 = 0
            var measured = true
            for sub in ["Library/Caches", "tmp"] {
                let dir = container + "/" + sub
                if let size = try? self.withAccessPath(dir, {
                    self.directorySize(dir)
                }) {
                    total += size
                } else {
                    measured = false
                }
            }
            let result: Int64? = measured ? total : nil
            await MainActor.run { completion(result) }
        }
    }
}
