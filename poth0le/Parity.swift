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

// MARK: - IPA library

struct IPAInfo: Identifiable {
    var id: String { fileName }
    let fileName: String
    let url: URL
    var appName = ""
    var bundleID = ""
    var version = ""
    var minimumOS = ""
    var extensions = 0
    var signed = false
    var profile: ProfileInfo?
    var size: Int64 = 0
    var sourceURL: String?
}

@MainActor
final class IPALibrary: ObservableObject {
    @Published var items: [IPAInfo] = []
    @Published var busy = false
    @Published var message: String?

    nonisolated static var directory: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("IPAs", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    func reload() {
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: Self.directory, includingPropertiesForKeys: [.fileSizeKey])) ?? []
        items = urls.filter { $0.pathExtension.lowercased() == "ipa" }
            .map { inspect($0) }
            .sorted { $0.fileName < $1.fileName }
    }

    nonisolated static func inspectFile(_ url: URL) -> IPAInfo {
        var info = IPAInfo(fileName: url.lastPathComponent, url: url)
        info.size = Int64((try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0)
        guard let data = try? Data(contentsOf: url) else { return info }
        let entries = ZipReader.entries(in: data)
        info.extensions = entries.filter {
            $0.name.contains(".app/PlugIns/") && $0.name.hasSuffix(".appex/Info.plist")
        }.count
        if let plistEntry = entries.first(where: {
            $0.name.hasPrefix("Payload/") && $0.name.hasSuffix(".app/Info.plist")
                && $0.name.components(separatedBy: "/").count == 3
        }), let plistData = ZipReader.extract(plistEntry, from: data),
           let object = try? PropertyListSerialization.propertyList(
               from: plistData, options: [], format: nil),
           let dict = object as? [String: Any] {
            info.appName = (dict["CFBundleDisplayName"] as? String)
                ?? (dict["CFBundleName"] as? String) ?? ""
            info.bundleID = dict["CFBundleIdentifier"] as? String ?? ""
            info.version = dict["CFBundleShortVersionString"] as? String ?? ""
            info.minimumOS = dict["MinimumOSVersion"] as? String ?? ""
        }
        if let profileEntry = entries.first(where: {
            $0.name.hasSuffix(".app/embedded.mobileprovision")
        }), let profileData = ZipReader.extract(profileEntry, from: data) {
            info.signed = true
            info.profile = ProfileParser.parse(profileData)
        }
        return info
    }

    private func inspect(_ url: URL) -> IPAInfo { Self.inspectFile(url) }

    func importFile(_ source: URL) {
        busy = true
        Task.detached(priority: .userInitiated) {
            let scoped = source.startAccessingSecurityScopedResource()
            defer { if scoped { source.stopAccessingSecurityScopedResource() } }
            let destination = Self.directory.appendingPathComponent(source.lastPathComponent)
            try? FileManager.default.removeItem(at: destination)
            let ok = (try? FileManager.default.copyItem(at: source, to: destination)) != nil
            await MainActor.run {
                self.busy = false
                self.message = ok ? L("ライブラリに追加しました。")
                    : L("追加できませんでした。ファイルを確認してください。")
                self.reload()
            }
        }
    }

    func download(from text: String) {
        guard let url = URL(string: text.trimmingCharacters(in: .whitespaces)),
              url.scheme == "https" || url.scheme == "http" else {
            message = L("URLを確認してください。")
            return
        }
        busy = true
        Task {
            do {
                let (temporary, _) = try await URLSession.shared.download(from: url)
                var name = url.lastPathComponent
                if !name.lowercased().hasSuffix(".ipa") { name += ".ipa" }
                let destination = Self.directory.appendingPathComponent(name)
                try? FileManager.default.removeItem(at: destination)
                try FileManager.default.moveItem(at: temporary, to: destination)
                UserDefaults.standard.set(url.absoluteString,
                                          forKey: "poth0le.ipaSource." + name)
                message = L("ダウンロードしました。")
            } catch {
                message = L("ダウンロードできませんでした。") + error.localizedDescription
            }
            busy = false
            reload()
        }
    }

    func delete(_ item: IPAInfo) {
        try? FileManager.default.removeItem(at: item.url)
        reload()
    }

    func sourceURL(for item: IPAInfo) -> String? {
        UserDefaults.standard.string(forKey: "poth0le.ipaSource." + item.fileName)
    }
}

struct IPAInstallView: View {
    @StateObject private var library = IPALibrary()
    @State private var importing = false
    @State private var downloadText = ""
    @Environment(\.openURL) private var openURL

    var body: some View {
        List {
            Section {
                Button { importing = true } label: {
                    Label(L("ファイルからIPAを追加"), systemImage: "doc.badge.plus")
                }
                HStack {
                    TextField(L("IPAのURL"), text: $downloadText)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    Button(L("取得")) { library.download(from: downloadText) }
                        .disabled(downloadText.isEmpty || library.busy)
                }
                if library.busy { ProgressView() }
            } header: {
                Text(L("ライブラリ"))
            } footer: {
                Text(L("Pudd1e自体はApple IDで署名したり、直接インストールしたりはできません。署名とインストールにはAltLoad、SideStore、Feather、LiveContainerなどの専用ツールが必要です。ここではIPAの保管と内容確認、専用ツールへの引き渡しを行います。"))
            }

            if library.items.isEmpty {
                Section {
                    ContentUnavailableView(L("IPAがありません"),
                                           systemImage: "shippingbox",
                                           description: Text(L("ファイルまたはURLから追加してください。")))
                        .listRowBackground(Color.clear)
                }
            }
            ForEach(library.items) { item in
                Section(item.appName.isEmpty ? item.fileName : item.appName) {
                    LabeledContent(L("ファイル"), value: item.fileName)
                    if !item.bundleID.isEmpty {
                        LabeledContent("Bundle ID") {
                            Text(item.bundleID).font(.footnote).textSelection(.enabled)
                        }
                    }
                    if !item.version.isEmpty { LabeledContent(L("バージョン"), value: item.version) }
                    if !item.minimumOS.isEmpty {
                        LabeledContent(L("必要なiOS"), value: item.minimumOS + L("以降"))
                    }
                    LabeledContent(L("サイズ"),
                                   value: ByteCountFormatter.string(fromByteCount: item.size,
                                                                    countStyle: .file))
                    LabeledContent(L("拡張機能"), value: L("\(item.extensions)個"))
                    LabeledContent(L("署名"), value: item.signed ? L("プロファイルあり") : L("なし（未署名）"))
                    if let profile = item.profile {
                        if !profile.team.isEmpty { LabeledContent(L("チーム"), value: profile.team) }
                        if let expiration = profile.expiration {
                            LabeledContent(L("プロファイル期限"),
                                           value: expiration.formatted(date: .abbreviated,
                                                                       time: .omitted))
                        }
                    }
                    if item.extensions > 0 {
                        Text(L("無料Apple IDでは、拡張機能ごとにApp IDを消費することがあります。"))
                            .font(.footnote).foregroundStyle(.orange)
                    }
                    ShareLink(item: item.url) {
                        Label(L("専用ツールへ渡す（共有）"), systemImage: "square.and.arrow.up")
                    }
                    if let source = library.sourceURL(for: item),
                       let encoded = source.addingPercentEncoding(
                           withAllowedCharacters: .alphanumerics) {
                        Button {
                            if let url = URL(string: "sidestore://install?url=" + encoded) {
                                openURL(url)
                            }
                        } label: {
                            Label(L("SideStoreで開く"), systemImage: "arrow.up.forward.app")
                        }
                        Button {
                            if let url = URL(string: "altstore://install?url=" + encoded) {
                                openURL(url)
                            }
                        } label: {
                            Label(L("AltStoreで開く"), systemImage: "arrow.up.forward.app")
                        }
                    }
                    Button(role: .destructive) { library.delete(item) } label: {
                        Label(L("ライブラリから削除"), systemImage: "trash")
                    }
                }
            }

            Section(L("導入の手順")) {
                Text(L("1. AltLoad、SideStore、Feather、LiveContainerのいずれかを用意します。\n2. 上の共有ボタンからIPAを渡すか、URL取得したIPAはSideStore／AltStoreで直接開きます。\n3. 署名にはご自身のApple ID、または証明書（.p12）とプロファイル（.mobileprovision）が必要です。\n4. ペアリングが必要なツールでは、iOS 27の自己ペアリング、またはペアリングファイルを使います。"))
                    .font(.footnote)
                Link(L("AltLoad（公式）"), destination: URL(string: "https://github.com/mirazbakis/AltLoad")!)
                Link(L("SideStore（公式）"), destination: URL(string: "https://github.com/SideStore/SideStore")!)
                Link(L("Feather（公式）"), destination: URL(string: "https://github.com/khcrysalis/Feather")!)
                Link(L("LiveContainer（公式）"), destination: URL(string: "https://github.com/LiveContainer/LiveContainer")!)
            }
            Section {
                Text(L("無料Apple IDの制限：同時に使えるアプリは3個まで、App IDは7日間で10個まで、署名は7日で切れます。同じBundle IDで上書きすればApp IDは再利用されます。未署名IPAはiOSだけではインストールできません。"))
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("IPA導入"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { library.reload() }
        .fileImporter(isPresented: $importing,
                      allowedContentTypes: [UTType(filenameExtension: "ipa") ?? .data, .data]) { result in
            if case .success(let url) = result { library.importFile(url) }
        }
        .alert(L("IPA導入"), isPresented: Binding(
            get: { library.message != nil },
            set: { if !$0 { library.message = nil } })) {
            Button("OK") { library.message = nil }
        } message: {
            Text(library.message ?? "")
        }
    }
}

// MARK: - AltSource sources

struct SourceApp: Identifiable {
    var id: String { bundleID + version }
    let name: String
    let bundleID: String
    let version: String
    let downloadURL: String
    let subtitle: String
}

struct SourcesView: View {
    @State private var sourceText = UserDefaults.standard.string(
        forKey: "poth0le.sourceURL") ?? ""
    @State private var apps: [SourceApp] = []
    @State private var sourceName = ""
    @State private var message: String?
    @State private var busy = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        List {
            Section {
                HStack {
                    TextField(L("ソースURL（apps.json）"), text: $sourceText)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    Button(L("読み込む")) { load() }
                        .disabled(sourceText.isEmpty || busy)
                }
                if busy { ProgressView() }
                if let message = message {
                    Text(message).font(.footnote).foregroundStyle(.secondary)
                }
            } header: {
                Text(L("AltStore / SideStore ソース"))
            } footer: {
                Text(L("ソースのアプリ一覧を表示します。インストール自体はSideStoreやAltStoreが行います。"))
            }
            if !sourceName.isEmpty {
                Section(sourceName) {
                    ForEach(apps) { app in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(app.name)
                                    Text(app.subtitle.isEmpty ? app.bundleID : app.subtitle)
                                        .font(.footnote).foregroundStyle(.secondary)
                                        .lineLimit(2)
                                }
                                Spacer()
                                Text(app.version).font(.footnote).foregroundStyle(.secondary)
                            }
                            HStack(spacing: 16) {
                                Button(L("SideStoreで開く")) {
                                    open(scheme: "sidestore", app: app)
                                }.font(.footnote)
                                Button(L("AltStoreで開く")) {
                                    open(scheme: "altstore", app: app)
                                }.font(.footnote)
                                Button(L("URLをコピー")) {
                                    UIPasteboard.general.string = app.downloadURL
                                }.font(.footnote)
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("ソース"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func open(scheme: String, app: SourceApp) {
        guard let encoded = app.downloadURL.addingPercentEncoding(
            withAllowedCharacters: .alphanumerics),
              let url = URL(string: scheme + "://install?url=" + encoded) else { return }
        openURL(url)
    }

    private func load() {
        guard let url = URL(string: sourceText.trimmingCharacters(in: .whitespaces)) else {
            message = L("URLを確認してください。")
            return
        }
        busy = true
        message = nil
        UserDefaults.standard.set(sourceText, forKey: "poth0le.sourceURL")
        Task {
            do {
                let (data, _) = try await URLSession.shared.data(from: url)
                let object = try JSONSerialization.jsonObject(with: data)
                guard let dict = object as? [String: Any],
                      let list = dict["apps"] as? [[String: Any]] else {
                    throw NSError(domain: "poth0le", code: -1, userInfo: [
                        NSLocalizedDescriptionKey: L("ソースの形式が読み取れませんでした。")])
                }
                sourceName = dict["name"] as? String ?? L("ソース")
                apps = list.compactMap { entry in
                    let versions = entry["versions"] as? [[String: Any]]
                    let latest = versions?.first
                    guard let download = (latest?["downloadURL"] as? String)
                            ?? (entry["downloadURL"] as? String) else { return nil }
                    return SourceApp(
                        name: entry["name"] as? String ?? L("アプリ"),
                        bundleID: entry["bundleIdentifier"] as? String ?? "",
                        version: (latest?["version"] as? String)
                            ?? (entry["version"] as? String) ?? "",
                        downloadURL: download,
                        subtitle: entry["subtitle"] as? String ?? "")
                }
                message = L("\(apps.count)個のアプリが見つかりました。")
            } catch {
                message = L("読み込めませんでした。") + error.localizedDescription
            }
            busy = false
        }
    }
}

// MARK: - App ID tracking, profile, pairing, re-sign reminder

struct AppIDRecord: Codable, Identifiable {
    var id = UUID()
    var bundleID: String
    var date: Date
}

struct AppIDView: View {
    @State private var records: [AppIDRecord] = []
    @State private var newBundleID = ""
    @State private var profile: ProfileInfo?
    @State private var importingProfile = false
    @State private var importingPairing = false
    @State private var pairingName: String?
    @State private var message: String?
    @Environment(\.openURL) private var openURL

    private var recent: [AppIDRecord] {
        records.filter { $0.date > Date().addingTimeInterval(-7 * 24 * 3600) }
    }
    private var nextFree: Date? {
        guard recent.count >= 10 else { return nil }
        return recent.map(\.date).min()?.addingTimeInterval(7 * 24 * 3600)
    }

    var body: some View {
        List {
            Section {
                LabeledContent(L("直近7日間の記録"), value: "\(recent.count) / 10")
                if let nextFree = nextFree {
                    LabeledContent(L("次に空く目安"),
                                   value: nextFree.formatted(date: .abbreviated, time: .shortened))
                }
                HStack {
                    TextField("Bundle ID", text: $newBundleID)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    Button(L("記録")) {
                        let value = newBundleID.trimmingCharacters(in: .whitespaces)
                        guard !value.isEmpty else { return }
                        records.insert(AppIDRecord(bundleID: value, date: Date()), at: 0)
                        newBundleID = ""
                        save()
                    }.disabled(newBundleID.isEmpty)
                }
                ForEach(records) { record in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(record.bundleID).font(.footnote)
                            Text(record.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button(role: .destructive) {
                            records.removeAll { $0.id == record.id }
                            save()
                        } label: { Image(systemName: "trash") }
                    }
                }
            } header: {
                Text(L("App IDの記録"))
            } footer: {
                Text(L("Appleのサーバー上のApp IDを直接確認・削除することはできません。無料Apple IDのApp IDは基本的に削除できず、7日で期限切れになります。ここでは消費したApp IDを記録し、次に空く目安を表示します。実際の管理はAltLoadの開発者ポータル機能などをお使いください。"))
            }

            Section(L("このアプリの署名")) {
                if let own = ProfileParser.ownProfile() {
                    if !own.team.isEmpty { LabeledContent(L("チーム"), value: own.team) }
                    if !own.appID.isEmpty {
                        LabeledContent("App ID") {
                            Text(own.appID).font(.footnote).textSelection(.enabled)
                        }
                    }
                    if let expiration = own.expiration {
                        LabeledContent(L("期限"),
                                       value: expiration.formatted(date: .abbreviated,
                                                                   time: .shortened))
                        let days = Calendar.current.dateComponents(
                            [.day], from: Date(), to: expiration).day ?? 0
                        LabeledContent(L("残り"), value: days >= 0 ? L("約\(days)日") : L("期限切れ"))
                        Button(L("期限前にリマインドする")) { scheduleReminder(expiration) }
                    }
                } else {
                    Text(L("署名プロファイルが見つかりませんでした。")).foregroundStyle(.secondary)
                }
                Button(L("SideStoreを開く")) {
                    if let url = URL(string: "sidestore://") { openURL(url) }
                }
                Button(L("AltStoreを開く")) {
                    if let url = URL(string: "altstore://") { openURL(url) }
                }
            }
            Section {
                Text(L("再署名（リフレッシュ）自体はPudd1eではできません。期限が近づいたら通知し、SideStoreやAltLoadで更新できるよう案内します。"))
                    .font(.footnote).foregroundStyle(.secondary)
            }

            Section(L("プロファイルとペアリング")) {
                Button { importingProfile = true } label: {
                    Label(L(".mobileprovisionを確認"), systemImage: "person.text.rectangle")
                }
                if profile != nil {
                    let profile = profile!
                    if !profile.name.isEmpty { LabeledContent(L("名前"), value: profile.name) }
                    if !profile.team.isEmpty { LabeledContent(L("チーム"), value: profile.team) }
                    if !profile.appID.isEmpty {
                        LabeledContent("App ID") {
                            Text(profile.appID).font(.footnote).textSelection(.enabled)
                        }
                    }
                    if let expiration = profile.expiration {
                        LabeledContent(L("期限"),
                                       value: expiration.formatted(date: .abbreviated,
                                                                   time: .omitted))
                    }
                    LabeledContent(L("登録デバイス"), value: L("\(profile.devices)台"))
                    if !profile.entitlements.isEmpty {
                        Text(profile.entitlements.joined(separator: "\n"))
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                    }
                }
                Button { importingPairing = true } label: {
                    Label(L("ペアリングファイルを保管"), systemImage: "link")
                }
                if pairingName != nil {
                    let storedName = pairingName ?? ""
                    LabeledContent(L("保管中"), value: storedName)
                    Button(role: .destructive) {
                        try? FileManager.default.removeItem(at: pairingURL)
                        pairingName = nil
                    } label: { Label(L("ペアリングファイルを削除"), systemImage: "trash") }
                }
                Text(L("ペアリングファイルと証明書は秘密情報です。誰にも共有しないでください。Pudd1eは保管と確認だけを行い、ペアリング自体は行いません。iOS 27ではAltLoadなどの自己ペアリング、それ以前はコンピュータで作成したペアリングファイルが必要です。"))
                    .font(.footnote).foregroundStyle(.orange)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("App IDと署名"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            load()
            if FileManager.default.fileExists(atPath: pairingURL.path) {
                pairingName = pairingURL.lastPathComponent
            }
        }
        .fileImporter(isPresented: $importingProfile, allowedContentTypes: [.data]) { result in
            guard case .success(let url) = result else { return }
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            if let data = try? Data(contentsOf: url) {
                profile = ProfileParser.parse(data)
                if profile == nil { message = L("プロファイルが読み取れませんでした。") }
            }
        }
        .fileImporter(isPresented: $importingPairing, allowedContentTypes: [.data]) { result in
            guard case .success(let url) = result else { return }
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            try? FileManager.default.removeItem(at: pairingURL)
            if (try? FileManager.default.copyItem(at: url, to: pairingURL)) != nil {
                pairingName = pairingURL.lastPathComponent
                message = L("ペアリングファイルを保管しました。")
            } else {
                message = L("保管できませんでした。")
            }
        }
        .alert(L("App IDと署名"), isPresented: Binding(
            get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK") { message = nil }
        } message: { Text(message ?? "") }
    }

    private var pairingURL: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("pairing.plist")
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: "poth0le.appidRecords"),
           let decoded = try? JSONDecoder().decode([AppIDRecord].self, from: data) {
            records = decoded
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(records) {
            UserDefaults.standard.set(data, forKey: "poth0le.appidRecords")
        }
    }

    private func scheduleReminder(_ expiration: Date) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else {
                Task { @MainActor in message = L("通知が許可されていません。") }
                return
            }
            let content = UNMutableNotificationContent()
            content.title = L("署名の期限が近づいています")
            content.body = L("SideStoreやAltLoadでPudd1eを更新してください。")
            content.sound = .default
            let fireDate = expiration.addingTimeInterval(-24 * 3600)
            let interval = max(60, fireDate.timeIntervalSinceNow)
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval,
                                                            repeats: false)
            let request = UNNotificationRequest(identifier: "poth0le.resign",
                                                content: content, trigger: trigger)
            center.removePendingNotificationRequests(withIdentifiers: ["poth0le.resign"])
            center.add(request) { _ in
                Task { @MainActor in message = L("期限の1日前に通知します。") }
            }
        }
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
