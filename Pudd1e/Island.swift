// SPDX-License-Identifier: GPL-3.0-only
// Dynamic Island always-rendering option, Samae-style: this is
// It writes the private
// SpringBoard preference SBAlwaysRenderSystemApertureFillOnGPU
// (catalogued by Samae / Nugget, GPL-3.0) into the global
// preferences domain, so the system aperture fill — the black
// pill of the Dynamic Island itself — keeps being drawn even
// when nothing is being shown in it. Turning it off removes
// the key again. A respring is needed for SpringBoard to
// re-read it. Dynamic Island still only exists where the
// Dynamic Island capability and a suitable artwork subtype make iOS
// draw one; this switch does not create the hardware cutout.
import Darwin
import Foundation
import SwiftUI

/// Preference plists under Library/Preferences are owned by
/// cfprefsd, which keeps its own cache and rewrites the file
/// from it. Editing such a file directly without flushing that
/// cache looks successful for a moment, then cfprefsd writes
/// the old values back and the switch silently returns to its
/// previous state. Flushing before reading and after writing
/// (the approach Samae's PlistStore uses) makes the on-disk
/// edit the one that survives.
enum PreferencesCache {
    private typealias FlushFn = @convention(c) (CFString, CFString) -> Void
    private static let flushFn: FlushFn? = {
        guard let sym = dlsym(UnsafeMutableRawPointer(bitPattern: -2),
                              "_CFPreferencesFlushCachesForIdentifier")
        else { return nil }
        return unsafeBitCast(sym, to: FlushFn.self)
    }()

    /// The preferences domain a file belongs to, or nil when
    /// the file is not a cfprefsd-managed preference plist.
    static func identifier(forPath path: String) -> CFString? {
        guard path.hasSuffix(".plist"),
              path.contains("/Library/Preferences/")
                || path.hasPrefix("/private/var/preferences/")
        else { return nil }
        let name = ((path as NSString).lastPathComponent as NSString)
            .deletingPathExtension
        if name == ".GlobalPreferences" {
            return kCFPreferencesAnyApplication
        }
        return name as CFString
    }

    static func flush(path: String) {
        guard let identifier = identifier(forPath: path) else { return }
        flushFn?(identifier, kCFPreferencesCurrentUser)
    }
}

enum IslandRender {
    static let key = "SBAlwaysRenderSystemApertureFillOnGPU"
    /// Opposite switch from the same catalogue; removed when
    /// always-render is turned on so the two cannot fight.
    static let neverKey = "SBNeverRenderSystemApertureFillOnGPU"
    static let directory = "/private/var/mobile/Library"
    static let path = "/private/var/mobile/Library/Preferences/.GlobalPreferences.plist"

    private static func flush() {
        PreferencesCache.flush(path: path)
    }

    /// The current file as data and dictionary. A file
    /// that exists but cannot be read as a plist
    /// dictionary is an error, never an empty dictionary:
    /// writing the empty dictionary over it would erase
    /// every other preference in the file. Only a file
    /// that does not exist yet starts from empty.
    private static func readExisting() throws
        -> (data: Data?, dict: [String: Any]) {
        flush()
        guard FileManager.default.fileExists(atPath: path) else {
            return (nil, [:])
        }
        guard let data = FileManager.default.contents(atPath: path),
              let obj = try? PropertyListSerialization.propertyList(
                  from: data, options: [], format: nil),
              let dict = obj as? [String: Any] else {
            throw NSError(domain: "Pudd1e", code: -17, userInfo: [
                NSLocalizedDescriptionKey: CL(
                    "現在の設定ファイルが読み取れなかったため、何も変更していません。",
                    "The current settings file could not be read, so nothing was changed.",
                    "无法读取当前设置文件，因此未更改任何内容。",
                    "No se pudo leer el archivo de ajustes actual, así que no se cambió nada.")])
        }
        return (data, dict)
    }

    /// Puts the previous file back after a failed write
    /// or verification (removing the file again when
    /// there was none), and confirms the result.
    private static func rollBack(to originalData: Data?) -> Bool {
        do {
            if let originalData {
                try originalData.write(to: URL(fileURLWithPath: path))
            } else if FileManager.default.fileExists(atPath: path) {
                try FileManager.default.removeItem(atPath: path)
            }
        } catch {
            return false
        }
        flush()
        if let originalData {
            // Compare contents, not bytes: cfprefsd may
            // rewrite the same preferences in its own form.
            guard let now = FileManager.default.contents(atPath: path),
                  let before = (try? PropertyListSerialization
                      .propertyList(from: originalData, options: [],
                                    format: nil)) as? [String: Any],
                  let after = (try? PropertyListSerialization
                      .propertyList(from: now, options: [],
                                    format: nil)) as? [String: Any]
            else { return false }
            return NSDictionary(dictionary: before)
                .isEqual(to: after)
        }
        return !FileManager.default.fileExists(atPath: path)
    }

    /// Current on-disk state. Throws when the access layer
    /// cannot reach the preferences directory.
    static func isOn(store: Store) throws -> Bool {
        try store.withAccessPath(directory) {
            (try readExisting().dict[key] as? NSNumber)?
                .boolValue ?? false
        }
    }

    /// Writes (on) or removes (off) the key, then verifies by
    /// re-reading the file.
    static func set(_ on: Bool, store: Store) throws {
        try store.withAccessPath(directory) {
            // Read strictly first: an existing file that
            // cannot be read must not be replaced by an
            // almost-empty dictionary.
            let existing = try readExisting()
            // Keep the state from before this change as its own
            // backup, restorable from the Backups tab. If the
            // backup cannot be kept, nothing is changed.
            let originalData: Data
            if let existingData = existing.data {
                originalData = existingData
            } else {
                originalData = try PropertyListSerialization.data(
                    fromPropertyList: [String: Any](),
                    format: .binary, options: 0)
            }
            _ = try Store.writePreChangeBackup(
                data: originalData, prefix: "backup-",
                directory: Store.globalPreferencesBackupsDirectory)
            var dict = existing.dict
            if on {
                dict[key] = NSNumber(value: true)
                dict.removeValue(forKey: neverKey)
            } else {
                dict.removeValue(forKey: key)
            }
            guard PropertyListSerialization.propertyList(dict, isValidFor: .binary) else {
                throw NSError(domain: "Pudd1e", code: -10, userInfo: [
                    NSLocalizedDescriptionKey: L("編集後の内容が正しいplistにならなかったため、書き込んでいません。")])
            }
            do {
                let data = try PropertyListSerialization.data(
                    fromPropertyList: dict, format: .binary, options: 0)
                try data.write(to: URL(fileURLWithPath: path))
                flush()
                let check = try readExisting().dict
                let checkOn = (check[key] as? NSNumber)?
                    .boolValue ?? false
                guard checkOn == on,
                      !on || check[neverKey] == nil else {
                    throw NSError(domain: "Pudd1e", code: -11,
                                  userInfo: [:])
                }
            } catch {
                // Writing or verifying failed: put the
                // previous file back and say whether that
                // worked, instead of claiming a restore
                // that never happened.
                throw writeFailure(restored: rollBack(to: existing.data))
            }
        }
    }
    /// Restores a backed-up .GlobalPreferences.plist, keeping
    /// the current state as a new backup first.
    static func restore(data: Data, store: Store) throws {
        try store.withAccessPath(directory) {
            guard let intended = (try? PropertyListSerialization
                    .propertyList(from: data, options: [], format: nil))
                    as? [String: Any] else {
                throw NSError(domain: "Pudd1e", code: -13, userInfo: [
                    NSLocalizedDescriptionKey: L("バックアップが読み取れなかったため、何も変更していません。")])
            }
            let existing = try readExisting()
            let currentData: Data
            if let existingData = existing.data {
                currentData = existingData
            } else {
                currentData = try PropertyListSerialization.data(
                    fromPropertyList: [String: Any](),
                    format: .binary, options: 0)
            }
            _ = try Store.writePreChangeBackup(
                data: currentData, prefix: "backup-",
                directory: Store.globalPreferencesBackupsDirectory)
            do {
                try data.write(to: URL(fileURLWithPath: path))
                flush()
                // Confirm every restored item is in the
                // file now; cfprefsd may keep its own
                // items alongside them.
                let check = try readExisting().dict
                for (itemKey, itemValue) in intended {
                    guard let got = check[itemKey],
                          Store.valuesEqual(got, itemValue) else {
                        throw NSError(domain: "Pudd1e", code: -18,
                                      userInfo: [:])
                    }
                }
            } catch {
                throw writeFailure(restored: rollBack(to: existing.data))
            }
        }
    }

    /// Plain sentence in the selected language instead of
    /// Foundation's English permission message.
    private static func writeFailure(restored: Bool) -> NSError {
        NSError(domain: "Pudd1e", code: -14, userInfo: [
            NSLocalizedDescriptionKey: restored
                ? CL("設定ファイルに書き込めなかったため、変更を適用できませんでした。元の状態に戻しました。",
                     "The settings file could not be written, so the change was not applied. The previous state has been restored.",
                     "无法写入设置文件，因此未应用更改。已恢复原状。",
                     "No se pudo escribir el archivo de ajustes, así que no se aplicó el cambio. Se restauró el estado anterior.")
                : CL("設定ファイルに書き込めず、元の状態にも戻せませんでした。バックアップから復元してください。",
                     "The settings file could not be written, and the previous state could not be restored either. Restore from a backup.",
                     "无法写入设置文件，也无法恢复原状。请从备份恢复。",
                     "No se pudo escribir el archivo de ajustes ni restaurar el estado anterior. Restaura desde una copia de seguridad.")])
    }
}

/// The always-render Dynamic Island switch, shown directly as a
/// row among the Dynamic Island presets: icon, title + one-line
/// subtitle, info button and switch, in the same format and the
/// same icon colour as the surrounding display rows. Like every
/// other switch, flipping it only stages the change; nothing is
/// written until the bottom apply bar's Apply is tapped, so the
/// switch can never change the device (or silently return) on
/// its own. A respring applies it.
struct IslandToggleRow: View {
    @EnvironmentObject var store: Store
    @State private var enabled = false
    @State private var loaded = false
    @State private var busy = false
    /// The value currently in the file. The switch stages a
    /// change only while it differs from this, so setting
    /// `enabled` from the file is never mistaken for the user
    /// flipping the switch.
    @State private var applied: Bool? = nil

    var body: some View {
        HStack(spacing: DS.rowSpacing) {
            RowIcon(symbol: "capsule.fill", color: .blue)
            VStack(alignment: .leading, spacing: DS.textSpacing) {
                Text(L("Dynamic Islandを常に描画"))
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                Text(L("何も表示されていないときもDynamic Islandを描画"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1).truncationMode(.tail)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .layoutPriority(1)
            InfoButton(
                title: L("Dynamic Islandを常に描画"),
                message: CL("何も表示されていないときも、Dynamic Island自体を描画し続けます。タイマーなどを表示するものではありません。トグルを選んで、下の「適用する」を押してください。適用する前に、変更前の状態が自動でバックアップされます。反映にはリスプリングが必要です。",
                            "Keeps drawing the Dynamic Island itself even when nothing is shown in it. It does not display a timer or similar. Choose the switch, then tap Apply below. The previous state is backed up automatically before applying. A respring is needed for it to take effect.",
                            "即使没有显示任何内容，也会持续绘制Dynamic Island本身。不会显示计时器等内容。请选择开关，然后点按下方的“应用”。应用前会自动备份更改前的状态。需要重新启动 SpringBoard 才能生效。",
                            "Sigue dibujando Dynamic Island aunque no se muestre nada en ella. No muestra un temporizador ni similar. Elige el interruptor y toca Aplicar abajo. El estado anterior se copia automáticamente antes de aplicar. Se necesita un respring para que surta efecto."))
            Toggle(L("Dynamic Islandを常に描画"), isOn: $enabled)
                .labelsHidden().fixedSize()
                .accessibilityLabel(L("Dynamic Islandを常に描画"))
                .accessibilityHint(L("何も表示されていないときもDynamic Islandを描画"))
                .disabled(!loaded || busy)
                .sensoryFeedback(.selection, trigger: enabled)
                .onChange(of: enabled) { value in
                    guard loaded, !busy, let applied else { return }
                    // Stage only; the bottom apply bar writes.
                    store.stagedIslandRender = value == applied ? nil : value
                }
        }
        .onAppear { refresh() }
        .onChange(of: store.stagedIslandRender) { staged in
            // Cleared from the apply bar or the staged-changes
            // list (or applied): re-read the file so the switch
            // shows the value that is actually in effect.
            if staged == nil, loaded { refresh() }
        }
    }

    private func refresh() {
        guard !busy else { return }
        busy = true
        Task.detached(priority: .userInitiated) {
            do {
                let on = try IslandRender.isOn(store: store)
                await MainActor.run {
                    applied = on
                    // A staged choice survives leaving and
                    // returning to this row.
                    enabled = store.stagedIslandRender ?? on
                    loaded = true
                    busy = false
                }
            } catch {
                await MainActor.run {
                    loaded = false
                    busy = false
                }
            }
        }
    }
}
