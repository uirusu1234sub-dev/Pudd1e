// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — display resolution (canvas) changing: iOS reads
// the rendering canvas size from canvas_width /
// canvas_height in com.apple.iokit.IOMobileGraphicsFamily
// .plist. This screen writes those two integers through the
// existing access layer, keeping every other key in the
// file, with a verified in-app backup of the previous file
// (or of its absence) so the original state can be put
// back exactly. A respring or restart applies the change.
import Foundation
import SwiftUI

enum DisplayResolution {
    static let directory = "/private/var/mobile/Library/Preferences"
    static let fileName =
        "com.apple.iokit.IOMobileGraphicsFamily.plist"
    static var path: String { directory + "/" + fileName }

    /// One canvas size in pixels, as written to the file.
    struct Size: Equatable, Hashable {
        var width: Int
        var height: Int
        var text: String { "\(width) × \(height)" }
        var isValid: Bool {
            (200...4096).contains(width)
                && (200...4096).contains(height)
        }
    }

    /// What the file on the device says right now. A file
    /// that exists but cannot be read, or that holds no
    /// usable canvas values, is never reported as absent.
    enum Current: Equatable {
        case size(Size)
        /// The file does not exist: the system default.
        case missing
        /// The file exists but holds no canvas values.
        case noValues
        /// The file could not be read.
        case unreadable
    }

    struct Preset: Identifiable, Equatable {
        enum Group { case iPhone, iPad }
        let group: Group
        let name: String
        let size: Size
        var id: String {
            "\(group)-\(size.width)x\(size.height)"
        }
    }

    /// Every iPhone and iPad canvas size, with the models
    /// that share it grouped into one preset. Values are
    /// the rendered pixel sizes written to the canvas, not
    /// point sizes.
    static var presets: [Preset] {
        func phone(_ name: String, _ w: Int, _ h: Int) -> Preset {
            Preset(group: .iPhone, name: name,
                   size: Size(width: w, height: h))
        }
        func pad(_ name: String, _ w: Int, _ h: Int) -> Preset {
            Preset(group: .iPad, name: name,
                   size: Size(width: w, height: h))
        }
        return [
            phone("iPhone / iPhone 3G / iPhone 3GS", 320, 480),
            phone("iPhone 4 / iPhone 4s", 640, 960),
            phone(CL("iPhone 5 / 5c / 5s / SE（第1世代）",
                     "iPhone 5 / 5c / 5s / SE (1st generation)",
                     "iPhone 5 / 5c / 5s / SE（第 1 代）",
                     "iPhone 5 / 5c / 5s / SE (1.ª generación)"),
                  640, 1136),
            phone(CL("iPhone 6 / 6s / 7 / 8 / SE（第2・第3世代）",
                     "iPhone 6 / 6s / 7 / 8 / SE (2nd and 3rd generation)",
                     "iPhone 6 / 6s / 7 / 8 / SE（第 2、3 代）",
                     "iPhone 6 / 6s / 7 / 8 / SE (2.ª y 3.ª generación)"),
                  750, 1334),
            phone("iPhone 6 Plus / 6s Plus / 7 Plus / 8 Plus",
                  1242, 2208),
            phone("iPhone X / XS / 11 Pro", 1125, 2436),
            phone("iPhone XR / 11", 828, 1792),
            phone("iPhone XS Max / 11 Pro Max", 1242, 2688),
            phone("iPhone 12 mini / 13 mini", 1080, 2340),
            phone("iPhone 12 / 12 Pro / 13 / 13 Pro / 14 / 16e / 17e",
                  1170, 2532),
            phone("iPhone 12 Pro Max / 13 Pro Max / 14 Plus",
                  1284, 2778),
            phone("iPhone 14 Pro / 15 / 15 Pro / 16", 1179, 2556),
            phone("iPhone 14 Pro Max / 15 Plus / 15 Pro Max / 16 Plus",
                  1290, 2796),
            phone("iPhone 16 Pro / 17 / 17 Pro", 1206, 2622),
            phone("iPhone Air", 1260, 2736),
            phone("iPhone 16 Pro Max / 17 Pro Max", 1320, 2868),
            pad(CL("iPad（第1・第2世代）/ iPad mini（第1世代）",
                   "iPad (1st and 2nd generation) / iPad mini (1st generation)",
                   "iPad（第 1、2 代）/ iPad mini（第 1 代）",
                   "iPad (1.ª y 2.ª generación) / iPad mini (1.ª generación)"),
                768, 1024),
            pad(CL("iPad（第3〜第6世代）/ iPad Air / Air 2 / iPad mini 2〜5 / iPad Pro 9.7インチ",
                   "iPad (3rd to 6th generation) / iPad Air / Air 2 / iPad mini 2 to 5 / iPad Pro 9.7-inch",
                   "iPad（第 3 至 6 代）/ iPad Air / Air 2 / iPad mini 2 至 5 / iPad Pro 9.7 英寸",
                   "iPad (3.ª a 6.ª generación) / iPad Air / Air 2 / iPad mini 2 a 5 / iPad Pro de 9,7 pulgadas"),
                1536, 2048),
            pad(CL("iPad（第7〜第9世代）",
                   "iPad (7th to 9th generation)",
                   "iPad（第 7 至 9 代）",
                   "iPad (7.ª a 9.ª generación)"),
                1620, 2160),
            pad(CL("iPad mini（第6・第7世代）",
                   "iPad mini (6th and 7th generation)",
                   "iPad mini（第 6、7 代）",
                   "iPad mini (6.ª y 7.ª generación)"),
                1488, 2266),
            pad(CL("iPad Air（第4・第5世代）/ iPad Air 11インチ（M2・M3）/ iPad（第10・第11世代）",
                   "iPad Air (4th and 5th generation) / iPad Air 11-inch (M2, M3) / iPad (10th and 11th generation)",
                   "iPad Air（第 4、5 代）/ iPad Air 11 英寸（M2、M3）/ iPad（第 10、11 代）",
                   "iPad Air (4.ª y 5.ª generación) / iPad Air de 11 pulgadas (M2, M3) / iPad (10.ª y 11.ª generación)"),
                1640, 2360),
            pad(CL("iPad Pro 10.5インチ / iPad Air（第3世代）",
                   "iPad Pro 10.5-inch / iPad Air (3rd generation)",
                   "iPad Pro 10.5 英寸 / iPad Air（第 3 代）",
                   "iPad Pro de 10,5 pulgadas / iPad Air (3.ª generación)"),
                1668, 2224),
            pad(CL("iPad Pro 11インチ（第1〜第4世代）",
                   "iPad Pro 11-inch (1st to 4th generation)",
                   "iPad Pro 11 英寸（第 1 至 4 代）",
                   "iPad Pro de 11 pulgadas (1.ª a 4.ª generación)"),
                1668, 2388),
            pad(CL("iPad Pro 11インチ（M4・M5）",
                   "iPad Pro 11-inch (M4, M5)",
                   "iPad Pro 11 英寸（M4、M5）",
                   "iPad Pro de 11 pulgadas (M4, M5)"),
                1668, 2420),
            pad(CL("iPad Pro 12.9インチ（第1〜第6世代）/ iPad Air 13インチ（M2・M3）",
                   "iPad Pro 12.9-inch (1st to 6th generation) / iPad Air 13-inch (M2, M3)",
                   "iPad Pro 12.9 英寸（第 1 至 6 代）/ iPad Air 13 英寸（M2、M3）",
                   "iPad Pro de 12,9 pulgadas (1.ª a 6.ª generación) / iPad Air de 13 pulgadas (M2, M3)"),
                2048, 2732),
            pad(CL("iPad Pro 13インチ（M4・M5）",
                   "iPad Pro 13-inch (M4, M5)",
                   "iPad Pro 13 英寸（M4、M5）",
                   "iPad Pro de 13 pulgadas (M4, M5)"),
                2064, 2752),
        ]
    }

    private static func error(_ ja: String, _ en: String,
                              _ zh: String, _ es: String) -> NSError {
        MoreFiles.error(ja, en, zh, es)
    }

    /// The canvas values inside plist data, kept apart from
    /// the file work so the automatic tests can confirm the
    /// parsing without touching the device. Returns nil
    /// when the data is not a dictionary plist holding both
    /// values as positive integers.
    static func parse(_ data: Data) -> Size? {
        guard let object = try? PropertyListSerialization
            .propertyList(from: data, format: nil),
              let dict = object as? [String: Any],
              let width = (dict["canvas_width"] as? NSNumber)?
                .intValue,
              let height = (dict["canvas_height"] as? NSNumber)?
                .intValue,
              width > 0, height > 0 else { return nil }
        return Size(width: width, height: height)
    }

    /// Plist data for `size`, preserving every other key of
    /// the existing file when there is one. An existing
    /// file that cannot be understood is never overwritten:
    /// this throws instead. Pure, for the automatic tests.
    static func makeData(size: Size, existing: Data?) throws -> Data {
        var dict: [String: Any] = [:]
        if let existing {
            guard let object = try? PropertyListSerialization
                .propertyList(from: existing, format: nil),
                  let parsed = object as? [String: Any] else {
                throw error(
                    "解像度の設定ファイルを読み取れなかったため、何も変更していません。",
                    "The resolution settings file could not be read, so nothing was changed.",
                    "无法读取分辨率设置文件，因此未做任何更改。",
                    "No se pudo leer el archivo de ajustes de resolución, así que no se cambió nada.")
            }
            dict = parsed
        }
        dict["canvas_width"] = size.width
        dict["canvas_height"] = size.height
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
                    "解像度の設定ファイルを読み取れなかったため、何も変更していません。",
                    "The resolution settings file could not be read, so nothing was changed.",
                    "无法读取分辨率设置文件，因此未做任何更改。",
                    "No se pudo leer el archivo de ajustes de resolución, así que no se cambió nada.")
            }
            return data
        }
    }

    static func current(store: Store) -> Current {
        do {
            guard let data = try snapshot(store: store) else {
                return .missing
            }
            guard let size = parse(data) else { return .noValues }
            return .size(size)
        } catch {
            return .unreadable
        }
    }

    /// Whether an in-app copy of the state from before the
    /// first change is kept, so Restore can put it back.
    static var hasKeptOriginal: Bool {
        !MoreFiles.records(
            feature: MoreFeature.resolution.rawValue)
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
                "解像度を変更できなかったため、元の状態に戻しました。",
                "The resolution could not be changed, so the previous state has been restored.",
                "无法更改分辨率，因此已恢复原状。",
                "No se pudo cambiar la resolución, así que se restauró el estado anterior.")
            : error(
                "解像度を変更できず、元の状態にも戻せませんでした。アプリ内に控えたバックアップから戻してください。",
                "The resolution could not be changed, and the previous state could not be restored either. Restore from the backup kept inside the app.",
                "无法更改分辨率，也无法恢复原状。请从应用内保存的备份恢复。",
                "No se pudo cambiar la resolución ni restaurar el estado anterior. Restaura desde la copia guardada en la app.")
    }

    /// Writes `size` as the canvas. The state from before
    /// the change is first kept inside the app and
    /// verified; if that copy cannot be kept, nothing is
    /// written. The written file is read back and checked.
    static func apply(store: Store, size: Size) throws {
        guard size.isValid else {
            throw error(
                "幅と高さは200から4096の間で入力してください。",
                "Enter a width and height between 200 and 4096.",
                "请输入 200 到 4096 之间的宽度和高度。",
                "Introduce un ancho y un alto entre 200 y 4096.")
        }
        let before = try snapshot(store: store)
        let data = try makeData(size: size, existing: before)
        _ = try MoreFiles.backup(
            store: store,
            feature: MoreFeature.resolution.rawValue,
            paths: [path])
        do {
            try store.withAccessPath(directory) {
                PreferencesCache.flush(path: path)
                try data.write(to: URL(fileURLWithPath: path))
                PreferencesCache.flush(path: path)
                guard let written = FileManager.default
                        .contents(atPath: path),
                      parse(written) == size else {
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
    /// kept but a canvas file exists (changed elsewhere),
    /// the file is removed so the system default returns,
    /// after keeping the current state as a safety record.
    static func restore(store: Store) throws {
        let before = try snapshot(store: store)
        let original = MoreFiles.records(
            feature: MoreFeature.resolution.rawValue)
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
                "戻せる解像度の設定がまだありません。",
                "There is no resolution setting to restore yet.",
                "尚无可恢复的分辨率设置。",
                "Aún no hay ajustes de resolución para restaurar.")
        }
        if target == before { return } // Already restored.
        _ = try MoreFiles.backup(
            store: store,
            feature: MoreFeature.resolution.rawValue,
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

struct ResolutionView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = MoreRunner()
    @State private var current: DisplayResolution.Current?
    @State private var hasOriginal = false
    @State private var widthText = ""
    @State private var heightText = ""
    @State private var aspectLocked = false
    @State private var query = ""
    @State private var confirmingApply = false
    @State private var confirmingRestore = false

    private var locked: Bool { !store.dangerousEditingEnabled }

    private var currentSize: DisplayResolution.Size? {
        if case .size(let size) = current { return size }
        return nil
    }

    private var enteredSize: DisplayResolution.Size? {
        guard let width = Int(widthText),
              let height = Int(heightText) else { return nil }
        let size = DisplayResolution.Size(width: width,
                                          height: height)
        return size.isValid ? size : nil
    }

    private var currentText: String {
        switch current {
        case .size(let size):
            return size.text
        case .missing:
            return CL("標準（設定ファイルなし）",
                      "Default (no settings file)",
                      "默认（无设置文件）",
                      "Predeterminada (sin archivo de ajustes)")
        case .noValues:
            return CL("設定値がありません", "No values set",
                      "未设置数值", "Sin valores")
        case .unreadable:
            return CL("読み取れませんでした",
                      "Could not be read", "无法读取",
                      "No se pudo leer")
        case nil:
            return CL("確認中…", "Checking…", "确认中…",
                      "Comprobando…")
        }
    }

    private var canApply: Bool {
        !locked && current != nil && current != .unreadable
            && enteredSize != nil && enteredSize != currentSize
    }

    private var canRestore: Bool {
        !locked && current != nil && current != .unreadable
            && (hasOriginal || currentSize != nil
                || current == .noValues)
    }

    private func shownPresets(
        _ group: DisplayResolution.Preset.Group
    ) -> [DisplayResolution.Preset] {
        DisplayResolution.presets.filter {
            $0.group == group
                && (query.isEmpty
                    || $0.name.localizedCaseInsensitiveContains(query)
                    || $0.size.text.contains(query)
                    || "\($0.size.width)x\($0.size.height)"
                        .contains(query))
        }
    }

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            Section {
                LabeledContent(
                    CL("現在の解像度", "Current Resolution",
                       "当前分辨率", "Resolución actual"),
                    value: currentText)
                if current == .unreadable {
                    Text(CL("設定ファイルを読み取れないため、現在の解像度を確認できません。変更も行いません。",
                            "The settings file cannot be read, so the current resolution cannot be confirmed and nothing will be changed.",
                            "无法读取设置文件，因此无法确认当前分辨率，也不会做任何更改。",
                            "No se puede leer el archivo de ajustes, así que no se puede confirmar la resolución actual y no se cambiará nada."))
                        .font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } header: {
                Text(CL("状態", "State", "状态", "Estado"))
            } footer: {
                Text(CL("画面の描画解像度（キャンバス）を書き換えます。変更する前に元の設定はアプリ内にも控え、「元に戻す」で変更前の状態に正確に戻せます。反映にはリスプリングや端末の再起動が必要です。今の画面と縦横比が違う解像度にすると、引き伸ばされたり中央に寄ったりする場合があります。",
                        "Rewrites the rendering resolution (canvas). The previous setting is kept inside the app before changing, and Restore puts back the exact previous state. A respring or restart is needed for it to take effect. A resolution with a different aspect ratio from the current screen may be stretched or centered.",
                        "改写画面绘制分辨率（画布）。更改前会在应用内保存原设置，“恢复”可准确回到更改前的状态。需要注销或重启才能生效。与当前屏幕纵横比不同的分辨率可能会被拉伸或居中显示。",
                        "Reescribe la resolución de dibujo (lienzo). El ajuste anterior se guarda en la app antes del cambio y Restaurar devuelve el estado exacto anterior. Se necesita un respring o reinicio para que surta efecto. Una resolución con otra relación de aspecto puede estirarse o centrarse."))
            }
            Section {
                HStack {
                    Text(CL("幅", "Width", "宽度", "Ancho"))
                    Spacer()
                    TextField(CL("幅", "Width", "宽度", "Ancho"),
                              text: widthBinding)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 120)
                }
                HStack {
                    Text(CL("高さ", "Height", "高度", "Alto"))
                    Spacer()
                    TextField(CL("高さ", "Height", "高度", "Alto"),
                              text: heightBinding)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 120)
                }
                Toggle(CL("縦横比を固定する", "Lock Aspect Ratio",
                          "锁定纵横比", "Bloquear relación de aspecto"),
                       isOn: $aspectLocked)
                if !widthText.isEmpty || !heightText.isEmpty {
                    if enteredSize == nil {
                        Text(CL("幅と高さは200から4096の間で入力してください。",
                                "Enter a width and height between 200 and 4096.",
                                "请输入 200 到 4096 之间的宽度和高度。",
                                "Introduce un ancho y un alto entre 200 y 4096."))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else if enteredSize == currentSize {
                        Text(CL("現在の解像度と同じです。",
                                "This is the current resolution.",
                                "与当前分辨率相同。",
                                "Es la resolución actual."))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text(CL("手動設定", "Manual", "手动设置", "Manual"))
            }
            Section {
                TextField(CL("機種名や解像度で検索",
                             "Search by model or resolution",
                             "按机型或分辨率搜索",
                             "Buscar por modelo o resolución"),
                          text: $query)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            presetSection(.iPhone, title: "iPhone")
            presetSection(.iPad, title: "iPad")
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
                status: enteredSize?.text ?? currentText,
                primaryTitle: CL("適用する", "Apply",
                                 "应用", "Aplicar"),
                primarySymbol: "aspectratio",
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
            CL("解像度を変更しますか？",
               "Change the resolution?",
               "要更改分辨率吗？",
               "¿Cambiar la resolución?"),
            isPresented: $confirmingApply,
            titleVisibility: .visible) {
            Button(CL("適用する", "Apply", "应用", "Aplicar")) {
                guard let size = enteredSize else { return }
                runner.run(store: store, feature: .resolution,
                           success: CL("解像度を変更しました。リスプリングするか端末を再起動してください。",
                                       "Resolution changed. Respring or restart the device.",
                                       "已更改分辨率。请注销或重启设备。",
                                       "Resolución cambiada. Haz respring o reinicia el dispositivo.")) { store in
                    try DisplayResolution.apply(store: store,
                                                size: size)
                    return nil
                }
            }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
        } message: {
            Text(CL("変更前の設定はアプリ内に控えます。反映にはリスプリングや端末の再起動が必要です。",
                    "The previous setting is kept inside the app. A respring or restart is needed for it to take effect.",
                    "更改前的设置会保存在应用内。需要注销或重启才能生效。",
                    "El ajuste anterior se guarda en la app. Se necesita un respring o reinicio para que surta efecto."))
        }
        .confirmationDialog(
            CL("解像度を元に戻しますか？",
               "Restore the resolution?",
               "要恢复分辨率吗？",
               "¿Restaurar la resolución?"),
            isPresented: $confirmingRestore,
            titleVisibility: .visible) {
            Button(CL("元に戻す", "Restore", "恢复", "Restaurar")) {
                runner.run(store: store, feature: .resolution,
                           success: CL("元に戻しました。リスプリングするか端末を再起動してください。",
                                       "Restored. Respring or restart the device.",
                                       "已恢复。请注销或重启设备。",
                                       "Restaurado. Haz respring o reinicia el dispositivo.")) { store in
                    try DisplayResolution.restore(store: store)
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

    @ViewBuilder
    private func presetSection(
        _ group: DisplayResolution.Preset.Group, title: String
    ) -> some View {
        let presets = shownPresets(group)
        if !presets.isEmpty {
            Section {
                ForEach(presets) { preset in
                    Button {
                        widthText = String(preset.size.width)
                        heightText = String(preset.size.height)
                    } label: {
                        HStack {
                            VStack(alignment: .leading,
                                   spacing: DS.textSpacing) {
                                Text(preset.name)
                                    .foregroundStyle(.primary)
                                    .fixedSize(horizontal: false,
                                               vertical: true)
                                Text(preset.size.text)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if enteredSize == preset.size {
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
                        "Preajustes") + " — " + title)
            }
        }
    }

    /// Digits only, at most four of them. With the aspect
    /// ratio locked, editing one side follows with the
    /// other, keeping the ratio of the current resolution
    /// (or of the values already entered).
    private var widthBinding: Binding<String> {
        Binding(get: { widthText }, set: { newValue in
            let ratio = aspectRatio
            widthText = digitsOnly(newValue)
            guard aspectLocked, let width = Int(widthText),
                  let ratio else { return }
            heightText = String(max(
                1, Int((Double(width) * ratio).rounded())))
        })
    }

    private var heightBinding: Binding<String> {
        Binding(get: { heightText }, set: { newValue in
            let ratio = aspectRatio
            heightText = digitsOnly(newValue)
            guard aspectLocked, let height = Int(heightText),
                  let ratio, ratio > 0 else { return }
            widthText = String(max(
                1, Int((Double(height) / ratio).rounded())))
        })
    }

    /// Height divided by width, from the current
    /// resolution when known.
    private var aspectRatio: Double? {
        if let currentSize {
            return Double(currentSize.height)
                / Double(currentSize.width)
        }
        guard let width = Int(widthText), width > 0,
              let height = Int(heightText), height > 0
        else { return nil }
        return Double(height) / Double(width)
    }

    private func digitsOnly(_ text: String) -> String {
        String(text.filter { $0.isASCII && $0.isNumber }
                .prefix(4))
    }

    private func refresh() {
        let store = self.store
        Task.detached(priority: .userInitiated) {
            let result = DisplayResolution.current(store: store)
            let kept = DisplayResolution.hasKeptOriginal
            await MainActor.run {
                current = result
                hasOriginal = kept
                if widthText.isEmpty, heightText.isEmpty,
                   case .size(let size) = result {
                    widthText = String(size.width)
                    heightText = String(size.height)
                }
            }
        }
    }
}
