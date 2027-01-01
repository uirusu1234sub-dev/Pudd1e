// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — original MobileGestalt document store.
// Access to the MobileGestalt cache uses the GX* access layer adapted from
// GestaltX (GPL-3.0, huamidev), which chains hotd0g (lostfnm) with a
// containermanagerd query so it works on iOS 27.3 and later.
import Foundation
import UIKit

enum StagedValue {
    case set(Any)
    case remove
}

@MainActor
final class Store: ObservableObject {
    nonisolated static let devicePath = "/private/var/containers/Shared/SystemGroup/systemgroup.com.apple.mobilegestaltcache/Library/Caches/com.apple.MobileGestalt.plist"

    @Published var loaded = false
    @Published var busy = false
    @Published var extra: [String: Any] = [:]
    /// Every top-level MobileGestalt item, including CacheExtra
    /// itself, so no item is hidden from the individual settings
    /// screen. CacheExtra values are edited below; the other
    /// top-level items are cache integrity data and are shown
    /// read-only rather than rewritten.
    @Published var rootItems: [String: Any] = [:]
    @Published var staged: [String: StagedValue] = [:]
    /// Staged Dynamic Island always-render change, kept apart
    /// from `staged` because it writes .GlobalPreferences.plist,
    /// not MobileGestalt: folding it into the Gestalt dictionary
    /// would leak it into profiles and shared setting codes.
    /// It still applies from the same bottom apply bar, in the
    /// same confirmation, as every other staged change.
    @Published var stagedIslandRender: Bool? = nil
    /// Everything waiting for the bottom apply bar.
    var stagedCount: Int {
        staged.count + (stagedIslandRender == nil ? 0 : 1)
    }
    var hasStaged: Bool { stagedCount > 0 }
    @Published var log: [String] = []
    @Published var message: String?
    /// Set after a successful apply / restore so the interface can
    /// offer an in-app respring instead of asking for a reboot.
    @Published var respringPromptTitle: String?
    @Published var respringPromptMessage: String?
    @Published var showingRespring = false
    func offerRespring(_ title: String, _ text: String) {
        respringPromptTitle = title
        respringPromptMessage = text
    }
    /// Alert title matching the outcome, instead of a generic app name
    /// for both success and failure.
    @Published var alertTitle = "Pudd1e"
    func show(_ title: String, _ text: String) { alertTitle = title; message = text }
    @Published var lastBackupName: String?
    @Published var history: [HistoryEntry] = []
    @Published var backups: [BackupInfo] = []
    @Published var profiles: [Profile] = []
    /// The settings most recently read from the camera, a
    /// pasted string or JSON, or Pudd1eShare. Home keeps
    /// showing these items until another set is read, even
    /// after the app is relaunched.
    @Published var lastReadSettings: LastReadSettings?
    @Published var favoriteKeys: Set<String> = []

    private var root: [String: Any] = [:]
    private var observer: NSObjectProtocol?

    init() {
        favoriteKeys = Set(UserDefaults.standard.stringArray(forKey: "poth0le.favorites") ?? [])
        observer = NotificationCenter.default.addObserver(
            forName: Notification.Name("GestaltX.worse_query.log"), object: nil, queue: .main
        ) { [weak self] note in
            if let text = note.userInfo?["message"] as? String {
                Task { @MainActor in self?.appendLog(text) }
            }
        }
    }

    func appendLog(_ text: String) {
        log.append(text)
        if log.count > 300 { log.removeFirst(log.count - 300) }
    }

    var deviceSummary: String {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        return "\(UIDevice.current.model) · iOS \(v.majorVersion).\(v.minorVersion).\(v.patchVersion)"
    }

    // MARK: - Access helpers (run off the main actor)

    nonisolated func withAccess<T>(_ body: () throws -> T) throws -> T {
        try withAccessPath((Self.devicePath as NSString).deletingLastPathComponent, body)
    }

    nonisolated func withAccessPath<T>(_ dir: String, _ body: () throws -> T) throws -> T {
        // Acquire the Library root itself for anything under it,
        // exactly as IslandRender does for
        // .GlobalPreferences.plist. Acquiring a subdirectory
        // such as Library/Preferences succeeds but yields a
        // scope that can read yet is refused on write
        // ("You don't have permission to save the file
        // \".GlobalPreferences.plist\" in the folder
        // \"Preferences\"."), so every toggle screen writing a
        // preference plist failed on Apply while Dynamic Island
        // always-render, which acquires the root, worked. The
        // Library root is also one of the access layer's helper
        // roots.
        let libraryRoot = "/private/var/mobile/Library"
        let target = dir == libraryRoot
            || dir.hasPrefix(libraryRoot + "/") ? libraryRoot : dir
        let handle = GXCustomizationAccess.acquirePath(target)
        guard handle >= 0 else {
            if handle == GXMGTokenError.protectedGroup.rawValue {
                throw NSError(domain: "Pudd1e", code: Int(handle), userInfo: [
                    NSLocalizedDescriptionKey: L("LiveContainerの証明書とApp Groupデータを守るため、iOS 27.3以降では止めています。LiveContainerに未使用のApp Groupを追加して署名するか、Pudd1eを単体でインストールしてください。")])
            }
            throw NSError(domain: "Pudd1e", code: Int(handle), userInfo: [
                NSLocalizedDescriptionKey: L("MobileGestaltへのアクセスが拒否されました。OSのバージョン、App Group付きで署名されているか、ログを確認してください。")])
        }
        defer { worse_query_release(handle) }
        return try body()
    }

    private nonisolated func readRoot() throws -> [String: Any] {
        try withAccess {
            let data = try Data(contentsOf: URL(fileURLWithPath: Self.devicePath))
            guard let root = try PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any],
                  root["CacheExtra"] is [String: Any] else {
                throw NSError(domain: "Pudd1e", code: -1, userInfo: [
                    NSLocalizedDescriptionKey: L("CacheExtraを含むMobileGestalt plistが読み取れませんでした。")])
            }
            return root
        }
    }

    // MARK: - Load / apply / restore

    func load() {
        guard !busy else { return }
        busy = true; message = nil
        Task.detached(priority: .userInitiated) { [weak self] in
            guard let self else { return }
            do {
                let root = try self.readRoot()
                await MainActor.run {
                    self.root = root
                    self.rootItems = root
                    self.extra = root["CacheExtra"] as? [String: Any] ?? [:]
                    self.loaded = true
                    self.pruneStagedNoOps()
                    self.busy = false
                    self.appendLog(L("読み込み完了：CacheExtra \(self.extra.count) 件"))
                    self.warmAccessGrants()
                }
            } catch {
                await MainActor.run {
                    self.busy = false
                    self.show(L("読み込めませんでした"), localizedFailureText(error))
                    self.appendLog(L("読み込み失敗：") + error.localizedDescription)
                }
            }
        }
    }

    /// Acquires the grants tool screens need most, in the
    /// background after the first load, so opening a tool does
    /// not wait for hotd0g to resolve each one then. Grants are
    /// kept by the access layer; values are still read fresh
    /// from the real files on every screen. Failures are silent:
    /// the screen that needs the grant retries on its own and
    /// reports the error there.
    private func warmAccessGrants() {
        Task.detached(priority: .utility) { [weak self] in
            guard let self else { return }
            for dir in ["/private/var/mobile/Library",
                        "/private/var/mobile/Media",
                        "/private/var/mobile/Containers",
                        "/private/var/mobile/Managed Preferences/mobile"] {
                _ = try? self.withAccessPath(dir) { }
            }
        }
    }

    /// Pull-to-refresh: keep the spinner until loading really ends,
    /// like Apple's apps, instead of dismissing immediately.
    func loadAndWait() async {
        if busy { while busy { try? await Task.sleep(for: .milliseconds(80)) }; return }
        load()
        while busy { try? await Task.sleep(for: .milliseconds(80)) }
    }

    private func currentValue(for key: String) -> Any? {
        if case .set(let v) = staged[key] { return v }
        if case .remove = staged[key] { return nil }
        return extra[key]
    }

    /// Stages one change, dropping the reservation instead when
    /// it puts the key back exactly as it already is on the
    /// device (same value and kind, or removing a key that is
    /// not there). Without this, flipping a preset switch on
    /// and back off before applying left a reservation that
    /// changed nothing, so the apply bar and its count stayed
    /// on screen. Every staging path (presets and packs,
    /// individual settings, key editing, profiles, device
    /// spoofing, Shortcuts) goes through here, so returning any
    /// of them to the current state clears its reservation and
    /// the bar disappears once the count reaches zero.
    func setStaged(_ value: StagedValue, for key: String) {
        if loaded {
            switch value {
            case .remove where extra[key] == nil:
                staged.removeValue(forKey: key)
                return
            case .set(let newValue)
                where Self.sameValueAndKind(newValue, extra[key]):
                staged.removeValue(forKey: key)
                return
            default:
                break
            }
        }
        staged[key] = value
    }

    /// Drops reservations that a fresh read shows are already
    /// in effect, for example after pull-to-refresh.
    func pruneStagedNoOps() {
        guard loaded else { return }
        for (key, value) in Array(staged) {
            setStaged(value, for: key)
        }
    }

    func isPresetOn(_ preset: Preset) -> Bool {
        preset.values.allSatisfy { key, value in
            guard let current = currentValue(for: key) else { return false }
            if preset.merge, let want = value as? [String: Any], let have = current as? [String: Any] {
                return want.allSatisfy { sub in have[sub.key].map { Self.valuesEqual($0, sub.value) } ?? false }
            }
            return Self.valuesEqual(current, value)
        }
    }

    /// Original values recorded when a preset is first enabled, so
    /// disabling restores them (GestaltX-style per-preset restore)
    /// instead of blindly deleting keys that may have existed before.
    private var presetOriginals: [String: [String: ProfileValue]] {
        get {
            guard let data = UserDefaults.standard.data(forKey: "poth0le.presetOriginals"),
                  let decoded = try? JSONDecoder().decode([String: [String: ProfileValue]].self, from: data)
            else { return [:] }
            return decoded
        }
        set {
            if let data = try? JSONEncoder().encode(newValue) {
                UserDefaults.standard.set(data, forKey: "poth0le.presetOriginals")
            }
        }
    }

    /// Earlier versions wrote the subtype under the misspelled
    /// subkey "ArtworkDeviceSubtype" (lowercase t). iOS reads
    /// "ArtworkDeviceSubType" (capital T) and ignores the other
    /// spelling, so choosing a subtype changed nothing on the
    /// device. Drop the misspelled subkey whenever ArtworkTraits
    /// is staged through a preset, so applying also cleans up
    /// the stray value those versions left behind.
    private func removingLegacySubtypeSpelling(
        _ traits: [String: Any], for key: String) -> [String: Any] {
        guard key == "oPeik/9e8lQWMszEjbPzng" else { return traits }
        var cleaned = traits
        cleaned.removeValue(forKey: "ArtworkDeviceSubtype")
        return cleaned
    }

    /// The same misspelling in a profile or setting code saved
    /// by an earlier version: rename it to the spelling iOS
    /// reads, so restoring an old code still applies the
    /// subtype it was saved with. When both spellings are
    /// present, the correct one wins and the stray is dropped.
    static func normalizingLegacySubtypeSpelling(
        _ value: Any, for key: String) -> Any {
        guard key == "oPeik/9e8lQWMszEjbPzng",
              var traits = value as? [String: Any],
              let legacy = traits.removeValue(
                forKey: "ArtworkDeviceSubtype") else {
            return value
        }
        if traits["ArtworkDeviceSubType"] == nil {
            traits["ArtworkDeviceSubType"] = legacy
        }
        return traits
    }

    func togglePreset(_ preset: Preset) {
        if isPresetOn(preset) {
            let originals = presetOriginals[preset.id] ?? [:]
            for (key, value) in preset.values {
                if preset.merge, let want = value as? [String: Any],
                   var have = currentValue(for: key) as? [String: Any] {
                    for sub in want.keys { have.removeValue(forKey: sub) }
                    have = removingLegacySubtypeSpelling(have, for: key)
                    setStaged(have.isEmpty ? .remove : .set(have), for: key)
                } else if staged[key] != nil,
                          !(extra[key].map {
                              Self.valuesEqual($0, value)
                          } ?? false) {
                    // The preset is on only as a reservation:
                    // it was never applied, so turning it back
                    // off simply cancels the reservation and
                    // returns to what is on the device now.
                    // Staging the recorded original instead
                    // left a change behind whenever that record
                    // came from an earlier cycle (for example
                    // an original of 0 while the key is absent
                    // now), so the apply bar stayed on screen
                    // with a count that changed nothing back.
                    staged.removeValue(forKey: key)
                } else if let original = originals[key], let any = original.anyValue {
                    setStaged(.set(any), for: key)
                } else {
                    setStaged(.remove, for: key)
                }
            }
            appendLog(L("プリセットを外す予約：") + preset.title)
        } else {
            // Record what is on the device now, every time
            // the preset is turned on from off. Keeping the
            // first record forever meant a later cycle could
            // restore a value from an earlier state of the
            // device instead of the one this cycle started
            // from.
            var all = presetOriginals
            var recorded: [String: ProfileValue] = [:]
            for key in preset.values.keys {
                if let current = extra[key], let pv = ProfileValue(current) {
                    recorded[key] = pv
                }
            }
            all[preset.id] = recorded
            presetOriginals = all
            for (key, value) in preset.values {
                if preset.merge, let want = value as? [String: Any] {
                    var have = currentValue(for: key) as? [String: Any] ?? [:]
                    have = removingLegacySubtypeSpelling(have, for: key)
                    for (sub, subValue) in want { have[sub] = subValue }
                    setStaged(.set(have), for: key)
                } else {
                    setStaged(.set(value), for: key)
                }
            }
            appendLog(L("プリセットを有効にする予約：") + preset.title)
        }
    }

    /// Stage removal of every preset key (merge presets only lose their subkeys).
    func stageRemoveAllPresets() {
        for preset in Presets.all where isPresetOn(preset) { togglePreset(preset) }
        appendLog(L("全プリセットを外す予約をしました"))
    }

    func stage(key: String, value: StagedValue) { setStaged(value, for: key) }

    /// Every CacheExtra key that can be handled: keys present on
    /// this device, keys already reserved, every known key, and
    /// every key used by a preset. Nothing present on the device
    /// is filtered out, whatever its value type.
    var allGestaltKeys: [String] {
        var keys = Set(extra.keys)
        keys.formUnion(staged.keys)
        keys.formUnion(KnownKeys.names.keys)
        for preset in Presets.all { keys.formUnion(preset.values.keys) }
        return keys.sorted {
            (KnownKeys.names[$0] ?? $0) < (KnownKeys.names[$1] ?? $1)
        }
    }

    /// First non-pack preset using each key, built once per
    /// language. Looking this up by scanning every preset for
    /// every row (category, explanation and value kind each
    /// scanned separately) made the individual-settings and
    /// key-editor lists stutter while scrolling: hundreds of
    /// rows times dozens of presets per row.
    private var presetByKeyLanguage = ""
    private var presetByKey: [String: Preset] = [:]
    func preset(forKey key: String) -> Preset? {
        let language = L10n.resolved
        if language != presetByKeyLanguage {
            presetByKeyLanguage = language
            var map: [String: Preset] = [:]
            var anyMap: [String: Preset] = [:]
            for preset in Presets.all {
                for key in preset.values.keys {
                    if anyMap[key] == nil { anyMap[key] = preset }
                    if preset.category != L("パック"), map[key] == nil {
                        map[key] = preset
                    }
                }
            }
            presetByKey = map
            anyPresetByKey = anyMap
        }
        return presetByKey[key]
    }

    /// Same lookup including packs, for the value-kind
    /// fallback, which originally scanned every preset.
    private var anyPresetByKey: [String: Preset] = [:]
    func anyPreset(forKey key: String) -> Preset? {
        _ = preset(forKey: key) // builds both maps when needed
        return anyPresetByKey[key]
    }

    /// Category for search and sectioning: the category of the
    /// single preset that uses the key, then identity / known /
    /// other. Packs combine other presets, so a pack must not
    /// claim the category of every key it touches.
    func gestaltCategory(for key: String) -> String {
        if let preset = preset(forKey: key) {
            return preset.category
        }
        if Self.identityKeys.contains(key) {
            return CL("端末識別子", "Device Identity", "设备标识", "Identidad del dispositivo")
        }
        if KnownKeys.names[key] != nil {
            return CL("既知の項目", "Known Items", "已知项目", "Elementos conocidos")
        }
        return CL("その他の項目", "Other Items", "其他项目", "Otros elementos")
    }

    /// Key-editor staging goes through the same dangerous-edit
    /// lock as individual settings. Presets and profiles stage
    /// through their own reviewed flows.
    @discardableResult
    func stageField(key: String, value: StagedValue) -> Bool {
        guard UserDefaults.standard.bool(
            forKey: "poth0le.allowDangerousKeys") else { return false }
        setStaged(value, for: key)
        return true
    }

    var dangerousEditingEnabled: Bool {
        UserDefaults.standard.bool(forKey: "poth0le.allowDangerousKeys")
    }

    // MARK: - Individual settings (every Gestalt item as a toggle)

    /// The value currently in effect for display: staged change if
    /// any, otherwise the value read from the current Gestalt.
    func effectiveValue(for key: String) -> Any? { currentValue(for: key) }

    /// Whether the item reads as ON right now. Numbers/booleans are
    /// on when non-zero; other values are on when present.
    func isKeyOn(_ key: String) -> Bool {
        guard let value = effectiveValue(for: key) else { return false }
        if let number = value as? NSNumber { return number.doubleValue != 0 }
        return true
    }

    /// Whether this item can be flipped with a toggle at all.
    /// Identity keys are never toggled; non-numeric values can only
    /// be removed/restored when an original value exists.
    func canToggleKey(_ key: String) -> Bool {
        if Self.identityKeys.contains(key),
           !UserDefaults.standard.bool(forKey: "poth0le.allowDangerousKeys") {
            return false
        }
        let value = effectiveValue(for: key) ?? extra[key]
        if value == nil { return true }          // absent: turning on writes 1
        if value is NSNumber { return true }
        return extra[key] != nil                 // removable + restorable
    }

    func toggleKey(_ key: String) {
        // Individual settings are locked until dangerous Gestalt
        // editing is enabled in Settings.
        guard UserDefaults.standard.bool(forKey: "poth0le.allowDangerousKeys"),
              canToggleKey(key) else { return }
        let current = effectiveValue(for: key)
        // Flipping back to the on/off state already on the
        // device cancels the reservation outright, restoring
        // the exact original value (or its absence) instead of
        // staging a look-alike such as 0 for a key that was not
        // there, or 1 for a key that held another number.
        func isOn(_ value: Any?) -> Bool {
            guard let value else { return false }
            if let number = value as? NSNumber {
                return number.doubleValue != 0
            }
            return true
        }
        if loaded, isOn(current) != isOn(extra[key]) {
            staged.removeValue(forKey: key)
        } else if let number = current as? NSNumber {
            let isBool = CFGetTypeID(number) == CFBooleanGetTypeID()
            let on = number.doubleValue != 0
            setStaged(.set(isBool ? NSNumber(value: !on)
                                  : NSNumber(value: on ? 0 : 1)),
                      for: key)
        } else if current != nil {
            setStaged(.remove, for: key)
        } else if let original = extra[key] {
            setStaged(.set(original), for: key)
        } else {
            setStaged(.set(NSNumber(value: 1)), for: key)
        }
        appendLog(L("個別設定を切り替える予約：") + (KnownKeys.names[key] ?? key))
    }
    /// How a value is edited: only true boolean values get a
    /// toggle. Strings and numbers are typed in. In the key
    /// editor the kind itself can also be changed between
    /// string, number, and boolean; other kinds (dictionaries,
    /// arrays, data) are kept as they are unless converted.
    enum ValueKind: Hashable {
        case boolean, string, number, other

        /// Formal name of the kind, shown in the key editor and
        /// in the staged-changes list.
        var label: String {
            switch self {
            case .boolean: return L("ブール値")
            case .string: return L("文字列")
            case .number: return L("数値")
            case .other: return L("その他")
            }
        }
    }

    nonisolated static func valueKind(of value: Any?) -> ValueKind {
        guard let value else { return .boolean }
        if let number = value as? NSNumber {
            return CFGetTypeID(number) == CFBooleanGetTypeID() ? .boolean : .number
        }
        if value is String { return .string }
        return .other
    }

    func valueKind(for key: String) -> ValueKind {
        let value = effectiveValue(for: key) ?? extra[key]
            ?? anyPreset(forKey: key)?.values[key]
        return Self.valueKind(of: value)
    }

    /// Stages a typed-in string / number value. Returns false
    /// when the text is not a valid number for a numeric key.
    @discardableResult
    func stageEditedValue(key: String, text: String) -> Bool {
        guard UserDefaults.standard.bool(forKey: "poth0le.allowDangerousKeys")
        else { return false }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        switch valueKind(for: key) {
        case .string:
            setStaged(.set(trimmed), for: key)
        case .number:
            // Digits only, matching the numeric input field:
            // no signs, decimal points, or other characters.
            guard trimmed.allSatisfy({ $0.isASCII && $0.isNumber }),
                  let int = Int64(trimmed) else {
                return false
            }
            setStaged(.set(NSNumber(value: int)), for: key)
        case .boolean, .other:
            return false
        }
        appendLog(L("個別設定を変更する予約：") + (KnownKeys.names[key] ?? key))
        return true
    }

    func clearStaged() {
        staged.removeAll()
        stagedIslandRender = nil
    }

    /// Cancels one staged change, leaving the rest reserved.
    func unstage(_ key: String) {
        staged.removeValue(forKey: key)
        appendLog(L("予約を取り消しました：") + (KnownKeys.names[key] ?? key))
    }

    func apply() {
        guard loaded, hasStaged, !busy else { return }
        busy = true; message = nil
        let changes = staged
        let islandRender = stagedIslandRender
        Task.detached(priority: .userInitiated) { [weak self] in
            guard let self else { return }
            do {
                // Each side keeps its own pre-change backup and
                // verifies by re-reading. If the second side
                // fails, the staged changes stay reserved so the
                // same values can be applied again; re-applying
                // values that already landed is harmless.
                var backupName: String? = nil
                if !changes.isEmpty {
                    backupName = try self.performApply(changes)
                }
                if let islandRender {
                    try IslandRender.set(islandRender, store: self)
                }
                let root = try self.readRoot()
                let totalCount = changes.count + (islandRender == nil ? 0 : 1)
                await MainActor.run {
                    self.root = root
                    self.rootItems = root
                    self.extra = root["CacheExtra"] as? [String: Any] ?? [:]
                    // Reservations added or changed while
                    // applying were not part of this apply:
                    // subtract only the snapshot that was
                    // applied, and keep the rest reserved.
                    for (key, change) in changes {
                        switch (self.staged[key], change) {
                        case (.some(.remove), .remove):
                            self.staged.removeValue(forKey: key)
                        case (.some(.set(let current)),
                              .set(let applied))
                            where Self.sameValueAndKind(current, applied):
                            self.staged.removeValue(forKey: key)
                        default:
                            break
                        }
                    }
                    if self.stagedIslandRender == islandRender {
                        self.stagedIslandRender = nil
                    }
                    self.pruneStagedNoOps()
                    if let backupName { self.lastBackupName = backupName }
                    self.busy = false
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    self.offerRespring(L("適用しました"), L("リスプリングすると反映される場合があります。反映されない場合は、端末を再起動してください。"))
                    if let backupName {
                        self.appendLog(L("適用完了。バックアップ：") + backupName)
                        self.recordHistory(title: L("適用"), detail: L("\(totalCount) 件のキーを変更。バックアップ：") + backupName)
                    } else {
                        self.appendLog(CL("適用完了：Dynamic Islandを常に描画",
                                          "Applied: Always Render Dynamic Island",
                                          "已应用：始终绘制Dynamic Island",
                                          "Aplicado: Dibujar siempre Dynamic Island"))
                        self.recordHistory(title: L("適用"), detail: CL("Dynamic Islandを常に描画を\(islandRender == true ? "オン" : "オフ")にしました。",
                                          "Always Render Dynamic Island turned \(islandRender == true ? "on" : "off").",
                                          "已\(islandRender == true ? "开启" : "关闭")始终绘制Dynamic Island。",
                                          "Dibujar siempre Dynamic Island se \(islandRender == true ? "activó" : "desactivó")."))
                    }
                    self.refreshBackups()
                }
            } catch {
                await MainActor.run {
                    self.busy = false
                    UINotificationFeedbackGenerator().notificationOccurred(.error)
                    self.show(L("適用できませんでした"), localizedFailureText(error))
                    self.appendLog(L("適用失敗：") + error.localizedDescription)
                }
            }
        }
    }

    private nonisolated func performApply(_ changes: [String: StagedValue]) throws -> String {
        try withAccess {
            let url = URL(fileURLWithPath: Self.devicePath)
            let originalData = try Data(contentsOf: url)
            guard var root = try PropertyListSerialization.propertyList(from: originalData, options: [], format: nil) as? [String: Any],
                  var extra = root["CacheExtra"] as? [String: Any] else {
                throw NSError(domain: "Pudd1e", code: -2, userInfo: [
                    NSLocalizedDescriptionKey: L("現在のMobileGestaltが読み取れなかったため、何も変更していません。")])
            }
            // Backup first, inside this app's container. Never shared
            // outside. If the backup cannot be verified, nothing is
            // changed.
            let name = try Self.writePreChangeBackup(
                data: originalData, prefix: "backup-",
                directory: Self.backupsDirectory)

            for (key, change) in changes {
                switch change {
                case .set(let value): extra[key] = value
                case .remove: extra.removeValue(forKey: key)
                }
            }
            root["CacheExtra"] = extra
            guard PropertyListSerialization.propertyList(root, isValidFor: .binary) else {
                throw NSError(domain: "Pudd1e", code: -3, userInfo: [
                    NSLocalizedDescriptionKey: L("編集後の内容が正しいplistにならなかったため、書き込んでいません。")])
            }
            let data = try PropertyListSerialization.data(fromPropertyList: root, format: .binary, options: 0)
            do {
                try data.write(to: url)
                // Verify by re-reading.
                let verify = try Data(contentsOf: url)
                guard let check = try PropertyListSerialization.propertyList(from: verify, options: [], format: nil) as? [String: Any],
                      let checkExtra = check["CacheExtra"] as? [String: Any] else {
                    throw NSError(domain: "Pudd1e", code: -4, userInfo: [:])
                }
                for (key, change) in changes {
                    switch change {
                    case .set(let value):
                        guard let got = checkExtra[key], Self.sameValueAndKind(got, value) else {
                            throw NSError(domain: "Pudd1e", code: -5, userInfo: [:])
                        }
                    case .remove:
                        guard checkExtra[key] == nil else {
                            throw NSError(domain: "Pudd1e", code: -6, userInfo: [:])
                        }
                    }
                }
            } catch {
                // Writing or verifying failed: put the
                // original back and confirm it by reading
                // it again, instead of leaving a state
                // that could not be verified.
                let restored = (try? originalData.write(to: url)) != nil
                    && (try? Data(contentsOf: url)) == originalData
                throw NSError(domain: "Pudd1e", code: -4, userInfo: [
                    NSLocalizedDescriptionKey: restored
                        ? CL("書き込み後の確認ができなかったため、変更前の状態に戻しました。バックアップ：\(name)",
                             "The change could not be verified after writing, so the previous state has been restored. Backup: \(name)",
                             "写入后无法确认更改，因此已恢复更改前的状态。备份：\(name)",
                             "No se pudo verificar el cambio tras escribirlo, así que se restauró el estado anterior. Copia: \(name)")
                        : CL("書き込み後の確認ができず、変更前の状態にも戻せませんでした。バックアップ「\(name)」から復元してください。",
                             "The change could not be verified after writing, and the previous state could not be restored either. Restore from the backup \u{201c}\(name)\u{201d}.",
                             "写入后无法确认更改，也无法恢复更改前的状态。请从备份“\(name)”恢复。",
                             "No se pudo verificar el cambio tras escribirlo ni restaurar el estado anterior. Restaura desde la copia «\(name)».")])
            }
            return name
        }
    }

    /// Restores MobileGestalt backup data only after
    /// checking it is a plist dictionary whose CacheExtra
    /// is also a dictionary. The state from before the
    /// restore is backed up first; after writing, the
    /// file is read back and compared, and a mismatch
    /// puts the previous state back.
    nonisolated func restoreMobileGestaltData(_ data: Data) throws {
        guard let parsed = try? PropertyListSerialization.propertyList(
                from: data, options: [], format: nil) as? [String: Any],
              parsed["CacheExtra"] is [String: Any] else {
            throw NSError(domain: "Pudd1e", code: -15, userInfo: [
                NSLocalizedDescriptionKey: CL(
                    "バックアップがCacheExtraを含むMobileGestalt plistではなかったため、何も変更していません。",
                    "The backup was not a MobileGestalt plist containing CacheExtra, so nothing was changed.",
                    "该备份不是包含 CacheExtra 的 MobileGestalt plist，因此未更改任何内容。",
                    "La copia no era un plist de MobileGestalt con CacheExtra, así que no se cambió nada.")])
        }
        try withAccess {
            let url = URL(fileURLWithPath: Self.devicePath)
            let current = try Data(contentsOf: url)
            _ = try Self.writePreChangeBackup(
                data: current, prefix: "backup-",
                directory: Self.backupsDirectory)
            do {
                try data.write(to: url)
                guard try Data(contentsOf: url) == data else {
                    throw NSError(domain: "Pudd1e", code: -16,
                                  userInfo: [:])
                }
            } catch {
                let restored = (try? current.write(to: url)) != nil
                    && (try? Data(contentsOf: url)) == current
                throw NSError(domain: "Pudd1e", code: -16, userInfo: [
                    NSLocalizedDescriptionKey: restored
                        ? CL("復元後の確認ができなかったため、復元前の状態に戻しました。",
                             "The restore could not be verified, so the state from before the restore has been put back.",
                             "无法确认恢复结果，因此已恢复到恢复前的状态。",
                             "No se pudo verificar la restauración, así que se volvió al estado anterior a la restauración.")
                        : CL("復元後の確認ができず、復元前の状態にも戻せませんでした。バックアップから復元してください。",
                             "The restore could not be verified, and the state from before the restore could not be put back either. Restore from a backup.",
                             "无法确认恢复结果，也无法恢复到恢复前的状态。请从备份恢复。",
                             "No se pudo verificar la restauración ni volver al estado anterior. Restaura desde una copia de seguridad.")])
            }
        }
    }

    func restoreLatestBackup() {
        guard !busy else { return }
        busy = true; message = nil
        Task.detached(priority: .userInitiated) { [weak self] in
            guard let self else { return }
            do {
                let dir = Self.backupsDirectory
                let files = try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.contentModificationDateKey])
                    .filter { $0.pathExtension == "plist" }
                    .sorted { (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast >
                              (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast }
                guard let latest = files.first else {
                    throw NSError(domain: "Pudd1e", code: -7, userInfo: [
                        NSLocalizedDescriptionKey: L("バックアップがまだありません。")])
                }
                let data = try Data(contentsOf: latest)
                try self.restoreMobileGestaltData(data)
                let root = try self.readRoot()
                await MainActor.run {
                    self.root = root
                    self.rootItems = root
                    self.extra = root["CacheExtra"] as? [String: Any] ?? [:]
                    self.staged.removeAll()
                    self.busy = false
                    self.offerRespring(L("戻しました"), L("リスプリングすると反映される場合があります。反映されない場合は、端末を再起動してください。"))
                    self.recordHistory(title: L("復元"), detail: latest.lastPathComponent)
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

    nonisolated static var backupsDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("poth0le/Backups", isDirectory: true)
    }

    /// Backups of .GlobalPreferences.plist (Dynamic Island
    /// always-rendering), kept apart from MobileGestalt backups
    /// so each kind restores to its own file.
    nonisolated static var globalPreferencesBackupsDirectory: URL {
        backupsDirectory.appendingPathComponent("GlobalPreferences", isDirectory: true)
    }

    /// Writes a pre-change backup with a unique name (two changes
    /// in the same second must not overwrite each other), then
    /// verifies it by reading it back. Throws before any change
    /// is made when the backup cannot be kept.
    nonisolated static func writePreChangeBackup(
        data: Data, prefix: String, directory: URL) throws -> String {
        do {
            try FileManager.default.createDirectory(
                at: directory, withIntermediateDirectories: true)
            let stamp = ISO8601DateFormatter().string(from: Date())
                .replacingOccurrences(of: ":", with: "-")
            let name = prefix + stamp + "-"
                + String(UUID().uuidString.prefix(8)) + ".plist"
            let url = directory.appendingPathComponent(name)
            try data.write(to: url, options: .atomic)
            guard try Data(contentsOf: url) == data else {
                throw NSError(domain: "Pudd1e", code: -12, userInfo: [:])
            }
            return name
        } catch {
            throw NSError(domain: "Pudd1e", code: -12, userInfo: [
                NSLocalizedDescriptionKey: L("変更前のバックアップを作成できなかったため、何も変更していません。")])
        }
    }

    nonisolated static var supportDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("poth0le", isDirectory: true)
    }

    /// Keys that identify this specific device. Never put them in a shared profile.
    nonisolated static let identityKeys: Set<String> = [
        "h9jDsbgj7xIVeIQ8S3/X3Q", "97JDvERpVwO+GHtthIh7hA", "Z/dqyWS6OZTRy10UcmUAhw",
        "bbtR9jQx50Fv5Af/affNtA", "oYicEKzVTz4/CxxE05pEgQ", "5pYKlGnYYBzGvAlIU8RjEQ",
        "yK+xavymRGZ3xWc1tb8XDg",
    ]

    nonisolated static func valuesEqual(_ a: Any, _ b: Any) -> Bool {
        if let x = a as? NSNumber, let y = b as? NSNumber { return x.compare(y) == .orderedSame }
        if let x = a as? String, let y = b as? String { return x == y }
        if let x = a as? [Any], let y = b as? [Any] {
            return x.count == y.count && zip(x, y).allSatisfy { valuesEqual($0.0, $0.1) }
        }
        if let x = a as? [String: Any], let y = b as? [String: Any] {
            return x.count == y.count && x.allSatisfy { entry in y[entry.key].map { valuesEqual(entry.value, $0) } ?? false }
        }
        return "\(a)" == "\(b)"
    }

    nonisolated static func describe(_ value: Any?) -> String {
        guard let value else { return L("（なし）") }
        if let n = value as? NSNumber {
            if CFGetTypeID(n) == CFBooleanGetTypeID() { return n.boolValue ? "true" : "false" }
            return n.stringValue
        }
        if let s = value as? String { return s }
        if let d = value as? Date { return d.localizedFormatted(date: .abbreviated, time: .standard) }
        if let d = value as? Data { return L("データ \(d.count) バイト") }
        if let a = value as? [Any] { return L("配列 \(a.count) 件") }
        if let d = value as? [String: Any] { return L("辞書 \(d.count) 件") }
        return "\(value)"
    }

    /// Value together with its kind, so a change of kind alone
    /// (for example the number 1 becoming the boolean true, or
    /// the string "1") is visible in the staged-changes list.
    nonisolated static func describeWithKind(_ value: Any?) -> String {
        guard let value else { return describe(nil) }
        return describe(value) + " · " + valueKind(of: value).label
    }

    /// Equality that also requires the same kind. Unlike
    /// `valuesEqual`, the boolean true, the number 1, and the
    /// string "1" are all different here.
    nonisolated static func sameValueAndKind(_ a: Any?, _ b: Any?) -> Bool {
        guard let a, let b else { return a == nil && b == nil }
        return valueKind(of: a) == valueKind(of: b) && valuesEqual(a, b)
    }
}
