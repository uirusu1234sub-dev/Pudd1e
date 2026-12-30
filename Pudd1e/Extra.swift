// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — extra tools: FPS meter, staged diff, health check, appearance.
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
        // Deeper than system cyan so info icons/links pass contrast on white.
        case .cyan: return Color(red: 0.0, green: 0.52, blue: 0.78)
        case .orange: return .orange
        case .pink: return .pink
        case .green: return .green
        case .purple: return .purple
        }
    }
    var label: String {
        switch self {
        case .cyan: return L("シアン")
        case .orange: return L("オレンジ")
        case .pink: return L("ピンク")
        case .green: return L("グリーン")
        case .purple: return L("パープル")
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
                            Image(systemName: "circle.fill")
                                .font(.system(size: 1))
                                .foregroundStyle(.clear)
                                .frame(width: DS.rowIcon, height: DS.rowIcon)
                                .accentDisc(color: choice.color)
                                .accessibilityHidden(true)
                            Text(choice.label).foregroundStyle(.primary)
                            Spacer()
                            if accentRaw == choice.rawValue {
                                Image(systemName: "checkmark")
                                    .fontWeight(.semibold)
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                    }
                }
            } header: {
                Text(L("アクセントカラー"))
            } footer: {
                Text(L("タブやボタンの色が変わります。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("外観"))
        .navigationBarTitleDisplayMode(.inline)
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
                        .font(.system(size: 64, weight: .bold, design: .rounded))
                        .minimumScaleFactor(0.6).lineLimit(1)
                        .monospacedDigit()
                    Text(L("fps（実測）")).foregroundStyle(.secondary)
                        .accessibilityLabel(L("描画fps \(String(format: "%.1f", meter.fps))"))
                    Text(String(format: L("1フレーム %.2f ms · 画面の最大 %dHz"),
                                meter.frameMS, UIScreen.main.maximumFramesPerSecond))
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .listRowBackground(Color.clear)
            } footer: {
                Text(L("描画フレームレートの実測です。"))
            }

            if meter.history.count > 1 {
                Section(L("推移")) {
                    GeometryReader { geo in
                        HStack(alignment: .bottom, spacing: 3) {
                            ForEach(Array(meter.history.enumerated()), id: \.offset) { _, v in
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color.accentColor.opacity(0.85))
                                    .frame(width: max(2, (geo.size.width - CGFloat(meter.history.count - 1) * 3) / CGFloat(max(meter.history.count, 1))),
                                           height: max(4, CGFloat(v) / 120 * 90))
                            }
                        }
                        .frame(width: geo.size.width, height: 94, alignment: .bottomLeading)
                    }
                    .frame(height: 94)
                    .accessibilityLabel(L("fpsの推移"))
                    HStack {
                        Text(L("古い")).font(.caption2).foregroundStyle(.secondary)
                        Spacer()
                        Text("120fps").font(.caption2).foregroundStyle(.secondary)
                        Spacer()
                        Text(L("新しい")).font(.caption2).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 6)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("画面更新の測定"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { meter.start() }
        .onDisappear { meter.stop() }
    }
}

// MARK: - Staged diff

struct DiffView: View {
    @EnvironmentObject var store: Store
    private var keys: [String] { store.staged.keys.sorted() }
    private var shareText: String {
        // Identity keys never leave the device, even in a diff share.
        keys.filter { !Store.identityKeys.contains($0) }.map { key in
            let name = KnownKeys.names[key].map { "\($0) " } ?? ""
            switch store.staged[key] {
            case .set(let v):
                return "\(name)[\(key)] \(Store.describe(store.extra[key])) → \(Store.describe(v))"
            case .remove:
                return L("\(name)[\(key)] \(Store.describe(store.extra[key])) → 削除")
            case nil:
                return key
            }
        }.joined(separator: "\n")
    }
    var body: some View {
        List {
            if keys.isEmpty {
                Section {
                    ContentUnavailableView(L("予約中の変更はありません"),
                                           systemImage: "arrow.left.arrow.right",
                                           description: Text(L("プリセットやキー編集で変更を予約すると、ここに差分が出ます。")))
                        .listRowBackground(Color.clear)
                }
            } else {
                Section {
                    ShareLink(item: shareText) {
                        Label(L("差分を共有"), systemImage: "square.and.arrow.up")
                    }
                    Button(role: .destructive) { store.clearStaged() } label: {
                        Label(L("予約をすべて取り消す"), systemImage: "arrow.uturn.backward")
                    }
                } footer: {
                    Text(L("\(keys.count) 件を予約中。共有に識別子は含まれません。"))
                }
                Section {
                    ForEach(keys, id: \.self) { key in
                        VStack(alignment: .leading, spacing: DS.textSpacing) {
                            if let name = KnownKeys.names[key] {
                                Text(name)
                            }
                            Text(key).font(.system(.caption, design: .monospaced))
                                .foregroundStyle(.secondary).lineLimit(1)
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text(Store.describe(store.extra[key]))
                                    .font(.footnote).foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                                Image(systemName: "arrow.right").font(.caption)
                                    .foregroundStyle(Color.accentColor)
                                    .accessibilityHidden(true)
                                Text(newDescription(key)).font(.footnote.bold())
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 0)
                                Button(role: .destructive) {
                                    store.unstage(key)
                                } label: {
                                    Image(systemName: "arrow.uturn.backward")
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(L("この変更を取り消す"))
                            }
                        }
                        .padding(.vertical, 2)
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                store.unstage(key)
                            } label: {
                                Label(L("取り消す"), systemImage: "arrow.uturn.backward")
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("変更の差分"))
        .navigationBarTitleDisplayMode(.inline)
    }
    private func newDescription(_ key: String) -> String {
        switch store.staged[key] {
        case .set(let v): return Store.describe(v)
        case .remove: return L("削除")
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
        r.append((L("MobileGestalt読み込み"), store.loaded ? L("完了（\(store.extra.count)キー）") : L("未完了"), store.loaded))
        r.append(("iOS", "\(v.majorVersion).\(v.minorVersion).\(v.patchVersion)", nil))
        r.append((L("アクセス経路"), GXCustomizationAccess.accessRouteName(forValue: store.accessRoute), nil))
        r.append((L("常時表示（AOD）"), flag("2OOJf1VhaM7NxfRok3HbWQ") ? L("有効") : L("無効"), flag("2OOJf1VhaM7NxfRok3HbWQ")))
        r.append((L("フリップブック件数"), Store.describe(store.extra["qqrspu7CpuPdZwSDxNY+Fg"]), nil))
        r.append(("Dynamic Island", flag("YlEtTtHlNesRBMal1CqRaA") ? L("有効") : L("無効"), flag("YlEtTtHlNesRBMal1CqRaA")))
        if let traits = store.extra["oPeik/9e8lQWMszEjbPzng"] as? [String: Any] {
            r.append(("ArtworkDeviceSubtype", Store.describe(traits["ArtworkDeviceSubtype"]), nil))
        }
        r.append((L("生成モデルシステム"), flag("I3lidq+FVH2CeOi/ARa0tg") ? L("有効") : L("無効"), flag("I3lidq+FVH2CeOi/ARa0tg")))
        r.append((L("地域コード"), Store.describe(store.extra["h63QSdBCiT/z0WU6rdQv6Q"]), nil))
        r.append((L("バックアップ"), L("\(store.backups.count)件"), store.backups.isEmpty ? nil : true))
        r.append((L("予約中の変更"), L("\(store.staged.count)件"), store.staged.isEmpty ? nil : false))
        r.append((L("画面の最大Hz"), "\(UIScreen.main.maximumFramesPerSecond)Hz", nil))
        return r
    }
    var body: some View {
        List {
            Section {
                ForEach(rows, id: \.0) { row in
                    HStack(spacing: DS.rowSpacing) {
                        Image(systemName: row.2 == true ? "checkmark.circle.fill"
                              : row.2 == false ? "exclamationmark.circle.fill" : "info.circle.fill")
                            .foregroundStyle(row.2 == true ? Color.green
                                             : row.2 == false ? Color.orange : Color.accentColor)
                        Text(row.0).lineLimit(2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .layoutPriority(1)
                        Text(row.1)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.trailing)
                    }
                }
                Button { store.load(); store.refreshBackups() } label: {
                    Label(L("再読み込み"), systemImage: "arrow.clockwise")
                }
            } footer: {
                Text(L("読み取り専用です。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("状態の確認"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { store.refreshBackups() }
    }
}
