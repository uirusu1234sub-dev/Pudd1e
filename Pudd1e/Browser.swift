// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — file browser, apps/cache, wallpaper & icon tools.
// Read-only browsing through the hotd0g / worse_query access layer.
// Settings-style grouped lists; Liquid Glass from the system bars and
// the .glass / .glassProminent button styles.
import SwiftUI
import UIKit
import PhotosUI
import UniformTypeIdentifiers

// MARK: - File browser

struct FileBrowserView: View {
    private let roots: [(String, String, String, IconColor)] = [
        ("Library", "/private/var/mobile/Library", "books.vertical.fill", .blue),
        ("Media", "/private/var/mobile/Media", "photo.stack.fill", .pink),
        ("Containers", "/private/var/mobile/Containers", "shippingbox.fill", .orange),
    ]
    var body: some View {
        List {
            Section {
                ForEach(roots, id: \.1) { root in
                    NavigationLink(destination: DirectoryView(path: root.1, title: root.0)) {
                        HStack(spacing: 12) {
                            RowIcon(symbol: root.2, color: root.3)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(root.0)
                                Text(root.1).font(.system(.caption, design: .monospaced))
                                    .foregroundStyle(.secondary).lineLimit(1)
                            }
                        }
                    }
                }
            } footer: {
                Text(L("読み取り専用です。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("ファイルブラウザ"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct DirectoryView: View {
    @EnvironmentObject var store: Store
    let path: String
    let title: String
    @State private var entries: [FileEntry] = []
    @State private var errorText: String?
    @State private var loading = true
    @State private var query = ""

    private var shown: [FileEntry] {
        query.isEmpty ? entries : entries.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        List {
            Section {
                if loading {
                    HStack(spacing: DS.rowSpacing) { ProgressView(); Text(L("読み込み中…")).foregroundStyle(.secondary) }
                }
                if let errorText {
                    Label(errorText, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote).foregroundStyle(.orange)
                    Button { retry() } label: {
                        Label(L("再試行"), systemImage: "arrow.clockwise")
                    }
                }
                ForEach(shown) { entry in
                    if entry.isDirectory {
                        NavigationLink(destination: DirectoryView(path: entry.path, title: entry.name)) {
                            row(entry, symbol: "folder.fill", color: .blue)
                        }
                    } else {
                        NavigationLink(destination: FilePreviewView(entry: entry)) {
                            row(entry, symbol: "doc.fill", color: .gray)
                        }
                    }
                }
                if !loading && shown.isEmpty && errorText == nil {
                    ContentUnavailableView(
                        query.isEmpty ? L("空のフォルダです") : L("見つかりません"),
                        systemImage: query.isEmpty ? "folder" : "magnifyingglass",
                        description: Text(query.isEmpty ? L("項目はありません。") : L("検索条件を変更してください。")))
                        .listRowBackground(Color.clear)
                }
            } header: {
                Text(path).font(.system(.caption, design: .monospaced))
                    .textCase(nil)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(title)
        .searchable(text: $query, prompt: L("名前で検索"))
        .refreshable { loading = true; errorText = nil; load() }
        .onAppear(perform: load)
    }

    private func row(_ entry: FileEntry, symbol: String, color: IconColor) -> some View {
        HStack(spacing: 12) {
            RowIcon(symbol: symbol, color: color)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.name).lineLimit(1)
                Text(entry.isDirectory ? L("フォルダ")
                     : ByteCountFormatter.string(fromByteCount: entry.size, countStyle: .file)
                       + (entry.modified.map { " · " + $0.formatted(date: .abbreviated, time: .omitted) } ?? ""))
                    .font(.footnote).foregroundStyle(.secondary)
                    .lineLimit(1).truncationMode(.tail)
            }
        }
    }

    private func retry() {
        loading = true; errorText = nil; entries = []
        load()
    }

    private func load() {
        guard loading else { return }
        let store = self.store
        let path = self.path
        Task.detached(priority: .userInitiated) {
            do {
                let result = try store.listDirectory(path)
                await MainActor.run { entries = result; loading = false }
            } catch {
                await MainActor.run {
                    errorText = L("開けませんでした。") + error.localizedDescription
                    loading = false
                }
            }
        }
    }
}

struct FilePreviewView: View {
    @EnvironmentObject var store: Store
    let entry: FileEntry
    @State private var text = L("読み込み中…")

    var body: some View {
        List {
            Section {
                LabeledContent(L("パス")) {
                    Text(entry.path).font(.system(.caption, design: .monospaced))
                        .multilineTextAlignment(.trailing)
                }
                LabeledContent(L("サイズ"),
                               value: ByteCountFormatter.string(fromByteCount: entry.size, countStyle: .file))
            }
            Section(L("内容")) {
                Text(text).font(.system(.caption, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(entry.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            let store = self.store
            let path = entry.path
            Task.detached(priority: .userInitiated) {
                let result: String
                do { result = try store.previewFile(path) }
                catch { result = L("読めませんでした。") + error.localizedDescription }
                await MainActor.run { text = result }
            }
        }
    }
}

// MARK: - Apps + cache

struct AppsView: View {
    @EnvironmentObject var store: Store
    @State private var apps: [AppEntry] = []
    @State private var loading = true
    @State private var query = ""
    @State private var message: String?
    @State private var messageOK = true
    @State private var sizes: [String: Int64] = [:]
    @State private var confirmClean: AppEntry?

    private var shown: [AppEntry] {
        query.isEmpty ? apps : apps.filter {
            $0.name.localizedCaseInsensitiveContains(query) || $0.identifier.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        List {
            Section {
                if loading {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(L("アプリ一覧を取得中…（最大15秒ほど）")).foregroundStyle(.secondary)
                    }
                }
                if let message {
                    Label(message, systemImage: messageOK
                          ? "checkmark.circle.fill"
                          : "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(messageOK ? .green : .orange)
                }
                if !loading && shown.isEmpty {
                    ContentUnavailableView(
                        query.isEmpty ? L("アプリが見つかりません") : L("見つかりません"),
                        systemImage: "app.badge",
                        description: Text(query.isEmpty
                            ? L("一覧を取得できませんでした。")
                            : L("検索条件を変更してください。")))
                        .listRowBackground(Color.clear)
                }
                ForEach(shown) { app in
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(app.name).lineLimit(1).truncationMode(.tail)
                            Text(app.identifier).font(.system(.caption, design: .monospaced))
                                .foregroundStyle(.secondary).lineLimit(1)
                                .truncationMode(.middle)
                            if let size = sizes[app.identifier] {
                                Text(L("キャッシュ約 \(ByteCountFormatter.string(fromByteCount: size, countStyle: .file))"))
                                    .font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .layoutPriority(1)
                        Menu {
                            Button { store.openApp(app.identifier) } label: {
                                Label(L("開く"), systemImage: "arrow.up.forward.app")
                            }
                            Button {
                                store.cacheSize(for: app) { sizes[app.identifier] = $0 }
                            } label: {
                                Label(L("容量を測る"), systemImage: "gauge")
                            }
                            Button(role: .destructive) { confirmClean = app } label: {
                                Label(L("キャッシュを空にする"), systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .font(.system(size: 21))
                                .foregroundStyle(Color.accentColor)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel(L("\(app.name)の操作"))
                    }
                }
            } footer: {
                Text(L("Cachesとtmpのみを削除します。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("アプリとキャッシュ"))
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: L("アプリを検索"))
        .refreshable { loading = true; load() }
        .onAppear(perform: load)
        .confirmationDialog(L("キャッシュを削除しますか？"),
                            isPresented: Binding(get: { confirmClean != nil },
                                                 set: { if !$0 { confirmClean = nil } }),
                            titleVisibility: .visible) {
            Button(L("空にする"), role: .destructive) {
                if let app = confirmClean {
                    store.cleanCache(for: app) {
                        message = $0
                        messageOK = !$0.contains("できませんでした")
                            && !$0.contains("Couldn't")
                            && !$0.contains("无法")
                            && !$0.contains("No se pudo")
                        if messageOK { sizes[app.identifier] = 0 }
                    }
                }
                confirmClean = nil
            }
            Button(L("キャンセル"), role: .cancel) { confirmClean = nil }
        } message: {
            Text(L("\(confirmClean?.name ?? "") の Library/Caches と tmp のみを削除します。"))
        }
    }

    private func load() {
        guard loading else { return }
        let store = self.store
        Task.detached(priority: .userInitiated) {
            let result = store.installedApps()
            await MainActor.run { apps = result; loading = false }
        }
    }
}

// MARK: - Wallpaper / PosterBoard

struct WallpaperView: View {
    @EnvironmentObject var store: Store
    @State private var importing = false
    @State private var packageInfo: [String] = []
    @State private var packageName = ""
    @State private var photoItem: PhotosPickerItem?
    @State private var dimmed: UIImage?
    @State private var dimAmount = 0.55
    @State private var wallpaperURL: URL?

    var body: some View {
        List {
            Section {
                Button { importing = true } label: {
                    Label(L("パッケージを選ぶ"), systemImage: "shippingbox.fill")
                }
                if !packageName.isEmpty {
                    Text(packageName).font(.subheadline.bold())
                    ForEach(packageInfo, id: \.self) { line in
                        Text(line).font(.system(.caption, design: .monospaced))
                    }
                }
            } header: {
                Text(L(".tendies / .batter を調べる"))
            } footer: {
                Text(L("直接インストールは27.3未対応です。"))
            }

            Section {
                PhotosPicker(selection: $photoItem, matching: .images) {
                    Label(L("写真を選ぶ"), systemImage: "photo.fill")
                }
                HStack {
                    Text(L("暗さ")).fixedSize()
                    Slider(value: $dimAmount, in: 0.1...0.9)
                    Text("\(Int(dimAmount * 100))%").monospacedDigit()
                        .foregroundStyle(.secondary).fixedSize()
                }
                if let dimmed {
                    Image(uiImage: dimmed).resizable().scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: DS.imageRadius, style: .continuous))
                        .listRowInsets(EdgeInsets())
                    if let wallpaperURL {
                        ShareLink(item: wallpaperURL) {
                            Label(L("書き出す"), systemImage: "square.and.arrow.up")
                        }
                    }
                }
            } header: {
                Text(L("常時表示向け・暗い壁紙メーカー"))
            } footer: {
                Text(L("暗い壁紙画像を書き出します。"))
            }

            Section {
                NavigationLink(destination: DirectoryView(
                    path: "/private/var/mobile/Containers/Data/Application", title: L("アプリ領域"))) {
                    RowLabel(title: L("PosterBoard等のアプリ領域を見る"),
                             symbol: "folder.fill", color: .blue)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("壁紙"))
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(isPresented: $importing, allowedContentTypes: [.zip, .data]) { result in
            if case .success(let url) = result, url.startAccessingSecurityScopedResource() {
                defer { url.stopAccessingSecurityScopedResource() }
                packageName = url.lastPathComponent
                packageInfo = Self.inspectZip(url)
            }
        }
        .onChange(of: photoItem) { item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    updateDimmed(image)
                }
            }
        }
        .onChange(of: dimAmount) { _ in
            guard let item = photoItem else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    updateDimmed(image)
                }
            }
        }
    }

    private func updateDimmed(_ image: UIImage) {
        let result = Self.dim(image, amount: dimAmount)
        dimmed = result
        if let data = result.pngData() {
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("Pudd1e-wallpaper.png")
            try? data.write(to: url)
            wallpaperURL = url
        }
    }

    static func dim(_ image: UIImage, amount: Double) -> UIImage {
        let size = image.size
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            image.draw(in: CGRect(origin: .zero, size: size))
            UIColor.black.withAlphaComponent(CGFloat(amount)).setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
        }
    }


    /// Lists entries of a zip-based package (.tendies / .batter) without extracting.
    static func inspectZip(_ url: URL) -> [String] {
        guard let data = try? Data(contentsOf: url), data.count > 22 else {
            return [L("読めませんでした。")]
        }
        let bytes = [UInt8](data)
        func u16(_ i: Int) -> Int { Int(bytes[i]) | Int(bytes[i + 1]) << 8 }
        func u32(_ i: Int) -> Int { u16(i) | u16(i + 2) << 16 }
        // Find End Of Central Directory.
        var eocd = -1
        var i = bytes.count - 22
        while i >= 0 {
            if bytes[i] == 0x50 && bytes[i + 1] == 0x4B && bytes[i + 2] == 0x05 && bytes[i + 3] == 0x06 {
                eocd = i; break
            }
            i -= 1
        }
        guard eocd >= 0 else { return [L("ZIP形式ではありませんでした。")] }
        let count = u16(eocd + 10)
        var offset = u32(eocd + 16)
        var lines: [String] = [L("エントリー \(count) 件")]
        for _ in 0..<count {
            guard offset + 46 <= bytes.count,
                  bytes[offset] == 0x50, bytes[offset + 1] == 0x4B,
                  bytes[offset + 2] == 0x01, bytes[offset + 3] == 0x02 else { break }
            let size = u32(offset + 24)
            let nameLen = u16(offset + 28)
            let extraLen = u16(offset + 30)
            let commentLen = u16(offset + 32)
            let nameStart = offset + 46
            guard nameStart + nameLen <= bytes.count else { break }
            let name = String(bytes: bytes[nameStart..<(nameStart + nameLen)], encoding: .utf8) ?? "?"
            lines.append(L("\(name)  (\(size) バイト)"))
            offset = nameStart + nameLen + extraLen + commentLen
            if lines.count > 80 { lines.append(L("…以下省略")); break }
        }
        let hasDescriptor = lines.contains { $0.contains("Descriptor") }
        lines.append(hasDescriptor ? L("PosterBoard用Descriptorが見つかりました。") : L("Descriptorが見つかりません。PosterBoard用パッケージではない可能性があります。"))
        return lines
    }

}

/// One entrance for wallpaper and PosterBoard: package checking and
/// wallpaper making, plus PosterBoard pack storage and hand-off.
struct WallpaperHubView: View {
    var body: some View {
        List {
            Section {
                NavigationLink {
                    WallpaperView()
                } label: {
                    RowLabel(title: L("壁紙"),
                             detail: L("内容の確認と壁紙の作成"),
                             symbol: "photo.on.rectangle.angled", color: .cyan)
                }
                NavigationLink {
                    PosterPackView()
                } label: {
                    RowLabel(title: "PosterBoard",
                             detail: L("保管、確認、引き渡し"),
                             symbol: "photo.stack.fill", color: .pink)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("壁紙とPosterBoard"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
