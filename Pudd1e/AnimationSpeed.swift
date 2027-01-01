// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — UI animation speed: UIKit reads the animation
// drag coefficient from UIAnimationDragCoefficient in
// com.apple.UIKit.plist. A smaller value makes animations
// faster, a larger value slower, and 1 is the standard.
// The key and the 0.1 to 2.0 range follow Cowabunga Lite
// (GPL-3.0). Whether current iOS versions still honour
// the key is unconfirmed, so the screen says so. This
// screen writes the one number through the existing
// access layer, keeping every other key in the file,
// with a verified in-app backup of the previous file
// (or of its absence) so the original state can be put
// back exactly. A respring or restart applies the change.
import Foundation
import SwiftUI

enum AnimationSpeed {
    static let directory = "/private/var/mobile/Library/Preferences"
    static let fileName = "com.apple.UIKit.plist"
    static let key = "UIAnimationDragCoefficient"
    static var path: String { directory + "/" + fileName }

    /// The coefficient range Cowabunga Lite offers. Values
    /// outside it are never written.
    static let range: ClosedRange<Double> = 0.1...2.0
    static let standard = 1.0

    static func isValid(_ value: Double) -> Bool {
        range.contains(value)
    }

    static func text(_ value: Double) -> String {
        String(format: "%.2f", value)
    }

    /// What the file on the device says right now. A file
    /// that exists but cannot be read is never reported
    /// as absent or standard.
    enum Current: Equatable {
        case value(Double)
        /// The file does not exist: the standard speed.
        case missing
        /// The file exists but holds no usable value.
        case noValue
        /// The file could not be read.
        case unreadable
    }

    /// Preset coefficients, fastest first.
    static let presets: [Double] = [0.1, 0.25, 0.5, 0.75,
                                    1.0, 1.5, 2.0]

    private static func error(_ ja: String, _ en: String,
                              _ zh: String, _ es: String) -> NSError {
        MoreFiles.error(ja, en, zh, es)
    }

    /// The coefficient inside plist data, kept apart from
    /// the file work so the automatic tests can confirm
    /// the parsing without touching the device. Returns
    /// nil when the data is not a dictionary plist holding
    /// the key as a number inside the allowed range.
    static func parse(_ data: Data) -> Double? {
        guard let object = try? PropertyListSerialization
            .propertyList(from: data, format: nil),
              let dict = object as? [String: Any],
              let value = (dict[key] as? NSNumber)?.doubleValue,
              isValid(value) else { return nil }
        return value
    }

    /// Plist data for `value`, preserving every other key
    /// of the existing file when there is one. An existing
    /// file that cannot be understood is never
    /// overwritten: this throws instead. Pure, for the
    /// automatic tests.
    static func makeData(value: Double,
                         existing: Data?) throws -> Data {
        guard isValid(value) else {
            throw error(
                "アニメーション速度は0.10から2.00の間で選んでください。",
                "Choose an animation speed between 0.10 and 2.00.",
                "请选择 0.10 到 2.00 之间的动画速度。",
                "Elige una velocidad de animación entre 0,10 y 2,00.")
        }
        var dict: [String: Any] = [:]
        if let existing {
            guard let object = try? PropertyListSerialization
                .propertyList(from: existing, format: nil),
                  let parsed = object as? [String: Any] else {
                throw error(
                    "アニメーション速度の設定ファイルを読み取れなかったため、何も変更していません。",
                    "The animation speed settings file could not be read, so nothing was changed.",
                    "无法读取动画速度设置文件，因此未做任何更改。",
                    "No se pudo leer el archivo de ajustes de velocidad de animación, así que no se cambió nada.")
            }
            dict = parsed
        }
        dict[key] = value
        return try PropertyListSerialization.data(
            fromPropertyList: dict, format: .binary, options: 0)
    }

    /// The file as it is now: absent, or its contents. A
    /// file that exists but cannot be read throws instead
    /// of looking absent.
    private static func snapshot(store: Store) throws -> Data? {
        PreferencesCache.flush(path: path)
        return try store.withAccessPath(directory) {
            guard FileManager.default.fileExists(atPath: path)
            else { return nil }
            guard let data = FileManager.default
                .contents(atPath: path) else {
                throw error(
                    "アニメーション速度の設定ファイルを読み取れなかったため、何も変更していません。",
                    "The animation speed settings file could not be read, so nothing was changed.",
                    "无法读取动画速度设置文件，因此未做任何更改。",
                    "No se pudo leer el archivo de ajustes de velocidad de animación, así que no se cambió nada.")
            }
            return data
        }
    }

    static func current(store: Store) -> Current {
        do {
            guard let data = try snapshot(store: store) else {
                return .missing
            }
            guard let value = parse(data) else { return .noValue }
            return .value(value)
        } catch {
            return .unreadable
        }
    }

    /// Whether an in-app copy of the state from before the
    /// first change is kept, so Restore can put it back.
    static var hasKeptOriginal: Bool {
        !MoreFiles.records(
            feature: MoreFeature.animationSpeed.rawValue)
            .filter { !$0.safety }.isEmpty
    }

    /// Puts the file back exactly as the snapshot had it
    /// (including deleting it when it did not exist), and
    /// confirms the result by reading again.
    private static func rollBack(store: Store,
                                 to snapshot: Data?) -> Bool {
        do {
            try store.withAccessPath(directory) {
                PreferencesCache.flush(path: path)
                if let snapshot {
                    try snapshot.write(
                        to: URL(fileURLWithPath: path))
                } else if FileManager.default
                    .fileExists(atPath: path) {
                    try FileManager.default.removeItem(atPath: path)
                }
                PreferencesCache.flush(path: path)
            }
            return try self.snapshot(store: store) == snapshot
        } catch {
            return false
        }
    }

    private static func failure(restored: Bool) -> NSError {
        restored
            ? error(
                "アニメーション速度を変更できなかったため、元の状態に戻しました。",
                "The animation speed could not be changed, so the previous state has been restored.",
                "无法更改动画速度，因此已恢复原状。",
                "No se pudo cambiar la velocidad de animación, así que se restauró el estado anterior.")
            : error(
                "アニメーション速度を変更できず、元の状態にも戻せませんでした。アプリ内に控えたバックアップから戻してください。",
                "The animation speed could not be changed, and the previous state could not be restored either. Restore from the backup kept inside the app.",
                "无法更改动画速度，也无法恢复原状。请从应用内保存的备份恢复。",
                "No se pudo cambiar la velocidad de animación ni restaurar el estado anterior. Restaura desde la copia guardada en la app.")
    }

    /// Writes `value` as the coefficient. The state from
    /// before the change is first kept inside the app and
    /// verified; if that copy cannot be kept, nothing is
    /// written. The written file is read back and checked.
    static func apply(store: Store, value: Double) throws {
        let before = try snapshot(store: store)
        let data = try makeData(value: value, existing: before)
        _ = try MoreFiles.backup(
            store: store,
            feature: MoreFeature.animationSpeed.rawValue,
            paths: [path])
        do {
            try store.withAccessPath(directory) {
                PreferencesCache.flush(path: path)
                try data.write(to: URL(fileURLWithPath: path))
                PreferencesCache.flush(path: path)
                guard let written = FileManager.default
                        .contents(atPath: path),
                      let readBack = parse(written),
                      abs(readBack - value) < 0.0001 else {
                    throw failure(restored: false)
                }
            }
        } catch {
            throw failure(restored: rollBack(store: store,
                                             to: before))
        }
    }

    /// Puts back the state from before the first change
    /// made here, exactly as it was: the previous file, or
    /// no file when there was none. When no such copy is
    /// kept but a coefficient is set (changed elsewhere),
    /// the file is removed so the standard speed returns,
    /// after keeping the current state as a safety record.
    static func restore(store: Store) throws {
        let before = try snapshot(store: store)
        let original = MoreFiles.records(
            feature: MoreFeature.animationSpeed.rawValue)
            .filter { !$0.safety }.last
        let target: Data?
        if let original,
           let entry = original.entries.first(where: {
               $0.path == path
           }) {
            if entry.existed {
                guard let name = entry.fileName else {
                    throw error(
                        "アプリ内に控えたバックアップを確認できなかったため、何も変更していません。",
                        "The backup kept inside the app could not be verified, so nothing was changed.",
                        "无法验证应用内保存的备份，因此未做任何更改。",
                        "No se pudo verificar la copia guardada en la app, así que no se cambió nada.")
                }
                target = try Data(contentsOf: original.directory
                    .appendingPathComponent(name))
            } else {
                target = nil
            }
        } else if before != nil {
            target = nil
        } else {
            throw error(
                "戻せるアニメーション速度の設定がまだありません。",
                "There is no animation speed setting to restore yet.",
                "尚无可恢复的动画速度设置。",
                "Aún no hay ajustes de velocidad de animación para restaurar.")
        }
        if target == before { return } // Already restored.
        _ = try MoreFiles.backup(
            store: store,
            feature: MoreFeature.animationSpeed.rawValue,
            paths: [path], safety: true)
        do {
            try store.withAccessPath(directory) {
                PreferencesCache.flush(path: path)
                if let target {
                    try target.write(
                        to: URL(fileURLWithPath: path))
                } else if FileManager.default
                    .fileExists(atPath: path) {
                    try FileManager.default.removeItem(atPath: path)
                }
                PreferencesCache.flush(path: path)
                let now = FileManager.default.fileExists(atPath: path)
                    ? FileManager.default.contents(atPath: path)
                    : nil
                guard now == target else {
                    throw failure(restored: false)
                }
            }
        } catch {
            throw failure(restored: rollBack(store: store,
                                             to: before))
        }
    }
}

struct AnimationSpeedView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = MoreRunner()
    @State private var current: AnimationSpeed.Current?
    @State private var hasOriginal = false
    @State private var selected = AnimationSpeed.standard
    @State private var confirmingApply = false
    @State private var confirmingRestore = false

    private var currentValue: Double? {
        switch current {
        case .value(let value): return value
        case .missing, .noValue: return AnimationSpeed.standard
        case .unreadable, nil: return nil
        }
    }

    private var currentText: String {
        switch current {
        case .value(let value):
            return AnimationSpeed.text(value)
        case .missing:
            return CL("標準（設定ファイルなし）",
                      "Standard (no settings file)",
                      "标准（无设置文件）",
                      "Estándar (sin archivo de ajustes)")
        case .noValue:
            return CL("標準（設定値なし）",
                      "Standard (no value set)",
                      "标准（未设置数值）",
                      "Estándar (sin valor)")
        case .unreadable:
            return CL("読み取れませんでした",
                      "Could not be read", "无法读取",
                      "No se pudo leer")
        case nil:
            return CL("確認中…", "Checking…", "确认中…",
                      "Comprobando…")
        }
    }

    private func speedLabel(_ value: Double) -> String {
        if value == AnimationSpeed.standard {
            return CL("標準", "Standard", "标准", "Estándar")
        }
        return value < AnimationSpeed.standard
            ? CL("速い", "Faster", "更快", "Más rápida")
            : CL("遅い", "Slower", "更慢", "Más lenta")
    }

    private var changed: Bool {
        guard let currentValue else { return false }
        return abs(selected - currentValue) >= 0.005
    }

    private var canApply: Bool {
        current != nil && current != .unreadable && changed
    }

    private var canRestore: Bool {
        current != nil && current != .unreadable
            && (hasOriginal || currentValue != AnimationSpeed.standard
                || current == .noValue)
    }

    var body: some View {
        List {
            Section {
                LabeledContent(
                    CL("現在の速度", "Current Speed",
                       "当前速度", "Velocidad actual"),
                    value: currentText)
                if current == .unreadable {
                    Text(CL("設定ファイルを読み取れないため、現在の速度を確認できません。変更も行いません。",
                            "The settings file cannot be read, so the current speed cannot be confirmed and nothing will be changed.",
                            "无法读取设置文件，因此无法确认当前速度，也不会做任何更改。",
                            "No se puede leer el archivo de ajustes, así que no se puede confirmar la velocidad actual y no se cambiará nada."))
                        .font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } header: {
                Text(CL("状態", "State", "状态", "Estado"))
            } footer: {
                Text(CL("数値が小さいほどアニメーションは速く、大きいほど遅くなります。1.00が標準です。今のiOSでこの設定が効くかどうかは確認できていません。変更する前に元の設定はアプリ内にも控え、「元に戻す」で変更前の状態に正確に戻せます。反映にはリスプリングや端末の再起動が必要です。",
                        "A smaller number makes animations faster and a larger number makes them slower. 1.00 is the standard. Whether current iOS versions still honour this setting is unconfirmed. The previous setting is kept inside the app before changing, and Restore puts back the exact previous state. A respring or restart is needed for it to take effect.",
                        "数值越小动画越快，越大越慢。1.00 为标准。尚无法确认当前 iOS 是否仍会应用此设置。更改前会在应用内保存原设置，“恢复”可准确回到更改前的状态。需要注销或重启才能生效。",
                        "Un número menor hace las animaciones más rápidas y uno mayor más lentas. 1,00 es el estándar. No está confirmado que las versiones actuales de iOS sigan aplicando este ajuste. El ajuste anterior se guarda en la app antes del cambio y Restaurar devuelve el estado exacto anterior. Se necesita un respring o reinicio para que surta efecto."))
            }
            Section {
                ForEach(AnimationSpeed.presets, id: \.self) { preset in
                    Button {
                        selected = preset
                    } label: {
                        HStack {
                            Text(AnimationSpeed.text(preset))
                                .foregroundStyle(.primary)
                            Text(speedLabel(preset))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            Spacer()
                            if abs(selected - preset) < 0.005 {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(
                                        Color.accentColor)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            } header: {
                Text(CL("プリセット", "Presets", "预设",
                        "Preajustes"))
            }
            Section {
                HStack {
                    Text(CL("速い", "Faster", "更快",
                            "Más rápida"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Slider(value: $selected,
                           in: AnimationSpeed.range, step: 0.01)
                    Text(CL("遅い", "Slower", "更慢",
                            "Más lenta"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                LabeledContent(
                    CL("選んだ速度", "Selected Speed",
                       "所选速度", "Velocidad elegida"),
                    value: AnimationSpeed.text(selected)
                        + " (" + speedLabel(selected) + ")")
            } header: {
                Text(CL("手動設定", "Manual", "手动设置",
                        "Manual"))
            }
            Section {
                if runner.busy {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("処理中…", "Working…",
                                "处理中…", "Procesando…"))
                            .foregroundStyle(.secondary)
                    }
                }
                if let message = runner.message {
                    Text(message).font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } footer: {
                MoreNotice()
            }
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                visible: changed || canRestore,
                status: AnimationSpeed.text(selected),
                primaryTitle: CL("適用する", "Apply",
                                 "应用", "Aplicar"),
                primarySymbol: "gauge.with.dots.needle.67percent",
                disabled: !canApply,
                busy: runner.busy,
                onPrimary: { confirmingApply = true },
                secondaryTitle: CL("元に戻す", "Restore",
                                   "恢复", "Restaurar"),
                secondarySymbol: "arrow.uturn.backward",
                secondaryDisabled: !canRestore,
                onSecondary: { confirmingRestore = true })
        }
        .onAppear { refresh() }
        .onChange(of: runner.busy) { busy in
            if !busy { refresh() }
        }
        .confirmationDialog(
            CL("アニメーション速度を変更しますか？",
               "Change the animation speed?",
               "要更改动画速度吗？",
               "¿Cambiar la velocidad de animación?"),
            isPresented: $confirmingApply,
            titleVisibility: .visible) {
            Button(CL("適用する", "Apply", "应用", "Aplicar")) {
                let value = selected
                runner.run(store: store, feature: .animationSpeed,
                           success: CL("アニメーション速度を変更しました。リスプリングするか端末を再起動してください。",
                                       "Animation speed changed. Respring or restart the device.",
                                       "已更改动画速度。请注销或重启设备。",
                                       "Velocidad de animación cambiada. Haz respring o reinicia el dispositivo.")) { store in
                    try AnimationSpeed.apply(store: store,
                                             value: value)
                    return nil
                }
            }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
        } message: {
            Text(CL("変更前の設定はアプリ内に控えます。反映にはリスプリングや端末の再起動が必要です。今のiOSで効くかどうかは確認できていません。",
                    "The previous setting is kept inside the app. A respring or restart is needed for it to take effect. Whether current iOS versions honour it is unconfirmed.",
                    "更改前的设置会保存在应用内。需要注销或重启才能生效。尚无法确认当前 iOS 是否会应用。",
                    "El ajuste anterior se guarda en la app. Se necesita un respring o reinicio para que surta efecto. No está confirmado que las versiones actuales de iOS lo apliquen."))
        }
        .confirmationDialog(
            CL("アニメーション速度を元に戻しますか？",
               "Restore the animation speed?",
               "要恢复动画速度吗？",
               "¿Restaurar la velocidad de animación?"),
            isPresented: $confirmingRestore,
            titleVisibility: .visible) {
            Button(CL("元に戻す", "Restore", "恢复", "Restaurar")) {
                runner.run(store: store, feature: .animationSpeed,
                           success: CL("元に戻しました。リスプリングするか端末を再起動してください。",
                                       "Restored. Respring or restart the device.",
                                       "已恢复。请注销或重启设备。",
                                       "Restaurado. Haz respring o reinicia el dispositivo.")) { store in
                    try AnimationSpeed.restore(store: store)
                    return nil
                }
            }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
        } message: {
            Text(CL("変更前の状態に戻します。反映にはリスプリングや端末の再起動が必要です。",
                    "Puts back the state from before the change. A respring or restart is needed for it to take effect.",
                    "恢复到更改前的状态。需要注销或重启才能生效。",
                    "Devuelve el estado anterior al cambio. Se necesita un respring o reinicio para que surta efecto."))
        }
    }

    private func refresh() {
        let store = self.store
        Task.detached(priority: .userInitiated) {
            let result = AnimationSpeed.current(store: store)
            let kept = AnimationSpeed.hasKeptOriginal
            await MainActor.run {
                current = result
                hasOriginal = kept
                if case .value(let value) = result {
                    selected = value
                }
            }
        }
    }
}
