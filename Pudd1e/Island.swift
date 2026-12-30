// SPDX-License-Identifier: GPL-3.0-only
// Dynamic Island always-rendering option, backed by a Live
// Activity. The system renders the timer in the island, so it
// stays visible and keeps updating while the app is suspended.
// A Live Activity runs for at most eight hours; opening Pudd1e
// again renews it automatically while the option is on.
import ActivityKit
import SwiftUI

@available(iOS 16.2, *)
@MainActor
final class IslandManager: ObservableObject {
    static let shared = IslandManager()
    @Published private(set) var isRunning = false
    @Published var statusText = ""

    var isEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: "poth0le.islandAlways") }
        set { UserDefaults.standard.set(newValue, forKey: "poth0le.islandAlways") }
    }
    var mode: Int {
        get { UserDefaults.standard.integer(forKey: "poth0le.islandMode") }
        set { UserDefaults.standard.set(newValue, forKey: "poth0le.islandMode") }
    }

    private var activities: [Activity<IslandAttributes>] {
        Activity<IslandAttributes>.activities
    }

    func refresh() {
        isRunning = activities.contains { $0.activityState == .active }
    }

    /// Called on launch: if the option is on and no Live Activity
    /// is active (for example after the eight-hour limit), start
    /// a fresh one so the island keeps rendering.
    func renewIfNeeded() {
        refresh()
        if isEnabled && !isRunning {
            start()
        }
    }

    func setEnabled(_ enabled: Bool) {
        isEnabled = enabled
        if enabled {
            start()
        } else {
            stop()
        }
    }

    func start() {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            statusText = L("Live Activityが許可されていません。設定でPudd1eのLive Activityをオンにしてください。")
            refresh()
            return
        }
        Task {
            for activity in activities where activity.activityState == .active {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            let now = Date()
            // Eight hours is the system limit for a Live Activity
            // in the Dynamic Island.
            let ends = now.addingTimeInterval(8 * 60 * 60)
            let state = IslandAttributes.ContentState(
                mode: mode, startedAt: now, endsAt: ends)
            do {
                _ = try Activity.request(
                    attributes: IslandAttributes(title: "Pudd1e"),
                    content: ActivityContent(state: state, staleDate: ends),
                    pushType: nil)
                statusText = L("Dynamic Islandに表示しています。")
            } catch {
                statusText = L("開始できませんでした。") + " " + error.localizedDescription
            }
            refresh()
        }
    }

    func stop() {
        Task {
            for activity in activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            statusText = L("停止しました。")
            refresh()
        }
    }
}

/// Same menu in both builds. Live Activities need iOS 16.2,
/// so on iOS 16.0 this screen explains instead of vanishing;
/// the Tools row is greyed out there as well.
struct IslandView: View {
    var body: some View {
        if #available(iOS 16.2, *) {
            IslandAvailableView()
        } else {
            List {
                Section {
                    Text(L("iOS 16.2以降で使えます。"))
                        .foregroundStyle(.secondary)
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(L("Dynamic Island常時表示"))
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

@available(iOS 16.2, *)
struct IslandAvailableView: View {
    @ObservedObject private var manager = IslandManager.shared
    @State private var enabled = IslandManager.shared.isEnabled
    @State private var mode = IslandManager.shared.mode

    var body: some View {
        List {
            Section {
                HStack(spacing: DS.rowSpacing) {
                    RowIcon(symbol: "capsule.fill", color: .cyan)
                    Text(L("Dynamic Islandを常時表示"))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .layoutPriority(1)
                    Toggle(L("Dynamic Islandを常時表示"), isOn: $enabled)
                        .labelsHidden().fixedSize()
                        .accessibilityLabel(L("Dynamic Islandを常時表示"))
                        .onChange(of: enabled) { value in
                            manager.setEnabled(value)
                        }
                }
                Picker(L("表示内容"), selection: $mode) {
                    Text(L("経過時間")).tag(0)
                    Text(L("残り時間")).tag(1)
                    Text(L("シンプル")).tag(2)
                }
                .onChange(of: mode) { value in
                    manager.mode = value
                    if enabled { manager.start() }
                }
                LabeledContent(L("状態"),
                               value: manager.isRunning ? L("表示中") : L("停止中"))
                if !manager.statusText.isEmpty {
                    Text(manager.statusText)
                        .font(.footnote).foregroundStyle(.secondary)
                }
            } footer: {
                Text(L("Live Activityを使ってDynamic Islandに表示し続けます。タイマーはシステムが描画するため、アプリを閉じても更新されます。Live Activityは最長8時間で、Pudd1eを開くと自動で更新されます。署名の際、ウィジェット拡張の分としてApp IDをもう1つ使います。LiveContainer内では拡張機能が動かないため表示されません。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("Dynamic Island常時表示"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            enabled = manager.isEnabled
            mode = manager.mode
            manager.refresh()
        }
    }
}
