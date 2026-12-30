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

struct ToolsView: View {
    @EnvironmentObject var router: Router
    @EnvironmentObject var store: Store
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
        Item(route: .presetCode, section: L("管理"), title: L("設定コード"), symbol: "circle.dotted", color: .teal, detail: L("設定をコードで共有・復元")),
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
        Item(route: .island, section: L("端末"), title: L("Dynamic Islandを常に描画"), symbol: "capsule.fill", color: .cyan, detail: L("何も出ていないときも島を描画")),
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
                                // Unusable here (OS floor / selected
                                // route): same row, same place,
                                // greyed out with the reason.
                                let gate = Capability.toolGate(
                                    item.route, selectedRoute: store.accessRoute)
                                NavigationLink(value: item.route) {
                                    RowLabel(title: item.title,
                                             detail: gate.reason ?? item.detail,
                                             symbol: item.symbol, color: item.color)
                                }
                                .disabled(!gate.enabled)
                                .opacity(gate.enabled ? 1 : 0.45)
                                .accessibilityHint(gate.reason ?? item.detail)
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
                case .island: IslandView()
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
        .onChange(of: store.profiles.count) { _ in refreshExports() }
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
                .disabled(store.busy
                          || !Capability.accessGate(selectedRoute: store.accessRoute).enabled)
                if let reason = Capability.accessGate(selectedRoute: store.accessRoute).reason {
                    Text(reason).font(.footnote).foregroundStyle(.secondary)
                }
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
                                .disabled(store.busy
                                          || !Capability.accessGate(selectedRoute: store.accessRoute).enabled)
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
            AccessRouteSection()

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
        .onChange(of: store.accessRoute) { _ in
            text = store.diagnosticsText()
        }
    }
}


/// Anonymous in-app feedback. Delivery goes through a form relay
/// (Web3Forms) so no email address appears in the app or in the
/// public source: only the relay's public access key is used, and
/// the relay forwards submissions to the developer's mailbox.
/// Create a free key at https://web3forms.com with the destination
/// mailbox, then either set `embeddedRelayAccessKey` below or put
/// {"access_key": "..."} in feedback.json in the releases
/// repository. Until a key exists, the form says so up front and
/// offers copy / GitHub instead of failing after the fact.
struct FeedbackView: View {
    /// Web3Forms relay access key. The key is a public form
    /// identifier, not the destination address: submissions are
    /// forwarded to the developer's mailbox by the relay, and
    /// no email address appears in the app or the public source.
    /// It can also be supplied later through feedback.json in
    /// the releases repository, so enabling delivery does not
    /// need an app update.
    private static let embeddedRelayAccessKey = ""
    private static let relayConfigURL = URL(
        string: "https://raw.githubusercontent.com/uirusu1234sub-dev/Pudd1e-releases/main/feedback.json")!

    @Environment(\.openURL) private var openURL
    @State private var name = ""
    @State private var message = ""
    @State private var sending = false
    @State private var resultText = ""
    @State private var relayKey = ""
    @State private var checkingRelay = true

    private var relayReady: Bool { !relayKey.isEmpty }
    private var trimmedMessage: String {
        message.trimmingCharacters(in: .whitespacesAndNewlines)
    }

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
                if checkingRelay {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(L("送信先を確認しています…"))
                            .foregroundStyle(.secondary)
                    }
                } else if relayReady {
                    Button {
                        Task { await send() }
                    } label: {
                        if sending { ProgressView() }
                        else { Text(L("送信する")) }
                    }
                    .primaryAction()
                    .disabled(sending || trimmedMessage.isEmpty)
                } else {
                    Text(L("送信先の設定がまだ完了していないため、この画面からはまだ送信できません。書いた内容はコピーするか、GitHubから送ることができます。"))
                        .font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Button {
                        UIPasteboard.general.string = trimmedMessage
                        resultText = L("コピーしました。")
                    } label: {
                        Label(L("内容をコピー"), systemImage: "doc.on.doc.fill")
                    }
                    .disabled(trimmedMessage.isEmpty)
                    Button {
                        if let url = githubIssueURL { openURL(url) }
                    } label: {
                        Label(L("GitHubから送る"), systemImage: "arrow.up.forward.square.fill")
                    }
                    .disabled(trimmedMessage.isEmpty)
                }
                if !resultText.isEmpty {
                    Text(resultText).font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(L("フィードバック"))
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadRelayKey() }
    }

    private var githubIssueURL: URL? {
        var components = URLComponents(
            string: "https://github.com/uirusu1234sub-dev/Pudd1e/issues/new")
        components?.queryItems = [
            URLQueryItem(name: "title", value: "Pudd1e feedback"),
            URLQueryItem(name: "body", value: trimmedMessage),
        ]
        return components?.url
    }

    private func loadRelayKey() async {
        if !Self.embeddedRelayAccessKey.isEmpty {
            relayKey = Self.embeddedRelayAccessKey
            checkingRelay = false
            return
        }
        defer { checkingRelay = false }
        var request = URLRequest(url: Self.relayConfigURL)
        request.timeoutInterval = 10
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let key = object["access_key"] as? String,
              !key.trimmingCharacters(in: .whitespaces).isEmpty
        else { return }
        relayKey = key.trimmingCharacters(in: .whitespaces)
    }

    private func send() async {
        guard relayReady else { return }
        sending = true
        defer { sending = false }
        var request = URLRequest(url: URL(string: "https://api.web3forms.com/submit")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        let body: [String: String] = [
            "access_key": relayKey,
            "subject": "Pudd1e feedback",
            "name": name.isEmpty ? "anonymous" : name,
            "message": trimmedMessage,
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

/// Share/restore the whole preset setup as one short code, or as a
/// photo of blue particles: the arrangement of the particles itself
/// carries the settings (no QR code), like Apple's Quick Start
/// pattern. The photo can be saved to Photos or as a file, loaded
/// back from either, or captured with the camera.
struct PresetCodeView: View {
    @EnvironmentObject var store: Store
    @State private var importText = ""
    @State private var resultText = ""
    @State private var photoItem: PhotosPickerItem?
    @State private var importingPhotoFile = false
    @State private var exportingPhotoFile = false
    @State private var showingCamera = false

    private var onIDs: [String] {
        Presets.all.filter { store.isPresetOn($0) }.map(\.id)
    }

    private func codeString(for ids: [String]) -> String {
        let payload = "pudd1e1:" + ids.joined(separator: ",")
        return Data(payload.utf8).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private var currentCode: String { codeString(for: onIDs) }

    private var particleImage: UIImage? {
        let on = Set(Presets.all.enumerated()
            .filter { store.isPresetOn($0.element) }.map { $0.offset })
        return ParticleCode.render(onIndices: on,
                                   count: Presets.all.count,
                                   listHash: ParticleCode.listHash(Presets.all.map(\.id)))
    }

    var body: some View {
        List {
            Section {
                if let image = particleImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: DS.imageRadius, style: .continuous))
                        .accessibilityLabel(L("青い配置の写真"))
                    Button {
                        Task { await saveToPhotos(image) }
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
                Text(L("青い粒子の配置そのものに設定が入っています。写真やファイルに保存して、あとから読み込めます。カメラで撮影して読み込むこともできます。"))
            }
            Section {
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button { showingCamera = true } label: {
                        Label(L("カメラで撮影して読み込む"), systemImage: "camera.fill")
                    }
                }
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
                Button(L("コードから復元を予約")) { restoreFromText() }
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
        .onChange(of: photoItem) { item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    loadFromPhoto(image)
                } else {
                    resultText = L("青い配置を読み取れませんでした。")
                }
            }
        }
        .sheet(isPresented: $showingCamera) {
            CameraPicker(isPresented: $showingCamera) { image in
                loadFromPhoto(image)
            }
            .ignoresSafeArea()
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
                    resultText = L("青い配置を読み取れませんでした。")
                }
            }
        }
        .fileExporter(isPresented: $exportingPhotoFile,
                      document: particleImage
                          .flatMap { $0.pngData() }
                          .map { PNGDocument(data: $0) },
                      contentType: .png,
                      defaultFilename: "Pudd1e-Setup-Code") { result in
            if case .success = result {
                resultText = L("ファイルに保存しました。")
            }
        }
    }

    @discardableResult
    private func restore(ids: Set<String>) -> Int {
        var stagedCount = 0
        for preset in Presets.all {
            let want = ids.contains(preset.id)
            if want != store.isPresetOn(preset) {
                store.togglePreset(preset)
                stagedCount += 1
            }
        }
        return stagedCount
    }

    private func restoreFromText() {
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
        let ids = Set(payload.split(separator: ",").map(String.init))
        let stagedCount = restore(ids: ids)
        resultText = L("\(stagedCount) 件のプリセット変更を予約しました。")
    }

    // MARK: - Blue particle photo

    private func loadFromPhoto(_ image: UIImage) {
        guard let decoded = ParticleCode.decode(image),
              decoded.count == Presets.all.count,
              decoded.listHash == ParticleCode.listHash(Presets.all.map(\.id)) else {
            resultText = L("青い配置を読み取れませんでした。")
            return
        }
        let ids = decoded.indices
            .filter { $0 >= 0 && $0 < Presets.all.count }
            .map { Presets.all[$0].id }
        importText = codeString(for: ids)
        let stagedCount = restore(ids: Set(ids))
        resultText = L("青い配置を読み取りました。") + " "
            + L("\(stagedCount) 件のプリセット変更を予約しました。")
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
}

/// The blue particle code.
///
/// The settings live in the arrangement of the blue particles
/// themselves, in the spirit of Apple's Quick Start pattern: there
/// is no QR code. Particles sit on spiral rings; a large saturated
/// particle means 1 and no particle means 0. The innermost and
/// outermost rings are a known sync pattern used to find the disc
/// (centre, size, rotation, squash and perspective) in a photo, so
/// the pattern can also be captured with the camera. The payload
/// (magic, version, preset count, a hash of the preset list, the
/// on/off bitmask and a CRC) is repeated three times, interleaved
/// across the rings, and decoded by soft majority vote; the CRC
/// must match before anything is restored.
enum ParticleCode {
    static let dataRadii: [Double] = [0.36, 0.44, 0.52, 0.60, 0.68, 0.76, 0.84]
    static var dataSectors: [Int] {
        dataRadii.map { Int((2 * Double.pi * $0 / 0.08).rounded()) }
    }
    /// (radius, sectors, seed) of the known sync rings.
    static let syncRings: [(Double, Int, UInt64)] = [(0.28, 22, 11), (0.94, 74, 29)]
    static var capacity: Int { dataSectors.reduce(0, +) }

    static func hashBit(seed: UInt64, _ index: Int) -> Bool {
        var x = seed &* 0x9E3779B97F4A7C15 &+ UInt64(index + 1) &* 0xBF58476D1CE4E5B9
        x ^= x >> 30
        x = x &* 0xBF58476D1CE4E5B9
        x ^= x >> 27
        x = x &* 0x94D049BB133111EB
        x ^= x >> 31
        return x & 1 == 1
    }

    static func listHash(_ ids: [String]) -> UInt8 {
        var h: UInt32 = 2166136261
        for id in ids {
            for byte in id.utf8 {
                h ^= UInt32(byte)
                h = h &* 16777619
            }
            h ^= 0x2c
            h = h &* 16777619
        }
        return UInt8(truncatingIfNeeded: (h >> 16) ^ h)
    }

    private static func twist(_ radius: Double) -> Double {
        (radius - 0.28) * 2.2
    }

    private static func cellPosition(radius: Double, sectors: Int,
                                     index: Int) -> (Double, Double) {
        let angle = 2 * Double.pi * (Double(index) + 0.5) / Double(sectors)
            + twist(radius)
        return (radius * cos(angle), radius * sin(angle))
    }

    private static func crc16(_ bytes: [UInt8]) -> UInt16 {
        var crc: UInt16 = 0xFFFF
        for byte in bytes {
            crc ^= UInt16(byte) << 8
            for _ in 0..<8 {
                crc = crc & 0x8000 != 0 ? (crc << 1) ^ 0x1021 : crc << 1
            }
        }
        return crc
    }

    private static func frameBits(onIndices: Set<Int>, count: Int,
                                  listHash: UInt8) -> [Bool] {
        var mask = [UInt8](repeating: 0, count: (count + 7) / 8)
        for index in onIndices where index >= 0 && index < count {
            mask[index / 8] |= UInt8(1 << (index % 8))
        }
        var body: [UInt8] = [0x50, 0x44, 1, UInt8(truncatingIfNeeded: count),
                             listHash]
        body.append(contentsOf: mask)
        let crc = crc16(body)
        let frame = body + [UInt8(crc >> 8), UInt8(crc & 0xFF)]
        var bits: [Bool] = []
        for byte in frame {
            for shift in stride(from: 7, through: 0, by: -1) {
                bits.append(byte >> UInt8(shift) & 1 == 1)
            }
        }
        return bits
    }

    private static func cellBits(onIndices: Set<Int>, count: Int,
                                 listHash: UInt8) -> [Bool] {
        let frame = frameBits(onIndices: onIndices, count: count,
                              listHash: listHash)
        let repetitions = max(1, capacity / frame.count)
        var cells = [Bool](repeating: false, count: capacity)
        let order = (0..<capacity).sorted { ($0 * 137) % capacity < ($1 * 137) % capacity }
        for (position, index) in order.enumerated() {
            if position < repetitions * frame.count {
                cells[index] = frame[position % frame.count]
            } else {
                cells[index] = hashBit(seed: 77, position)
            }
        }
        return cells
    }

    // MARK: Rendering

    static func render(onIndices: Set<Int>, count: Int,
                       listHash: UInt8) -> UIImage? {
        let size: CGFloat = 1600
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(
            size: CGSize(width: size, height: size), format: format)
        let blues = [
            UIColor(red: 0.02, green: 0.31, blue: 0.94, alpha: 1),
            UIColor(red: 0.04, green: 0.47, blue: 1.00, alpha: 1),
            UIColor(red: 0.16, green: 0.63, blue: 1.00, alpha: 1),
            UIColor(red: 0.02, green: 0.22, blue: 0.78, alpha: 1),
            UIColor(red: 0.08, green: 0.39, blue: 0.92, alpha: 1),
        ]
        return renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))
            let center = size / 2
            let radius = size * 0.44
            var seed: UInt64 = 0x123456789ABCDEF
            func rand() -> Double {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return Double((seed >> 33) % 100000) / 100000
            }
            func dot(x: Double, y: Double, r: Double,
                     color: UIColor, alpha: Double) {
                color.withAlphaComponent(alpha).setFill()
                ctx.cgContext.fillEllipse(in: CGRect(
                    x: center + CGFloat(x * Double(radius) - r * Double(radius)),
                    y: center + CGFloat(y * Double(radius) - r * Double(radius)),
                    width: CGFloat(2 * r * Double(radius)),
                    height: CGFloat(2 * r * Double(radius))))
            }
            // Pale decorative particles between the data cells, in the
            // middle and around the outside, so the whole disc reads
            // as one swirling cloud. They never sit on a data centre.
            for (ring, ringRadius) in dataRadii.enumerated() {
                let sectors = dataSectors[ring]
                for sector in 0..<sectors {
                    let angle = 2 * Double.pi * Double(sector) / Double(sectors)
                        + twist(ringRadius) + 0.03
                    let rr = ringRadius - 0.04
                    dot(x: rr * cos(angle), y: rr * sin(angle),
                        r: 0.009 * (0.7 + rand() * 0.7),
                        color: blues[Int(rand() * Double(blues.count)) % blues.count],
                        alpha: 0.43)
                    let outerAngle = angle + Double.pi / Double(sectors)
                    let outerRR = ringRadius + 0.04
                    dot(x: outerRR * cos(outerAngle),
                        y: outerRR * sin(outerAngle),
                        r: 0.008 * (0.7 + rand() * 0.7),
                        color: blues[Int(rand() * Double(blues.count)) % blues.count],
                        alpha: 0.38)
                }
            }
            for _ in 0..<260 {
                let angle = rand() * 2 * Double.pi
                let rr = 0.22 * sqrt(rand())
                dot(x: rr * cos(angle), y: rr * sin(angle),
                    r: 0.005 + rand() * 0.008,
                    color: blues[Int(rand() * Double(blues.count)) % blues.count],
                    alpha: 0.25 + rand() * 0.35)
            }
            for _ in 0..<220 {
                let angle = rand() * 2 * Double.pi
                let rr = 0.985 + rand() * 0.045
                dot(x: rr * cos(angle), y: rr * sin(angle),
                    r: 0.005 + rand() * 0.008,
                    color: blues[Int(rand() * Double(blues.count)) % blues.count],
                    alpha: 0.27 + rand() * 0.35)
            }
            // Data particles: present means 1, absent means 0.
            let cells = cellBits(onIndices: onIndices, count: count,
                                 listHash: listHash)
            var index = 0
            for (ring, ringRadius) in dataRadii.enumerated() {
                let sectors = dataSectors[ring]
                for sector in 0..<sectors {
                    if cells[index] {
                        let (x, y) = cellPosition(radius: ringRadius,
                                                  sectors: sectors,
                                                  index: sector)
                        let r = 0.026 * (0.92 + 0.16 * Double((index * 37) % 10) / 10)
                        dot(x: x, y: y, r: r,
                            color: blues[index % blues.count], alpha: 1)
                    }
                    index += 1
                }
            }
            // Sync rings.
            for (ringRadius, sectors, syncSeed) in syncRings {
                for sector in 0..<sectors where hashBit(seed: syncSeed, sector) {
                    let (x, y) = cellPosition(radius: ringRadius,
                                              sectors: sectors, index: sector)
                    dot(x: x, y: y, r: 0.027,
                        color: UIColor(red: 0.02, green: 0.24, blue: 0.84, alpha: 1),
                        alpha: 1)
                }
            }
        }
    }

    // MARK: Decoding

    struct Decoded {
        var indices: [Int]
        var count: Int
        var listHash: UInt8
    }

    private struct Geometry {
        var cx: Double
        var cy: Double
        var radius: Double
        var theta: Double
        var squash: Double
        var phi: Double
        var mirror: Bool
        var gx: Double = 0
        var gy: Double = 0
    }

    private struct Sampler {
        var width: Int
        var height: Int
        var bytes: [UInt8]

        func raw(_ x: Double, _ y: Double) -> Double {
            let ix = Int(x), iy = Int(y)
            guard ix >= 0, iy >= 0, ix < width, iy < height else { return 0 }
            let offset = (iy * width + ix) * 4
            let r = Double(bytes[offset])
            let g = Double(bytes[offset + 1])
            let b = Double(bytes[offset + 2])
            return max(0, (b - max(r, g)) / 255)
        }

        func sample(_ x: Double, _ y: Double, _ d: Double) -> Double {
            (raw(x, y) + raw(x - d, y) + raw(x + d, y)
                + raw(x, y - d) + raw(x, y + d)) / 5
        }
    }

    private static var syncCells: [((Double, Double), Bool)] {
        var cells: [((Double, Double), Bool)] = []
        for (ringRadius, sectors, seed) in syncRings {
            for sector in 0..<sectors {
                cells.append((cellPosition(radius: ringRadius,
                                           sectors: sectors, index: sector),
                              hashBit(seed: seed, sector)))
            }
        }
        return cells
    }

    private static var dataCells: [(Double, Double)] {
        var cells: [(Double, Double)] = []
        for (ring, ringRadius) in dataRadii.enumerated() {
            let sectors = dataSectors[ring]
            for sector in 0..<sectors {
                cells.append(cellPosition(radius: ringRadius,
                                          sectors: sectors, index: sector))
            }
        }
        return cells
    }

    private static func transform(_ point: (Double, Double),
                                  _ geometry: Geometry) -> (Double, Double) {
        var (x, y) = point
        if geometry.mirror { x = -x }
        let ct = cos(geometry.theta), st = sin(geometry.theta)
        (x, y) = (x * ct - y * st, x * st + y * ct)
        let cp = cos(geometry.phi), sp = sin(geometry.phi)
        let u = x * cp + y * sp
        let v = (-x * sp + y * cp) * geometry.squash
        (x, y) = (u * cp - v * sp, u * sp + v * cp)
        let denominator = 1 + geometry.gx * x + geometry.gy * y
        return (geometry.cx + x * geometry.radius / denominator,
                geometry.cy + y * geometry.radius / denominator)
    }

    private static func syncScore(_ sampler: Sampler,
                                  _ geometry: Geometry,
                                  _ cells: [((Double, Double), Bool)]) -> Double {
        let d = max(1.5, geometry.radius * 0.012)
        var total = 0.0
        for (point, bit) in cells {
            let (x, y) = transform(point, geometry)
            let value = sampler.sample(x, y, d)
            total += bit ? value : -value
        }
        return total / Double(cells.count)
    }

    private static func refine(_ sampler: Sampler, _ start: Geometry,
                               _ cells: [((Double, Double), Bool)])
        -> (Geometry, Double) {
        var geometry = start
        var steps = [0.03, 0.03, 0.03, 0.03, 0.04, 0.15, 0.06, 0.06]
        var best = syncScore(sampler, geometry, cells)
        for _ in 0..<80 {
            var improved = false
            for parameter in 0..<8 {
                for sign in [1.0, -1.0] {
                    var candidate = geometry
                    switch parameter {
                    case 0: candidate.cx += sign * steps[parameter] * geometry.radius
                    case 1: candidate.cy += sign * steps[parameter] * geometry.radius
                    case 2: candidate.radius *= 1 + sign * steps[parameter]
                    case 3: candidate.theta += sign * steps[parameter]
                    case 4:
                        candidate.squash = min(1, max(0.55,
                            candidate.squash + sign * steps[parameter]))
                    case 5: candidate.phi += sign * steps[parameter]
                    case 6:
                        candidate.gx = min(0.45, max(-0.45,
                            candidate.gx + sign * steps[parameter]))
                    default:
                        candidate.gy = min(0.45, max(-0.45,
                            candidate.gy + sign * steps[parameter]))
                    }
                    let score = syncScore(sampler, candidate, cells)
                    if score > best + 1e-6 {
                        geometry = candidate
                        best = score
                        improved = true
                    }
                }
            }
            if !improved {
                steps = steps.map { $0 * 0.55 }
                if steps[3] < 0.0008 { break }
            }
        }
        return (geometry, best)
    }

    private static func tryDecode(_ sampler: Sampler,
                                  _ geometry: Geometry) -> Decoded? {
        let d = max(1.5, geometry.radius * 0.012)
        var ones: [Double] = []
        var zeros: [Double] = []
        for (point, bit) in syncCells {
            let (x, y) = transform(point, geometry)
            let value = sampler.sample(x, y, d)
            if bit { ones.append(value) } else { zeros.append(value) }
        }
        guard !ones.isEmpty, !zeros.isEmpty else { return nil }
        let mean1 = ones.reduce(0, +) / Double(ones.count)
        let mean0 = zeros.reduce(0, +) / Double(zeros.count)
        guard mean1 - mean0 >= 0.08 else { return nil }
        let threshold = (mean1 + mean0) / 2
        let scores = dataCells.map { point -> Double in
            let (x, y) = transform(point, geometry)
            return sampler.sample(x, y, d)
        }
        let order = (0..<capacity).sorted {
            ($0 * 137) % capacity < ($1 * 137) % capacity
        }
        for count in 1...96 {
            let frameBytes = 5 + (count + 7) / 8 + 2
            let frameBitCount = frameBytes * 8
            let repetitions = capacity / frameBitCount
            guard repetitions >= 1 else { continue }
            var votes = [Double](repeating: 0, count: frameBitCount)
            for position in 0..<(repetitions * frameBitCount) {
                votes[position % frameBitCount]
                    += (scores[order[position]] - threshold) / (mean1 - mean0)
            }
            var bytes = [UInt8](repeating: 0, count: frameBytes)
            for i in 0..<frameBitCount where votes[i] > 0 {
                bytes[i / 8] |= UInt8(1 << (7 - i % 8))
            }
            guard bytes[0] == 0x50, bytes[1] == 0x44, bytes[2] == 1,
                  Int(bytes[3]) == count else { continue }
            let crc = crc16(Array(bytes.dropLast(2)))
            guard crc == UInt16(bytes[frameBytes - 2]) << 8
                    | UInt16(bytes[frameBytes - 1]) else { continue }
            let indices = (0..<count).filter {
                bytes[5 + $0 / 8] >> UInt8($0 % 8) & 1 == 1
            }
            return Decoded(indices: indices, count: count,
                           listHash: bytes[4])
        }
        return nil
    }

    /// Centre, size, squash and tilt estimated from the spread of
    /// the strongly blue pixels, so a camera photo taken at an
    /// angle still starts close enough for the sync search.
    private static func momentsInitial(_ sampler: Sampler)
        -> (Double, Double, Double, Double, Double)? {
        var points: [(Double, Double)] = []
        var y = 0
        while y < sampler.height {
            var x = 0
            while x < sampler.width {
                if sampler.raw(Double(x), Double(y)) > 0.15 {
                    points.append((Double(x), Double(y)))
                }
                x += 3
            }
            y += 3
        }
        guard points.count >= 200 else { return nil }
        let cx = points.reduce(0) { $0 + $1.0 } / Double(points.count)
        let cy = points.reduce(0) { $0 + $1.1 } / Double(points.count)
        var sxx = 0.0, syy = 0.0, sxy = 0.0
        for point in points {
            let dx = point.0 - cx, dy = point.1 - cy
            sxx += dx * dx
            syy += dy * dy
            sxy += dx * dy
        }
        let n = Double(points.count)
        sxx /= n; syy /= n; sxy /= n
        let trace = sxx + syy
        let disc = sqrt(max(0, (sxx - syy) * (sxx - syy) / 4 + sxy * sxy))
        let lambdaMax = trace / 2 + disc
        let lambdaMin = max(1, trace / 2 - disc)
        let phi = 0.5 * atan2(2 * sxy, sxx - syy)
        return (cx, cy, 2 * sqrt(lambdaMax) * 1.02,
                sqrt(lambdaMin / lambdaMax), phi)
    }

    private static func makeSampler(_ image: UIImage) -> Sampler? {
        // Redraw upright (camera photos carry an orientation) and
        // downscale so the search stays fast.
        let longest = max(image.size.width, image.size.height)
        guard longest > 0 else { return nil }
        let scale = min(1, 1200 / longest)
        let size = CGSize(width: max(1, image.size.width * scale),
                          height: max(1, image.size.height * scale))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let upright = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        guard let cgImage = upright.cgImage else { return nil }
        let width = cgImage.width, height = cgImage.height
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        guard let context = CGContext(
            data: &bytes, width: width, height: height,
            bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        context.draw(cgImage, in: CGRect(x: 0, y: 0,
                                         width: width, height: height))
        return Sampler(width: width, height: height, bytes: bytes)
    }

    static func decode(_ image: UIImage) -> Decoded? {
        guard let sampler = makeSampler(image) else { return nil }
        let cells = syncCells
        var initials: [(Double, Double, Double, Double, Double)] = []
        if let moments = momentsInitial(sampler) {
            initials.append(moments)
        }
        initials.append((Double(sampler.width) / 2,
                         Double(sampler.height) / 2,
                         Double(min(sampler.width, sampler.height)) * 0.44,
                         1, 0))
        for mirror in [false, true] {
            for (cx, cy, radius, squash, phi) in initials {
                let variants = [(squash, phi), (1.0, 0.0),
                                (squash, phi + Double.pi / 2)]
                var seen = Set<String>()
                for (variantSquash, variantPhi) in variants {
                    let key = "\(Int(variantSquash * 100))-\(Int(variantPhi * 100))"
                    guard seen.insert(key).inserted else { continue }
                    var scored: [(Double, Int)] = []
                    for degree in stride(from: 0, to: 360, by: 2) {
                        let geometry = Geometry(
                            cx: cx, cy: cy, radius: radius,
                            theta: Double(degree) * Double.pi / 180,
                            squash: variantSquash, phi: variantPhi,
                            mirror: mirror)
                        scored.append((syncScore(sampler, geometry, cells),
                                       degree))
                    }
                    scored.sort { $0.0 > $1.0 }
                    var peaks: [Int] = []
                    for (_, degree) in scored {
                        if peaks.allSatisfy({
                            min(abs(degree - $0), 360 - abs(degree - $0)) > 12
                        }) {
                            peaks.append(degree)
                        }
                        if peaks.count >= 3 { break }
                    }
                    for degree in peaks {
                        let start = Geometry(
                            cx: cx, cy: cy, radius: radius,
                            theta: Double(degree) * Double.pi / 180,
                            squash: variantSquash, phi: variantPhi,
                            mirror: mirror)
                        let (geometry, _) = refine(sampler, start, cells)
                        if let decoded = tryDecode(sampler, geometry) {
                            return decoded
                        }
                    }
                }
            }
        }
        return nil
    }
}

/// Camera capture with a circular guide, for reading a blue
/// particle pattern shown on another screen or printed out.
struct CameraPicker: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    var onCapture: (UIImage) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.allowsEditing = false
        picker.delegate = context.coordinator
        let overlay = CameraOverlayView(frame: UIScreen.main.bounds)
        overlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        overlay.isUserInteractionEnabled = false
        picker.cameraOverlayView = overlay
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController,
                                context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate,
                             UINavigationControllerDelegate {
        var parent: CameraPicker
        init(parent: CameraPicker) { self.parent = parent }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            let image = info[.originalImage] as? UIImage
            parent.isPresented = false
            if let image { parent.onCapture(image) }
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.isPresented = false
        }
    }
}

final class CameraOverlayView: UIView {
    private let circle = CAShapeLayer()
    private let label = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        circle.fillColor = UIColor.clear.cgColor
        circle.strokeColor = UIColor.white.cgColor
        circle.lineWidth = 3
        circle.shadowColor = UIColor.black.cgColor
        circle.shadowOpacity = 0.5
        circle.shadowRadius = 4
        circle.shadowOffset = .zero
        layer.addSublayer(circle)
        label.text = L("青い円全体が入るように撮影してください")
        label.textColor = .white
        label.font = .preferredFont(forTextStyle: .headline)
        label.textAlignment = .center
        label.numberOfLines = 2
        label.shadowColor = .black
        label.shadowOffset = CGSize(width: 0, height: 1)
        addSubview(label)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let side = min(bounds.width, bounds.height) * 0.84
        circle.frame = CGRect(x: (bounds.width - side) / 2,
                              y: (bounds.height - side) / 2,
                              width: side, height: side)
        circle.path = UIBezierPath(ovalIn: circle.bounds).cgPath
        label.frame = CGRect(x: 24, y: max(48, circle.frame.minY - 76),
                             width: bounds.width - 48, height: 64)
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
