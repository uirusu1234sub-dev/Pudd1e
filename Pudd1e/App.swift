// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — SwiftUI interface in Apple's design language.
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

/// Row icon: an SF Symbol itself (Apple's internal system symbol,
/// the same glyphs shown in the SF Symbols app), centered in a
/// flat coloured rounded square like the Settings app. No
/// bundled app-icon pack, no
/// hand-drawn artwork. Geometry follows the iOS 27.1 Settings
/// measurements in sparrowcode/SettingsIconGenerator (MIT):
/// a 28pt plate with a ~17.4pt glyph (glyph/plate = 0.62),
/// scaled to DS.rowIcon so every row shares one size. The glyph
/// frame is the same square for every icon, alignment .center,
/// no offset, so the center of the symbol is the center of the
/// plate and wide glyphs are optically scaled to stay inside.
/// Light/dark follow the system; the symbol stays white.
enum IconColor {
    case blue, brown, cyan, gray, green, indigo, orange, pink, purple, red, teal, yellow
    var color: Color {
        switch self {
        case .blue: return .blue
        case .brown: return .brown
        case .cyan: return .cyan
        case .gray: return .gray
        case .green: return .green
        case .indigo: return .indigo
        case .orange: return .orange
        case .pink: return .pink
        case .purple: return .purple
        case .red: return .red
        case .teal: return .teal
        case .yellow: return .yellow
        }
    }
}

struct RowIcon: View {
    let symbol: String
    var color: IconColor = .cyan
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = DS.rowIcon
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.62 * glyphScale, weight: .semibold))
            .imageScale(.medium)
            .symbolRenderingMode(.monochrome)
            .foregroundStyle(.white)
            .frame(width: size, height: size, alignment: .center)
            .rowIconPlate(color: color.color,
                          cornerRadius: size * DS.rowIconRadiusRatio)
            .frame(width: size, height: size, alignment: .center)
            .fixedSize()
            .accessibilityHidden(true)
    }

    /// Optical corrections so wide SF Symbols stay inside the
    /// plate at the shared glyph size (same idea as
    /// SettingsIconGenerator's per-glyph scales, MIT).
    private var glyphScale: CGFloat {
        switch symbol {
        case "capsule.fill", "rectangle.stack.fill", "waveform",
             "battery.75percent", "car.fill", "speaker.wave.2.fill",
             "rectangle.3.group.fill", "person.crop.rectangle.stack.fill",
             "photo.on.rectangle.angled", "arrow.left.arrow.right",
             "sun.max.trianglebadge.exclamationmark.fill":
            return 0.82
        case "key.fill", "house.fill":
            return 0.9
        case "gearshape.fill", "gearshape.2.fill":
            return 1.05
        default:
            return 1
        }
    }
}

/// Title + optional detail, optionally led by a Settings-style icon.
struct RowLabel: View {
    let title: String
    var detail: String? = nil
    var symbol: String? = nil
    var color: IconColor = .cyan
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
func categoryColor(_ category: String) -> IconColor {
    if category == L("パック") { return .indigo }
    if category == L("常時表示") { return .purple }
    if category == L("ディスプレイ") { return .blue }
    if category == L("デバイス") { return .gray }
    if category == L("インテリジェンス") { return .pink }
    if category == L("上級者向け") { return .red }
    return .cyan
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
            Image(systemName: "info.circle")
                .font(.system(size: 21))
                .foregroundStyle(caution ? Color.orange : Color.accentColor)
                .frame(width: DS.infoWidth, height: DS.tapTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L("\(title)の説明"))
        .sheet(isPresented: $showing) {
            NavigationStack {
                List {
                    Section {
                        Label(title, systemImage: "info.circle.fill")
                            .font(.headline)
                            .foregroundStyle(caution ? Color.orange : Color.accentColor)
                        Text(message)
                            .fixedSize(horizontal: false, vertical: true)
                    } footer: {
                        if caution {
                            Text(L("適用後はリスプリングしてください。反映されない場合は端末を再起動し、合わなければオフに戻して適用してください。"))
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .navigationTitle(L("説明"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(L("閉じる")) { showing = false }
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
struct PresetToggleRow: View, Equatable {
    let preset: Preset
    let isOn: Bool
    var disabled = false
    var onToggle: () -> Void = {}

    static func == (lhs: PresetToggleRow, rhs: PresetToggleRow) -> Bool {
        lhs.preset.id == rhs.preset.id
            && lhs.preset.title == rhs.preset.title
            && lhs.isOn == rhs.isOn
            && lhs.disabled == rhs.disabled
    }
    var body: some View {
        HStack(spacing: DS.rowSpacing) {
            RowIcon(symbol: preset.symbol, color: categoryColor(preset.category))
            VStack(alignment: .leading, spacing: DS.textSpacing) {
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
            Toggle(preset.title, isOn: Binding(
                get: { isOn }, set: { _ in onToggle() }))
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
    @AppStorage("poth0le.language") private var languageRaw = AppLanguage.system.rawValue

    var body: some View {
        Group { contentWithApplyBar }
        .id(languageRaw) // rebuild the UI when the language changes
        .tint((AccentChoice(rawValue: accentRaw) ?? .cyan).color)
        .onAppear { store.loadExtras(); if !store.loaded { store.load() } }
        .task {
            await UpdateChecker.shared.checkOnLaunch()
        }
        .alert(store.respringPromptTitle ?? store.alertTitle,
               isPresented: Binding(
                   get: { store.message != nil || store.respringPromptMessage != nil },
                   set: { if !$0 { store.message = nil; store.respringPromptMessage = nil; store.respringPromptTitle = nil } })) {
            if store.respringPromptMessage != nil {
                Button(L("リスプリング")) {
                    store.respringPromptMessage = nil
                    store.respringPromptTitle = nil
                    store.showingRespring = true
                }
                Button(L("あとで"), role: .cancel) {
                    store.respringPromptMessage = nil
                    store.respringPromptTitle = nil
                }
            } else {
                Button("OK") { store.message = nil }
            }
        } message: { Text(store.respringPromptMessage ?? store.message ?? "") }
        .fullScreenCover(isPresented: $store.showingRespring) {
            NeoSpringView()
        }
    }

    @ViewBuilder
    private var contentWithApplyBar: some View {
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

    private var tabs: some View {
        // The tab bar itself is the system Liquid Glass tab bar
        // (native TabView): floating glass capsule, selected-tab
        // glass pill, minimize on scroll, bottom accessory. No
        // GitHub imitation can match the real material, so the
        // patterns from GonzaloFuentes28/LiquidGlassCheatsheet
        // (MIT) and sk1gl4a/LiquidGlass-SwiftUI-Showcase (MIT) are
        // implemented with the official APIs only. Tab icons are
        // SF Symbols (filled variants, as Apple uses in tab bars),
        // rendered by the system at one size, centered.
        TabView(selection: $router.tab) {
            Tab(value: 0) {
                NavigationStack { HomeView() }
            } label: {
                Label(L("ホーム"), systemImage: "house.fill")
            }
            Tab(value: 1) {
                NavigationStack(path: $router.presetsPath) {
                    PresetsView()
                        .navigationDestination(for: PresetRoute.self) { route in
                            switch route {
                            case .keys: FieldsView()
                            }
                        }
                }
            } label: {
                Label(L("プリセット"), systemImage: "slider.horizontal.3")
            }
            .badge(store.staged.count)
            Tab(value: 2) {
                ToolsView()
            } label: {
                Label(L("ツール"), systemImage: "wrench.and.screwdriver.fill")
            }
            Tab(value: 3) {
                NavigationStack { BackupsView() }
            } label: {
                Label(L("バックアップ"), systemImage: "clock.arrow.circlepath")
            }
            Tab(value: 4) {
                NavigationStack { AboutView() }
            } label: {
                Label(L("情報"), systemImage: "info.circle.fill")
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
    @State private var showingChanges = false
    private var inline: Bool { placement == .inline }
    var body: some View {
        HStack(spacing: DS.rowSpacing) {
            Button { showingChanges = true } label: {
                HStack(spacing: 4) {
                    Text(inline ? L("\(store.staged.count) 件") : L("変更 \(store.staged.count) 件"))
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    Image(systemName: "chevron.up")
                        .font(.caption2.weight(.semibold))
                }
            }
            .buttonStyle(.plain)
            .fixedSize()
            .accessibilityLabel(L("変更の一覧を見る"))
            Spacer(minLength: 0)
            if inline {
                Button { store.clearStaged() } label: {
                    Image(systemName: "arrow.uturn.backward")
                }
                .accessibilityLabel(L("取り消す"))
                .disabled(store.busy)
            } else {
                Button(L("取り消す")) { store.clearStaged() }
                    .applyBarSecondary()
                    .disabled(store.busy)
            }
            Button {
                confirming = true
            } label: {
                if store.busy { ProgressView() } else { Text(L("適用する")).bold() }
            }
            .applyBarPrimary()
            .disabled(store.busy || !store.loaded)
        }
        .padding(.horizontal, 6)
        .sheet(isPresented: $showingChanges) {
            NavigationStack {
                StagedChangesView()
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(L("閉じる")) { showingChanges = false }
                        }
                    }
            }
            .environmentObject(store)
        }
        .sensoryFeedback(.selection, trigger: store.staged.count)
        .confirmationDialog(L("変更を適用しますか？"),
                            isPresented: $confirming, titleVisibility: .visible) {
            Button(L("\(store.staged.count) 件を適用する")) { store.apply() }
            Button(L("キャンセル"), role: .cancel) {}
        } message: {
            Text(L("適用前に自動でバックアップします。適用後はリスプリングしてください。反映されない場合は端末を再起動してください。"))
        }
    }
}

/// App settings, opened from the round Liquid Glass button that
/// stays at the top-right on every tab: language, the dangerous
/// Gestalt key editing switch, and appearance.
/// Round Liquid Glass settings button shown only on tab root screens
/// (where the bottom tab bar is present). It is attached to each tab's
/// root list, so pushed sub-screens never show it and it cannot
/// overlap their toolbar buttons.
struct TabRootSettingsButton: ViewModifier {
    @EnvironmentObject var store: Store
    @State private var showingSettings = false
    func body(content: Content) -> some View {
        content
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingSettings = true } label: {
                        Image(systemName: "gearshape.fill")
                    }
                    .accessibilityLabel(L("設定"))
                }
            }
            .sheet(isPresented: $showingSettings) { SettingsSheet().environmentObject(store) }
    }
}

extension View {
    func tabRootSettingsButton() -> some View {
        modifier(TabRootSettingsButton())
    }
}

/// Conditional variant for views reused both as a tab root and as a
/// pushed sub-screen (Backups): the button only appears at the root.
struct TabRootSettingsButtonIf: ViewModifier {
    let enabled: Bool
    init(_ enabled: Bool) { self.enabled = enabled }
    func body(content: Content) -> some View {
        if enabled {
            content.tabRootSettingsButton()
        } else {
            content
        }
    }
}

struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var store: Store
    @AppStorage("poth0le.allowDangerousKeys") private var allowDangerousKeys = false
    var body: some View {
        NavigationStack {
            List {
                LanguagePickerSection()
                AccessRouteSection()
                Section {
                    LabeledContent(L("対応"), value: L("iOS 26以降"))
                }
                Section {
                    Toggle(L("危険なGestaltキーの編集を有効化"), isOn: $allowDangerousKeys)
                } header: {
                    Text(L("安全"))
                } footer: {
                    Text(L("個別設定を編集できるようにします。端末識別子などの危険なキーも切り替えられるようになるため、通常はオフのままにしてください。"))
                }
                Section {
                    NavigationLink(destination: AppearanceView()) {
                        RowLabel(title: L("外観"), detail: L("アクセントカラー"),
                                 symbol: "paintbrush.fill", color: .purple)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(L("設定"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("完了")) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

// MARK: - Home

struct HomeView: View {
    @ObservedObject private var updates = UpdateChecker.shared
    @EnvironmentObject var store: Store
    @State private var confirmingRestore = false

    var body: some View {
        List {
            if let update = updates.available {
                Section {
                    NavigationLink(destination: SoftwareUpdateView()) {
                        RowLabel(title: L("Pudd1e \(update.version) が利用可能です"),
                                 detail: L("ソフトウェアアップデート"),
                                 symbol: "gearshape.fill", color: .red)
                    }
                }
            }

            Section {
                HStack(spacing: 12) {
                    RowIcon(symbol: store.loaded ? "checkmark.seal.fill" : "exclamationmark.triangle.fill",
                            color: store.loaded ? .green : .orange)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.loaded ? L("読み込み済み") : L("読み込めていません"))
                        Text(store.loaded
                             ? L("キー \(store.extra.count) 件 · 適用後はリスプリングしてください")
                             : L("署名にはApp Groupが必要です"))
                            .font(.footnote).foregroundStyle(.secondary)
                            .lineLimit(1).truncationMode(.tail)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .layoutPriority(1)
                    if store.busy { ProgressView() }
                }
                SettingsActionRow(title: L("再読み込み"),
                                  symbol: "arrow.clockwise",
                                  color: .blue) { store.load() }
                SettingsActionRow(title: L("今すぐバックアップを作成"),
                                  symbol: "clock.arrow.circlepath",
                                  color: .green) { store.createManualBackup() }
                    .disabled(store.busy)
                SettingsActionRow(title: L("最新のバックアップから復元"),
                                  symbol: "clock.arrow.circlepath", color: .green,
                                  role: .destructive) { confirmingRestore = true }
                    .disabled(!store.backups.contains { $0.kind == .mobileGestalt })
                RespringActionRow()
            } header: {
                Text(L("状態"))
            }
            .disabled(store.busy)

            Section {
                LabeledContent(L("プリセット"), value: L("\(Presets.all.count)件"))
                LabeledContent(L("バックアップ"), value: L("\(store.backups.count)件"))
            } footer: {
                Text(L("MobileGestaltのplistは、外部に共有しないでください。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Pudd1e")
        .tabRootSettingsButton()
        .refreshable { await store.loadAndWait() }
        .confirmationDialog(L("最新のバックアップから復元しますか？"),
                            isPresented: $confirmingRestore, titleVisibility: .visible) {
            Button(L("復元"), role: .destructive) { store.restoreLatestBackup() }
            Button(L("キャンセル"), role: .cancel) {}
        } message: {
            Text(L("現在の状態は上書きされます。復元後はリスプリングしてください。反映されない場合は端末を再起動してください。"))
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
    /// The always-render Dynamic Island setting lives with the
    /// Dynamic Island presets, in the display section.
    private var islandShown: Bool {
        query.isEmpty
            || L("Dynamic Islandを常に描画").localizedCaseInsensitiveContains(query)
            || L("何も表示されていないときもDynamic Islandを描画").localizedCaseInsensitiveContains(query)
    }

    private var islandRow: some View {
        IslandToggleRow()
    }

    private func choiceGroups(in category: String,
                              shownPresets: [Preset]) -> [String] {
        var seen: [String] = []
        for preset in shownPresets {
            if let group = preset.group, !seen.contains(group) { seen.append(group) }
        }
        return seen
    }

    private func choiceRow(group: String, category: String) -> some View {
        let options = Presets.all.filter { $0.category == category && $0.group == group }
        let current = options.first { store.isPresetOn($0) }?.id ?? ""
        return HStack(spacing: DS.rowSpacing) {
            RowIcon(symbol: options.first?.symbol ?? "globe",
                    color: categoryColor(category))
            Picker(group, selection: Binding(
                get: { current },
                set: { newID in
                    for option in options where option.id != newID && store.isPresetOn(option) {
                        store.togglePreset(option)
                    }
                    if let chosen = options.first(where: { $0.id == newID }),
                       !store.isPresetOn(chosen) {
                        store.togglePreset(chosen)
                    }
                })) {
                Text(L("変更しない")).tag("")
                ForEach(options) { option in
                    Text(option.title).tag(option.id)
                }
            }
            .disabled(!store.loaded)
        }
    }

    var body: some View {
        // Filter once per pass instead of re-filtering every
        // category for every section check while scrolling.
        let shownByCategory: [String: [Preset]] = Dictionary(
            uniqueKeysWithValues: Presets.categories.map { ($0, shown($0)) })
        let anyShownNow = shownByCategory.values.contains { !$0.isEmpty }
            || islandShown
        List {
            if !anyShownNow {
                ContentUnavailableView.search(text: query)
                    .listRowBackground(Color.clear)
            }
            // Packs live one level down: the first screen only
            // shows the entry, the pack list itself is inside.
            if !(shownByCategory[L("パック")] ?? []).isEmpty {
                Section {
                    NavigationLink(destination: PackPresetsView()) {
                        RowLabel(title: L("パック"),
                                 detail: L("まとめて切り替える設定"),
                                 symbol: "shippingbox.fill", color: .indigo)
                    }
                }
            }
            ForEach(Presets.categories.filter { $0 != L("パック") }, id: \.self) { category in
                let categoryPresets = shownByCategory[category] ?? []
                if !categoryPresets.isEmpty
                    || (category == L("ディスプレイ") && islandShown) {
                    Section(category) {
                        ForEach(categoryPresets.filter { $0.group == nil }) { preset in
                            PresetRow(preset: preset)
                            if preset.id == "dynamicIsland" && islandShown {
                                islandRow
                            }
                        }
                        if category == L("ディスプレイ") && islandShown
                            && !categoryPresets.contains(where: { $0.id == "dynamicIsland" }) {
                            islandRow
                        }
                        ForEach(choiceGroups(in: category,
                                             shownPresets: categoryPresets),
                                id: \.self) { group in
                            choiceRow(group: group, category: category)
                        }
                    }
                }
            }
            Section {
                NavigationLink(value: PresetRoute.keys) {
                    RowLabel(title: L("キー編集"),
                             detail: L("全キーの編集"),
                             symbol: "key.fill", color: .yellow)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("プリセット"))
        .tabRootSettingsButton()
        .refreshable { await store.loadAndWait() }
        .searchable(text: $router.presetQuery, prompt: L("プリセットを検索"))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 12) {
                    RespringToolbarButton()
                    Button(L("すべて解除"), role: .destructive) { confirmingClear = true }
                        .disabled(!store.loaded)
                }
            }
        }
        .confirmationDialog(L("全てのプリセットを外しますか？"),
                            isPresented: $confirmingClear, titleVisibility: .visible) {
            Button(L("すべて解除"), role: .destructive) { store.stageRemoveAllPresets() }
            Button(L("キャンセル"), role: .cancel) {}
        } message: {
            Text(L("予約として積まれます。適用するまでは変わりません。"))
        }
    }
}

/// All packs, one level below the presets screen. Same rows,
/// same on/off and staging flow as before.
struct PackPresetsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    private var packs: [Preset] {
        let query = router.presetQuery
        return Presets.all.filter {
            $0.category == L("パック") &&
            (query.isEmpty || $0.title.localizedCaseInsensitiveContains(query)
             || $0.subtitle.localizedCaseInsensitiveContains(query)
             || $0.detail.localizedCaseInsensitiveContains(query))
        }
    }
    var body: some View {
        List {
            if packs.isEmpty {
                ContentUnavailableView.search(text: router.presetQuery)
                    .listRowBackground(Color.clear)
            }
            Section {
                ForEach(packs) { preset in
                    PresetRow(preset: preset)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("パック"))
        .refreshable { await store.loadAndWait() }
    }
}

struct PresetRow: View {
    @EnvironmentObject var store: Store
    let preset: Preset
    var body: some View {
        PresetToggleRow(preset: preset,
                        isOn: store.isPresetOn(preset),
                        disabled: !store.loaded,
                        onToggle: { store.togglePreset(preset) })
            .equatable()
    }
}

// MARK: - Individual settings

/// Every Gestalt item, from Tools > Management. Only boolean values
/// get a toggle; strings and numbers are edited by typing, with
/// the current value shown first. Each row reflects the value
/// read from the current Gestalt when the screen opens.
struct IndividualSettingsView: View {
    @EnvironmentObject var store: Store
    @AppStorage("poth0le.allowDangerousKeys") private var allowDangerousKeys = false
    @State private var query = ""
    @State private var editingKey: String?
    @State private var editText = ""
    @State private var editError = false

    private var allKeys: [String] {
        var keys = Set(store.extra.keys)
        keys.formUnion(KnownKeys.names.keys)
        for preset in Presets.all { keys.formUnion(preset.values.keys) }
        return keys.sorted {
            (KnownKeys.names[$0] ?? $0) < (KnownKeys.names[$1] ?? $1)
        }
    }

    private func matches(_ key: String) -> Bool {
        query.isEmpty
            || key.localizedCaseInsensitiveContains(query)
            || (KnownKeys.names[key]?.localizedCaseInsensitiveContains(query) ?? false)
            || (detail(for: key).localizedCaseInsensitiveContains(query))
    }

    private var knownKeys: [String] {
        allKeys.filter { KnownKeys.names[$0] != nil && matches($0) }
    }
    private var otherKeys: [String] {
        allKeys.filter { KnownKeys.names[$0] == nil && matches($0) }
    }

    private func detail(for key: String) -> String {
        if let preset = Presets.all.first(where: { $0.values[key] != nil }) {
            return preset.detail
        }
        return L("現在の値：") + Store.describe(store.effectiveValue(for: key))
    }

    var body: some View {
        List {
            if !allowDangerousKeys {
                Section {
                    HStack(spacing: DS.rowSpacing) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                        Text(L("危険なGestalt編集が有効化されていません。設定で「危険なGestaltキーの編集を有効化」をオンにするまで、個別設定は編集できません。"))
                            .foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            Section {
                Text(L("現在のGestaltを読み取って、各項目の値を表示しています。ブール値はトグル、文字列と数値はタップして入力できます。変更は予約として積まれ、適用するまでは変わりません。"))
                    .font(.footnote).foregroundStyle(.secondary)
            }
            if knownKeys.isEmpty && otherKeys.isEmpty {
                ContentUnavailableView.search(text: query)
                    .listRowBackground(Color.clear)
            }
            if !knownKeys.isEmpty {
                Section(L("既知の項目")) {
                    ForEach(knownKeys, id: \.self) { row($0) }
                }
            }
            if !otherKeys.isEmpty {
                Section(L("その他の項目")) {
                    ForEach(otherKeys, id: \.self) { row($0) }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("個別設定"))
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await store.loadAndWait() }
        .searchable(text: $query, prompt: L("個別設定を検索"))
        .onAppear { if !store.loaded { store.load() } }
        .alert(editingKey.map { KnownKeys.names[$0] ?? $0 } ?? "",
               isPresented: Binding(get: { editingKey != nil },
                                    set: { if !$0 { editingKey = nil } })) {
            TextField(L("値を入力"), text: $editText)
                .keyboardType(editingIsNumber ? .numberPad : .default)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .onChange(of: editText) { newValue in
                    // Numeric items accept digits only: strip
                    // anything else, including pasted text.
                    guard editingIsNumber else { return }
                    let digits = Self.digitsOnly(newValue)
                    if digits != newValue { editText = digits }
                }
            Button(L("保存")) {
                if let key = editingKey,
                   store.stageEditedValue(key: key, text: editText) {
                    editingKey = nil
                } else {
                    editError = true
                }
            }
            Button(L("キャンセル"), role: .cancel) { editingKey = nil }
        } message: {
            Text(editError
                 ? L("入力した値を確認してください。数値の項目には数値を入力してください。空欄では保存できません。")
                 : L("現在の値が入っています。保存すると予約として積まれ、適用するまでは変わりません。"))
        }
    }

    private var editingIsNumber: Bool {
        editingKey.map { store.valueKind(for: $0) } == .number
    }

    /// Keeps only ASCII digits, so a numeric field can never
    /// hold letters, signs, or punctuation.
    static func digitsOnly(_ text: String) -> String {
        String(text.filter { $0.isASCII && $0.isNumber })
    }

    private func beginEditing(_ key: String) {
        editError = false
        if let value = store.effectiveValue(for: key) {
            editText = (value as? String) ?? Store.describe(value)
        } else {
            editText = ""
        }
        if store.valueKind(for: key) == .number {
            editText = Self.digitsOnly(editText)
        }
        editingKey = key
    }

    private func editingDisabled(_ key: String) -> Bool {
        !allowDangerousKeys || !store.loaded
    }

    private func row(_ key: String) -> some View {
        HStack(spacing: DS.rowSpacing) {
            RowIcon(symbol: Store.identityKeys.contains(key)
                        ? "exclamationmark.triangle.fill" : "slider.horizontal.3",
                    color: Store.identityKeys.contains(key) ? .orange : .indigo)
            VStack(alignment: .leading, spacing: DS.textSpacing) {
                Text(KnownKeys.names[key] ?? key)
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                Text(L("現在の値：") + Store.describe(store.effectiveValue(for: key)))
                    .font(.footnote).foregroundStyle(.secondary)
                    .lineLimit(1).truncationMode(.tail)
                Text(key)
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1).truncationMode(.middle)
                if Store.identityKeys.contains(key) && allowDangerousKeys {
                    Text(L("端末識別子です。切り替えると端末の識別に影響することがあります。"))
                        .font(.footnote).foregroundStyle(.red)
                } else if allowDangerousKeys && store.valueKind(for: key) == .other {
                    Text(L("この値の種類はここでは編集できません。「キー編集」で変更できます。"))
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .layoutPriority(1)
            InfoButton(title: KnownKeys.names[key] ?? key,
                       message: detail(for: key),
                       caution: Store.identityKeys.contains(key))
            switch store.valueKind(for: key) {
            case .boolean:
                Toggle(KnownKeys.names[key] ?? key,
                       isOn: Binding(get: { store.isKeyOn(key) },
                                     set: { _ in store.toggleKey(key) }))
                    .labelsHidden().fixedSize()
                    .disabled(editingDisabled(key))
                    .accessibilityLabel(KnownKeys.names[key] ?? key)
                    .sensoryFeedback(.selection, trigger: store.isKeyOn(key))
            case .string, .number:
                Button { beginEditing(key) } label: {
                    HStack(spacing: 4) {
                        Text(Store.describe(store.effectiveValue(for: key)))
                            .lineLimit(1).truncationMode(.middle)
                        Image(systemName: "pencil")
                            .font(.footnote)
                    }
                    .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: 150, alignment: .trailing)
                .disabled(editingDisabled(key))
                .opacity(editingDisabled(key) ? 0.45 : 1)
                .accessibilityLabel((KnownKeys.names[key] ?? key) + " " + L("値を編集"))
            case .other:
                EmptyView()
            }
        }
    }
}

// MARK: - Field editor

struct FieldsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    private var query: String { router.fieldQuery }
    @State private var editingKey: String?
    @State private var editText = ""
    @State private var editKind: Store.ValueKind = .string
    @State private var editBool = false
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
                    Text(L("お気に入りだけ表示"))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .layoutPriority(1)
                    Toggle(L("お気に入りだけ表示"), isOn: $favoritesOnly)
                        .labelsHidden().fixedSize()
                        .accessibilityLabel(L("お気に入りだけ表示"))
                }
            } footer: {
                if !store.loaded {
                    Text(L("読み込めていません。ホームで「再読み込み」を押してください。"))
                }
            }

            if keys.isEmpty {
                ContentUnavailableView(
                    favoritesOnly ? L("お気に入りはありません") : L("キーが見つかりません"),
                    systemImage: favoritesOnly ? "star" : "magnifyingglass",
                    description: Text(favoritesOnly
                        ? L("行の星をタップすると追加できます。")
                        : L("検索条件を変更してください。")))
                    .listRowBackground(Color.clear)
            }

            Section {
                ForEach(keys, id: \.self) { key in
                    HStack(spacing: 8) {
                        Button {
                            beginEditing(key)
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
                                .accessibilityLabel(L("端末識別子キー"))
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
                        .accessibilityLabel(store.favoriteKeys.contains(key) ? L("お気に入りから外す") : L("お気に入りに追加"))
                        .sensoryFeedback(.selection, trigger: store.favoriteKeys.contains(key))
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            store.stage(key: key, value: .remove)
                        } label: { Label(L("削除を予約"), systemImage: "trash") }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("キー編集"))
        .refreshable { await store.loadAndWait() }
        .searchable(text: $router.fieldQuery, prompt: L("キー名・日本語名で検索"))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { adding = true } label: {
                    Label(L("キーを追加"), systemImage: "plus")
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
                    TextField(L("キー名"), text: $newKey).autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .font(.system(.body, design: .monospaced))
                    TextField(L("値"), text: $newValue).autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                } footer: {
                    Text(L("数字は整数、true / false は真偽値、それ以外は文字列として書き込みます。"))
                }
            }
            .navigationTitle(L("キーを追加"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("キャンセル")) { adding = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("予約する")) {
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
                    LabeledContent(L("キー")) {
                        Text(key).font(.system(.footnote, design: .monospaced))
                            .multilineTextAlignment(.trailing)
                            .textSelection(.enabled)
                    }
                    if let known = KnownKeys.names[key] {
                        LabeledContent(L("名前"), value: known)
                    }
                    LabeledContent(L("現在の値"), value: Store.describeWithKind(store.extra[key]))
                } footer: {
                    if Store.identityKeys.contains(key) {
                        Text(L("端末を識別するキーです。変えると不具合の原因になります。"))
                    }
                }
                Section(L("値の種類")) {
                    Picker(L("値の種類"),
                           selection: Binding(get: { editKind },
                                              set: { convertKind(to: $0) })) {
                        Text(Store.ValueKind.string.label).tag(Store.ValueKind.string)
                        Text(Store.ValueKind.number.label).tag(Store.ValueKind.number)
                        Text(Store.ValueKind.boolean.label).tag(Store.ValueKind.boolean)
                        if Store.valueKind(of: store.extra[key]) == .other {
                            Text(Store.ValueKind.other.label).tag(Store.ValueKind.other)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .accessibilityLabel(L("値の種類"))
                }
                Section {
                    switch editKind {
                    case .boolean:
                        Toggle(L("新しい値"), isOn: $editBool)
                    case .number:
                        TextField(L("新しい値"), text: $editText)
                            .keyboardType(.numberPad)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .onChange(of: editText) { newValue in
                                // Numeric values accept digits only:
                                // strip anything else, including
                                // pasted text.
                                let digits = IndividualSettingsView.digitsOnly(newValue)
                                if digits != newValue { editText = digits }
                            }
                    case .string:
                        TextField(L("新しい値"), text: $editText).autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                    case .other:
                        LabeledContent(L("新しい値"),
                                       value: Store.describeWithKind(store.extra[key]))
                    }
                } header: {
                    Text(L("新しい値"))
                } footer: {
                    if editKind == .other {
                        Text(L("この種類の値はそのまま保持されます。文字列・数値・ブール値に変更できます。"))
                    }
                }
                Section {
                    Button(L("削除を予約"), role: .destructive) { confirmingDelete = true }
                }
            }
            .navigationTitle(L("キーを編集"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("キャンセル")) { editingKey = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("予約する")) {
                        if let value = editedValue(key) {
                            store.stage(key: key, value: .set(value))
                        }
                        editingKey = nil
                    }
                    .disabled(!canReserve(key))
                }
            }
            .confirmationDialog(L("このキーの削除を予約しますか？"),
                                isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button(L("削除を予約"), role: .destructive) {
                    store.stage(key: key, value: .remove); editingKey = nil
                }
                Button(L("キャンセル"), role: .cancel) {}
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    /// Opens the editor on the value currently in effect (the
    /// staged value when one is reserved), keeping its kind.
    private func beginEditing(_ key: String) {
        let base = store.effectiveValue(for: key) ?? store.extra[key]
        editKind = Store.valueKind(of: base)
        switch editKind {
        case .boolean:
            editBool = (base as? NSNumber)?.boolValue ?? false
            editText = editBool ? "true" : "false"
        case .number:
            editText = IndividualSettingsView.digitsOnly(Store.describe(base))
            editBool = editText != "0" && !editText.isEmpty
        case .string:
            editText = (base as? String) ?? Store.describe(base)
            editBool = Self.truthy(editText)
        case .other:
            editText = ""
            editBool = true
        }
        editingKey = key
    }

    /// Changes the kind being edited, carrying the current
    /// value over as far as it can be represented.
    private func convertKind(to newKind: Store.ValueKind) {
        guard newKind != editKind else { return }
        switch (editKind, newKind) {
        case (.boolean, .string):
            editText = editBool ? "true" : "false"
        case (.boolean, .number):
            editText = editBool ? "1" : "0"
        case (.string, .boolean), (.number, .boolean):
            editBool = Self.truthy(editText)
        case (.string, .number):
            editText = IndividualSettingsView.digitsOnly(editText)
        case (.other, .string), (.other, .number):
            editText = ""
        case (.other, .boolean):
            editBool = true
        default:
            break   // number to string keeps the digits;
                    // back to other keeps the original value
        }
        editKind = newKind
    }

    private static func truthy(_ text: String) -> Bool {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if t.isEmpty || t == "false" || t == "0" { return false }
        if let number = Int64(t) { return number != 0 }
        return true
    }

    /// The value as edited, in the selected kind. Nil when the
    /// input is not usable yet (empty, or a number too large).
    private func editedValue(_ key: String) -> Any? {
        switch editKind {
        case .boolean:
            return NSNumber(value: editBool)
        case .number:
            guard !editText.isEmpty,
                  editText.allSatisfy({ $0.isASCII && $0.isNumber }),
                  let number = Int64(editText) else { return nil }
            return NSNumber(value: number)
        case .string:
            let trimmed = editText.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        case .other:
            return store.extra[key]
        }
    }

    /// Reserving is possible when the edited value differs —
    /// in value or in kind — from what is already in effect.
    private func canReserve(_ key: String) -> Bool {
        guard let value = editedValue(key) else { return false }
        switch store.staged[key] {
        case .set(let staged):
            return !Store.sameValueAndKind(value, staged)
        case .remove:
            return true
        case nil:
            return !Store.sameValueAndKind(value, store.extra[key])
        }
    }

    private func stagedDescription(_ key: String) -> String {
        switch store.staged[key] {
        case .set(let value): return L("予約中 → ") + Store.describeWithKind(value)
        case .remove: return L("予約中 → 削除")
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
                ContentUnavailableView(L("ログはありません"), systemImage: "terminal",
                                       description: Text(L("アクセス層の動作がここに記録されます。")))
                    .listRowBackground(Color.clear)
            }
            ForEach(Array(store.log.enumerated()), id: \.offset) { _, line in
                Text(line).font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("ログ"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    ShareLink(item: store.log.joined(separator: "\n")) {
                        Label(L("ログを共有"), systemImage: "square.and.arrow.up")
                    }
                    Button(role: .destructive) { confirmingClear = true } label: {
                        Label(L("ログを消す"), systemImage: "trash")
                    }
                } label: {
                    Label(L("その他"), systemImage: "ellipsis.circle")
                }
                .disabled(store.log.isEmpty)
            }
        }
        .confirmationDialog(L("記録を削除しますか？"),
                            isPresented: $confirmingClear, titleVisibility: .visible) {
            Button(L("削除"), role: .destructive) { store.log.removeAll() }
            Button(L("キャンセル"), role: .cancel) {}
        }
    }
}

struct AboutView: View {
    @ObservedObject private var updates = UpdateChecker.shared
    @EnvironmentObject var store: Store

    /// Displayed version only. The build number stays internal and
    /// is used solely for software-update detection.
    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
    }
    var body: some View {
        List {
            Section {
                VStack(spacing: 6) {
                    Image(systemName: "circle.dashed.inset.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(Color.accentColor)
                        .frame(width: DS.emblem, height: DS.emblem)
                        .background(Color.accentColor.opacity(0.12), in: .circle)
                        .accessibilityHidden(true)
                    Text("Pudd1e").font(.title3.bold())
                    Text(L("iPhoneのためのカスタマイズアプリです。"))
                        .font(.footnote).foregroundStyle(.secondary)
                    Text(L("バージョン \(version)"))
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
                        Text(L("ソフトウェアアップデート"))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        if updates.available != nil {
                            Circle().fill(.red).frame(width: 10, height: 10)
                                .accessibilityLabel(L("新しいバージョンがあります"))
                        }
                    }
                }
            }

            Section {
                VStack(alignment: .leading, spacing: DS.textSpacing) {
                    Text(L("ご利用いただける機能"))
                    Text(L("プリセット\(Presets.all.count)件、全キーの編集、プロファイル、バックアップ、リスプリング、ファイルの閲覧、キャッシュの削除などをご利用いただけます。すべてiPhone上で完結します。"))
                        .font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Section {
                VStack(alignment: .leading, spacing: DS.textSpacing) {
                    Text(L("クレジット"))
                    Text(L("UIとアプリ本体は、新規に実装しています。MobileGestaltへのアクセス層は、GestaltX（GPL-3.0、huamidev）の実装を参考にしています。hotd0gはlostfnm、worse_queryはforcequitOS / Taj C、キー対応表はMGKeys / Nuggetを参照しました。Liquid GlassのUIパターンは、GonzaloFuentes28/LiquidGlassCheatsheet（MIT）およびsk1gl4a/LiquidGlass-SwiftUI-Showcase（MIT）を参考に、公式APIで実装しています。設定行のコンポーネントは、rryam/ErabiKit（MIT）を適応しています。設定項目とタブのアイコンは、AppleのSF Symbols（iOS 27のシステムシンボル）そのものを使用しています。配置の寸法は、sparrowcode/SettingsIconGenerator（MIT）のiOS 27.1設定アプリ実測値を参考にしています。シンボル名の確認には、Nirma/SFSymbol（MIT、SF Symbols 27.3収録）およびRspoon3/SFSymbols（MIT）を参照しました。リスプリングはNeoSpring（neonmodder123の手法、skadz108のSwift実装、rooootdevのプロジェクト）を使用し、Nouvborne/KetamineおよびGestaltXのGPL-3.0実装を適応しています。Dynamic Islandを常に描画する設定のキーは、SamaeおよびNugget（GPL-3.0）のカタログを参照しました。"))
                        .font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                SettingsValueRow(title: L("バージョン"),
                                 symbol: "info.circle.fill", color: .gray,
                                 value: version)
                SettingsValueRow(title: L("ライセンス"), symbol: "doc.text.fill", color: .gray,
                                 value: "GNU GPL v3")
                SettingsValueRow(title: L("対応"), symbol: "iphone", color: .gray,
                                 value: L("iOS 26以降"))
                SettingsValueRow(title: L("製作者"), symbol: "person.fill", color: .gray,
                                 value: L("プラネット・マンティス"))
            } footer: {
                Text(L("ご自身の端末でのみご利用ください。MobileGestaltのplistは、外部に共有しないでください。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("情報"))
        .tabRootSettingsButton()
    }
}
