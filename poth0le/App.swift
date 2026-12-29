// SPDX-License-Identifier: GPL-3.0-only
// poth0le — SwiftUI interface in Apple's design language.
// Liquid Glass is the real system material (iOS 26+): the tab bar,
// toolbars and search field adopt it automatically, floating controls
// use .glassEffect() / GlassEffectContainer, and buttons use the
// .glass / .glassProminent styles. Content sits on the plain system
// grouped background — no custom backdrop, no imitation glass.
import SwiftUI

@main
struct Poth0leApp: App {
    @StateObject private var store = Store()
    @StateObject private var router = Router()
    var body: some Scene {
        WindowGroup {
            ContentView().environmentObject(store).environmentObject(router)
        }
    }
}

// MARK: - Shared design pieces (Settings-style)

/// Colored rounded-square icon, like the rows in the Settings app.
/// Scales with Dynamic Type instead of staying a fixed 29pt, and is
/// hidden from VoiceOver (the row title already says what it is).
struct RowIcon: View {
    let symbol: String
    var color: Color = .accentColor
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 29
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.52, weight: .medium))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(color, in: RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// Title + optional detail, optionally led by a Settings-style icon.
struct RowLabel: View {
    let title: String
    var detail: String? = nil
    var symbol: String? = nil
    var color: Color = .accentColor
    var body: some View {
        HStack(spacing: 12) {
            if let symbol { RowIcon(symbol: symbol, color: color) }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).foregroundStyle(.primary)
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                if let detail {
                    // One line, like Settings: details never push the
                    // chevron or wrap into a second ragged line.
                    Text(detail).font(.footnote).foregroundStyle(.secondary)
                        .lineLimit(1).truncationMode(.tail)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .layoutPriority(1)
        }
    }
}

/// Stable, system-palette color for a preset category / tool group.
func categoryColor(_ category: String) -> Color {
    switch category {
    case "パック": return .indigo
    case "常時表示": return .purple
    case "ディスプレイ": return .blue
    case "デバイス": return .gray
    case "インテリジェンス": return .pink
    case "上級者向け": return .red
    default: return .accentColor
    }
}

/// "!" / "i" in a circle, like Erosion's PlainToggle info button.
/// Sits between the text and the switch; tapping it shows the full
/// explanation in a sheet so rows stay short and never overlap.
/// Deliberately plain (no glass disc on every row): in Apple's apps
/// glass belongs to floating controls and bars, not list content,
/// and a glass circle on all 40 rows is visual noise.
struct InfoButton: View {
    let title: String
    let message: String
    var caution = false
    @State private var showing = false
    var body: some View {
        Button { showing = true } label: {
            Image(systemName: caution ? "exclamationmark.circle.fill" : "info.circle")
                .font(.system(size: 21))
                .foregroundStyle(caution ? Color.orange : Color.accentColor)
                .frame(width: 40, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title)の説明")
        .sheet(isPresented: $showing) {
            NavigationStack {
                List {
                    Section {
                        Label(title, systemImage: caution
                              ? "exclamationmark.circle.fill" : "info.circle.fill")
                            .font(.headline)
                            .foregroundStyle(caution ? Color.orange : Color.accentColor)
                        Text(message)
                            .fixedSize(horizontal: false, vertical: true)
                    } footer: {
                        if caution {
                            Text("適用後は再起動が必要です。合わなければオフに戻して適用してください。")
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .navigationTitle("説明")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("閉じる") { showing = false }
                    }
                }
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
    }
}

/// Preset toggle row in Erosion's PlainToggle arrangement:
/// icon, title + one-line subtitle, info button, switch.
/// Text gets layout priority and truncates before it can ever
/// run under the info button or the switch.
struct PresetToggleRow: View {
    let preset: Preset
    @Binding var isOn: Bool
    var disabled = false
    var body: some View {
        HStack(spacing: 8) {
            RowIcon(symbol: preset.symbol, color: categoryColor(preset.category))
            VStack(alignment: .leading, spacing: 3) {
                Text(preset.title)
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                // Subtitle stays secondary even for cautions: orange
                // body text on white is low-contrast. The orange "!"
                // button alone carries the warning.
                Text(preset.subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1).truncationMode(.tail)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .layoutPriority(1)
            InfoButton(title: preset.title, message: preset.detail,
                       caution: preset.caution)
            Toggle(preset.title, isOn: $isOn)
                .labelsHidden()
                .fixedSize()
                .disabled(disabled)
                .accessibilityLabel(preset.title)
                .accessibilityHint(preset.subtitle)
                .sensoryFeedback(.selection, trigger: isOn)
        }
    }
}

// MARK: - Main

struct ContentView: View {
    @ObservedObject private var updates = UpdateChecker.shared
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @AppStorage("poth0le.accent") private var accentRaw = AccentChoice.cyan.rawValue

    var body: some View {
        Group {
            if store.staged.isEmpty {
                tabs
            } else {
                // Real iOS 26 placement: the apply bar lives in the
                // tab bar's bottom accessory, so the system glass tab
                // bar and the bar stack correctly on every screen size
                // instead of a hand-guessed bottom padding overlapping
                // the tab bar (the old safeAreaInset + 56pt guess did).
                tabs.tabViewBottomAccessory { ApplyBar() }
            }
        }
        .tint((AccentChoice(rawValue: accentRaw) ?? .cyan).color)
        .onAppear { store.loadExtras(); if !store.loaded { store.load() } }
        .task { await UpdateChecker.shared.checkOnLaunch() }
        .alert(store.alertTitle, isPresented: Binding(get: { store.message != nil },
                                              set: { if !$0 { store.message = nil } })) {
            Button("OK") { store.message = nil }
        } message: { Text(store.message ?? "") }
    }

    private var tabs: some View {
        TabView(selection: $router.tab) {
            Tab("ホーム", systemImage: "house.fill", value: 0) {
                NavigationStack { HomeView() }
            }
            Tab("プリセット", systemImage: "slider.horizontal.3", value: 1) {
                NavigationStack { PresetsView() }
            }
            .badge(store.staged.count)
            Tab("キー編集", systemImage: "list.bullet.rectangle", value: 2) {
                NavigationStack { FieldsView() }
            }
            Tab("ツール", systemImage: "wrench.and.screwdriver.fill", value: 3) {
                ToolsView()
            }
            Tab("情報", systemImage: "info.circle.fill", value: 4) {
                NavigationStack { AboutView() }
            }
            .badge(updates.available == nil ? 0 : 1)
        }
        // Patterns from sk1gl4a/LiquidGlass-SwiftUI-Showcase (MIT),
        // implemented with the official APIs: sidebar on iPad,
        // tab bar minimizes while scrolling like Apple's apps.
        .tabViewStyle(.sidebarAdaptable)
        .tabBarMinimizeBehavior(.onScrollDown)
    }
}

/// Apply bar inside the tab bar's bottom accessory (system Liquid
/// Glass). Kept to one short line so it fits SE width without the
/// text running under the buttons; details live in the confirmation.
struct ApplyBar: View {
    @EnvironmentObject var store: Store
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement
    @State private var confirming = false
    private var inline: Bool { placement == .inline }
    var body: some View {
        HStack(spacing: 10) {
            Text(inline ? "\(store.staged.count) 件" : "変更 \(store.staged.count) 件")
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .fixedSize()
            Spacer(minLength: 0)
            if inline {
                Button { store.clearStaged() } label: {
                    Image(systemName: "arrow.uturn.backward")
                }
                .accessibilityLabel("取り消す")
                .disabled(store.busy)
            } else {
                Button("取り消す") { store.clearStaged() }
                    .buttonStyle(.glass)
                    .disabled(store.busy)
            }
            Button {
                confirming = true
            } label: {
                if store.busy { ProgressView() } else { Text("適用する").bold() }
            }
            .buttonStyle(.glassProminent)
            .disabled(store.busy || !store.loaded)
        }
        .padding(.horizontal, 6)
        .sensoryFeedback(.selection, trigger: store.staged.count)
        .confirmationDialog("変更を適用しますか？",
                            isPresented: $confirming, titleVisibility: .visible) {
            Button("\(store.staged.count) 件を適用する") { store.apply() }
            Button("やめる", role: .cancel) {}
        } message: {
            Text("適用前に自動でバックアップします。反映には再起動が必要です。")
        }
    }
}

// MARK: - Home

struct HomeView: View {
    @ObservedObject private var updates = UpdateChecker.shared
    @EnvironmentObject var store: Store
    @State private var confirmingRestore = false
    // The recommended preset is AOD low-update — not Presets.all[0]
    // (that is the power-save pack; the footer talked about AOD).
    private var hero: Preset {
        Presets.all.first { $0.id == "aodLowUpdate" } ?? Presets.all[0]
    }

    var body: some View {
        List {
            Section {
                VStack(spacing: 6) {
                    Image(systemName: "circle.dashed.inset.filled")
                        .font(.system(size: 34))
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 64, height: 64)
                        .background(Color.accentColor.opacity(0.12), in: .circle)
                        .accessibilityHidden(true)
                    Text("道路の穴ぼこから、端末を掘り直す。")
                        .font(.subheadline).foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Text(store.deviceSummary).font(.footnote).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 2, trailing: 0))
            }

            if let update = updates.available {
                Section {
                    NavigationLink(destination: SoftwareUpdateView()) {
                        RowLabel(title: "poth0le \(update.version) が利用可能です",
                                 detail: "ソフトウェアアップデート",
                                 symbol: "gearshape.fill", color: .red)
                    }
                }
            }

            Section {
                NavigationLink(destination: AIGuideView()) {
                    RowLabel(title: "AIに聞く",
                             detail: "やりたいことを言うだけ",
                             symbol: "sparkles", color: .purple)
                }
            }

            Section {
                PresetToggleRow(preset: hero,
                                isOn: Binding(get: { store.isPresetOn(hero) },
                                              set: { _ in store.togglePreset(hero) }),
                                disabled: !store.loaded)
            } header: {
                Text("おすすめ")
            } footer: {
                Text("液晶は60Hz固定。減らせるのは描画更新だけです。")
            }

            Section {
                HStack(spacing: 12) {
                    RowIcon(symbol: store.loaded ? "checkmark.seal.fill" : "exclamationmark.triangle.fill",
                            color: store.loaded ? .green : .orange)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.loaded ? "読み込み済み" : "まだ読み込めていません")
                        Text(store.loaded
                             ? "キー \(store.extra.count) 件 · 適用後は再起動"
                             : "署名にApp Groupが必要です")
                            .font(.footnote).foregroundStyle(.secondary)
                            .lineLimit(1).truncationMode(.tail)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .layoutPriority(1)
                    if store.busy { ProgressView() }
                }
                SettingsActionRow(title: "読み直す", symbol: "arrow.clockwise",
                                  color: .blue) { store.load() }
                SettingsActionRow(title: "最新のバックアップに戻す",
                                  symbol: "clock.arrow.circlepath", color: .green,
                                  role: .destructive) { confirmingRestore = true }
                    .disabled(store.backups.isEmpty)
                if !store.staged.isEmpty {
                    NavigationLink(destination: DiffView()) {
                        RowLabel(title: "変更の差分",
                                 detail: "\(store.staged.count) 件を予約中",
                                 symbol: "arrow.left.arrow.right", color: .teal)
                    }
                }
            } header: {
                Text("状態")
            }
            .disabled(store.busy)

            Section {
                LabeledContent("プリセット", value: "\(Presets.all.count)件")
                LabeledContent("バックアップ", value: "\(store.backups.count)件")
            } footer: {
                Text("plistは外部に共有しないでください。")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("poth0le")
        .refreshable { await store.loadAndWait() }
        .confirmationDialog("最新のバックアップに戻しますか？",
                            isPresented: $confirmingRestore, titleVisibility: .visible) {
            Button("戻す", role: .destructive) { store.restoreLatestBackup() }
            Button("やめる", role: .cancel) {}
        } message: {
            Text("いまの状態は上書きされます。反映には再起動が必要です。")
        }
    }
}

// MARK: - Presets

struct PresetsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @State private var confirmingClear = false
    private var query: String { router.presetQuery }

    private func shown(_ category: String) -> [Preset] {
        Presets.all.filter {
            $0.category == category &&
            (query.isEmpty || $0.title.localizedCaseInsensitiveContains(query)
             || $0.subtitle.localizedCaseInsensitiveContains(query)
             || $0.detail.localizedCaseInsensitiveContains(query))
        }
    }
    private var anyShown: Bool { Presets.categories.contains { !shown($0).isEmpty } }

    var body: some View {
        List {
            if !anyShown {
                ContentUnavailableView.search(text: query)
                    .listRowBackground(Color.clear)
            }
            ForEach(Presets.categories, id: \.self) { category in
                if !shown(category).isEmpty {
                    Section(category) {
                        ForEach(shown(category)) { preset in
                            PresetRow(preset: preset)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("プリセット")
        .refreshable { await store.loadAndWait() }
        .searchable(text: $router.presetQuery, prompt: "プリセットを検索")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("全て外す", role: .destructive) { confirmingClear = true }
                    .disabled(!store.loaded)
            }
        }
        .confirmationDialog("全てのプリセットを外しますか？",
                            isPresented: $confirmingClear, titleVisibility: .visible) {
            Button("全て外す", role: .destructive) { store.stageRemoveAllPresets() }
            Button("やめる", role: .cancel) {}
        } message: {
            Text("予約として積まれます。適用するまでは変わりません。")
        }
    }
}

struct PresetRow: View {
    @EnvironmentObject var store: Store
    let preset: Preset
    var body: some View {
        PresetToggleRow(preset: preset,
                        isOn: Binding(get: { store.isPresetOn(preset) },
                                      set: { _ in store.togglePreset(preset) }),
                        disabled: !store.loaded)
    }
}

// MARK: - Field editor

struct FieldsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    private var query: String { router.fieldQuery }
    @State private var editingKey: String?
    @State private var editText = ""
    @State private var adding = false
    @State private var newKey = ""
    @State private var newValue = ""
    @State private var favoritesOnly = false
    @State private var confirmingDelete = false

    private var keys: [String] {
        var all = store.extra.keys.sorted()
        if favoritesOnly { all = all.filter { store.favoriteKeys.contains($0) } }
        return query.isEmpty ? all : all.filter {
            $0.localizedCaseInsensitiveContains(query)
            || (KnownKeys.names[$0]?.localizedCaseInsensitiveContains(query) ?? false)
        }
    }

    var body: some View {
        List {
            Section {
                HStack(spacing: 8) {
                    RowIcon(symbol: "star.fill", color: .yellow)
                    Text("お気に入りだけ表示")
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .layoutPriority(1)
                    Toggle("お気に入りだけ表示", isOn: $favoritesOnly)
                        .labelsHidden().fixedSize()
                        .accessibilityLabel("お気に入りだけ表示")
                }
            } footer: {
                if !store.loaded {
                    Text("まだ読み込めていません。ホームで「読み直す」を押してください。")
                }
            }

            if keys.isEmpty {
                ContentUnavailableView(
                    favoritesOnly ? "お気に入りはありません" : "キーが見つかりません",
                    systemImage: favoritesOnly ? "star" : "magnifyingglass",
                    description: Text(favoritesOnly
                        ? "行の星をタップすると追加できます。"
                        : "検索語を変えてみてください。"))
                    .listRowBackground(Color.clear)
            }

            Section {
                ForEach(keys, id: \.self) { key in
                    HStack(spacing: 8) {
                        Button {
                            editingKey = key
                            editText = Store.describe(store.extra[key])
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                if let known = KnownKeys.names[key] {
                                    Text(known).foregroundStyle(.primary)
                                        .lineLimit(1).truncationMode(.tail)
                                }
                                Text(key).font(.system(.footnote, design: .monospaced))
                                    .foregroundStyle(.secondary).lineLimit(1)
                                    .truncationMode(.middle)
                                Text(stagedDescription(key))
                                    .font(.caption)
                                    .foregroundStyle(store.staged[key] == nil
                                                     ? Color.secondary : Color.accentColor)
                                    .lineLimit(1).truncationMode(.tail)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(KnownKeys.names[key] ?? key)
                        .accessibilityValue(stagedDescription(key))
                        if Store.identityKeys.contains(key) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .foregroundStyle(.orange)
                                .accessibilityLabel("端末識別子キー")
                        }
                        Button {
                            store.toggleFavorite(key)
                        } label: {
                            Image(systemName: store.favoriteKeys.contains(key) ? "star.fill" : "star")
                                .foregroundStyle(store.favoriteKeys.contains(key) ? Color.yellow : Color.secondary)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(store.favoriteKeys.contains(key) ? "お気に入りから外す" : "お気に入りに追加")
                        .sensoryFeedback(.selection, trigger: store.favoriteKeys.contains(key))
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            store.stage(key: key, value: .remove)
                        } label: { Label("削除を予約", systemImage: "trash") }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("キー編集")
        .refreshable { await store.loadAndWait() }
        .searchable(text: $router.fieldQuery, prompt: "キー名・日本語名で検索")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { adding = true } label: {
                    Label("キーを追加", systemImage: "plus")
                }
                .disabled(!store.loaded)
            }
        }
        .sheet(isPresented: $adding) { addSheet }
        .sheet(item: Binding(get: { editingKey.map { KeyItem(id: $0) } },
                             set: { editingKey = $0?.id })) { item in
            editSheet(item.id)
        }
    }

    private var addSheet: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("キー名", text: $newKey).autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .font(.system(.body, design: .monospaced))
                    TextField("値", text: $newValue).autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                } footer: {
                    Text("数字は整数、true / false は真偽値、それ以外は文字列として書き込みます。")
                }
            }
            .navigationTitle("キーを追加")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { adding = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("予約する") {
                        store.stage(key: newKey.trimmingCharacters(in: .whitespaces),
                                    value: .set(parse(newValue)))
                        newKey = ""; newValue = ""; adding = false
                    }
                    .disabled(newKey.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func editSheet(_ key: String) -> some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("キー") {
                        Text(key).font(.system(.footnote, design: .monospaced))
                            .multilineTextAlignment(.trailing)
                            .textSelection(.enabled)
                    }
                    if let known = KnownKeys.names[key] {
                        LabeledContent("名前", value: known)
                    }
                    LabeledContent("現在の値", value: Store.describe(store.extra[key]))
                } footer: {
                    if Store.identityKeys.contains(key) {
                        Text("端末を識別するキーです。変えると不具合の原因になります。")
                    }
                }
                Section("新しい値") {
                    TextField("新しい値", text: $editText).autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }
                Section {
                    Button("削除を予約", role: .destructive) { confirmingDelete = true }
                }
            }
            .navigationTitle("キーを編集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { editingKey = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("予約する") {
                        store.stage(key: key, value: .set(parse(editText)))
                        editingKey = nil
                    }
                    .disabled(editText.trimmingCharacters(in: .whitespaces).isEmpty
                              || editText == Store.describe(store.extra[key]))
                }
            }
            .confirmationDialog("このキーの削除を予約しますか？",
                                isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("削除を予約", role: .destructive) {
                    store.stage(key: key, value: .remove); editingKey = nil
                }
                Button("やめる", role: .cancel) {}
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func stagedDescription(_ key: String) -> String {
        switch store.staged[key] {
        case .set(let value): return "予約中 → " + Store.describe(value)
        case .remove: return "予約中 → 削除"
        case nil: return Store.describe(store.extra[key])
        }
    }

    private func parse(_ text: String) -> Any {
        let t = text.trimmingCharacters(in: .whitespaces)
        if t == "true" { return NSNumber(value: true) }
        if t == "false" { return NSNumber(value: false) }
        if let i = Int64(t) { return NSNumber(value: i) }
        if let d = Double(t), t.contains(".") { return NSNumber(value: d) }
        return t
    }
}

struct KeyItem: Identifiable { let id: String }

// MARK: - Log / About

struct LogView: View {
    @EnvironmentObject var store: Store
    @State private var confirmingClear = false
    var body: some View {
        List {
            if store.log.isEmpty {
                ContentUnavailableView("ログはありません", systemImage: "terminal",
                                       description: Text("アクセス層の動作がここに記録されます。"))
                    .listRowBackground(Color.clear)
            }
            ForEach(Array(store.log.enumerated()), id: \.offset) { _, line in
                Text(line).font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("ログ")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    ShareLink(item: store.log.joined(separator: "\n")) {
                        Label("ログを共有", systemImage: "square.and.arrow.up")
                    }
                    Button(role: .destructive) { confirmingClear = true } label: {
                        Label("ログを消す", systemImage: "trash")
                    }
                } label: {
                    Label("その他", systemImage: "ellipsis.circle")
                }
                .disabled(store.log.isEmpty)
            }
        }
        .confirmationDialog("ログを消しますか？",
                            isPresented: $confirmingClear, titleVisibility: .visible) {
            Button("消す", role: .destructive) { store.log.removeAll() }
            Button("やめる", role: .cancel) {}
        }
    }
}

struct AboutView: View {
    @ObservedObject private var updates = UpdateChecker.shared
    @EnvironmentObject var store: Store
    private var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"
        return "\(v) (\(b))"
    }
    var body: some View {
        List {
            Section {
                VStack(spacing: 6) {
                    Image(systemName: "circle.dashed.inset.filled")
                        .font(.system(size: 34))
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 64, height: 64)
                        .background(Color.accentColor.opacity(0.12), in: .circle)
                        .accessibilityHidden(true)
                    Text("poth0le").font(.title3.bold())
                    Text("道路の穴ぼこから、端末を掘り直す。")
                        .font(.footnote).foregroundStyle(.secondary)
                    Text("バージョン \(version)")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 2, trailing: 0))
            }

            Section {
                NavigationLink(destination: SoftwareUpdateView()) {
                    HStack(spacing: 12) {
                        RowIcon(symbol: "gearshape.fill", color: .gray)
                        Text("ソフトウェアアップデート")
                            .frame(maxWidth: .infinity, alignment: .leading)
                        if updates.available != nil {
                            Circle().fill(.red).frame(width: 10, height: 10)
                                .accessibilityLabel("新しいバージョンがあります")
                        }
                    }
                }
            }

            Section {
                HStack(spacing: 8) {
                    Text("名前の由来").frame(maxWidth: .infinity, alignment: .leading)
                    InfoButton(title: "名前の由来",
                               message: "potholeは道路の穴ぼこ。誰もが避けて通る日常の嫌なものですが、脱獄界では「穴」こそが入口です。hotd0gやworse_queryのようなexploitの穴を通って端末を掘り直すアプリで、oを0に置き換える脱獄界のノリで名付けました。")
                }
                HStack(spacing: 8) {
                    Text("できること").frame(maxWidth: .infinity, alignment: .leading)
                    InfoButton(title: "できること",
                               message: "プリセット\(Presets.all.count)件、全キー編集、プロファイル、バックアップ、ファイルブラウザ、キャッシュ整理、電池・熱、FPS実測、AI案内など。すべてiPhone上だけで完結します。")
                }
                HStack(spacing: 8) {
                    Text("できないこと").frame(maxWidth: .infinity, alignment: .leading)
                    InfoButton(title: "できないこと",
                               message: "液晶パネルのリフレッシュレートは下げられません（60Hz固定・LTPOなし）。デーモン無効化とPosterBoardへの壁紙直接インストールは未対応です。電池の最大容量・サイクル数は取得できません。", caution: true)
                }
            }

            Section {
                HStack(spacing: 8) {
                    Text("クレジット").frame(maxWidth: .infinity, alignment: .leading)
                    InfoButton(title: "クレジット",
                               message: "UIとアプリ本体は新規実装です。MobileGestaltへのアクセス層はGestaltX（GPL-3.0、huamidev）の実装を参考に組み込んでいます。hotd0gはlostfnm、worse_queryはforcequitOS / Taj C、キー対応表はMGKeys / Nuggetを参照しました。Liquid GlassのUIパターンはGonzaloFuentes28/LiquidGlassCheatsheet（MIT）とsk1gl4a/LiquidGlass-SwiftUI-Showcase（MIT）を参考に公式APIで実装し、設定行コンポーネントはrryam/ErabiKit（MIT）を適応しています。")
                }
                SettingsValueRow(title: "バージョン", symbol: "info.circle.fill", color: .gray, value: version)
                SettingsValueRow(title: "ライセンス", symbol: "doc.text.fill", color: .gray, value: "GNU GPL v3")
                SettingsValueRow(title: "対応", symbol: "iphone", color: .gray, value: "iOS 26以降")
            } footer: {
                Text("自分の端末でのみ、自己責任で。plistは共有しないでください。")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("情報")
    }
}
