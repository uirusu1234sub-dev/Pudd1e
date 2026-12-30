// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — tools hub: profiles, history, backups, device, battery,
// daemons catalog, diagnostics. Settings-style grouped lists on the
// system background; Liquid Glass comes from the system bars and the
// in-list buttons use bordered styles.
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import PhotosUI
import Photos
import CoreImage
import Vision

struct ToolsView: View {
    @EnvironmentObject var router: Router
    @State private var query = ""

    private struct Item: Identifiable {
        let route: ToolRoute
        let section: String
        let title: String
        let symbol: String
        let color: IconColor
        let detail: String
        var id: ToolRoute { route }
    }
    private let items: [Item] = [
        Item(route: .presetCode, section: L("管理"), title: L("設定コード"), symbol: "qrcode", color: .teal, detail: L("設定をコードで共有・復元")),
        Item(route: .feedback, section: L("その他"), title: L("フィードバック"), symbol: "paperplane.fill", color: .blue, detail: L("匿名で送信できます")),
        Item(route: .keys, section: L("管理"), title: L("キー編集"), symbol: "key.fill", color: .yellow, detail: L("全キーの編集")),
        Item(route: .files, section: L("閲覧"), title: L("ファイルブラウザ"), symbol: "folder.fill", color: .blue, detail: L("読み取り専用")),
        Item(route: .apps, section: L("閲覧"), title: L("アプリとキャッシュ"), symbol: "app.badge.fill", color: .indigo, detail: L("キャッシュ整理")),
        Item(route: .profiles, section: L("管理"), title: L("プロファイル"), symbol: "person.crop.rectangle.stack.fill", color: .purple, detail: L("保存と共有")),
        Item(route: .history, section: L("管理"), title: L("変更履歴"), symbol: "list.bullet.clipboard.fill", color: .orange, detail: L("適用と復元の記録")),
        Item(route: .diff, section: L("管理"), title: L("変更の差分"), symbol: "arrow.left.arrow.right", color: .teal, detail: L("適用前の確認")),
        Item(route: .battery, section: L("端末"), title: L("バッテリーと温度"), symbol: "battery.75percent", color: .green, detail: L("残量と温度")),
        Item(route: .fps, section: L("端末"), title: L("画面更新の測定"), symbol: "gauge.with.dots.needle.67percent", color: .blue, detail: L("描画フレームレートの実測")),
        Item(route: .health, section: L("端末"), title: L("状態の確認"), symbol: "heart.text.square.fill", color: .pink, detail: L("読み取り専用")),
        Item(route: .wallpaper, section: L("作成"), title: L("壁紙"), symbol: "photo.on.rectangle.angled", color: .cyan, detail: L("内容の確認と壁紙の作成")),
        Item(route: .diagnostics, section: L("その他"), title: L("診断と設定"), symbol: "stethoscope", color: .red, detail: L("経路・接続診断")),
        Item(route: .appearance, section: L("その他"), title: L("外観"), symbol: "paintbrush.fill", color: .purple, detail: L("アクセントカラー")),
        Item(route: .log, section: L("その他"), title: L("ログ"), symbol: "terminal.fill", color: .gray, detail: L("アクセス層の記録")),
        Item(route: .daemonPlan, section: L("管理"), title: L("デーモン無効化"), symbol: "gearshape.2.fill", color: .gray, detail: L("選択を書き出し")),
        Item(route: .poster, section: L("作成"), title: "PosterBoard", symbol: "photo.stack.fill", color: .pink, detail: L("保管、確認、引き渡し")),
        Item(route: .refresh, section: L("端末"), title: L("リフレッシュレート"), symbol: "gauge.with.dots.needle.33percent", color: .teal, detail: L("画面の上限と描画制限")),
        Item(route: .spoof, section: L("管理"), title: L("機種偽装"), symbol: "iphone.gen3", color: .orange, detail: L("ProductType、機種名")),
    ]
    private let sections = [L("閲覧"), L("管理"), L("端末"), L("作成"), L("その他")]
    private func shown(_ section: String) -> [Item] {
        items.filter {
            $0.section == section &&
            (query.isEmpty || $0.title.localizedCaseInsensitiveContains(query)
             || $0.detail.localizedCaseInsensitiveContains(query))
        }
    }

    var body: some View {
        NavigationStack(path: $router.toolsPath) {
            List {
                if query.isEmpty {
                    Section {
                        RespringActionRow()
                    } header: {
                        Text(L("リスプリング"))
                    } footer: {
                        Text(L("SpringBoardを再起動します。適用や復元のあとに実行してください。反映されない場合は端末を再起動してください。"))
                    }
                }
                if sections.allSatisfy({ shown($0).isEmpty }) {
                    ContentUnavailableView.search(text: query)
                        .listRowBackground(Color.clear)
                }
                ForEach(sections, id: \.self) { section in
                    if !shown(section).isEmpty {
                        Section(section) {
                            ForEach(shown(section)) { item in
                                NavigationLink(value: item.route) {
                                    RowLabel(title: item.title, detail: item.detail,
                                             symbol: item.symbol, color: item.color)
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(L("ツール"))
            .tabRootSettingsButton()
            .searchable(text: $query, prompt: L("ツールを検索"))
            .navigationDestination(for: ToolRoute.self) { route in
                switch route {
                case .presetCode: PresetCodeView()
                case .feedback: FeedbackView()
                case .keys: FieldsView()
                case .files: FileBrowserView()
                case .apps: AppsView()
                case .profiles: ProfilesView()
                case .backups: BackupsView(showsSettingsButton: false)
                case .history: HistoryView()
                case .diff: DiffView()
                case .battery: BatteryView()
                case .fps: FPSView()
                case .health: HealthCheckView()
                case .wallpaper: WallpaperView()
                case .diagnostics: DiagnosticsView()
                case .appearance: AppearanceView()
                case .log: LogView()
                case .daemonPlan: DaemonPlanView()
                case .poster: PosterPackView()
                case .refresh: RefreshRateView()
                case .spoof: SpoofView()
                }
            }
        }
    }
}

// MARK: - Profiles

struct ProfilesView: View {
    @EnvironmentObject var store: Store
    @State private var newName = ""
    @State private var importing = false
    @State private var deleting: Profile?
    @State private var exportURLs: [UUID: URL] = [:]

    var body: some View {
        List {
            Section {
                HStack {
                    TextField(L("プロファイル名"), text: $newName)
                        .submitLabel(.done)
                    Button(L("保存")) {
                        store.saveProfile(name: newName.isEmpty ? L("無題のプロファイル") : newName)
                        newName = ""
                    }
                    .primaryAction()
                    .disabled(store.staged.isEmpty)
                }
                Button { importing = true } label: {
                    Label(L("JSONを読み込む"), systemImage: "square.and.arrow.down")
                }
            } footer: {
                Text(store.staged.isEmpty ? L("先に変更を予約すると保存できます。") : L("共有JSONに識別子は含まれません。"))
            }

            Section {
                if store.profiles.isEmpty {
                    ContentUnavailableView(L("プロファイルはありません"),
                                           systemImage: "person.crop.rectangle.stack",
                                           description: Text(L("変更を予約してから保存すると、組み合わせを再利用できます。")))
                        .listRowBackground(Color.clear)
                }
                ForEach(store.profiles) { profile in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(profile.name)
                        Text(L("\(profile.values.count) 件のキー · \(profile.date.formatted(date: .abbreviated, time: .shortened))"))
                            .font(.footnote).foregroundStyle(.secondary)
                        HStack(spacing: DS.rowSpacing) {
                            Button(L("予約する")) { store.applyProfile(profile) }
                                .primaryAction()
                            if let url = exportURLs[profile.id] {
                                ShareLink(item: url) {
                                    Label(L("共有"), systemImage: "square.and.arrow.up")
                                }
                                .secondaryAction()
                            }
                            Spacer()
                            Button(role: .destructive) { deleting = profile } label: {
                                Image(systemName: "trash")
                            }
                            .secondaryAction()
                            .accessibilityLabel(L("プロファイルを削除"))
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("プロファイル"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { refreshExports() }
        .onChange(of: store.profiles.count) { _, _ in refreshExports() }
        .confirmationDialog(L("プロファイルを削除しますか？"),
                            isPresented: Binding(get: { deleting != nil },
                                                 set: { if !$0 { deleting = nil } }),
                            titleVisibility: .visible) {
            Button(L("削除"), role: .destructive) {
                if let deleting { store.deleteProfile(deleting) }
                deleting = nil
            }
            Button(L("キャンセル"), role: .cancel) { deleting = nil }
        } message: {
            Text(deleting?.name ?? "")
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            if case .success(let url) = result,
               url.startAccessingSecurityScopedResource() {
                defer { url.stopAccessingSecurityScopedResource() }
                if let data = try? Data(contentsOf: url) { store.importProfile(data: data) }
            }
        }
    }

    /// Export files are written once when the list appears, not on
    /// every view render (the old code wrote a file inside body).
    private func refreshExports() {
        var urls: [UUID: URL] = [:]
        for profile in store.profiles {
            guard let data = store.exportData(for: profile) else { continue }
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent(profile.name + ".pudd1e.json")
            try? data.write(to: url)
            urls[profile.id] = url
        }
        exportURLs = urls
    }
}

// MARK: - Backups / History

struct BackupsView: View {
    var showsSettingsButton = true
    @EnvironmentObject var store: Store
    @State private var restoring: BackupInfo?
    @State private var deleting: BackupInfo?
    var body: some View {
        List {
            Section {
                Button { store.createManualBackup() } label: {
                    Label(L("今すぐバックアップを作成"), systemImage: "clock.arrow.circlepath")
                }
                .disabled(store.busy)
                Button { store.refreshBackups() } label: {
                    Label(L("一覧を更新"), systemImage: "arrow.clockwise")
                }
            } footer: {
                Text(L("変更を適用する際にも、適用前の状態が自動で保存されます。バックアップには端末の識別子が含まれるため、外部に共有しないでください。書き出す場合は、ご自身の保管用として「ファイル」などに保存してください。"))
            }
            Section {
                if store.backups.isEmpty {
                    ContentUnavailableView(L("バックアップはありません"),
                                           systemImage: "clock.arrow.circlepath",
                                           description: Text(L("「今すぐバックアップを作成」をタップすると、現在のMobileGestaltが保存されます。変更を適用する際にも、適用前の状態が自動で保存されます。")))
                        .listRowBackground(Color.clear)
                }
                ForEach(store.backups) { backup in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(backup.date.formatted(date: .abbreviated, time: .shortened))
                        Text(ByteCountFormatter.string(fromByteCount: backup.size, countStyle: .file))
                            .font(.footnote).foregroundStyle(.secondary)
                        HStack(spacing: DS.rowSpacing) {
                            Button(L("この状態に復元")) { restoring = backup }
                                .primaryAction()
                                .disabled(store.busy)
                            ShareLink(item: store.backupURL(named: backup.name)) {
                                Label(L("書き出す"), systemImage: "square.and.arrow.up")
                            }
                            .secondaryAction()
                            Spacer()
                            Button(role: .destructive) { deleting = backup } label: {
                                Image(systemName: "trash")
                            }
                            .secondaryAction()
                            .accessibilityLabel(L("バックアップを削除"))
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("バックアップ"))
        .navigationBarTitleDisplayMode(.inline)
        .modifier(TabRootSettingsButtonIf(showsSettingsButton))
        .onAppear { store.refreshBackups() }
        .confirmationDialog(L("このバックアップから復元しますか？"),
                            isPresented: Binding(get: { restoring != nil },
                                                 set: { if !$0 { restoring = nil } }),
                            titleVisibility: .visible) {
            Button(L("復元"), role: .destructive) {
                if let restoring { store.restoreBackup(named: restoring.name) }
                restoring = nil
            }
            Button(L("キャンセル"), role: .cancel) { restoring = nil }
        } message: {
            Text(L("現在の状態は上書きされます。復元後はリスプリングしてください。反映されない場合は端末を再起動してください。"))
        }
        .confirmationDialog(L("バックアップを削除しますか？"),
                            isPresented: Binding(get: { deleting != nil },
                                                 set: { if !$0 { deleting = nil } }),
                            titleVisibility: .visible) {
            Button(L("削除"), role: .destructive) {
                if let deleting { store.deleteBackup(named: deleting.name) }
                deleting = nil
            }
            Button(L("キャンセル"), role: .cancel) { deleting = nil }
        }
    }
}

struct HistoryView: View {
    @EnvironmentObject var store: Store
    @State private var confirmingClear = false
    var body: some View {
        List {
            if store.history.isEmpty {
                ContentUnavailableView(L("履歴はありません"), systemImage: "list.bullet.clipboard",
                                       description: Text(L("適用や復元の記録がここに残ります。")))
                    .listRowBackground(Color.clear)
            }
            ForEach(store.history) { entry in
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(entry.title)
                        Spacer()
                        Text(entry.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    Text(entry.detail).font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("変更履歴"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(L("履歴を消す"), role: .destructive) { confirmingClear = true }
                    .disabled(store.history.isEmpty)
            }
        }
        .confirmationDialog(L("履歴を消しますか？"),
                            isPresented: $confirmingClear, titleVisibility: .visible) {
            Button(L("削除"), role: .destructive) { store.clearHistory() }
            Button(L("キャンセル"), role: .cancel) {}
        }
    }
}

// MARK: - Device / Battery

struct DeviceInfoView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        List {
            Section {
                ForEach(rows, id: \.0) { row in
                    LabeledContent(row.0) {
                        Text(row.1).foregroundStyle(.secondary)
                            .multilineTextAlignment(.trailing)
                            .textSelection(.enabled)
                    }
                }
            } footer: {
                Text(L("識別子に注意してください。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("デバイス情報"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var rows: [(String, String)] {
        var r: [(String, String)] = []
        r.append((L("モデル識別子"), Self.machineIdentifier))
        r.append((L("機種名（Gestalt）"), Store.describe(store.extra["Z/dqyWS6OZTRy10UcmUAhw"])))
        r.append(("ProductType", Store.describe(store.extra["h9jDsbgj7xIVeIQ8S3/X3Q"])))
        r.append((L("規制モデル"), Store.describe(store.extra["97JDvERpVwO+GHtthIh7hA"])))
        r.append((L("ボードID"), Store.describe(store.extra["oYicEKzVTz4/CxxE05pEgQ"])))
        r.append(("CPU", Store.describe(store.extra["5pYKlGnYYBzGvAlIU8RjEQ"])))
        r.append((L("地域コード"), Store.describe(store.extra["h63QSdBCiT/z0WU6rdQv6Q"])))
        let v = ProcessInfo.processInfo.operatingSystemVersion
        r.append(("iOS", "\(v.majorVersion).\(v.minorVersion).\(v.patchVersion)"))
        r.append((L("ビルド"), Self.sysctlString("kern.osversion") ?? L("不明")))
        r.append((L("CPUコア数"), "\(ProcessInfo.processInfo.activeProcessorCount)"))
        r.append((L("物理メモリ"), ByteCountFormatter.string(fromByteCount: Int64(ProcessInfo.processInfo.physicalMemory), countStyle: .memory)))
        r.append((L("稼働時間"), Self.duration(ProcessInfo.processInfo.systemUptime)))
        let screen = UIScreen.main
        r.append((L("画面"), L("\(Int(screen.bounds.width))×\(Int(screen.bounds.height)) pt @\(Int(screen.scale))x · 最大\(screen.maximumFramesPerSecond)Hz")))
        if let values = try? URL(fileURLWithPath: NSHomeDirectory()).resourceValues(
            forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey]) {
            if let total = values.volumeTotalCapacity {
                r.append((L("ストレージ容量"), ByteCountFormatter.string(fromByteCount: Int64(total), countStyle: .file)))
            }
            if let free = values.volumeAvailableCapacityForImportantUsage {
                r.append((L("空き容量"), ByteCountFormatter.string(fromByteCount: free, countStyle: .file)))
            }
        }
        r.append((L("CacheExtraキー数"), "\(store.extra.count)"))
        r.append((L("アクセス経路"), GXCustomizationAccess.accessRouteName(forValue: store.accessRoute)))
        return r
    }

    static var machineIdentifier: String {
        var sysinfo = utsname()
        uname(&sysinfo)
        return withUnsafePointer(to: &sysinfo.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) }
        }
    }

    static func sysctlString(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else { return nil }
        return String(cString: buffer)
    }

    static func duration(_ seconds: TimeInterval) -> String {
        let h = Int(seconds) / 3600, m = (Int(seconds) % 3600) / 60
        return L("\(h)時間\(m)分")
    }
}

struct BatteryView: View {
    @State private var level: Float = -1
    @State private var state: UIDevice.BatteryState = .unknown
    @State private var thermal: ProcessInfo.ThermalState = .nominal
    @State private var lowPower = false
    @State private var samples: [(Date, Float)] = []
    private let timer = Timer.publish(every: 5, on: .main, in: .common).autoconnect()

    var body: some View {
        List {
            Section {
                VStack(spacing: 6) {
                    Image(systemName: batterySymbol)
                        .font(.system(size: 44))
                        .foregroundStyle(level < 0.2 && state != .charging ? Color.red : Color.green)
                    Text(level >= 0 ? "\(Int(level * 100))%" : "—")
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                    Text(stateText).foregroundStyle(.secondary)
                        .accessibilityLabel(level >= 0 ? L("電池残量 \(Int(level * 100))パーセント、\(stateText)") : stateText)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .listRowBackground(Color.clear)
            }

            Section {
                LabeledContent(L("発熱状態"), value: thermalText)
                LabeledContent(L("省電力モード"), value: lowPower ? L("オン") : L("オフ"))
                LabeledContent(L("画面の最大Hz"), value: "\(UIScreen.main.maximumFramesPerSecond)Hz")
            } footer: {
                Text(L("最大容量は取得できません。"))
            }

            if samples.count > 1 {
                Section(L("この画面での推移")) {
                    GeometryReader { geo in
                        HStack(alignment: .bottom, spacing: 3) {
                            ForEach(Array(samples.enumerated()), id: \.offset) { _, sample in
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color.accentColor.opacity(0.85))
                                    .frame(width: max(2, (geo.size.width - CGFloat(samples.count - 1) * 3) / CGFloat(max(samples.count, 1))),
                                           height: max(4, CGFloat(sample.1) * 80))
                            }
                        }
                        .frame(width: geo.size.width, height: 84, alignment: .bottomLeading)
                    }
                    .frame(height: 84)
                    .accessibilityLabel(L("電池残量の推移"))
                    HStack {
                        Text(L("古い")).font(.caption2).foregroundStyle(.secondary)
                        Spacer()
                        Text("100%").font(.caption2).foregroundStyle(.secondary)
                        Spacer()
                        Text(L("新しい")).font(.caption2).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 6)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("バッテリーと温度"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { UIDevice.current.isBatteryMonitoringEnabled = true; refresh() }
        .onReceive(timer) { _ in refresh() }
    }

    private func refresh() {
        level = UIDevice.current.batteryLevel
        state = UIDevice.current.batteryState
        thermal = ProcessInfo.processInfo.thermalState
        lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        // Only record real changes; appending every 5s made a flat,
        // misleading graph of identical bars.
        if level >= 0, samples.last?.1 != level {
            samples.append((Date(), level))
            if samples.count > 48 { samples.removeFirst(samples.count - 48) }
        }
    }

    private var batterySymbol: String {
        if state == .charging || state == .full { return "battery.100percent.bolt" }
        switch level {
        case ..<0.15: return "battery.0percent"
        case ..<0.4: return "battery.25percent"
        case ..<0.65: return "battery.50percent"
        case ..<0.9: return "battery.75percent"
        default: return "battery.100percent"
        }
    }
    private var stateText: String {
        switch state {
        case .charging: return L("充電中")
        case .full: return L("満充電")
        case .unplugged: return L("バッテリー駆動")
        default: return L("状態不明")
        }
    }
    private var thermalText: String {
        switch thermal {
        case .nominal: return L("通常")
        case .fair: return L("少し熱い")
        case .serious: return L("熱い（性能制限あり）")
        case .critical: return L("かなり熱い（強い性能制限）")
        @unknown default: return L("不明")
        }
    }
}

// MARK: - Diagnostics

struct DiagnosticsView: View {
    @EnvironmentObject var store: Store
    @State private var text = ""
    var body: some View {
        List {
            Section {
                Picker(L("アクセス経路"), selection: Binding(
                    get: { store.accessRoute },
                    set: { store.accessRoute = $0; text = store.diagnosticsText() })) {
                    Text(L("自動")).tag(0)
                    Text("hotd0g（27.3+）").tag(1)
                    Text("worse_query（〜27.2）").tag(2)
                }
            } header: {
                Text(L("アクセス経路"))
            } footer: {
                Text(L("27.3以降は自動かhotd0gを。"))
            }

            Section {
                Text(text.isEmpty ? L("「再診断」を押してください。") : text)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                Button(L("再診断")) { text = store.diagnosticsText() }
            } header: {
                Text(L("接続診断"))
            }

            Section {
                Button { store.openApp("com.apple.Preferences") } label: {
                    Label(L("設定アプリを開く"), systemImage: "gearshape.fill")
                }
                Button(role: .destructive) { store.clearStaged() } label: {
                    Label(L("予約中の変更をすべて取り消す"), systemImage: "arrow.uturn.backward")
                }
            } header: {
                Text(L("その他"))
            } footer: {
                Text(L("適用後はリスプリングしてください。反映されない場合は端末を再起動してください。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("診断と設定"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { text = store.diagnosticsText() }
    }
}


/// Anonymous in-app feedback. Delivery goes through a form relay
/// (Web3Forms) so no email address appears in the app or in the
/// public source: only the relay access key is embedded, and the
/// relay forwards submissions to the developer's mailbox.
/// Create a free key at https://web3forms.com with the destination
/// mailbox, then set `relayAccessKey` below. Until a key is set,
/// the form explains that sending is not configured yet instead of
/// pretending to deliver.
struct FeedbackView: View {
    private static let relayAccessKey = ""
    @State private var name = ""
    @State private var message = ""
    @State private var sending = false
    @State private var resultText = ""

    var body: some View {
        Form {
            Section {
                TextField(L("お名前（任意・匿名可）"), text: $name)
                TextEditor(text: $message)
                    .frame(minHeight: 140)
                    .accessibilityLabel(L("フィードバックの内容"))
            } header: {
                Text(L("フィードバック"))
            } footer: {
                Text(L("匿名で送信できます。端末の識別子やMobileGestaltの内容は送信されません。"))
            }
            Section {
                Button {
                    Task { await send() }
                } label: {
                    if sending { ProgressView() }
                    else { Text(L("送信する")) }
                }
                .primaryAction()
                .disabled(sending || message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                if !resultText.isEmpty {
                    Text(resultText).font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(L("フィードバック"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func send() async {
        guard !Self.relayAccessKey.isEmpty else {
            resultText = L("送信先がまだ設定されていないため、現在は送信できません。")
            return
        }
        sending = true
        defer { sending = false }
        var request = URLRequest(url: URL(string: "https://api.web3forms.com/submit")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        let body: [String: String] = [
            "access_key": Self.relayAccessKey,
            "subject": "Pudd1e feedback",
            "name": name.isEmpty ? "anonymous" : name,
            "message": message,
            "app_version": version,
        ]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let ok = (response as? HTTPURLResponse)?.statusCode == 200
                && (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["success"] as? Bool == true
            resultText = ok ? L("送信しました。ありがとうございます。")
                            : L("送信できませんでした。通信環境をご確認の上、もう一度お試しください。")
            if ok { message = "" }
        } catch {
            resultText = L("送信できませんでした。通信環境をご確認の上、もう一度お試しください。")
        }
    }
}


/// Share/restore the whole preset setup as one short code:
/// paste a code and every preset in it is staged at once.
struct PresetCodeView: View {
    @EnvironmentObject var store: Store
    @State private var importText = ""
    @State private var resultText = ""
    @State private var photoItem: PhotosPickerItem?
    @State private var importingPhotoFile = false
    @State private var exportingPhotoFile = false

    private var currentCode: String {
        let on = Presets.all.filter { store.isPresetOn($0) }.map(\.id)
        let payload = "pudd1e1:" + on.joined(separator: ",")
        return Data(payload.utf8).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    var body: some View {
        List {
            Section {
                if let qrImage = Self.qrPhoto(code: currentCode) {
                    Image(uiImage: qrImage)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: DS.imageRadius, style: .continuous))
                        .accessibilityLabel(L("QRコードの写真"))
                    Button {
                        Task { await saveToPhotos(qrImage) }
                    } label: {
                        Label(L("写真に保存"), systemImage: "photo.badge.plus.fill")
                    }
                    Button { exportingPhotoFile = true } label: {
                        Label(L("ファイルに保存"), systemImage: "folder.badge.plus")
                    }
                }
                Text(currentCode)
                    .font(.system(.footnote, design: .monospaced))
                    .textSelection(.enabled)
                ShareLink(item: currentCode) {
                    Label(L("設定コードを共有"), systemImage: "square.and.arrow.up")
                }
                Button {
                    UIPasteboard.general.string = currentCode
                    resultText = L("コピーしました。")
                } label: {
                    Label(L("コピー"), systemImage: "doc.on.doc.fill")
                }
            } header: {
                Text(L("現在の設定コード"))
            } footer: {
                Text(L("青い粒子の円の中にQRコードが入っています。写真やファイルに保存して、あとから読み込めます。"))
            }
            Section {
                PhotosPicker(selection: $photoItem, matching: .images) {
                    Label(L("写真から読み込む"), systemImage: "photo.fill")
                }
                Button { importingPhotoFile = true } label: {
                    Label(L("ファイルから読み込む"), systemImage: "folder.fill")
                }
                TextEditor(text: $importText)
                    .frame(minHeight: 80)
                    .font(.system(.footnote, design: .monospaced))
                    .accessibilityLabel(L("設定コードを貼り付け"))
                Button(L("コードから復元を予約")) { restore() }
                    .primaryAction()
                    .disabled(importText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                if !resultText.isEmpty {
                    Text(resultText).font(.footnote).foregroundStyle(.secondary)
                }
            } header: {
                Text(L("コードから復元"))
            } footer: {
                Text(L("復元は予約として積まれます。適用するまでは変わりません。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("設定コード"))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    loadFromPhoto(image)
                } else {
                    resultText = L("写真から設定コードを読み取れませんでした。")
                }
            }
        }
        .fileImporter(isPresented: $importingPhotoFile,
                      allowedContentTypes: [.image, .png, .jpeg]) { result in
            if case .success(let url) = result,
               url.startAccessingSecurityScopedResource() {
                defer { url.stopAccessingSecurityScopedResource() }
                if let data = try? Data(contentsOf: url),
                   let image = UIImage(data: data) {
                    loadFromPhoto(image)
                } else {
                    resultText = L("写真から設定コードを読み取れませんでした。")
                }
            }
        }
        .fileExporter(isPresented: $exportingPhotoFile,
                      document: Self.qrPhoto(code: currentCode)
                          .flatMap { $0.pngData() }
                          .map { PNGDocument(data: $0) },
                      contentType: .png,
                      defaultFilename: "Pudd1e-Setup-Code") { result in
            if case .success = result {
                resultText = L("ファイルに保存しました。")
            }
        }
    }

    private func restore() {
        var text = importText.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        while text.count % 4 != 0 { text += "=" }
        let payload: String
        // Accept codes issued under the former name as well.
        let prefixes = ["pudd1e1:", "poth0le1:"]
        if let prefix = prefixes.first(where: { text.hasPrefix($0) }) {
            payload = String(text.dropFirst(prefix.count))
        } else if let data = Data(base64Encoded: text),
                  let decoded = String(data: data, encoding: .utf8),
                  let prefix = prefixes.first(where: { decoded.hasPrefix($0) }) {
            payload = String(decoded.dropFirst(prefix.count))
        } else {
            resultText = L("設定コードとして読み取れませんでした。")
            return
        }
        let ids = Set(payload
            .split(separator: ",").map(String.init))
        var stagedCount = 0
        for preset in Presets.all {
            let want = ids.contains(preset.id)
            if want != store.isPresetOn(preset) {
                store.togglePreset(preset)
                stagedCount += 1
            }
        }
        resultText = L("\(stagedCount) 件のプリセット変更を予約しました。")
    }

    // MARK: - QR photo (Quick Start style particle ring + standard QR)

    private func loadFromPhoto(_ image: UIImage) {
        guard let code = Self.decodeQR(image) else {
            resultText = L("写真から設定コードを読み取れませんでした。")
            return
        }
        importText = code
        resultText = L("QRコードを読み取りました。")
        restore()
    }

    private func saveToPhotos(_ image: UIImage) async {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            resultText = L("写真に保存できませんでした。写真へのアクセスを許可してください。")
            return
        }
        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            }
            resultText = L("写真に保存しました。")
        } catch {
            resultText = L("写真に保存できませんでした。写真へのアクセスを許可してください。")
        }
    }

    /// Standard QR code (error correction Q) centered inside a swirling
    /// ring of blue particles, like Apple's Quick Start pattern. The QR
    /// itself is untouched and keeps a white quiet zone, so it reads
    /// reliably from Photos or a file.
    static func qrPhoto(code: String) -> UIImage? {
        guard let filter = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        filter.setValue(Data(code.utf8), forKey: "inputMessage")
        filter.setValue("Q", forKey: "inputCorrectionLevel")
        guard let output = filter.outputImage else { return nil }
        let context = CIContext()
        guard let qrCG = context.createCGImage(output, from: output.extent) else { return nil }
        let qr = UIImage(cgImage: qrCG)
        let size: CGFloat = 1200
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: size, height: size))
        return renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))
            let center = CGPoint(x: size / 2, y: size / 2)
            // Deterministic swirl of blue particles around the QR code.
            var seed: UInt64 = 0x9E3779B97F4A7C15
            func rand() -> CGFloat {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return CGFloat((seed >> 33) % 10000) / 10000
            }
            let blues = [
                UIColor(red: 0.05, green: 0.35, blue: 0.95, alpha: 1),
                UIColor(red: 0.10, green: 0.55, blue: 1.00, alpha: 1),
                UIColor(red: 0.35, green: 0.75, blue: 1.00, alpha: 1),
                UIColor(red: 0.02, green: 0.20, blue: 0.75, alpha: 1),
            ]
            for i in 0..<4200 {
                let t = CGFloat(i) / 4200
                let arm = CGFloat(i % 3) * (2 * .pi / 3)
                let angle = arm + t * 4.2 * .pi + (rand() - 0.5) * 0.18
                let radius = 360 + t * 205 + (rand() - 0.5) * 30
                let x = center.x + cos(angle) * radius
                let y = center.y + sin(angle) * radius
                // Keep the QR quiet zone completely clear.
                if abs(x - center.x) < 345 && abs(y - center.y) < 345 { continue }
                if x < 8 || y < 8 || x > size - 8 || y > size - 8 { continue }
                let dot = 3 + (1 - t) * 9 * (0.5 + rand())
                blues[i % blues.count].withAlphaComponent(0.35 + 0.65 * rand()).setFill()
                ctx.cgContext.fillEllipse(in: CGRect(x: x - dot / 2, y: y - dot / 2,
                                                     width: dot, height: dot))
            }
            // White quiet zone, then the QR code with crisp modules.
            UIColor.white.setFill()
            ctx.fill(CGRect(x: center.x - 330, y: center.y - 330, width: 660, height: 660))
            ctx.cgContext.interpolationQuality = .none
            qr.draw(in: CGRect(x: center.x - 300, y: center.y - 300, width: 600, height: 600))
        }
    }

    static func decodeQR(_ image: UIImage) -> String? {
        guard let cg = image.cgImage else { return nil }
        let request = VNDetectBarcodesRequest()
        request.symbologies = [.qr]
        let handler = VNImageRequestHandler(cgImage: cg, options: [:])
        if (try? handler.perform([request])) != nil,
           let payload = request.results?.first?.payloadStringValue,
           !payload.isEmpty {
            return payload
        }
        // Fallback: Core Image detector.
        if let detector = CIDetector(ofType: CIDetectorTypeQRCode, context: nil,
                                     options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]) {
            let ci = CIImage(cgImage: cg)
            for feature in detector.features(in: ci) {
                if let qr = feature as? CIQRCodeFeature, let message = qr.messageString {
                    return message
                }
            }
        }
        return nil
    }
}

struct PNGDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.png] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }

}
