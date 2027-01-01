// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — file browser and editor, apps/cache, wallpaper &
// icon tools. Browsing and editing through the hotd0g /
// worse_query access layer; the editor itself (plist, SQLite,
// text, Hex, ZIP) lives in MoreFeatures.swift and keeps its
// backup-first writes and dangerous-editing lock.
// Settings-style grouped lists; Liquid Glass from the system bars and
// the .glass / .glassProminent button styles.
import SwiftUI
import UIKit
import PhotosUI
import UniformTypeIdentifiers

// MARK: - File browser

struct FileBrowserView: View {
    @EnvironmentObject var store: Store
    private let roots: [(String, String, String, IconColor)] = [
        ("Library", "/private/var/mobile/Library", "books.vertical.fill", .blue),
        ("Media", "/private/var/mobile/Media", "photo.stack.fill", .pink),
        ("Containers", "/private/var/mobile/Containers", "shippingbox.fill", .orange),
    ]
    var body: some View {
        List {
            if !store.dangerousEditingEnabled {
                Section { CandidateLockBanner() }
            }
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
                Text(CL("ファイルを開くと、その場で編集できます。plist、SQLite、テキスト、Hexを編集でき、ZIPの圧縮と展開もできます。変更する前に自動でバックアップを作成し、ファイルの画面から元に戻せます。",
                        "Open a file to edit it in place. Edit plist, SQLite, text and Hex files, and compress or extract ZIP files. A backup is created automatically before each change and can be restored from the file screen.",
                        "打开文件即可就地编辑。可编辑 plist、SQLite、文本与 Hex，也可压缩与解压 ZIP。每次更改前都会自动备份，并可在文件画面恢复。",
                        "Abre un archivo para editarlo en el sitio. Edita plist, SQLite, texto y Hex, y comprime o extrae ZIP. Se crea una copia antes de cada cambio y se puede restaurar desde la pantalla del archivo."))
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
        // Filter once per pass instead of for both the list
        // and the empty check while scrolling.
        let shownEntries = shown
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
                ForEach(shownEntries) { entry in
                    if entry.isDirectory {
                        NavigationLink(destination: DirectoryView(path: entry.path, title: entry.name)) {
                            row(entry, symbol: "folder.fill", color: .blue)
                        }
                    } else {
                        NavigationLink(destination: FileEditorView(entry: entry)) {
                            row(entry, symbol: "doc.fill", color: .gray)
                        }
                    }
                }
                if !loading && shownEntries.isEmpty && errorText == nil {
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
        .refreshable { errorText = nil; load() }
        .onAppear(perform: load)
    }

    private func row(_ entry: FileEntry, symbol: String, color: IconColor) -> some View {
        HStack(spacing: 12) {
            RowIcon(symbol: symbol, color: color)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.name).lineLimit(1)
                Text(entry.isDirectory ? L("フォルダ")
                     : ByteCountFormatter.string(fromByteCount: entry.size, countStyle: .file)
                       + (entry.modified.map { " · " + $0.localizedFormatted(date: .abbreviated, time: .omitted) } ?? ""))
                    .font(.footnote).foregroundStyle(.secondary)
                    .lineLimit(1).truncationMode(.tail)
            }
        }
    }

    private func retry() {
        loading = true; errorText = nil; entries = []
        load()
    }

    /// Reloads on every appearance, so returning from the
    /// editor shows the file's new size and date. The spinner
    /// row only shows for the first load; later reloads keep
    /// the current list on screen.
    private func load() {
        let store = self.store
        let path = self.path
        Task.detached(priority: .userInitiated) {
            do {
                let result = try store.listDirectory(path)
                await MainActor.run {
                    entries = result; errorText = nil; loading = false
                }
            } catch {
                await MainActor.run {
                    errorText = CL("開けませんでした。", "Couldn't open. ", "无法打开。", "No se pudo abrir. ")
                        + localizedFailureText(error)
                    loading = false
                }
            }
        }
    }
}

// MARK: - Apps + cache

struct AppsView: View {
    @EnvironmentObject var store: Store
    @State private var apps: [AppEntry] = []
    @State private var displayApps: [AppEntry] = []
    @State private var displayGroups:
        [(developer: String, apps: [AppEntry])] = []
    @State private var loading = true
    @State private var loadGeneration = 0
    @State private var query = ""
    @State private var message: String?
    @State private var messageOK = true
    @State private var sizes: [String: Int64] = [:]
    @State private var confirmClean: AppEntry?
    @AppStorage("poth0le.appListSort") private var sortRaw = AppSort.name.rawValue

    private var sort: AppSort {
        AppSort(rawValue: sortRaw) ?? .name
    }

    /// Filtered and sorted once per change, not in `body`.
    private func refreshDisplay() {
        let filtered = query.isEmpty ? apps : apps.filter {
            $0.name.localizedCaseInsensitiveContains(query)
                || $0.identifier.localizedCaseInsensitiveContains(query)
                || $0.developer.localizedCaseInsensitiveContains(query)
        }
        if sort == .developer {
            displayGroups = sort.developerGroups(filtered)
            displayApps = []
        } else {
            displayApps = sort.sorted(filtered)
            displayGroups = []
        }
    }

    private var displayEmpty: Bool {
        displayApps.isEmpty && displayGroups.isEmpty
    }

    var body: some View {
        List {
            Section {
                AppSortPicker(sort: Binding(
                    get: { sort },
                    set: { sortRaw = $0.rawValue }))
                if loading {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("アプリ一覧を取得中…", "Loading apps…", "正在获取应用列表…", "Cargando apps…")).foregroundStyle(.secondary)
                    }
                }
                if let message {
                    Label(message, systemImage: messageOK
                          ? "checkmark.circle.fill"
                          : "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(messageOK ? .green : .orange)
                }
                if !loading && displayEmpty {
                    ContentUnavailableView(
                        query.isEmpty ? L("アプリが見つかりません") : L("見つかりません"),
                        systemImage: "app.badge",
                        description: Text(query.isEmpty
                            ? L("一覧を取得できませんでした。")
                            : L("検索条件を変更してください。")))
                        .listRowBackground(Color.clear)
                }
            } footer: {
                Text(CL("アプリを選ぶと、そのアプリを開きます。開けないアプリもあります。キャッシュの削除は右のメニューから行い、Cachesとtmpのみを削除します。",
                        "Choosing an app opens it. Some apps cannot be opened. Cache deletion is in the menu on the right and removes only Caches and tmp.",
                        "选择应用即可打开它。有些应用无法打开。缓存删除在右侧菜单中，仅删除 Caches 与 tmp。",
                        "Al elegir una app se abre. Algunas apps no se pueden abrir. La caché se borra desde el menú de la derecha y solo elimina Caches y tmp."))
            }
            if sort == .developer {
                ForEach(displayGroups,
                        id: \.developer) { group in
                    Section(group.developer.isEmpty
                            ? CL("デベロッパ不明", "Unknown Developer",
                                 "开发者不明",
                                 "Desarrollador desconocido")
                            : group.developer) {
                        ForEach(group.apps) { app in row(app) }
                    }
                }
            } else {
                Section {
                    ForEach(displayApps) { app in
                        row(app)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("アプリとキャッシュ"))
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: L("アプリを検索"))
        .onChange(of: query) { _ in refreshDisplay() }
        .onChange(of: sortRaw) { _ in refreshDisplay() }
        .refreshable { load() }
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

    private func row(_ app: AppEntry) -> some View {
        HStack(spacing: 8) {
            Button {
                open(app)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    AppRowLabel(app: app,
                                showsDeveloper: sort != .developer,
                                showsDate: sort == .installedDate)
                    if let size = sizes[app.identifier] {
                        Text(L("キャッシュ約 \(ByteCountFormatter.string(fromByteCount: size, countStyle: .file))"))
                            .font(.footnote).foregroundStyle(.secondary)
                            .padding(.leading, 40 + DS.rowSpacing)
                    }
                }
            }
            .buttonStyle(.plain)
            .layoutPriority(1)
            Menu {
                Button { open(app) } label: {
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

    private func open(_ app: AppEntry) {
        if store.openApp(app.identifier) {
            message = nil
        } else {
            messageOK = false
            message = CL(
                "\(app.name) を開けませんでした。開けないアプリもあります。",
                "Could not open \(app.name). Some apps cannot be opened.",
                "无法打开 \(app.name)。有些应用无法打开。",
                "No se pudo abrir \(app.name). Algunas apps no se pueden abrir.")
        }
    }

    private func load() {
        // Show the last built list immediately and refresh
        // behind it; the full inventory can take many
        // seconds and must not block the first display.
        if apps.isEmpty {
            apps = store.installedAppsCached()
            refreshDisplay()
        }
        loadGeneration += 1
        let generation = loadGeneration
        loading = apps.isEmpty
        let store = self.store
        Task.detached(priority: .userInitiated) {
            let result = store.installedApps()
            await MainActor.run {
                guard generation == loadGeneration else { return }
                if !result.isEmpty { apps = result }
                refreshDisplay()
                loading = false
            }
        }
    }
}

// MARK: - Wallpaper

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
                Text(CL("直接インストールには対応していません。", "Direct installation is not supported.", "不支持直接安装。", "La instalación directa no es compatible."))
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
        lines.append(hasDescriptor ? CL("壁紙用Descriptorが見つかりました。", "Found a wallpaper Descriptor.", "找到了壁纸 Descriptor。", "Se encontró un Descriptor de fondo.") : CL("Descriptorが見つかりません。壁紙用パッケージではない可能性があります。", "No Descriptor found. This may not be a wallpaper package.", "未找到 Descriptor。这可能不是壁纸包。", "No se encontró ningún Descriptor. Puede que no sea un paquete de fondo."))
        return lines
    }

}

