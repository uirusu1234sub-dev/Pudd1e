// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — parity tools researched against GestaltX, Erosion,
// WorkTweaks, Facet, ForceDuo, GoldenNugget Mobile, SideStore,
// AltLoad, Feather and LiveContainer (all referenced projects keep
// their own licenses; this file is original code).
//
// Honest scope: Pudd1e itself does not sign IPAs with an Apple ID,
// pair with the device, call installation_proxy, disable daemons,
// write PosterBoard collections, or run guest apps in a container.
// Those need a native signing/pairing stack (AltLoad/SideStore),
// a minimuxer-style transport (GoldenNugget Mobile), or a guest
// runtime (LiveContainer). What is implemented here is everything
// that can be done on-device without that stack: IPA/source
// library and inspection, hand-off to installers, App ID tracking,
// profile/pairing inspection, daemon selection export, PosterBoard
// pack inspection, device spoofing
// presets, and re-sign reminders.
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import UserNotifications

// MARK: - ZIP reading (central directory + stored/deflate)

struct ZipEntryInfo: Identifiable {
    var id: String { name }
    let name: String
    let method: UInt16
    let compressedSize: Int
    let size: Int
    let localOffset: Int
}

enum ZipReader {
    static func entries(in data: Data) -> [ZipEntryInfo] {
        guard data.count > 22 else { return [] }
        func u16(_ o: Int) -> Int { Int(data[o]) | Int(data[o + 1]) << 8 }
        func u32(_ o: Int) -> Int {
            Int(data[o]) | Int(data[o + 1]) << 8 | Int(data[o + 2]) << 16 | Int(data[o + 3]) << 24
        }
        var eocd = -1
        let start = max(0, data.count - 65_557)
        var i = data.count - 22
        while i >= start {
            if data[i] == 0x50, data[i + 1] == 0x4B, data[i + 2] == 0x05, data[i + 3] == 0x06 {
                eocd = i; break
            }
            i -= 1
        }
        guard eocd >= 0 else { return [] }
        let count = u16(eocd + 10)
        var offset = u32(eocd + 16)
        var result: [ZipEntryInfo] = []
        for _ in 0..<count {
            guard offset + 46 <= data.count,
                  data[offset] == 0x50, data[offset + 1] == 0x4B,
                  data[offset + 2] == 0x01, data[offset + 3] == 0x02 else { break }
            let method = UInt16(u16(offset + 10))
            let compressed = u32(offset + 20)
            let size = u32(offset + 24)
            let nameLength = u16(offset + 28)
            let extraLength = u16(offset + 30)
            let commentLength = u16(offset + 32)
            let localOffset = u32(offset + 42)
            let nameStart = offset + 46
            guard nameStart + nameLength <= data.count else { break }
            let name = String(decoding: data[nameStart..<(nameStart + nameLength)], as: UTF8.self)
            result.append(ZipEntryInfo(name: name, method: method,
                                       compressedSize: compressed, size: size,
                                       localOffset: localOffset))
            offset = nameStart + nameLength + extraLength + commentLength
        }
        return result
    }

    static func extract(_ entry: ZipEntryInfo, from data: Data) -> Data? {
        let o = entry.localOffset
        guard o + 30 <= data.count, data[o] == 0x50, data[o + 1] == 0x4B,
              data[o + 2] == 0x03, data[o + 3] == 0x04 else { return nil }
        let nameLength = Int(data[o + 26]) | Int(data[o + 27]) << 8
        let extraLength = Int(data[o + 28]) | Int(data[o + 29]) << 8
        let start = o + 30 + nameLength + extraLength
        guard start + entry.compressedSize <= data.count else { return nil }
        let payload = data[start..<(start + entry.compressedSize)]
        switch entry.method {
        case 0: return Data(payload)
        case 8: return Inflate.decompress(Data(payload), expectedSize: entry.size)
        default: return nil
        }
    }
}

/// Minimal raw-DEFLATE (RFC 1951) decoder, original implementation.
enum Inflate {
    private struct BitReader {
        let bytes: [UInt8]
        var position = 0
        var bitBuffer: UInt32 = 0
        var bitCount = 0
        mutating func bits(_ count: Int) -> Int? {
            while bitCount < count {
                guard position < bytes.count else { return nil }
                bitBuffer |= UInt32(bytes[position]) << bitCount
                position += 1
                bitCount += 8
            }
            let value = Int(bitBuffer & ((1 << count) - 1))
            bitBuffer >>= count
            bitCount -= count
            return value
        }
        mutating func alignToByte() {
            let drop = bitCount % 8
            bitBuffer >>= drop
            bitCount -= drop
        }
    }

    private struct Huffman {
        // canonical codes: counts per length, symbols sorted by code
        let counts: [Int]
        let symbols: [Int]
        init(lengths: [Int]) {
            var counts = [Int](repeating: 0, count: 16)
            for length in lengths where length > 0 { counts[length] += 1 }
            counts[0] = 0
            var offsets = [Int](repeating: 0, count: 16)
            for i in 1..<15 { offsets[i + 1] = offsets[i] + counts[i] }
            var symbols = [Int](repeating: 0, count: lengths.count)
            for (symbol, length) in lengths.enumerated() where length > 0 {
                symbols[offsets[length]] = symbol
                offsets[length] += 1
            }
            self.counts = counts
            self.symbols = symbols
        }
        func decode(_ reader: inout BitReader) -> Int? {
            var code = 0
            var first = 0
            var index = 0
            for length in 1...15 {
                guard let bit = reader.bits(1) else { return nil }
                code = (code << 1) | bit
                let count = counts[length]
                if code - first < count { return symbols[index + (code - first)] }
                index += count
                first = (first + count) << 1
            }
            return nil
        }
    }

    static func decompress(_ data: Data, expectedSize: Int) -> Data? {
        var reader = BitReader(bytes: [UInt8](data))
        var output: [UInt8] = []
        output.reserveCapacity(max(0, expectedSize))
        let lengthBase = [3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31,
                          35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258]
        let lengthExtra = [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2,
                           3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0]
        let distanceBase = [1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193,
                            257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145,
                            8193, 12289, 16385, 24577]
        let distanceExtra = [0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6,
                             7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13]
        while true {
            guard let final = reader.bits(1), let type = reader.bits(2) else { return nil }
            switch type {
            case 0:
                reader.alignToByte()
                guard let length = reader.bits(16), reader.bits(16) != nil else { return nil }
                for _ in 0..<length {
                    guard let byte = reader.bits(8) else { return nil }
                    output.append(UInt8(byte))
                }
            case 1, 2:
                let literal: Huffman
                let distance: Huffman
                if type == 1 {
                    var lengths = [Int](repeating: 8, count: 288)
                    for i in 144...255 { lengths[i] = 9 }
                    for i in 256...279 { lengths[i] = 7 }
                    literal = Huffman(lengths: lengths)
                    distance = Huffman(lengths: [Int](repeating: 5, count: 32))
                } else {
                    guard let hlit = reader.bits(5), let hdist = reader.bits(5),
                          let hclen = reader.bits(4) else { return nil }
                    let order = [16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15]
                    var codeLengths = [Int](repeating: 0, count: 19)
                    for i in 0..<(hclen + 4) {
                        guard let value = reader.bits(3) else { return nil }
                        codeLengths[order[i]] = value
                    }
                    let codeHuffman = Huffman(lengths: codeLengths)
                    var lengths: [Int] = []
                    let total = hlit + 257 + hdist + 1
                    while lengths.count < total {
                        guard let symbol = codeHuffman.decode(&reader) else { return nil }
                        switch symbol {
                        case 0...15:
                            lengths.append(symbol)
                        case 16:
                            guard let last = lengths.last, let repeatCount = reader.bits(2) else { return nil }
                            lengths.append(contentsOf: [Int](repeating: last, count: repeatCount + 3))
                        case 17:
                            guard let repeatCount = reader.bits(3) else { return nil }
                            lengths.append(contentsOf: [Int](repeating: 0, count: repeatCount + 3))
                        case 18:
                            guard let repeatCount = reader.bits(7) else { return nil }
                            lengths.append(contentsOf: [Int](repeating: 0, count: repeatCount + 11))
                        default:
                            return nil
                        }
                    }
                    guard lengths.count >= total else { return nil }
                    literal = Huffman(lengths: Array(lengths[0..<(hlit + 257)]))
                    distance = Huffman(lengths: Array(lengths[(hlit + 257)..<total]))
                }
                while true {
                    guard let symbol = literal.decode(&reader) else { return nil }
                    if symbol < 256 {
                        output.append(UInt8(symbol))
                    } else if symbol == 256 {
                        break
                    } else {
                        let index = symbol - 257
                        guard index < lengthBase.count,
                              let extra = reader.bits(lengthExtra[index]) else { return nil }
                        let length = lengthBase[index] + extra
                        guard let distanceSymbol = distance.decode(&reader),
                              distanceSymbol < distanceBase.count,
                              let distanceExtraValue = reader.bits(distanceExtra[distanceSymbol])
                        else { return nil }
                        let distanceValue = distanceBase[distanceSymbol] + distanceExtraValue
                        guard distanceValue <= output.count else { return nil }
                        var from = output.count - distanceValue
                        for _ in 0..<length {
                            output.append(output[from])
                            from += 1
                        }
                    }
                    if expectedSize > 0, output.count > expectedSize + 1_000_000 { return nil }
                }
            default:
                return nil
            }
            if final == 1 { break }
        }
        return Data(output)
    }
}

// MARK: - Provisioning profile inspection

struct ProfileInfo {
    var name = ""
    var team = ""
    var appID = ""
    var expiration: Date?
    var creation: Date?
    var devices = 0
    var entitlements: [String] = []
}

enum ProfileParser {
    static func parse(_ data: Data) -> ProfileInfo? {
        // A .mobileprovision is a CMS blob wrapping an XML plist.
        guard let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8)) else { return nil }
        let plistData = data[start.lowerBound..<end.upperBound]
        guard let object = try? PropertyListSerialization.propertyList(
                from: plistData, options: [], format: nil),
              let dict = object as? [String: Any] else { return nil }
        var info = ProfileInfo()
        info.name = dict["Name"] as? String ?? ""
        info.team = (dict["TeamName"] as? String)
            ?? (dict["TeamIdentifier"] as? [String])?.first ?? ""
        info.expiration = dict["ExpirationDate"] as? Date
        info.creation = dict["CreationDate"] as? Date
        info.devices = (dict["ProvisionedDevices"] as? [Any])?.count ?? 0
        if let entitlements = dict["Entitlements"] as? [String: Any] {
            info.appID = entitlements["application-identifier"] as? String ?? ""
            info.entitlements = entitlements.keys.sorted()
        }
        return info
    }

    static func ownProfile() -> ProfileInfo? {
        guard let url = Bundle.main.url(forResource: "embedded",
                                        withExtension: "mobileprovision"),
              let data = try? Data(contentsOf: url) else { return nil }
        return parse(data)
    }
}

// MARK: - Daemon selection export

struct DaemonPlanView: View {
    // One combined screen: catalog explanations + selection export.
    // Toggling a daemon immediately reveals the next step in a
    // floating apply bar pinned above the tab bar (the same shape
    // as the preset ApplyBar), so applying never means scrolling
    // to the bottom of the list or hunting for an export button.
    // Pudd1e cannot disable daemons directly, so "apply" exports
    // the selection and opens the share sheet in one flow, handing
    // the plist to a pairing tool such as GoldenNugget Mobile.
    private let daemons: [(String, String, String, Bool)] = [
        ("com.apple.otad", "OTAd", L("iOSアップデートの確認・ダウンロード。止めるとアップデート通知が来なくなります。"), true),
        ("com.apple.tipsd", "Tipsd", L("「ヒント」アプリの通知。止めても実害はほぼありません。"), true),
        ("com.apple.gamecenter", "Game Center", L("Game Centerの常駐処理。使わない人には不要です。"), true),
        ("com.apple.ScreenTimeAgent", L("スクリーンタイム"), L("スクリーンタイムの集計・制限。"), true),
        ("com.apple.spotlight", "Spotlight", L("検索インデックス作成。止めると検索が古くなります。"), true),
        ("com.apple.UsageTrackingAgent", "UsageTrackingAgent", L("利用状況の追跡。"), true),
        ("com.apple.crashreport", L("クラッシュレポート"), L("ログ・ダンプ・クラッシュレポートの収集。"), true),
        ("com.apple.healthd", "HealthKit", L("ヘルスケアデータの常駐処理。"), true),
        ("com.apple.airprint", "AirPrint", L("AirPrint関連。"), true),
        ("com.apple.passbook", "PassBook / Wallet", L("Wallet関連。止めるとApple Payに影響することがあります。"), true),
        ("com.apple.atwakeup", "ATWAKEUP", L("定期的な起動処理。"), true),
        ("com.apple.vpn", "VPN", L("VPN関連の常駐処理。"), true),
    ]
    @State private var selected: Set<String> = [] {
        didSet { exportURL = nil }
    }
    @State private var exportURL: URL?
    @State private var previousExportURL: URL?
    @State private var query = ""
    @State private var confirmingApply = false
    @State private var confirmingClear = false
    @State private var showingSelection = false
    @State private var sharingExport = false
    @State private var exportFailed = false

    var body: some View {
        List {
            Section {
                ForEach(daemons.filter {
                    query.isEmpty || $0.1.localizedCaseInsensitiveContains(query)
                    || $0.2.localizedCaseInsensitiveContains(query)
                }, id: \.0) { daemon in
                    HStack(spacing: DS.rowSpacing) {
                        VStack(alignment: .leading, spacing: DS.textSpacing) {
                            Text(daemon.1).lineLimit(1)
                            Text(daemon.2)
                                .font(.footnote).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .layoutPriority(1)
                        Toggle(daemon.1, isOn: Binding(
                            get: { selected.contains(daemon.0) },
                            set: { on in
                                if on { selected.insert(daemon.0) }
                                else { selected.remove(daemon.0) }
                            }))
                            .labelsHidden().fixedSize()
                            .accessibilityLabel(daemon.1)
                    }
                }
            } header: {
                Text(L("無効化したいデーモン"))
            } footer: {
                Text(CL("無効化したいデーモンをオンにして、下の「適用する」を押してください。Pudd1eではデーモンを直接無効化できないため、選択をplistとして書き出し、GoldenNugget Mobileなどの対応ツールへ渡します。",
                        "Turn on the daemons you want to disable, then tap Apply below. Pudd1e cannot disable daemons directly, so your selection is exported as a plist and handed to a compatible tool such as GoldenNugget Mobile.",
                        "打开要停用的守护进程，然后点按下方的“应用”。Pudd1e 无法直接停用守护进程，因此会将选择导出为 plist，并交给 GoldenNugget Mobile 等兼容工具。",
                        "Activa los demonios que quieras desactivar y toca Aplicar abajo. Pudd1e no puede desactivarlos directamente, así que tu selección se exporta como plist y se entrega a una herramienta compatible como GoldenNugget Mobile."))
            }
            if exportURL != nil || previousExportURL != nil {
                Section {
                    if let exportURL = exportURL {
                        Label(CL("書き出しました。対応ツールで開くと適用されます。",
                                 "Exported. Open it in a compatible tool to apply.",
                                 "已导出。在兼容工具中打开即可应用。",
                                 "Exportado. Ábrelo en una herramienta compatible para aplicarlo."),
                              systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        ShareLink(item: exportURL) {
                            Label(CL("もう一度共有する", "Share Again",
                                     "再次分享", "Compartir de nuevo"),
                                  systemImage: "square.and.arrow.up")
                        }
                    }
                    if previousExportURL != nil {
                        Button {
                            restorePreviousSelection()
                        } label: {
                            Label(CL("前の選択に戻す", "Restore Previous Selection",
                                     "恢复之前的选择", "Restaurar la selección anterior"),
                                  systemImage: "arrow.uturn.backward")
                        }
                    }
                    Link(L("GoldenNugget Mobile（公式）"),
                         destination: URL(string: "https://github.com/GoldensHQ/GoldenNugget-mobile")!)
                } header: {
                    Text(CL("次の手順", "Next Step", "下一步", "Siguiente paso"))
                } footer: {
                    Text(CL("元に戻すときは、対応ツール側で無効化を解除してください。ここで選択をオフにして適用し直すこともできます。",
                            "To undo, turn the disabling off in the compatible tool. You can also turn selections off here and apply again.",
                            "如需撤销，请在兼容工具中取消停用。也可以在此关闭选择并重新应用。",
                            "Para deshacerlo, desactiva la opción en la herramienta compatible. También puedes desactivar la selección aquí y aplicar de nuevo."))
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("デーモン無効化"))
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: L("デーモンを検索"))
        .safeAreaInset(edge: .bottom) { applyBar }
        .animation(.snappy, value: selected.count)
        .sensoryFeedback(.selection, trigger: selected.count)
        .sheet(isPresented: $showingSelection) { selectionSheet }
        .sheet(isPresented: $sharingExport) {
            if let exportURL = exportURL {
                DaemonExportShareSheet(url: exportURL)
            }
        }
        .confirmationDialog(
            CL("選択したデーモンを適用しますか？",
               "Apply the Selected Daemons?",
               "应用所选守护进程吗？",
               "¿Aplicar los demonios seleccionados?"),
            isPresented: $confirmingApply, titleVisibility: .visible
        ) {
            Button(CL("\(selected.count) 件を書き出して共有",
                      "Export and Share \(selected.count)",
                      "导出并分享 \(selected.count) 项",
                      "Exportar y compartir \(selected.count)")) {
                if export() {
                    // Let the confirmation finish dismissing before
                    // presenting the share sheet over the list.
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        sharingExport = true
                    }
                }
            }
            Button(L("キャンセル"), role: .cancel) {}
        } message: {
            Text(CL("選択をplistとして書き出し、共有シートを開きます。GoldenNugget Mobileなどの対応ツールで開くと無効化が適用されます。止めるデーモンによっては、通知やApple Payなどに影響することがあります。",
                    "Your selection is exported as a plist and the share sheet opens. Opening it in a compatible tool such as GoldenNugget Mobile applies the disabling. Depending on the daemon, notifications, Apple Pay, or other features may be affected.",
                    "选择将导出为 plist 并打开分享面板。在 GoldenNugget Mobile 等兼容工具中打开即可应用停用。根据守护进程的不同，通知、Apple Pay 等功能可能会受到影响。",
                    "Tu selección se exporta como plist y se abre la hoja para compartir. Al abrirla en una herramienta compatible como GoldenNugget Mobile se aplica la desactivación. Según el demonio, las notificaciones, Apple Pay u otras funciones pueden verse afectadas."))
        }
        .confirmationDialog(
            CL("選択をすべて取り消しますか？",
               "Clear the Whole Selection?",
               "清除全部选择吗？",
               "¿Borrar toda la selección?"),
            isPresented: $confirmingClear, titleVisibility: .visible
        ) {
            Button(CL("すべて取り消す", "Clear All", "全部清除", "Borrar todo"),
                   role: .destructive) { selected.removeAll() }
            Button(L("キャンセル"), role: .cancel) {}
        } message: {
            Text(CL("トグルがすべてオフに戻ります。すでに書き出したplistは変わりません。",
                    "Every toggle turns back off. A plist you already exported does not change.",
                    "所有开关都会关闭。已导出的 plist 不会改变。",
                    "Todos los interruptores se desactivan. Un plist ya exportado no cambia."))
        }
        .alert(CL("書き出せませんでした", "Could Not Export",
                  "无法导出", "No se pudo exportar"),
               isPresented: $exportFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(CL("選択はそのまま残っています。もう一度「適用する」を押してください。",
                    "Your selection is unchanged. Tap Apply again.",
                    "选择保持不变。请再次点按“应用”。",
                    "Tu selección no cambió. Toca Aplicar de nuevo."))
        }
    }

    /// Floating apply bar, always visible above the tab bar so the
    /// next step is obvious the moment a toggle turns on: review
    /// the count, clear it, or apply. Real system Liquid Glass.
    private var applyBar: some View {
        HStack(spacing: DS.rowSpacing) {
            Button { showingSelection = true } label: {
                HStack(spacing: 4) {
                    Text(selected.isEmpty
                         ? CL("デーモンを選んでください", "Choose Daemons",
                              "请选择守护进程", "Elige demonios")
                         : CL("\(selected.count) 件選択中",
                              "\(selected.count) Selected",
                              "已选择 \(selected.count) 项",
                              "\(selected.count) seleccionados"))
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    if !selected.isEmpty {
                        Image(systemName: "chevron.up")
                            .font(.caption2.weight(.semibold))
                    }
                }
            }
            .buttonStyle(.plain)
            .fixedSize()
            .disabled(selected.isEmpty)
            .accessibilityLabel(CL("選択したデーモンを見る",
                                   "View Selected Daemons",
                                   "查看所选守护进程",
                                   "Ver demonios seleccionados"))
            Spacer(minLength: 0)
            if !selected.isEmpty {
                Button { confirmingClear = true } label: {
                    Image(systemName: "arrow.uturn.backward")
                }
                .applyBarSecondary()
                .accessibilityLabel(L("取り消す"))
            }
            Button { confirmingApply = true } label: {
                Text(L("適用する")).bold()
            }
            .applyBarPrimary()
            .disabled(selected.isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .glassEffect(.regular, in: .capsule)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    /// Review sheet from the count in the apply bar: every selected
    /// daemon, removable one by one before applying.
    private var selectionSheet: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(daemons.filter { selected.contains($0.0) },
                            id: \.0) { daemon in
                        HStack(spacing: DS.rowSpacing) {
                            VStack(alignment: .leading,
                                   spacing: DS.textSpacing) {
                                Text(daemon.1).lineLimit(1)
                                Text(daemon.0)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            Button(role: .destructive) {
                                selected.remove(daemon.0)
                                if selected.isEmpty {
                                    showingSelection = false
                                }
                            } label: {
                                Image(systemName: "minus.circle.fill")
                            }
                            .accessibilityLabel(
                                CL("\(daemon.1)を外す",
                                   "Remove \(daemon.1)",
                                   "移除 \(daemon.1)",
                                   "Quitar \(daemon.1)"))
                        }
                    }
                } footer: {
                    Text(CL("下の「適用する」を押すと、選択を書き出して共有シートが開きます。",
                            "Tap Apply below to export the selection and open the share sheet.",
                            "点按下方“应用”即可导出选择并打开分享面板。",
                            "Toca Aplicar abajo para exportar la selección y abrir la hoja para compartir."))
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(CL("選択したデーモン", "Selected Daemons",
                                "所选守护进程", "Demonios seleccionados"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("閉じる")) { showingSelection = false }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    showingSelection = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        confirmingApply = true
                    }
                } label: {
                    Text(CL("\(selected.count) 件を適用する",
                            "Apply \(selected.count)",
                            "应用 \(selected.count) 项",
                            "Aplicar \(selected.count)"))
                        .bold()
                        .frame(maxWidth: .infinity)
                }
                .primaryAction()
                .controlSize(.large)
                .disabled(selected.isEmpty)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
            }
        }
        .presentationDetents([.medium, .large])
    }

    /// Writes the selection plist. The previous export is kept
    /// first, so the earlier selection can be restored from this
    /// screen; nothing on the device itself is modified here.
    @discardableResult
    private func export() -> Bool {
        var dict: [String: Bool] = [:]
        for key in selected { dict[key] = true }
        guard let data = try? PropertyListSerialization.data(
            fromPropertyList: dict, format: .xml, options: 0) else {
            exportFailed = true
            return false
        }
        let directory = FileManager.default.temporaryDirectory
        let url = directory.appendingPathComponent("disabled-daemons.plist")
        let previous = directory
            .appendingPathComponent("disabled-daemons-previous.plist")
        if let existing = try? Data(contentsOf: url), existing != data {
            try? existing.write(to: previous, options: .atomic)
            previousExportURL = previous
        }
        do {
            try data.write(to: url, options: .atomic)
        } catch {
            exportFailed = true
            return false
        }
        exportURL = url
        return true
    }

    private func restorePreviousSelection() {
        guard let previousExportURL = previousExportURL,
              let data = try? Data(contentsOf: previousExportURL),
              let dict = try? PropertyListSerialization.propertyList(
                from: data, options: [], format: nil) as? [String: Bool]
        else { return }
        let known = Set(daemons.map { $0.0 })
        selected = Set(dict.filter { $0.value }.keys).intersection(known)
    }
}

/// System share sheet for the exported selection, opened directly
/// from the apply confirmation so applying is one continuous flow.
private struct DaemonExportShareSheet: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url],
                                 applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController,
                                context: Context) {}
}

// MARK: - PosterBoard pack library

struct PosterPackView: View {
    @State private var packs: [(String, URL, Int)] = []
    @State private var importing = false
    @State private var message: String?
    @State private var pendingDelete: (String, URL, Int)?

    private var directory: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("PosterPacks", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    var body: some View {
        List {
            Section {
                Button { importing = true } label: {
                    Label(L(".tendies / .batterを追加"), systemImage: "photo.badge.plus")
                }
            } footer: {
                Text(L("Pudd1eではPosterBoardへ直接適用できません。iOS 27.3では従来の経路が塞がれており、直接適用にはペアリングと専用転送を使うツールが必要です。ここではパックの保管、内容確認、対応ツールへの引き渡しを行います。"))
            }
            ForEach(packs, id: \.0) { pack in
                Section(pack.0) {
                    LabeledContent(L("項目数"), value: "\(pack.2)")
                    ShareLink(item: pack.1) {
                        Label(L("対応ツールへ渡す（共有）"), systemImage: "square.and.arrow.up")
                    }
                    Button(role: .destructive) {
                        pendingDelete = pack
                    } label: { Label(L("削除"), systemImage: "trash") }
                }
            }
            Section(L("対応ツール")) {
                Link(L("GoldenNugget Mobile（公式）"),
                     destination: URL(string: "https://github.com/GoldensHQ/GoldenNugget-mobile")!)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("PosterBoard")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { reload() }
        .confirmationDialog(
            L("このパックを削除しますか？"),
            isPresented: Binding(
                get: { pendingDelete != nil },
                set: { if !$0 { pendingDelete = nil } }),
            titleVisibility: .visible
        ) {
            Button(L("削除"), role: .destructive) {
                if let pack = pendingDelete {
                    try? FileManager.default.removeItem(at: pack.1)
                    reload()
                }
                pendingDelete = nil
            }
            Button(L("キャンセル"), role: .cancel) { pendingDelete = nil }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.data, .zip]) { result in
            guard case .success(let url) = result else { return }
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            let destination = directory.appendingPathComponent(url.lastPathComponent)
            try? FileManager.default.removeItem(at: destination)
            if (try? FileManager.default.copyItem(at: url, to: destination)) != nil {
                message = L("追加しました。")
            } else {
                message = L("追加できませんでした。")
            }
            reload()
        }
        .alert(L("PosterBoardパック"), isPresented: Binding(
            get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK") { message = nil }
        } message: { Text(message ?? "") }
    }

    private func reload() {
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: nil)) ?? []
        packs = urls.map { url in
            let count = (try? Data(contentsOf: url)).map { ZipReader.entries(in: $0).count } ?? 0
            return (url.lastPathComponent, url, count)
        }.sorted { $0.0 < $1.0 }
    }
}

// MARK: - Device spoofing

struct SpoofView: View {
    @EnvironmentObject var store: Store
    @State private var productType = ""
    @State private var modelName = ""
    @State private var subtype = 0
    @State private var message: String?

    private var locked: Bool { !store.dangerousEditingEnabled }

    private let subtypes: [(Int, String)] = [
        (0, L("変更しない")),
        (2436, L("2436（iPhone X系・ホームバー）")),
        (2556, L("2556（Dynamic Island系）")),
        (2736, L("2736（iPhone Air系）")),
        (2796, L("2796（Dynamic Island系）")),
        (2976, L("2976（Dynamic Island系）")),
        (2622, L("2622（Dynamic Island系）")),
        (2868, L("2868（Dynamic Island系）")),
        (2670, L("2670（Dynamic Island系）")),
    ]

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            Section {
                TextField(L("ProductType（例：iPhone17,1）"), text: $productType)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .disabled(locked)
                TextField(L("機種名（例：iPhone 17 Pro）"), text: $modelName)
                    .autocorrectionDisabled()
                    .disabled(locked)
                Picker(L("サブタイプ"), selection: $subtype) {
                    ForEach(subtypes, id: \.0) { entry in
                        Text(entry.1).tag(entry.0)
                    }
                }
                .disabled(locked)
                Button(L("変更を予約する")) { stage() }
                    .disabled(locked)
            } header: {
                Text(L("機種偽装"))
            } footer: {
                Text(L("予約した変更は「キー編集」の適用で書き込まれます。機種を偽装するとFace IDやカメラなどに影響することがあります。適用前に必ずバックアップを確認し、問題があれば復元してください。"))
            }
            Section(L("デバイス情報")) {
                NavigationLink(destination: DeviceInfoView()) {
                    RowLabel(title: L("デバイス情報"), detail: L("機種、OS、容量"),
                             symbol: "iphone", color: .gray)
                }
            }
            Section(L("プリセット")) {
                Text(L("よく使う組み合わせは「プリセット」タブの機種偽装プリセットからも予約できます。"))
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("機種偽装"))
        .navigationBarTitleDisplayMode(.inline)
        .alert(L("機種偽装"), isPresented: Binding(
            get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK") { message = nil }
        } message: { Text(message ?? "") }
    }

    private func stage() {
        guard !locked else { return }
        var staged = 0
        let product = productType.trimmingCharacters(in: .whitespaces)
        if !product.isEmpty {
            store.stage(key: "h9jDsbgj7xIVeIQ8S3/X3Q", value: .set(product))
            staged += 1
        }
        let name = modelName.trimmingCharacters(in: .whitespaces)
        if !name.isEmpty {
            store.stage(key: "Z/dqyWS6OZTRy10UcmUAhw", value: .set(name))
            store.stage(key: "bbtR9jQx50Fv5Af/affNtA", value: .set(name))
            var traits = (store.effectiveValue(
                for: "oPeik/9e8lQWMszEjbPzng") as? [String: Any]) ?? [:]
            traits["ArtworkDeviceProductDescription"] = name
            if subtype != 0 {
                traits["ArtworkDeviceSubtype"] = NSNumber(value: subtype)
            }
            store.stage(key: "oPeik/9e8lQWMszEjbPzng", value: .set(traits))
            staged += 1
        }
        if subtype != 0 {
            // Merge into the current ArtworkTraits instead of
            // replacing the whole dictionary, so its other
            // subkeys are not silently dropped.
            var traits = (store.effectiveValue(
                for: "oPeik/9e8lQWMszEjbPzng") as? [String: Any]) ?? [:]
            traits["ArtworkDeviceSubtype"] = NSNumber(value: subtype)
            if !name.isEmpty {
                traits["ArtworkDeviceProductDescription"] = name
            }
            store.stage(key: "oPeik/9e8lQWMszEjbPzng", value: .set(traits))
            staged += 1
        }
        message = staged > 0
            ? L("\(staged)件の変更を予約しました。下の適用ボタンから適用してください。")
            : L("変更する項目を入力してください。")
    }
}
