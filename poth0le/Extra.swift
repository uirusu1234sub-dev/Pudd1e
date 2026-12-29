// SPDX-License-Identifier: GPL-3.0-only
// poth0le — extra tools: FPS meter, staged diff, health check, appearance.
// Settings-style grouped lists; Liquid Glass from the system bars and
// the .glass / .glassProminent button styles.
import SwiftUI
import UIKit
import QuartzCore

// MARK: - Accent color

enum AccentChoice: String, CaseIterable {
    case cyan, orange, pink, green, purple
    var color: Color {
        switch self {
        case .cyan: return .cyan
        case .orange: return .orange
        case .pink: return .pink
        case .green: return .green
        case .purple: return .purple
        }
    }
    var label: String {
        switch self {
        case .cyan: return "シアン（穴の光）"
        case .orange: return "オレンジ（工事の縁）"
        case .pink: return "ピンク"
        case .green: return "グリーン"
        case .purple: return "パープル"
        }
    }
}


struct AppearanceView: View {
    @AppStorage("poth0le.accent") private var accentRaw = AccentChoice.cyan.rawValue
    var body: some View {
        List {
            Section {
                ForEach(AccentChoice.allCases, id: \.rawValue) { choice in
                    Button { accentRaw = choice.rawValue } label: {
                        HStack(spacing: 12) {
                            Circle().fill(choice.color).frame(width: 29, height: 29)
                            Text(choice.label).foregroundStyle(.primary)
                            Spacer()
                            if accentRaw == choice.rawValue {
                                Image(systemName: "checkmark")
                                    .fontWeight(.semibold)
                                    .foregroundStyle(choice.color)
                            }
                        }
                    }
                }
            } header: {
                Text("アクセントカラー")
            } footer: {
                Text("アプリ全体のアクセントカラーを選べます。タブバーやボタンなど、Liquid Glassの色味にもすぐに反映されます。アプリアイコンは通常／ダーク／tinted（色合い）の3種入りです。ホーム画面の編集からアイコンの見た目を切り替えられます。")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("外観")
    }
}

// MARK: - FPS meter (real CADisplayLink measurement)

@MainActor
final class FPSMeter: ObservableObject {
    @Published var fps: Double = 0
    @Published var frameMS: Double = 0
    @Published var history: [Double] = []
    private var link: CADisplayLink?
    private var last: CFTimeInterval = 0
    private var frames = 0
    private var windowStart: CFTimeInterval = 0

    func start() {
        guard link == nil else { return }
        let l = CADisplayLink(target: self, selector: #selector(tick(_:)))
        l.add(to: .main, forMode: .common)
        link = l
    }
    func stop() { link?.invalidate(); link = nil; last = 0; frames = 0 }

    @objc private func tick(_ link: CADisplayLink) {
        if last == 0 { last = link.timestamp; windowStart = link.timestamp; return }
        frameMS = (link.timestamp - last) * 1000
        last = link.timestamp
        frames += 1
        let elapsed = link.timestamp - windowStart
        if elapsed >= 0.5 {
            fps = Double(frames) / elapsed
            history.append(fps)
            if history.count > 40 { history.removeFirst(history.count - 40) }
            frames = 0; windowStart = link.timestamp
        }
    }
}


struct FPSView: View {
    @StateObject private var meter = FPSMeter()
    var body: some View {
        List {
            Section {
                VStack(spacing: 4) {
                    Text(String(format: "%.1f", meter.fps))
                        .font(.system(size: 72, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text("fps（実測）").foregroundStyle(.secondary)
                    Text(String(format: "1フレーム %.2f ms · 画面の最大 %dHz",
                                meter.frameMS, UIScreen.main.maximumFramesPerSecond))
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .listRowBackground(Color.clear)
            } footer: {
                Text("これはアプリの描画フレームレートの実測です。SEの液晶パネルは60Hz固定でLTPOがないため、パネル自体のリフレッシュレートは下げられません。AOD低更新モードで減らせるのはロック画面の描画更新だけです。スクロール中と静止中で数値がどう変わるか見てみてください。")
            }

            if meter.history.count > 1 {
                Section("推移") {
                    HStack(alignment: .bottom, spacing: 3) {
                        ForEach(Array(meter.history.enumerated()), id: \.offset) { _, v in
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color.accentColor.opacity(0.85))
                                .frame(width: 6, height: max(4, CGFloat(v) / 120 * 90))
                        }
                    }
                    .frame(height: 94, alignment: .bottom)
                    .padding(.vertical, 6)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("画面の更新を測る")
        .onAppear { meter.start() }
        .onDisappear { meter.stop() }
    }
}

// MARK: - Staged diff

struct DiffView: View {
    @EnvironmentObject var store: Store
    private var keys: [String] { store.staged.keys.sorted() }
    private var shareText: String {
        keys.map { key in
            let name = KnownKeys.names[key].map { "\($0) " } ?? ""
            switch store.staged[key] {
            case .set(let v):
                return "\(name)[\(key)] \(Store.describe(store.extra[key])) → \(Store.describe(v))"
            case .remove:
                return "\(name)[\(key)] \(Store.describe(store.extra[key])) → 削除"
            case nil:
                return key
            }
        }.joined(separator: "\n")
    }
    var body: some View {
        List {
            if keys.isEmpty {
                Section {
                    ContentUnavailableView("予約中の変更はありません",
                                           systemImage: "arrow.left.arrow.right",
                                           description: Text("プリセットやキー編集で変更を予約すると、ここに差分が出ます。"))
                        .listRowBackground(Color.clear)
                }
            } else {
                Section {
                    ShareLink(item: shareText) {
                        Label("差分を共有", systemImage: "square.and.arrow.up")
                    }
                    Button(role: .destructive) { store.clearStaged() } label: {
                        Label("予約をすべて取り消す", systemImage: "arrow.uturn.backward")
                    }
                } footer: {
                    Text("\(keys.count) 件の変更を予約中です。適用前にここで最終確認できます。")
                }
                Section {
                    ForEach(keys, id: \.self) { key in
                        VStack(alignment: .leading, spacing: 3) {
                            if let name = KnownKeys.names[key] {
                                Text(name)
                            }
                            Text(key).font(.system(.caption, design: .monospaced))
                                .foregroundStyle(.secondary).lineLimit(1)
                            HStack(spacing: 8) {
                                Text(Store.describe(store.extra[key]))
                                    .font(.footnote).foregroundStyle(.secondary).lineLimit(1)
                                Image(systemName: "arrow.right").font(.caption)
                                    .foregroundStyle(Color.accentColor)
                                Text(newDescription(key)).font(.footnote.bold()).lineLimit(1)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("変更の差分")
    }
    private func newDescription(_ key: String) -> String {
        switch store.staged[key] {
        case .set(let v): return Store.describe(v)
        case .remove: return "削除"
        case nil: return "—"
        }
    }
}

// MARK: - Health check (read-only summary of current state)

struct HealthCheckView: View {
    @EnvironmentObject var store: Store
    private func flag(_ key: String) -> Bool {
        (store.extra[key] as? NSNumber)?.intValue == 1
    }
    private var rows: [(String, String, Bool?)] {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        var r: [(String, String, Bool?)] = []
        r.append(("MobileGestalt読み込み", store.loaded ? "完了（\(store.extra.count)キー）" : "未完了", store.loaded))
        r.append(("iOS", "\(v.majorVersion).\(v.minorVersion).\(v.patchVersion)", nil))
        r.append(("アクセス経路", GXCustomizationAccess.accessRouteName(forValue: store.accessRoute), nil))
        r.append(("常時表示（AOD）", flag("2OOJf1VhaM7NxfRok3HbWQ") ? "有効" : "無効", flag("2OOJf1VhaM7NxfRok3HbWQ")))
        r.append(("フリップブック件数", Store.describe(store.extra["qqrspu7CpuPdZwSDxNY+Fg"]), nil))
        r.append(("Dynamic Island", flag("YlEtTtHlNesRBMal1CqRaA") ? "有効" : "無効", flag("YlEtTtHlNesRBMal1CqRaA")))
        if let traits = store.extra["oPeik/9e8lQWMszEjbPzng"] as? [String: Any] {
            r.append(("ArtworkDeviceSubtype", Store.describe(traits["ArtworkDeviceSubtype"]), nil))
        }
        r.append(("生成モデルシステム", flag("I3lidq+FVH2CeOi/ARa0tg") ? "有効" : "無効", flag("I3lidq+FVH2CeOi/ARa0tg")))
        r.append(("地域コード", Store.describe(store.extra["h63QSdBCiT/z0WU6rdQv6Q"]), nil))
        r.append(("バックアップ", "\(store.backups.count)件", store.backups.isEmpty ? nil : true))
        r.append(("予約中の変更", "\(store.staged.count)件", store.staged.isEmpty ? nil : false))
        r.append(("画面の最大Hz", "\(UIScreen.main.maximumFramesPerSecond)Hz", nil))
        return r
    }
    var body: some View {
        List {
            Section {
                ForEach(rows, id: \.0) { row in
                    HStack(spacing: 10) {
                        Image(systemName: row.2 == true ? "checkmark.circle.fill"
                              : row.2 == false ? "exclamationmark.circle.fill" : "info.circle.fill")
                            .foregroundStyle(row.2 == true ? Color.green
                                             : row.2 == false ? Color.orange : Color.accentColor)
                        Text(row.0)
                        Spacer()
                        Text(row.1).font(.subheadline.monospaced())
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.trailing)
                    }
                }
                Button { store.load(); store.refreshBackups() } label: {
                    Label("読み直す", systemImage: "arrow.clockwise")
                }
            } footer: {
                Text("いまの端末の状態を読み取り専用でまとめます。何も書き換えません。")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("状態チェック")
        .onAppear { store.refreshBackups() }
    }
}
