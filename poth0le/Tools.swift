// SPDX-License-Identifier: GPL-3.0-only
// poth0le — tools hub: profiles, history, backups, device, battery,
// daemons catalog, diagnostics. Settings-style grouped lists on the
// system background; Liquid Glass comes from the system bars and the
// in-list buttons use bordered styles.
import SwiftUI
import UIKit
import UniformTypeIdentifiers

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
        Item(route: .files, section: "閲覧", title: "ファイルブラウザ", symbol: "folder.fill", color: .blue, detail: "読み取り専用"),
        Item(route: .apps, section: "閲覧", title: "アプリとキャッシュ", symbol: "app.badge.fill", color: .indigo, detail: "キャッシュ整理"),
        Item(route: .profiles, section: "管理", title: "プロファイル", symbol: "person.crop.rectangle.stack.fill", color: .purple, detail: "保存と共有"),
        Item(route: .backups, section: "管理", title: "バックアップ", symbol: "clock.arrow.circlepath", color: .green, detail: "作成、復元、書き出し"),
        Item(route: .history, section: "管理", title: "変更履歴", symbol: "list.bullet.clipboard.fill", color: .orange, detail: "適用と復元の記録"),
        Item(route: .diff, section: "管理", title: "変更の差分", symbol: "arrow.left.arrow.right", color: .teal, detail: "適用前の確認"),
        Item(route: .device, section: "端末", title: "デバイス情報", symbol: "iphone", color: .gray, detail: "機種、OS、容量"),
        Item(route: .battery, section: "端末", title: "バッテリーと温度", symbol: "battery.75percent", color: .green, detail: "残量と温度"),
        Item(route: .fps, section: "端末", title: "画面更新の測定", symbol: "gauge.with.dots.needle.67percent", color: .blue, detail: "描画フレームレートの実測"),
        Item(route: .health, section: "端末", title: "状態の確認", symbol: "heart.text.square.fill", color: .pink, detail: "読み取り専用"),
        Item(route: .wallpaper, section: "作成", title: "壁紙とPosterBoard", symbol: "photo.on.rectangle.angled", color: .cyan, detail: "内容の確認と壁紙の作成"),
        Item(route: .icon, section: "作成", title: "アイコン作成", symbol: "app.gift.fill", color: .orange, detail: "画像を書き出し"),
        Item(route: .ai, section: "その他", title: "AIに相談", symbol: "sparkles", color: .purple, detail: "ご希望を入力してください"),
        Item(route: .daemons, section: "その他", title: "デーモン一覧", symbol: "gearshape.2.fill", color: .gray, detail: "解説を表示"),
        Item(route: .diagnostics, section: "その他", title: "診断と設定", symbol: "stethoscope", color: .red, detail: "経路・接続診断"),
        Item(route: .appearance, section: "その他", title: "外観", symbol: "paintbrush.fill", color: .purple, detail: "アクセントカラー"),
        Item(route: .log, section: "その他", title: "ログ", symbol: "terminal.fill", color: .gray, detail: "アクセス層の記録"),
        Item(route: .ipa, section: "導入", title: "IPA導入", symbol: "shippingbox.fill", color: .blue, detail: "保管、確認、引き渡し"),
        Item(route: .sources, section: "導入", title: "ソース", symbol: "list.bullet.rectangle.fill", color: .indigo, detail: "AltStore / SideStore"),
        Item(route: .appid, section: "導入", title: "App IDと署名", symbol: "person.text.rectangle.fill", color: .purple, detail: "記録、期限、ペアリング"),
        Item(route: .daemonPlan, section: "管理", title: "デーモン無効化の準備", symbol: "gearshape.2.fill", color: .gray, detail: "選択を書き出し"),
        Item(route: .poster, section: "作成", title: "PosterBoardパック", symbol: "photo.stack.fill", color: .pink, detail: "保管、確認、引き渡し"),
        Item(route: .refresh, section: "端末", title: "リフレッシュレート", symbol: "gauge.with.dots.needle.33percent", color: .teal, detail: "画面の上限と描画制限"),
        Item(route: .spoof, section: "管理", title: "機種偽装", symbol: "iphone.gen3", color: .orange, detail: "ProductType、機種名"),
    ]
    private let sections = ["閲覧", "管理", "導入", "端末", "作成", "その他"]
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
                        Text("リスプリング")
                    } footer: {
                        Text("SpringBoardを再起動します。適用や復元のあとに実行してください。反映されない場合は端末を再起動してください。")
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
            .navigationTitle("ツール")
            .searchable(text: $query, prompt: "ツールを検索")
            .navigationDestination(for: ToolRoute.self) { route in
                switch route {
                case .files: FileBrowserView()
                case .apps: AppsView()
                case .profiles: ProfilesView()
                case .backups: BackupsView()
                case .history: HistoryView()
                case .diff: DiffView()
                case .device: DeviceInfoView()
                case .battery: BatteryView()
                case .fps: FPSView()
                case .health: HealthCheckView()
                case .wallpaper: WallpaperView()
                case .icon: IconMakerView()
                case .daemons: DaemonsView()
                case .diagnostics: DiagnosticsView()
                case .appearance: AppearanceView()
                case .log: LogView()
                case .ai: AIGuideView()
                case .ipa: IPAInstallView()
                case .sources: SourcesView()
                case .appid: AppIDView()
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
                    TextField("プロファイル名", text: $newName)
                        .submitLabel(.done)
                    Button("保存") {
                        store.saveProfile(name: newName.isEmpty ? "無題のプロファイル" : newName)
                        newName = ""
                    }
                    .primaryAction()
                    .disabled(store.staged.isEmpty)
                }
                Button { importing = true } label: {
                    Label("JSONを読み込む", systemImage: "square.and.arrow.down")
                }
            } footer: {
                Text(store.staged.isEmpty ? "先に変更を予約すると保存できます。" : "共有JSONに識別子は含まれません。")
            }

            Section {
                if store.profiles.isEmpty {
                    ContentUnavailableView("プロファイルはありません",
                                           systemImage: "person.crop.rectangle.stack",
                                           description: Text("変更を予約してから保存すると、組み合わせを再利用できます。"))
                        .listRowBackground(Color.clear)
                }
                ForEach(store.profiles) { profile in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(profile.name)
                        Text("\(profile.values.count) 件のキー · \(profile.date.formatted(date: .abbreviated, time: .shortened))")
                            .font(.footnote).foregroundStyle(.secondary)
                        HStack(spacing: DS.rowSpacing) {
                            Button("予約する") { store.applyProfile(profile) }
                                .primaryAction()
                            if let url = exportURLs[profile.id] {
                                ShareLink(item: url) {
                                    Label("共有", systemImage: "square.and.arrow.up")
                                }
                                .secondaryAction()
                            }
                            Spacer()
                            Button(role: .destructive) { deleting = profile } label: {
                                Image(systemName: "trash")
                            }
                            .secondaryAction()
                            .accessibilityLabel("プロファイルを削除")
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("プロファイル")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { refreshExports() }
        .onChange(of: store.profiles.count) { _, _ in refreshExports() }
        .confirmationDialog("プロファイルを削除しますか？",
                            isPresented: Binding(get: { deleting != nil },
                                                 set: { if !$0 { deleting = nil } }),
                            titleVisibility: .visible) {
            Button("削除", role: .destructive) {
                if let deleting { store.deleteProfile(deleting) }
                deleting = nil
            }
            Button("キャンセル", role: .cancel) { deleting = nil }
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
                .appendingPathComponent(profile.name + ".poth0le.json")
            try? data.write(to: url)
            urls[profile.id] = url
        }
        exportURLs = urls
    }
}

// MARK: - Backups / History

struct BackupsView: View {
    @EnvironmentObject var store: Store
    @State private var restoring: BackupInfo?
    @State private var deleting: BackupInfo?
    var body: some View {
        List {
            Section {
                Button { store.createManualBackup() } label: {
                    Label("今すぐバックアップを作成", systemImage: "clock.arrow.circlepath")
                }
                .disabled(store.busy)
                Button { store.refreshBackups() } label: {
                    Label("一覧を更新", systemImage: "arrow.clockwise")
                }
            } footer: {
                Text("変更を適用する際にも、適用前の状態が自動で保存されます。バックアップには端末の識別子が含まれるため、外部に共有しないでください。書き出す場合は、ご自身の保管用として「ファイル」などに保存してください。")
            }
            Section {
                if store.backups.isEmpty {
                    ContentUnavailableView("バックアップはありません",
                                           systemImage: "clock.arrow.circlepath",
                                           description: Text("「今すぐバックアップを作成」をタップすると、現在のMobileGestaltが保存されます。変更を適用する際にも、適用前の状態が自動で保存されます。"))
                        .listRowBackground(Color.clear)
                }
                ForEach(store.backups) { backup in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(backup.date.formatted(date: .abbreviated, time: .shortened))
                        Text(ByteCountFormatter.string(fromByteCount: backup.size, countStyle: .file))
                            .font(.footnote).foregroundStyle(.secondary)
                        HStack(spacing: DS.rowSpacing) {
                            Button("この状態に復元") { restoring = backup }
                                .primaryAction()
                                .disabled(store.busy)
                            ShareLink(item: store.backupURL(named: backup.name)) {
                                Label("書き出す", systemImage: "square.and.arrow.up")
                            }
                            .secondaryAction()
                            Spacer()
                            Button(role: .destructive) { deleting = backup } label: {
                                Image(systemName: "trash")
                            }
                            .secondaryAction()
                            .accessibilityLabel("バックアップを削除")
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("バックアップ")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { store.refreshBackups() }
        .confirmationDialog("このバックアップから復元しますか？",
                            isPresented: Binding(get: { restoring != nil },
                                                 set: { if !$0 { restoring = nil } }),
                            titleVisibility: .visible) {
            Button("復元", role: .destructive) {
                if let restoring { store.restoreBackup(named: restoring.name) }
                restoring = nil
            }
            Button("キャンセル", role: .cancel) { restoring = nil }
        } message: {
            Text("現在の状態は上書きされます。復元後はリスプリングしてください。反映されない場合は端末を再起動してください。")
        }
        .confirmationDialog("バックアップを削除しますか？",
                            isPresented: Binding(get: { deleting != nil },
                                                 set: { if !$0 { deleting = nil } }),
                            titleVisibility: .visible) {
            Button("削除", role: .destructive) {
                if let deleting { store.deleteBackup(named: deleting.name) }
                deleting = nil
            }
            Button("キャンセル", role: .cancel) { deleting = nil }
        }
    }
}

struct HistoryView: View {
    @EnvironmentObject var store: Store
    @State private var confirmingClear = false
    var body: some View {
        List {
            if store.history.isEmpty {
                ContentUnavailableView("履歴はありません", systemImage: "list.bullet.clipboard",
                                       description: Text("適用や復元の記録がここに残ります。"))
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
        .navigationTitle("変更履歴")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("履歴を消す", role: .destructive) { confirmingClear = true }
                    .disabled(store.history.isEmpty)
            }
        }
        .confirmationDialog("履歴を消しますか？",
                            isPresented: $confirmingClear, titleVisibility: .visible) {
            Button("削除", role: .destructive) { store.clearHistory() }
            Button("キャンセル", role: .cancel) {}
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
                Text("識別子に注意してください。")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("デバイス情報")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var rows: [(String, String)] {
        var r: [(String, String)] = []
        r.append(("モデル識別子", Self.machineIdentifier))
        r.append(("機種名（Gestalt）", Store.describe(store.extra["Z/dqyWS6OZTRy10UcmUAhw"])))
        r.append(("ProductType", Store.describe(store.extra["h9jDsbgj7xIVeIQ8S3/X3Q"])))
        r.append(("規制モデル", Store.describe(store.extra["97JDvERpVwO+GHtthIh7hA"])))
        r.append(("ボードID", Store.describe(store.extra["oYicEKzVTz4/CxxE05pEgQ"])))
        r.append(("CPU", Store.describe(store.extra["5pYKlGnYYBzGvAlIU8RjEQ"])))
        r.append(("地域コード", Store.describe(store.extra["h63QSdBCiT/z0WU6rdQv6Q"])))
        let v = ProcessInfo.processInfo.operatingSystemVersion
        r.append(("iOS", "\(v.majorVersion).\(v.minorVersion).\(v.patchVersion)"))
        r.append(("ビルド", Self.sysctlString("kern.osversion") ?? "不明"))
        r.append(("CPUコア数", "\(ProcessInfo.processInfo.activeProcessorCount)"))
        r.append(("物理メモリ", ByteCountFormatter.string(fromByteCount: Int64(ProcessInfo.processInfo.physicalMemory), countStyle: .memory)))
        r.append(("稼働時間", Self.duration(ProcessInfo.processInfo.systemUptime)))
        let screen = UIScreen.main
        r.append(("画面", "\(Int(screen.bounds.width))×\(Int(screen.bounds.height)) pt @\(Int(screen.scale))x · 最大\(screen.maximumFramesPerSecond)Hz"))
        if let values = try? URL(fileURLWithPath: NSHomeDirectory()).resourceValues(
            forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey]) {
            if let total = values.volumeTotalCapacity {
                r.append(("ストレージ容量", ByteCountFormatter.string(fromByteCount: Int64(total), countStyle: .file)))
            }
            if let free = values.volumeAvailableCapacityForImportantUsage {
                r.append(("空き容量", ByteCountFormatter.string(fromByteCount: free, countStyle: .file)))
            }
        }
        r.append(("CacheExtraキー数", "\(store.extra.count)"))
        r.append(("アクセス経路", GXCustomizationAccess.accessRouteName(forValue: store.accessRoute)))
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
        return "\(h)時間\(m)分"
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
                        .accessibilityLabel(level >= 0 ? "電池残量 \(Int(level * 100))パーセント、\(stateText)" : stateText)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .listRowBackground(Color.clear)
            }

            Section {
                LabeledContent("発熱状態", value: thermalText)
                LabeledContent("省電力モード", value: lowPower ? "オン" : "オフ")
                LabeledContent("画面の最大Hz", value: "\(UIScreen.main.maximumFramesPerSecond)Hz")
            } footer: {
                Text("最大容量は取得できません。")
            }

            if samples.count > 1 {
                Section("この画面での推移") {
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
                    .accessibilityLabel("電池残量の推移")
                    HStack {
                        Text("古い").font(.caption2).foregroundStyle(.secondary)
                        Spacer()
                        Text("100%").font(.caption2).foregroundStyle(.secondary)
                        Spacer()
                        Text("新しい").font(.caption2).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 6)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("バッテリーと温度")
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
        case .charging: return "充電中"
        case .full: return "満充電"
        case .unplugged: return "バッテリー駆動"
        default: return "状態不明"
        }
    }
    private var thermalText: String {
        switch thermal {
        case .nominal: return "通常"
        case .fair: return "少し熱い"
        case .serious: return "熱い（性能制限あり）"
        case .critical: return "かなり熱い（強い性能制限）"
        @unknown default: return "不明"
        }
    }
}

// MARK: - Daemons catalog (honest: no fake toggles)

struct DaemonsView: View {
    @State private var query = ""
    private let daemons: [(String, String, Bool)] = [
        ("OTAd", "iOSアップデートの確認・ダウンロード。止めるとアップデート通知が来なくなります。", true),
        ("Tipsd", "「ヒント」アプリの通知。止めても実害はほぼありません。", true),
        ("Game Center", "Game Centerの常駐処理。使わない人には不要です。", true),
        ("スクリーンタイム", "スクリーンタイムの集計・制限。", true),
        ("Spotlight", "検索インデックス作成。止めると検索が古くなります。", true),
        ("UsageTrackingAgent", "利用状況の追跡。", true),
        ("クラッシュレポート", "ログ・ダンプ・クラッシュレポートの収集。", true),
        ("HealthKit", "ヘルスケアデータの常駐処理。", true),
        ("AirPrint", "AirPrint関連。", true),
        ("VPN", "VPN関連の常駐処理。", true),
        ("PassBook / Wallet", "Wallet関連。止めるとApple Payに影響することがあります。", true),
        ("thermalmonitord", "発熱監視と保護。止める手段はPC経由のGoldenNugget等に限られ、このアプリでは止められません。過熱保護を切ると端末を傷めるおそれがあります。", false),
    ]
    var body: some View {
        List {
            Section {
                ForEach(daemons.filter {
                    query.isEmpty || $0.0.localizedCaseInsensitiveContains(query)
                    || $0.1.localizedCaseInsensitiveContains(query)
                }, id: \.0) { daemon in
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(daemon.0).lineLimit(1)
                            Text(daemon.2 ? "他ツールで無効化可" : "無効化不可")
                                .font(.footnote)
                                .foregroundStyle(daemon.2 ? Color.secondary : Color.red)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .layoutPriority(1)
                        InfoButton(title: daemon.0, message: daemon.1,
                                   caution: !daemon.2)
                    }
                }
            } footer: {
                Text("このアプリでは無効化できません。解説を表示です。")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("デーモン一覧")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: "デーモンを検索")
    }
}

// MARK: - Diagnostics

struct DiagnosticsView: View {
    @EnvironmentObject var store: Store
    @State private var text = ""
    var body: some View {
        List {
            Section {
                Picker("アクセス経路", selection: Binding(
                    get: { store.accessRoute },
                    set: { store.accessRoute = $0; text = store.diagnosticsText() })) {
                    Text("自動").tag(0)
                    Text("hotd0g（27.3+）").tag(1)
                    Text("worse_query（〜27.2）").tag(2)
                }
            } header: {
                Text("アクセス経路")
            } footer: {
                Text("27.3以降は自動かhotd0gを。")
            }

            Section {
                Text(text.isEmpty ? "「再診断」を押してください。" : text)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                Button("再診断") { text = store.diagnosticsText() }
            } header: {
                Text("接続診断")
            }

            Section {
                Button { store.openApp("com.apple.Preferences") } label: {
                    Label("設定アプリを開く", systemImage: "gearshape.fill")
                }
                Button(role: .destructive) { store.clearStaged() } label: {
                    Label("予約中の変更をすべて取り消す", systemImage: "arrow.uturn.backward")
                }
            } header: {
                Text("その他")
            } footer: {
                Text("適用後はリスプリングしてください。反映されない場合は端末を再起動してください。")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("診断と設定")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { text = store.diagnosticsText() }
    }
}
