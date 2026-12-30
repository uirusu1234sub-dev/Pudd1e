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

enum IslandRender {
    static let key = "SBAlwaysRenderSystemApertureFillOnGPU"
    /// Opposite switch from the same catalogue; removed when
    /// always-render is turned on so the two cannot fight.
    static let neverKey = "SBNeverRenderSystemApertureFillOnGPU"
    static let directory = "/private/var/mobile/Library"
    static let path = "/private/var/mobile/Library/Preferences/.GlobalPreferences.plist"

    /// Forces cfprefsd to flush and reload the global domain so
    /// the on-disk edit is not clobbered by its cache, the same
    /// approach Samae's PlistStore uses.
    private typealias FlushFn = @convention(c) (CFString, CFString) -> Void
    private static let flushFn: FlushFn? = {
        guard let sym = dlsym(UnsafeMutableRawPointer(bitPattern: -2),
                              "_CFPreferencesFlushCachesForIdentifier")
        else { return nil }
        return unsafeBitCast(sym, to: FlushFn.self)
    }()
    private static func flush() {
        flushFn?(kCFPreferencesAnyApplication, kCFPreferencesCurrentUser)
    }

    private static func readDictionary() -> [String: Any] {
        flush()
        guard let data = FileManager.default.contents(atPath: path),
              let obj = try? PropertyListSerialization.propertyList(
                  from: data, options: [], format: nil),
              let dict = obj as? [String: Any] else { return [:] }
        return dict
    }

    /// Current on-disk state. Throws when the access layer
    /// cannot reach the preferences directory.
    static func isOn(store: Store) throws -> Bool {
        try store.withAccessPath(directory) {
            (readDictionary()[key] as? NSNumber)?.boolValue ?? false
        }
    }

    /// Writes (on) or removes (off) the key, then verifies by
    /// re-reading the file.
    static func set(_ on: Bool, store: Store) throws {
        try store.withAccessPath(directory) {
            flush()
            // Keep the state from before this change as its own
            // backup, restorable from the Backups tab. If the
            // backup cannot be kept, nothing is changed.
            let originalData: Data
            if let existing = FileManager.default.contents(atPath: path) {
                originalData = existing
            } else {
                originalData = try PropertyListSerialization.data(
                    fromPropertyList: [String: Any](),
                    format: .binary, options: 0)
            }
            _ = try Store.writePreChangeBackup(
                data: originalData, prefix: "backup-",
                directory: Store.globalPreferencesBackupsDirectory)
            var dict = readDictionary()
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
            let data = try PropertyListSerialization.data(
                fromPropertyList: dict, format: .binary, options: 0)
            try data.write(to: URL(fileURLWithPath: path))
            flush()
            let check = (readDictionary()[key] as? NSNumber)?.boolValue ?? false
            guard check == on else {
                throw NSError(domain: "Pudd1e", code: -11, userInfo: [
                    NSLocalizedDescriptionKey: L("書き込み後の確認ができませんでした。")])
            }
        }
    }
    /// Restores a backed-up .GlobalPreferences.plist, keeping
    /// the current state as a new backup first.
    static func restore(data: Data, store: Store) throws {
        try store.withAccessPath(directory) {
            flush()
            let currentData: Data
            if let existing = FileManager.default.contents(atPath: path) {
                currentData = existing
            } else {
                currentData = try PropertyListSerialization.data(
                    fromPropertyList: [String: Any](),
                    format: .binary, options: 0)
            }
            _ = try Store.writePreChangeBackup(
                data: currentData, prefix: "backup-",
                directory: Store.globalPreferencesBackupsDirectory)
            guard (try? PropertyListSerialization.propertyList(
                from: data, options: [], format: nil)) is [String: Any] else {
                throw NSError(domain: "Pudd1e", code: -13, userInfo: [
                    NSLocalizedDescriptionKey: L("バックアップが読み取れなかったため、何も変更していません。")])
            }
            try data.write(to: URL(fileURLWithPath: path))
            flush()
        }
    }
}

/// The always-render Dynamic Island switch, shown directly as a
/// row among the Dynamic Island presets: icon, title + one-line
/// subtitle, info button and switch, in the same format and the
/// same icon colour as the surrounding display rows. Only the
/// switch itself lives here; turning it on writes the setting
/// (keeping the previous state as a backup first) and turning it
/// off removes it again. A respring applies it.
struct IslandToggleRow: View {
    @EnvironmentObject var store: Store
    @State private var enabled = false
    @State private var loaded = false
    @State private var busy = false
    /// The value currently in the file. onChange only writes
    /// when the switch differs from it, so setting `enabled`
    /// from the file (or putting it back after a failed write)
    /// is never mistaken for the user flipping the switch.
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
                message: L("何も表示されていないときも、Dynamic Island自体を描画し続けます。タイマーなどを表示するものではありません。オンにすると設定が書き込まれ、オフにすると元に戻ります。反映にはリスプリングが必要です。"))
            Toggle(L("Dynamic Islandを常に描画"), isOn: $enabled)
                .labelsHidden().fixedSize()
                .accessibilityLabel(L("Dynamic Islandを常に描画"))
                .accessibilityHint(L("何も表示されていないときもDynamic Islandを描画"))
                .disabled(!loaded || busy)
                .sensoryFeedback(.selection, trigger: enabled)
                .onChange(of: enabled) { value in
                    guard loaded, !busy, applied != value else { return }
                    apply(value)
                }
        }
        .onAppear { refresh() }
    }

    private func refresh() {
        guard !busy else { return }
        busy = true
        Task.detached(priority: .userInitiated) {
            do {
                let on = try IslandRender.isOn(store: store)
                await MainActor.run {
                    applied = on
                    enabled = on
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

    private func apply(_ on: Bool) {
        busy = true
        Task.detached(priority: .userInitiated) {
            do {
                try IslandRender.set(on, store: store)
                await MainActor.run {
                    applied = on
                    busy = false
                    store.appendLog(on
                        ? L("Dynamic Islandを常に描画：オン")
                        : L("Dynamic Islandを常に描画：オフ"))
                    store.recordHistory(
                        title: L("Dynamic Islandを常に描画"),
                        detail: on ? L("オン") : L("オフ"))
                    store.refreshBackups()
                    store.show(
                        L("Dynamic Islandを常に描画"),
                        on ? L("オンにしました。リスプリングすると反映されます。")
                           : L("オフにしました。リスプリングすると元に戻ります。"))
                }
            } catch {
                await MainActor.run {
                    busy = false
                    enabled = !on
                    store.show(L("Dynamic Islandを常に描画"),
                               error.localizedDescription)
                }
            }
        }
    }
}
