// SPDX-License-Identifier: GPL-3.0-only
// poth0le — parity tools researched against GestaltX, Erosion,
// WorkTweaks, Facet, ForceDuo, GoldenNugget Mobile, SideStore,
// AltLoad, Feather and LiveContainer (all referenced projects keep
// their own licenses; this file is original code).
//
// Honest scope: poth0le itself does not sign IPAs with an Apple ID,
// pair with the device, call installation_proxy, disable daemons,
// write PosterBoard collections, or run guest apps in a container.
// Those need a native signing/pairing stack (AltLoad/SideStore),
// a minimuxer-style transport (GoldenNugget Mobile), or a guest
// runtime (LiveContainer). What is implemented here is everything
// that can be done on-device without that stack: IPA/source
// library and inspection, hand-off to installers, App ID tracking,
// profile/pairing inspection, daemon selection export, PosterBoard
// pack inspection, display-rate information, device spoofing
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
        ("thermalmonitord", "thermalmonitord", L("発熱監視と保護。止める手段はPC経由のGoldenNugget等に限られ、このアプリでは止められません。過熱保護を切ると端末を傷めるおそれがあります。"), false),
    ]
    @State private var selected: Set<String> = []
    @State private var exportURL: URL?
    @State private var query = ""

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
                            Text(daemon.3 ? L("他ツールで無効化可") : L("無効化不可"))
                                .font(.footnote)
                                .foregroundStyle(daemon.3 ? Color.secondary : Color.red)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .layoutPriority(1)
                        if daemon.3 {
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
                }
            } header: {
                Text(L("無効化したいデーモン"))
            } footer: {
                Text(L("Pudd1eではデーモンを直接無効化できません。無効化にはペアリングと専用転送（minimuxer等）を使うGoldenNugget Mobileなどのツールが必要です。ここでは選択をplistとして書き出し、対応ツールで使える形にします。"))
            }
            Section {
                Button(L("選択をplistに書き出す")) { export() }
                    .disabled(selected.isEmpty)
                if let exportURL = exportURL {
                    ShareLink(item: exportURL) {
                        Label(L("書き出したplistを共有"), systemImage: "square.and.arrow.up")
                    }
                }
                Link(L("GoldenNugget Mobile（公式）"),
                     destination: URL(string: "https://github.com/GoldensHQ/GoldenNugget-mobile")!)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("デーモン無効化"))
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: L("デーモンを検索"))
    }

    private func export() {
        var dict: [String: Bool] = [:]
        for key in selected { dict[key] = true }
        guard let data = try? PropertyListSerialization.data(
            fromPropertyList: dict, format: .xml, options: 0) else { return }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("disabled-daemons.plist")
        try? data.write(to: url)
        exportURL = url
    }
}

// MARK: - PosterBoard pack library

struct PosterPackView: View {
    @State private var packs: [(String, URL, Int)] = []
    @State private var importing = false
    @State private var message: String?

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
                        try? FileManager.default.removeItem(at: pack.1)
                        reload()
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

// MARK: - Display refresh information

/// Applies the chosen frame-rate cap to poth0le's own rendering
/// via a CADisplayLink with a preferred frame-rate range. A cap
/// that applies to every app is not possible without a jailbreak.
final class FrameLimiter {
    static let shared = FrameLimiter()
    private var link: CADisplayLink?
    private let target = FrameLimiterTarget()

    func apply(_ limit: Int) {
        link?.invalidate()
        link = nil
        guard limit > 0 else { return }
        let displayLink = CADisplayLink(target: target,
                                        selector: #selector(FrameLimiterTarget.tick))
        displayLink.preferredFrameRateRange = CAFrameRateRange(
            minimum: Float(limit), maximum: Float(limit),
            preferred: Float(limit))
        displayLink.add(to: .main, forMode: .common)
        link = displayLink
    }
}

final class FrameLimiterTarget: NSObject {
    @objc func tick() {}
}

struct RefreshRateView: View {
    @State private var limit = UserDefaults.standard.integer(forKey: "poth0le.frameLimit")

    var body: some View {
        List {
            Section(L("この画面")) {
                LabeledContent(L("最大フレームレート"),
                               value: "\(UIScreen.main.maximumFramesPerSecond) fps")
                LabeledContent(L("画面サイズ"),
                               value: "\(Int(UIScreen.main.bounds.width)) × \(Int(UIScreen.main.bounds.height)) pt")
                LabeledContent(L("倍率"), value: "\(UIScreen.main.scale)x")
            }
            Section {
                Picker(L("Pudd1e内の描画上限"), selection: $limit) {
                    Text(L("制限なし")).tag(0)
                    Text("30 fps").tag(30)
                    Text("60 fps").tag(60)
                    Text("120 fps").tag(120)
                }
                Text(L("全てのアプリに共通するリフレッシュレートの制限は、非脱獄ではできません。この設定はPudd1e内の描画上限です。パネル自体のリフレッシュレートはハードウェアで決まっており、ソフトウェアでは変更できません。"))
                    .font(.footnote).foregroundStyle(.secondary)
            } header: {
                Text(L("描画の制限"))
            } footer: {
                Text(L("常時表示の描画更新を減らすには「プリセット」のAOD低更新モードをお使いください。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("リフレッシュレート"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { FrameLimiter.shared.apply(limit) }
        .onChange(of: limit) { _, value in
            FrameLimiter.shared.apply(value)
            UserDefaults.standard.set(value, forKey: "poth0le.frameLimit")
        }
    }
}

// MARK: - Device spoofing

struct SpoofView: View {
    @EnvironmentObject var store: Store
    @State private var productType = ""
    @State private var modelName = ""
    @State private var subtype = 0
    @State private var message: String?

    private let subtypes: [(Int, String)] = [
        (0, L("変更しない")),
        (2436, L("2436（iPhone X系・ホームバー）")),
        (2556, L("2556（Dynamic Island系）")),
        (2736, L("2736（iPhone Air系）")),
    ]

    var body: some View {
        List {
            Section {
                TextField(L("ProductType（例：iPhone17,1）"), text: $productType)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                TextField(L("機種名（例：iPhone 17 Pro）"), text: $modelName)
                    .autocorrectionDisabled()
                Picker(L("サブタイプ"), selection: $subtype) {
                    ForEach(subtypes, id: \.0) { entry in
                        Text(entry.1).tag(entry.0)
                    }
                }
                Button(L("変更を予約する")) { stage() }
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
        var staged = 0
        let product = productType.trimmingCharacters(in: .whitespaces)
        if !product.isEmpty {
            store.stage(key: "h9jDsbgj7xIVeIQ8S3/X3Q", value: .set(product))
            staged += 1
        }
        let name = modelName.trimmingCharacters(in: .whitespaces)
        if !name.isEmpty {
            store.stage(key: "Z/dqyWS6OZTRy10UcmUAhw", value: .set(name))
            staged += 1
        }
        if subtype != 0 {
            store.stage(key: "oPeik/9e8lQWMszEjbPzng",
                        value: .set(["ArtworkDeviceSubtype": NSNumber(value: subtype)]))
            staged += 1
        }
        message = staged > 0
            ? L("\(staged)件の変更を予約しました。「キー編集」から適用してください。")
            : L("変更する項目を入力してください。")
    }
}
