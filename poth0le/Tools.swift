// SPDX-License-Identifier: GPL-3.0-only
// poth0le — tools hub: profiles, history, backups, device, battery,
// daemons catalog, diagnostics. Japanese UI, Liquid Glass style.
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct ToolsView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("ツール").font(.largeTitle.bold()).padding(.top, 16)
                    toolLink("ファイルブラウザ", "folder.fill", "Library / Media / Containers を読み取り専用で閲覧") { FileBrowserView() }
                    toolLink("アプリとキャッシュ", "app.badge.fill", "インストール済みアプリ一覧とキャッシュ整理") { AppsView() }
                    toolLink("プロファイル", "person.crop.rectangle.stack.fill", "変更の組み合わせを保存・共有・読み込み") { ProfilesView() }
                    toolLink("バックアップ", "clock.arrow.circlepath", "適用前バックアップの一覧・復元・削除") { BackupsView() }
                    toolLink("変更履歴", "list.bullet.clipboard.fill", "適用・復元などの記録") { HistoryView() }
                    toolLink("デバイス情報", "iphone", "機種・OS・ストレージ・画面などの情報") { DeviceInfoView() }
                    toolLink("電池と熱", "battery.75percent", "電池残量・充電状態・発熱状態をライブ表示") { BatteryView() }
                    toolLink("壁紙とPosterBoard", "photo.on.rectangle.angled", ".tendies の中身確認と壁紙画像メーカー") { WallpaperView() }
                    toolLink("アイコンメーカー", "app.gift.fill", "ガラス風アイコン画像を作って書き出し") { IconMakerView() }
                    toolLink("デーモン図鑑", "gearshape.2.fill", "止められる／止められないデーモンの解説") { DaemonsView() }
                    toolLink("診断と設定", "stethoscope", "アクセス経路の切り替えと接続診断") { DiagnosticsView() }
                    toolLink("画面の更新を測る", "gauge.with.dots.needle.67percent", "描画fpsの実測とフレーム時間") { FPSView() }
                    toolLink("変更の差分", "arrow.left.arrow.right", "予約中の変更を適用前に最終確認") { DiffView() }
                    toolLink("状態チェック", "heart.text.square.fill", "いまの端末の状態を読み取り専用で確認") { HealthCheckView() }
                    toolLink("外観", "paintbrush.fill", "Liquid Glassのアクセントカラー") { AppearanceView() }
                    toolLink("ログ", "terminal.fill", "アクセス層のログ") { LogView() }
                }
                .padding(.horizontal, 18).padding(.bottom, 120)
            }
            .navigationBarHidden(true)
        }
    }

    private func toolLink<Destination: View>(_ title: String, _ symbol: String, _ detail: String,
                                             @ViewBuilder destination: @escaping () -> Destination) -> some View {
        NavigationLink(destination: destination) {
            HStack(spacing: 14) {
                Image(systemName: symbol).font(.title3).foregroundStyle(.cyan).frame(width: 34)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.headline).foregroundStyle(.primary)
                    Text(detail).font(.footnote).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.secondary)
            }
            .padding(16).glassCard(corner: 20)
        }
        .buttonStyle(.plain)
    }
}

func toolScreen<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
    ScrollView {
        VStack(alignment: .leading, spacing: 14) {
            Text(title).font(.largeTitle.bold()).padding(.top, 8)
            content()
        }
        .padding(.horizontal, 18).padding(.bottom, 120)
    }
    .background(AuroraBackground())
    .navigationBarTitleDisplayMode(.inline)
}

// MARK: - Profiles

struct ProfilesView: View {
    @EnvironmentObject var store: Store
    @State private var newName = ""
    @State private var importing = false

    var body: some View {
        toolScreen("プロファイル") {
            Text("いま予約中の変更をプロファイルとして保存できます。共有用JSONには端末を特定するキーは含まれません。")
                .font(.footnote).foregroundStyle(.secondary)
            HStack {
                TextField("プロファイル名", text: $newName).textFieldStyle(.roundedBorder)
                Button("保存") {
                    store.saveProfile(name: newName.isEmpty ? "無題のプロファイル" : newName)
                    newName = ""
                }.buttonStyle(.borderedProminent).tint(.cyan)
            }
            Button { importing = true } label: { Label("JSONを読み込む", systemImage: "square.and.arrow.down") }
                .buttonStyle(.bordered)
            if store.profiles.isEmpty {
                Text("まだプロファイルがありません。").foregroundStyle(.secondary)
            }
            ForEach(store.profiles) { profile in
                VStack(alignment: .leading, spacing: 8) {
                    Text(profile.name).font(.headline)
                    Text("\(profile.values.count) 件のキー · \(profile.date.formatted(date: .abbreviated, time: .shortened))")
                        .font(.caption).foregroundStyle(.secondary)
                    HStack {
                        Button("予約する") { store.applyProfile(profile) }
                            .buttonStyle(.borderedProminent).tint(.cyan)
                        if let url = exportURL(for: profile) {
                            ShareLink(item: url) {
                                Label("共有", systemImage: "square.and.arrow.up")
                            }.buttonStyle(.bordered)
                        }
                        Spacer()
                        Button(role: .destructive) { store.deleteProfile(profile) } label: {
                            Image(systemName: "trash")
                        }.buttonStyle(.bordered)
                    }
                }
                .padding(16).glassCard(corner: 20)
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            if case .success(let url) = result,
               url.startAccessingSecurityScopedResource() {
                defer { url.stopAccessingSecurityScopedResource() }
                if let data = try? Data(contentsOf: url) { store.importProfile(data: data) }
            }
        }
    }

    private func exportURL(for profile: Profile) -> URL? {
        guard let data = store.exportData(for: profile) else { return nil }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(profile.name + ".poth0le.json")
        try? data.write(to: url)
        return url
    }
}

// MARK: - Backups / History

struct BackupsView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        toolScreen("バックアップ") {
            Text("適用のたびに自動で取るMobileGestaltのバックアップです。端末の識別子を含むため、外部に共有しないでください。")
                .font(.footnote).foregroundStyle(.secondary)
            Button { store.refreshBackups() } label: { Label("一覧を更新", systemImage: "arrow.clockwise") }
                .buttonStyle(.bordered)
            if store.backups.isEmpty { Text("まだバックアップがありません。").foregroundStyle(.secondary) }
            ForEach(store.backups) { backup in
                VStack(alignment: .leading, spacing: 8) {
                    Text(backup.name).font(.system(.footnote, design: .monospaced)).lineLimit(2)
                    Text("\(backup.date.formatted(date: .abbreviated, time: .standard)) · \(ByteCountFormatter.string(fromByteCount: backup.size, countStyle: .file))")
                        .font(.caption).foregroundStyle(.secondary)
                    HStack {
                        Button("この状態に戻す") { store.restoreBackup(named: backup.name) }
                            .buttonStyle(.borderedProminent).tint(.cyan)
                        Spacer()
                        Button(role: .destructive) { store.deleteBackup(named: backup.name) } label: {
                            Image(systemName: "trash")
                        }.buttonStyle(.bordered)
                    }
                }
                .padding(16).glassCard(corner: 20)
            }
        }
        .onAppear { store.refreshBackups() }
    }
}

struct HistoryView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        toolScreen("変更履歴") {
            HStack {
                Spacer()
                Button("履歴を消す") { store.clearHistory() }.buttonStyle(.bordered)
            }
            if store.history.isEmpty { Text("まだ履歴がありません。").foregroundStyle(.secondary) }
            ForEach(store.history) { entry in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(entry.title).font(.headline)
                        Spacer()
                        Text(entry.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Text(entry.detail).font(.footnote).foregroundStyle(.secondary)
                }
                .padding(14).glassCard(corner: 18)
            }
        }
    }
}

// MARK: - Device / Battery

struct DeviceInfoView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        toolScreen("デバイス情報") {
            infoCard(rows)
            Text("MobileGestaltの値はこの端末の中だけで表示しています。スクリーンショットを共有するときは識別子に注意してください。")
                .font(.caption).foregroundStyle(.secondary)
        }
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

func infoCard(_ rows: [(String, String)]) -> some View {
    VStack(alignment: .leading, spacing: 10) {
        ForEach(rows, id: \.0) { row in
            HStack(alignment: .top) {
                Text(row.0).font(.subheadline).foregroundStyle(.secondary)
                Spacer()
                Text(row.1).font(.subheadline.monospaced()).multilineTextAlignment(.trailing)
            }
            if row.0 != rows.last?.0 { Divider().opacity(0.4) }
        }
    }
    .padding(18).glassCard()
}

struct BatteryView: View {
    @State private var level: Float = -1
    @State private var state: UIDevice.BatteryState = .unknown
    @State private var thermal: ProcessInfo.ThermalState = .nominal
    @State private var lowPower = false
    @State private var samples: [(Date, Float)] = []
    private let timer = Timer.publish(every: 5, on: .main, in: .common).autoconnect()

    var body: some View {
        toolScreen("電池と熱") {
            VStack(spacing: 10) {
                Image(systemName: batterySymbol).font(.system(size: 54)).foregroundStyle(.cyan)
                Text(level >= 0 ? "\(Int(level * 100))%" : "取得できません")
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                Text(stateText).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity).padding(22).glassCard()
            infoCard([
                ("発熱状態", thermalText),
                ("省電力モード", lowPower ? "オン" : "オフ"),
                ("画面の最大Hz", "\(UIScreen.main.maximumFramesPerSecond)Hz"),
            ])
            if samples.count > 1 {
                VStack(alignment: .leading, spacing: 8) {
                    Text("この画面での推移").font(.headline)
                    HStack(alignment: .bottom, spacing: 3) {
                        ForEach(Array(samples.enumerated()), id: \.offset) { _, sample in
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color.cyan.opacity(0.8))
                                .frame(width: 6, height: max(4, CGFloat(sample.1) * 80))
                        }
                    }
                    .frame(height: 84, alignment: .bottom)
                }
                .padding(18).glassCard()
            }
            Text("電池の劣化具合（最大容量）やサイクル数は、非脱獄ではアプリから取得できません。設定＞バッテリーで確認してください。")
                .font(.caption).foregroundStyle(.secondary)
        }
        .onAppear { UIDevice.current.isBatteryMonitoringEnabled = true; refresh() }
        .onReceive(timer) { _ in refresh() }
    }

    private func refresh() {
        level = UIDevice.current.batteryLevel
        state = UIDevice.current.batteryState
        thermal = ProcessInfo.processInfo.thermalState
        lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        if level >= 0 {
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
        toolScreen("デーモン図鑑") {
            Text("デーモンの無効化は、launchdのdisabled.plistを書き換える方式です。iPhone単体ではblobswap＋ペアリング（minimuxer）経由の別経路が必要で、このアプリにはその仕組みが入っていません。できるように見せかけるトグルは付けていません。")
                .font(.footnote).foregroundStyle(.yellow)
            ForEach(daemons, id: \.0) { daemon in
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text(daemon.0).font(.headline)
                        Spacer()
                        Text(daemon.2 ? "他ツールで無効化可" : "無効化不可")
                            .font(.caption.bold())
                            .foregroundStyle(daemon.2 ? .cyan : .red)
                    }
                    Text(daemon.1).font(.footnote).foregroundStyle(.secondary)
                }
                .padding(16).glassCard(corner: 20)
            }
        }
    }
}

// MARK: - Diagnostics

struct DiagnosticsView: View {
    @EnvironmentObject var store: Store
    @State private var text = ""
    var body: some View {
        toolScreen("診断と設定") {
            VStack(alignment: .leading, spacing: 12) {
                Text("アクセス経路").font(.headline)
                Picker("アクセス経路", selection: Binding(
                    get: { store.accessRoute },
                    set: { store.accessRoute = $0; text = store.diagnosticsText() })) {
                    Text("自動").tag(0)
                    Text("hotd0g（27.3+）").tag(1)
                    Text("worse_query（〜27.2）").tag(2)
                }
                .pickerStyle(.segmented)
                Text("iOS 27.3以降はworse_queryが塞がれているため、自動またはhotd0gを使ってください。")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding(18).glassCard()

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("接続診断").font(.headline)
                    Spacer()
                    Button("再診断") { text = store.diagnosticsText() }.buttonStyle(.bordered)
                }
                Text(text.isEmpty ? "「再診断」を押してください。" : text)
                    .font(.system(.caption, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(18).glassCard()

            VStack(alignment: .leading, spacing: 10) {
                Text("その他").font(.headline)
                Button { store.openApp("com.apple.Preferences") } label: {
                    Label("設定アプリを開く", systemImage: "gearshape.fill")
                }.buttonStyle(.bordered)
                Button(role: .destructive) { store.clearStaged() } label: {
                    Label("予約中の変更をすべて取り消す", systemImage: "arrow.uturn.backward")
                }.buttonStyle(.bordered)
                Text("適用した変更は再起動で反映されます。再起動は電源ボタン＋音量ボタンから行ってください。")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding(18).glassCard()
        }
        .onAppear { text = store.diagnosticsText() }
    }
}
