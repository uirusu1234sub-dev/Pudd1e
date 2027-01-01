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
/// gradient coloured rounded square like the Settings app. No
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
            // Official glyph and weight unchanged. Only the
            // thinner layers' opacity is raised a little
            // (palette layers at 1.0 / 0.62 / 0.38 instead of
            // the system's hierarchical reduction) so the
            // white symbol reads slightly more clearly on its
            // plate, which keeps the plain system colour.
            // Gradient colour rendering stays as elsewhere.
            .font(.system(size: size * 0.62 * glyphScale, weight: .semibold))
            .imageScale(.medium)
            .symbolRenderingMode(.palette)
            .symbolColorRenderingMode(.gradient)
            .foregroundStyle(.white,
                             .white.opacity(0.62),
                             .white.opacity(0.38))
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
    if category == L("機種偽装") { return .teal }
    if category == L("上級者向け") { return .red }
    if category == CL("端末識別子", "Device Identity", "设备标识", "Identidad del dispositivo") { return .orange }
    if category == CL("既知の項目", "Known Items", "已知项目", "Elementos conocidos") { return .cyan }
    if category == CL("その他の項目", "Other Items", "其他项目", "Otros elementos") { return .gray }
    return .cyan
}

/// "!" / "i" in a circle, like Erosion's PlainToggle info button.
/// Caution items use the exclamation mark itself, so they can be
/// told apart by shape, not by colour alone.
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
            Image(systemName: caution ? "exclamationmark.circle" : "info.circle")
                .font(.system(size: 21))
                .foregroundStyle(caution ? Color.orange : Color.accentColor)
                .frame(width: DS.infoWidth, height: DS.tapTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(caution ? L("注意：") + L("\(title)の説明")
                                     : L("\(title)の説明"))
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
                // body text on white is low-contrast. The "!" button
                // (shape and colour) carries the warning.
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
    @ObservedObject private var shareReceiver =
        Pudd1eShareReceiver.shared
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @AppStorage("poth0le.accent") private var accentRaw = AccentChoice.cyan.rawValue
    @AppStorage("poth0le.language") private var languageRaw = AppLanguage.system.rawValue

    var body: some View {
        Group { contentWithApplyBar }
        .keyboardDismissBar()
        .id(languageRaw) // rebuild the UI when the language changes
        .tint((AccentChoice(rawValue: accentRaw) ?? .cyan).color)
        .onAppear {
            store.loadExtras()
            if !store.loaded { store.load() }
            // Pudd1eShare receiving listens by itself once
            // Bluetooth permission has been granted. This
            // never prompts on launch: the profiles and
            // settings code screen asks in context.
            shareReceiver.start(requestAuthorization: false)
            if UserDefaults.standard.bool(forKey: MoreShortcuts.pendingRespringKey) {
                UserDefaults.standard.set(false, forKey: MoreShortcuts.pendingRespringKey)
                store.showingRespring = true
            }
        }
        .task {
            await UpdateChecker.shared.checkOnLaunch()
        }
        .task(priority: .utility) {
            // Warm the app list behind the first screens so
            // opening an app picker does not wait for the
            // full inventory. The disk cache covers the
            // first display; this refreshes it.
            let store = self.store
            _ = await Task.detached(priority: .utility) {
                store.installedApps()
            }.value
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
        // The receiving side of Pudd1eShare presses
        // nothing: when a sender is brought close, this
        // screen opens by itself.
        .fullScreenCover(isPresented: Binding(
            get: { shareReceiver.presentation != nil },
            set: { if !$0 { shareReceiver.cancel() } })) {
            Pudd1eShareReceiverView(receiver: shareReceiver) {
                router.openTool(.profilesAndCode)
            }
        }
        // Outermost, so presented content (alert, full-screen
        // covers) inherits them too: system components follow
        // the language chosen in the app, and every symbol in
        // the hierarchy shares the Liquid Glass symbol style.
        .environment(\.locale, L10n.locale)
        .liquidGlassSymbolStyle()
    }

    @ViewBuilder
    private var contentWithApplyBar: some View {
        // Real iOS 26 placement: the apply bar lives in the
        // tab bar's bottom accessory, so the system glass tab
        // bar and the bar stack correctly on every screen size
        // instead of a hand-guessed bottom padding overlapping
        // the tab bar (the old safeAreaInset + 56pt guess did).
        // The accessory modifier stays attached at all times and
        // only its enabled state follows the staged changes:
        // branching around the whole TabView (plain tabs versus
        // tabs with the accessory) rebuilt every tab's list when
        // the first change was staged, which threw the presets
        // list back to the top while a switch was being chosen.
        // The availability branch never changes at runtime, so
        // it cannot reset anything either.
        if #available(iOS 26.1, *) {
            tabs.tabViewBottomAccessory(isEnabled: store.hasStaged) {
                ApplyBar()
            }
        } else {
            // iOS 26.0 has no isEnabled variant; hiding the bar
            // inside the accessory content keeps the same single
            // TabView identity there.
            tabs.tabViewBottomAccessory {
                if store.hasStaged { ApplyBar() }
            }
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
            .badge(store.stagedCount)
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
    @State private var confirmingClear = false
    @State private var showingChanges = false
    private var inline: Bool { placement == .inline }
    var body: some View {
        HStack(spacing: DS.rowSpacing) {
            Button { showingChanges = true } label: {
                HStack(spacing: 4) {
                    Text(inline ? L("\(store.stagedCount) 件") : L("変更 \(store.stagedCount) 件"))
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
                Button { confirmingClear = true } label: {
                    Image(systemName: "arrow.uturn.backward")
                }
                .accessibilityLabel(L("取り消す"))
                .disabled(store.busy)
            } else {
                Button(L("取り消す")) { confirmingClear = true }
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
        .sensoryFeedback(.selection, trigger: store.stagedCount)
        .confirmationDialog(L("予約中の変更をすべて取り消しますか？"),
                            isPresented: $confirmingClear, titleVisibility: .visible) {
            Button(L("予約をすべて取り消す"), role: .destructive) { store.clearStaged() }
            Button(L("キャンセル"), role: .cancel) {}
        } message: {
            Text(L("取り消すと、予約中の変更はすべて消えます。適用済みの変更は変わりません。"))
        }
        .confirmationDialog(L("変更を適用しますか？"),
                            isPresented: $confirming, titleVisibility: .visible) {
            Button(L("\(store.stagedCount) 件を適用する")) { store.apply() }
            Button(L("キャンセル"), role: .cancel) {}
        } message: {
            Text(L("適用前に自動でバックアップします。適用後はリスプリングしてください。反映されない場合は端末を再起動してください。"))
        }
    }
}

/// App settings, opened from the round Liquid Glass button that
/// stays at the top-right on every tab: language, the dangerous
/// Gestalt key editing switch, appearance, and the app icon.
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
                    Toggle(L("危険な項目の有効化"), isOn: $allowDangerousKeys)
                } header: {
                    Text(L("安全"))
                } footer: {
                    Text(L("危険な項目を変更できるようにします。端末識別子などの危険なキーも切り替えられるようになるため、通常はオフのままにしてください。"))
                }
                Section {
                    NavigationLink(destination: AppearanceView()) {
                        RowLabel(title: L("外観"), detail: L("アクセントカラー"),
                                 symbol: "paintbrush.fill", color: .purple)
                    }
                    NavigationLink(destination: AlternateIconView()) {
                        HStack(spacing: DS.rowSpacing) {
                            RowLabel(title: AlternateIconView.title,
                                     detail: AlternateIconView.currentTitle,
                                     symbol: "app.badge.fill",
                                     color: .pink)
                        }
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
    @EnvironmentObject var router: Router
    @State private var confirmingRestore = false

    var body: some View {
        List {
            if let update = updates.available {
                Section {
                    NavigationLink(destination: SoftwareUpdateView()) {
                        RowLabel(title: L("Pudd1e \(update.version) が利用可能です"),
                                 detail: L("ソフトウェアアップデート"),
                                 symbol: "arrow.down.circle.fill", color: .red)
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

            if let read = store.lastReadSettings {
                lastReadSection(read)
            }

            Section {
                countRow(title: L("プリセット"),
                         value: L("\(Presets.all.count)件"), tab: 1)
                countRow(title: L("バックアップ"),
                         value: L("\(store.backups.count)件"), tab: 3)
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

extension HomeView {
    /// The items from the most recently received settings,
    /// kept on Home until another set is received. Enabled
    /// presets and every changed profile key are listed; a
    /// received all-off state is shown as such instead of
    /// vanishing.
    fileprivate func lastReadSection(
        _ read: LastReadSettings) -> some View {
        let enabledIDs = read.presetIDs ?? []
        let knownPresets = Presets.all.filter {
            enabledIDs.contains($0.id)
        }
        let unknownIDs = enabledIDs.filter { id in
            !Presets.all.contains { $0.id == id }
        }
        let valueKeys = read.values.keys.sorted { left, right in
            let leftName = KnownKeys.names[left] ?? left
            let rightName = KnownKeys.names[right] ?? right
            let order = leftName.localizedStandardCompare(rightName)
            return order == .orderedSame ? left < right
                                         : order == .orderedAscending
        }
        return Section {
            HStack(spacing: DS.rowSpacing) {
                RowIcon(symbol: "checkmark.circle.fill",
                        color: .green)
                VStack(alignment: .leading,
                       spacing: DS.textSpacing) {
                    Text(lastReadSummary(read))
                        .fixedSize(horizontal: false,
                                   vertical: true)
                    Text(read.date.localizedFormatted(
                        date: .abbreviated, time: .shortened))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .accessibilityElement(children: .combine)
            if let profileName = read.profileName {
                SettingsValueRow(
                    title: profileName,
                    detail: CL("プロファイル", "Profile",
                               "配置文件", "Perfil"),
                    symbol: "person.crop.rectangle.stack.fill",
                    color: .indigo,
                    value: CL("\(read.values.count) 件",
                              "\(read.values.count) items",
                              "\(read.values.count) 项",
                              "\(read.values.count) elementos"))
            }
            if read.presetIDs != nil && enabledIDs.isEmpty {
                SettingsValueRow(
                    title: L("プリセット"),
                    symbol: "slider.horizontal.3",
                    color: .gray,
                    value: CL("すべてオフ", "All Off",
                              "全部关闭", "Todo desactivado"))
            }
            ForEach(knownPresets) { preset in
                SettingsValueRow(
                    title: preset.title,
                    detail: preset.category,
                    symbol: preset.symbol,
                    color: categoryColor(preset.category),
                    value: CL("オン", "On", "开", "Activado"))
            }
            ForEach(unknownIDs, id: \.self) { id in
                SettingsValueRow(
                    title: id,
                    detail: CL("このバージョンでは項目名を確認できません",
                               "Item name unavailable in this version",
                               "此版本无法确认项目名称",
                               "Nombre no disponible en esta versión"),
                    symbol: "questionmark.circle.fill",
                    color: .gray,
                    value: CL("オン", "On", "开", "Activado"))
            }
            ForEach(valueKeys, id: \.self) { key in
                lastReadValueRow(key: key,
                                 value: read.values[key])
            }
            if read.presetIDs == nil && read.values.isEmpty {
                SettingsValueRow(
                    title: CL("プロファイルの変更はありません",
                              "No profile changes",
                              "没有配置文件更改",
                              "Sin cambios de perfil"),
                    symbol: "person.crop.rectangle.stack",
                    color: .gray,
                    value: CL("0 件", "0 items",
                              "0 项", "0 elementos"))
            }
        } header: {
            Text(CL("受け取った設定", "Settings Received",
                    "已接收的设置", "Ajustes recibidos"))
        } footer: {
            Text(CL("次に設定を受け取るまで、ここに表示されます。これは受け取った内容の記録で、現在の設定とは異なる場合があります。",
                    "Shown here until another set of settings is received. This is a record of what was received and may differ from the current settings.",
                    "下次接收设置之前会一直显示在这里。这是已接收内容的记录，可能与当前设置不同。",
                    "Se muestra aquí hasta que se reciban otros ajustes. Es un registro de lo recibido y puede diferir de los ajustes actuales."))
        }
    }

    private func lastReadSummary(_ read: LastReadSettings) -> String {
        var parts: [String] = []
        if let presetIDs = read.presetIDs {
            parts.append(CL("\(presetIDs.count) 件のプリセットがオン",
                            "\(presetIDs.count) presets on",
                            "\(presetIDs.count) 个预设已开启",
                            "\(presetIDs.count) preajustes activados"))
        }
        if !read.values.isEmpty || read.profileName != nil {
            parts.append(CL("\(read.values.count) 件のキー",
                            "\(read.values.count) keys",
                            "\(read.values.count) 个键",
                            "\(read.values.count) claves"))
        }
        if parts.isEmpty {
            return CL("変更項目はありません", "No changed items",
                      "没有更改项目", "Sin elementos cambiados")
        }
        return parts.joined(separator: " · ")
    }

    private func lastReadValueRow(
        key: String, value: ProfileValue?) -> some View {
        let description: String
        switch value {
        case .remove:
            description = CL("削除", "Remove",
                             "删除", "Eliminar")
        case .some(let value):
            if let any = value.anyValue {
                description = Store.describeWithKind(any)
            } else {
                description = CL("読み取れない値",
                                 "Unreadable value",
                                 "无法读取的值",
                                 "Valor ilegible")
            }
        case nil:
            description = CL("読み取れない値",
                             "Unreadable value",
                             "无法读取的值",
                             "Valor ilegible")
        }
        return HStack(spacing: DS.rowSpacing) {
            RowIcon(symbol: "key.fill", color: .yellow)
            VStack(alignment: .leading, spacing: DS.textSpacing) {
                Text(KnownKeys.names[key] ?? key)
                    .fixedSize(horizontal: false, vertical: true)
                if KnownKeys.names[key] != nil {
                    Text(key)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                Text(description)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }

    /// A count row that jumps to the tab it counts.
    fileprivate func countRow(title: String, value: String, tab: Int) -> some View {
        Button { router.openTab(tab) } label: {
            HStack(spacing: DS.rowSpacing) {
                Text(title).foregroundStyle(.primary)
                Spacer(minLength: 0)
                Text(value).foregroundStyle(.secondary)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(value)
    }
}

// MARK: - Presets

struct PresetsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @State private var confirmingClear = false
    @State private var shownByCategory: [String: [Preset]]
    @State private var shownQuery: String?

    init() {
        // Start with the unfiltered grouping so the first
        // frame already shows the list; onAppear re-filters
        // only when a query is active.
        var grouped: [String: [Preset]] = [:]
        for preset in Presets.all {
            grouped[preset.category, default: []].append(preset)
        }
        _shownByCategory = State(initialValue: grouped)
    }
    private var query: String { router.presetQuery }

    /// Filtered presets, rebuilt only when the query (or
    /// language, via the root rebuild) changes. Filtering
    /// every preset's title, subtitle and long detail in
    /// `body` ran on every scroll pass.
    private func refreshShown() {
        shownQuery = query
        shownByCategory = Dictionary(
            uniqueKeysWithValues: Presets.categories.map {
                ($0, shown($0))
            })
    }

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
                Text(L("なし／元に戻す")).tag("")
                ForEach(options) { option in
                    Text(option.title).tag(option.id)
                }
            }
            .disabled(!store.loaded)
            InfoButton(title: group,
                       message: L("「なし／元に戻す」を選ぶと、選択中の設定を外す予約になり、適用すると記録された元の値に戻ります。")
                           + "\n\n"
                           + options.map { "\($0.title)\n\($0.detail)" }
                               .joined(separator: "\n\n"),
                       caution: options.contains { $0.caution })
        }
    }

    var body: some View {
        let anyShownNow = shownByCategory.values.contains { !$0.isEmpty }
            || islandShown
        List {
            if !anyShownNow {
                SearchUnavailableView(query: query)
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
        .onAppear { if shownQuery != query { refreshShown() } }
        .onChange(of: router.presetQuery) { _ in refreshShown() }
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
                SearchUnavailableView(query: router.presetQuery)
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
    @EnvironmentObject var router: Router
    @AppStorage("poth0le.allowDangerousKeys") private var allowDangerousKeys = false
    @State private var query = ""
    @State private var editingKey: String?
    @State private var editText = ""
    @State private var editError = false

    /// Every CacheExtra key: present on this device, already
    /// reserved, known, or used by a preset. No value type is
    /// filtered out.
    private var allKeys: [String] { store.allGestaltKeys }

    private func matches(_ key: String) -> Bool {
        query.isEmpty
            || key.localizedCaseInsensitiveContains(query)
            || (KnownKeys.names[key]?.localizedCaseInsensitiveContains(query) ?? false)
            || store.gestaltCategory(for: key)
                .localizedCaseInsensitiveContains(query)
            || Store.describe(store.effectiveValue(for: key))
                .localizedCaseInsensitiveContains(query)
            || (detail(for: key).localizedCaseInsensitiveContains(query))
    }

    private var categories: [String] {
        // Packs combine other presets, so they are not a
        // category of individual items.
        var ordered = Presets.categories.filter { $0 != L("パック") }
        for extra in [CL("端末識別子", "Device Identity", "设备标识", "Identidad del dispositivo"),
                      CL("既知の項目", "Known Items", "已知项目", "Elementos conocidos"),
                      CL("その他の項目", "Other Items", "其他项目", "Otros elementos")]
        where !ordered.contains(extra) { ordered.append(extra) }
        return ordered
    }

    /// Keys grouped by category in one pass. Filtering the
    /// whole key list once per category (and again for the
    /// empty check) rebuilt the full key set and re-sorted it
    /// on every body pass, which stuttered while scrolling.
    private var groupedKeys: [String: [String]] {
        var grouped: [String: [String]] = [:]
        for key in allKeys where matches(key) {
            grouped[store.gestaltCategory(for: key), default: []]
                .append(key)
        }
        return grouped
    }

    private var rootKeys: [String] {
        store.rootItems.keys.sorted().filter {
            query.isEmpty
                || $0.localizedCaseInsensitiveContains(query)
                || Store.describe(store.rootItems[$0])
                    .localizedCaseInsensitiveContains(query)
        }
    }

    private func detail(for key: String) -> String {
        // A pack's explanation covers the whole combination, so
        // the single preset that owns this key explains it.
        if let preset = store.preset(forKey: key) {
            return preset.detail
        }
        return L("現在の値：") + Store.describe(store.effectiveValue(for: key))
    }

    var body: some View {
        // Group and filter once per pass instead of once per
        // category check while scrolling.
        let grouped = groupedKeys
        let root = rootKeys
        let categoryList = categories
        List {
            if !allowDangerousKeys {
                Section {
                    HStack(spacing: DS.rowSpacing) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                        Text(L("危険な項目が有効化されていません。設定で「危険な項目の有効化」をオンにするまで、個別設定は編集できません。"))
                            .foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            Section {
                Text(L("現在のGestaltを読み取って、各項目の値を表示しています。ブール値はトグル、文字列と数値はタップして入力できます。変更は予約として積まれ、適用するまでは変わりません。"))
                    .font(.footnote).foregroundStyle(.secondary)
            }
            if categoryList.allSatisfy({ (grouped[$0] ?? []).isEmpty })
                && root.isEmpty {
                SearchUnavailableView(query: query)
                    .listRowBackground(Color.clear)
            }
            ForEach(categoryList, id: \.self) { category in
                let categoryKeys = grouped[category] ?? []
                if !categoryKeys.isEmpty {
                    Section(category) {
                        ForEach(categoryKeys, id: \.self) { row($0) }
                    }
                }
            }
            if !root.isEmpty {
                Section {
                    ForEach(root, id: \.self) { key in
                        HStack(spacing: DS.rowSpacing) {
                            RowIcon(symbol: "lock.fill", color: .gray)
                            VStack(alignment: .leading, spacing: DS.textSpacing) {
                                Text(key)
                                    .font(.system(.body, design: .monospaced))
                                    .lineLimit(1).truncationMode(.middle)
                                Text(Store.describeWithKind(store.rootItems[key]))
                                    .font(.footnote).foregroundStyle(.secondary)
                                    .lineLimit(1).truncationMode(.tail)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .layoutPriority(1)
                            InfoButton(
                                title: key,
                                message: CL("MobileGestaltの最上位の項目です。CacheExtra以外はキャッシュの整合性のためのデータのため、表示のみで書き換えません。CacheExtraの中の項目は上の各カテゴリで編集できます。",
                                            "A top-level MobileGestalt item. Items other than CacheExtra are cache-integrity data, so they are shown read-only. Items inside CacheExtra can be edited in the categories above.",
                                            "MobileGestalt 的顶层项目。CacheExtra 以外的是缓存完整性数据，因此只显示不改写。CacheExtra 内的项目可在上方各类别中编辑。",
                                            "Un elemento de nivel superior de MobileGestalt. Los elementos distintos de CacheExtra son datos de integridad de la caché, así que solo se muestran. Los elementos dentro de CacheExtra se pueden editar en las categorías anteriores."))
                        }
                    }
                } header: {
                    Text(CL("MobileGestaltの最上位の項目", "Top-Level MobileGestalt Items",
                            "MobileGestalt 顶层项目", "Elementos superiores de MobileGestalt"))
                } footer: {
                    Text(CL("CacheExtra以外は表示のみです。",
                            "Items other than CacheExtra are read-only.",
                            "CacheExtra 以外的项目为只读。",
                            "Los elementos distintos de CacheExtra son de solo lectura."))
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
            .disabled(editText.trimmingCharacters(
                in: .whitespacesAndNewlines).isEmpty)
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
        if store.valueKind(for: key) == .number,
           editText != Self.digitsOnly(editText) {
            // Negative or fractional values are edited in the
            // key editor so digits-only input cannot silently
            // change their meaning.
            router.openKey(key)
            return
        }
        editingKey = key
    }

    private func editingDisabled(_ key: String) -> Bool {
        !allowDangerousKeys || !store.loaded
    }

    private func row(_ key: String) -> some View {
        // Resolve each value once: rows are built continuously
        // while scrolling, and the name, value text, kind and
        // identity check were each recomputed several times
        // per row.
        let name = KnownKeys.names[key] ?? key
        let isIdentity = Store.identityKeys.contains(key)
        let valueText = Store.describe(store.effectiveValue(for: key))
        let kind = store.valueKind(for: key)
        let disabled = editingDisabled(key)
        let isOn = store.isKeyOn(key)
        return HStack(spacing: DS.rowSpacing) {
            RowIcon(symbol: isIdentity
                        ? "exclamationmark.triangle.fill" : "slider.horizontal.3",
                    color: categoryColor(store.gestaltCategory(for: key)))
            VStack(alignment: .leading, spacing: DS.textSpacing) {
                Text(name)
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                Text(L("現在の値：") + valueText)
                    .font(.footnote).foregroundStyle(.secondary)
                    .lineLimit(1).truncationMode(.tail)
                Text(key)
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .lineLimit(1).truncationMode(.middle)
                if isIdentity && allowDangerousKeys {
                    Text(L("端末識別子です。切り替えると端末の識別に影響することがあります。"))
                        .font(.footnote).foregroundStyle(.red)
                } else if allowDangerousKeys && kind == .other {
                    Text(CL("辞書・配列・データ・日付などの値は、タップすると「キー編集」で変更できます。",
                            "Dictionary, array, data and date values can be changed in Key Editor by tapping.",
                            "字典、数组、数据和日期等值可点按后在“键编辑”中更改。",
                            "Los valores de diccionario, matriz, datos y fecha se pueden cambiar tocando para abrir el editor de claves."))
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .layoutPriority(1)
            InfoButton(title: name,
                       message: detail(for: key),
                       caution: isIdentity)
            switch kind {
            case .boolean:
                Toggle(name,
                       isOn: Binding(get: { store.isKeyOn(key) },
                                     set: { _ in store.toggleKey(key) }))
                    .labelsHidden().fixedSize()
                    .disabled(disabled)
                    .accessibilityLabel(name)
                    .sensoryFeedback(.selection, trigger: isOn)
            case .string, .number:
                Button { beginEditing(key) } label: {
                    HStack(spacing: 4) {
                        Text(valueText)
                            .lineLimit(1).truncationMode(.middle)
                        Image(systemName: "pencil")
                            .font(.footnote)
                    }
                    .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: 150, alignment: .trailing)
                .disabled(disabled)
                .opacity(disabled ? 0.45 : 1)
                .accessibilityLabel(name + " " + L("値を編集"))
            case .other:
                Button { router.openKey(key) } label: {
                    HStack(spacing: 4) {
                        Text(valueText)
                            .lineLimit(1).truncationMode(.middle)
                        Image(systemName: "pencil").font(.footnote)
                    }
                    .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: 150, alignment: .trailing)
                .disabled(disabled)
                .opacity(disabled ? 0.45 : 1)
                .accessibilityLabel(name + " " + L("値を編集"))
            }
        }
    }
}

// MARK: - Field editor

/// Lossless text form for dictionary / array / data / date
/// values in the key editor: a plist document that parses back
/// to the same value, siblings included.
enum GestaltValueText {
    static func text(for value: Any?) -> String {
        guard let value else { return "" }
        if let data = try? PropertyListSerialization.data(
            fromPropertyList: value, format: .xml, options: 0),
           let text = String(data: data, encoding: .utf8) {
            return text
        }
        return Store.describe(value)
    }

    static func parse(_ text: String) -> Any? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let data = trimmed.data(using: .utf8),
           let object = try? PropertyListSerialization.propertyList(
               from: data, options: [], format: nil) {
            return object
        }
        if let data = trimmed.data(using: .utf8),
           let object = try? JSONSerialization.jsonObject(with: data) {
            return object
        }
        return nil
    }
}

struct FieldsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @AppStorage("poth0le.allowDangerousKeys") private var allowDangerousKeys = false
    private var query: String { router.fieldQuery }
    @State private var editingKey: String?
    @State private var editText = ""
    @State private var editKind: Store.ValueKind = .string
    @State private var editBool = false
    @State private var adding = false
    @State private var newKey = ""
    @State private var newValue = ""
    @State private var newKind: Store.ValueKind = .string
    @State private var newBool = true
    @State private var renamedKey = ""
    @State private var favoritesOnly = false
    @State private var confirmingDelete = false
    @State private var confirmingOverwriteEdit = false
    @State private var confirmingOverwriteAdd = false
    /// Why reserving failed, shown inside the sheet
    /// instead of closing it without a word (for
    /// example when dangerous items were turned off
    /// while the sheet was open).
    @State private var reserveFailure: String?

    private var reserveFailureText: String {
        CL("予約できませんでした。設定で「危険な項目の有効化」がオンになっているか確認してください。",
           "Could not stage the change. Check that Enable Dangerous Items is on in Settings.",
           "无法暂存更改。请确认设置中的“启用危险项目”已打开。",
           "No se pudo preparar el cambio. Comprueba que «Activar elementos peligrosos» esté activado en Ajustes.")
    }

    /// Every CacheExtra key, not only keys already present:
    /// present, reserved, known and preset keys, searchable by
    /// key, name, category and current value.
    private var keys: [String] {
        var all = store.allGestaltKeys
        if favoritesOnly { all = all.filter { store.favoriteKeys.contains($0) } }
        return query.isEmpty ? all : all.filter {
            $0.localizedCaseInsensitiveContains(query)
            || (KnownKeys.names[$0]?.localizedCaseInsensitiveContains(query) ?? false)
            || store.gestaltCategory(for: $0)
                .localizedCaseInsensitiveContains(query)
            || Store.describe(store.effectiveValue(for: $0))
                .localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        // Build the key list once per pass: it unions and
        // sorts every Gestalt key, and computing it for both
        // the empty check and the list stuttered while
        // scrolling.
        let shownKeys = keys
        List {
            if !allowDangerousKeys {
                Section { CandidateLockBanner() }
            }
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

            if shownKeys.isEmpty {
                ContentUnavailableView(
                    favoritesOnly ? L("お気に入りはありません") : L("キーが見つかりません"),
                    systemImage: favoritesOnly ? "star" : "magnifyingglass",
                    description: Text(favoritesOnly
                        ? L("行の星をタップすると追加できます。")
                        : L("検索条件を変更してください。")))
                    .listRowBackground(Color.clear)
            }

            Section {
                ForEach(shownKeys, id: \.self) { key in
                    let known = KnownKeys.names[key]
                    let description = stagedDescription(key)
                    let isFavorite = store.favoriteKeys.contains(key)
                    HStack(spacing: 8) {
                        Button {
                            beginEditing(key)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                if let known {
                                    Text(known).foregroundStyle(.primary)
                                        .lineLimit(1).truncationMode(.tail)
                                }
                                Text(key).font(.system(.footnote, design: .monospaced))
                                    .foregroundStyle(.secondary).lineLimit(1)
                                    .truncationMode(.middle)
                                Text(description)
                                    .font(.caption)
                                    .foregroundStyle(store.staged[key] == nil
                                                     ? Color.secondary : Color.accentColor)
                                    .lineLimit(1).truncationMode(.tail)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(known ?? key)
                        .accessibilityValue(description)
                        if Store.identityKeys.contains(key) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .foregroundStyle(.orange)
                                .accessibilityLabel(L("端末識別子キー"))
                        }
                        Button {
                            store.toggleFavorite(key)
                        } label: {
                            Image(systemName: isFavorite ? "star.fill" : "star")
                                .foregroundStyle(isFavorite ? Color.yellow : Color.secondary)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(isFavorite ? L("お気に入りから外す") : L("お気に入りに追加"))
                        .sensoryFeedback(.selection, trigger: isFavorite)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button(role: .destructive) {
                            store.stageField(key: key, value: .remove)
                        } label: { Label(L("削除を予約"), systemImage: "trash") }
                        .disabled(!allowDangerousKeys)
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
                Button { reserveFailure = nil; adding = true } label: {
                    Label(L("キーを追加"), systemImage: "plus")
                }
                .disabled(!store.loaded || !allowDangerousKeys)
            }
        }
        .sheet(isPresented: $adding) { addSheet.keyboardDismissBar() }
        .sheet(item: Binding(get: { editingKey.map { KeyItem(id: $0) } },
                             set: { editingKey = $0?.id })) { item in
            editSheet(item.id).keyboardDismissBar()
        }
    }

    private var addSheet: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(L("キー名"), text: $newKey).autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .font(.system(.body, design: .monospaced))
                        .disabled(!allowDangerousKeys)
                }
                Section(L("値の種類")) {
                    Picker(L("値の種類"), selection: $newKind) {
                        Text(Store.ValueKind.string.label).tag(Store.ValueKind.string)
                        Text(Store.ValueKind.number.label).tag(Store.ValueKind.number)
                        Text(Store.ValueKind.boolean.label).tag(Store.ValueKind.boolean)
                        Text(Store.ValueKind.other.label).tag(Store.ValueKind.other)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .accessibilityLabel(L("値の種類"))
                    .disabled(!allowDangerousKeys)
                }
                Section {
                    switch newKind {
                    case .boolean:
                        Toggle(L("値"), isOn: $newBool)
                            .disabled(!allowDangerousKeys)
                    case .number:
                        TextField(L("値"), text: $newValue)
                            .keyboardType(.numberPad)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .onChange(of: newValue) { value in
                                let digits = IndividualSettingsView.digitsOnly(value)
                                if digits != value { newValue = digits }
                            }
                            .disabled(!allowDangerousKeys)
                    case .string:
                        TextField(L("値"), text: $newValue).autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .disabled(!allowDangerousKeys)
                    case .other:
                        TextEditor(text: $newValue)
                            .font(.system(.footnote, design: .monospaced))
                            .frame(minHeight: 140)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .disabled(!allowDangerousKeys)
                    }
                } header: {
                    Text(L("値"))
                } footer: {
                    if newKind == .other {
                        Text(CL("辞書・配列・データ・日付などはplist形式で入力してください。",
                                "Enter dictionary, array, data or date values in plist form.",
                                "字典、数组、数据或日期等值请以 plist 形式输入。",
                                "Introduce diccionarios, matrices, datos o fechas en formato plist."))
                    }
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
                        let target = newKey.trimmingCharacters(in: .whitespaces)
                        if needsOverwriteConfirmation(target, excluding: nil) {
                            confirmingOverwriteAdd = true
                        } else {
                            reserveAdd()
                        }
                    }
                    .disabled(newKey.trimmingCharacters(in: .whitespaces).isEmpty
                              || newTypedValue() == nil
                              || !allowDangerousKeys)
                }
            }
            .confirmationDialog(
                CL("このキー名で予約しますか？", "Queue With This Key Name?",
                   "要以此键名暂存吗？", "¿Poner en espera con este nombre de clave?"),
                isPresented: $confirmingOverwriteAdd, titleVisibility: .visible) {
                Button(L("予約する"), role: .destructive) { reserveAdd() }
                Button(L("キャンセル"), role: .cancel) {}
            } message: {
                Text(overwriteMessage(
                    newKey.trimmingCharacters(in: .whitespaces)))
            }
            .alert(CL("予約できませんでした", "Could Not Stage",
                      "无法暂存", "No se pudo preparar"),
                   isPresented: Binding(
                       get: { reserveFailure != nil },
                       set: { if !$0 { reserveFailure = nil } })) {
                Button(CL("閉じる", "Close", "关闭", "Cerrar"),
                       role: .cancel) { reserveFailure = nil }
            } message: {
                Text(reserveFailure ?? "")
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func reserveAdd() {
        guard let value = newTypedValue(),
              store.stageField(
                  key: newKey.trimmingCharacters(in: .whitespaces),
                  value: .set(value)) else {
            // Keep the sheet and the typed values, and
            // say why nothing was reserved.
            reserveFailure = reserveFailureText
            return
        }
        reserveFailure = nil
        newKey = ""; newValue = ""; adding = false
    }

    /// Renaming or adding onto a key that already has a value,
    /// or onto a device-identity key, needs an explicit
    /// confirmation so nothing is overwritten silently.
    private func needsOverwriteConfirmation(_ target: String,
                                            excluding current: String?) -> Bool {
        guard !target.isEmpty, target != current else { return false }
        return Store.identityKeys.contains(target)
            || store.extra[target] != nil
            || store.staged[target] != nil
    }

    private func overwriteMessage(_ target: String) -> String {
        if Store.identityKeys.contains(target) {
            return CL("\(target) は端末識別子キーです。このキー名で予約すると、端末の識別に影響することがあります。",
                      "\(target) is a device-identity key. Queuing a change under this key name can affect how the device is identified.",
                      "\(target) 是设备标识符键。以此键名暂存更改可能会影响设备的识别。",
                      "\(target) es una clave de identificador del dispositivo. Poner un cambio en espera con este nombre puede afectar a la identificación del dispositivo.")
        }
        return CL("\(target) には既に値があります。このキー名で予約すると、現在の値が上書きされます。",
                  "\(target) already has a value. Queuing a change under this key name overwrites the current value.",
                  "\(target) 已有值。以此键名暂存更改将覆盖当前值。",
                  "\(target) ya tiene un valor. Poner un cambio en espera con este nombre sobrescribe el valor actual.")
    }

    private func newTypedValue() -> Any? {
        switch newKind {
        case .boolean: return NSNumber(value: newBool)
        case .number:
            guard !newValue.isEmpty,
                  newValue.allSatisfy({ $0.isASCII && $0.isNumber }),
                  let number = Int64(newValue) else { return nil }
            return NSNumber(value: number)
        case .string:
            let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        case .other:
            return GestaltValueText.parse(newValue)
        }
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
                    TextField(CL("キー名を変更", "Rename Key", "重命名键", "Renombrar clave"),
                              text: $renamedKey)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .font(.system(.body, design: .monospaced))
                        .disabled(!allowDangerousKeys)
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
                        if Store.valueKind(of: store.extra[key]) == .other || editKind == .other {
                            Text(Store.ValueKind.other.label).tag(Store.ValueKind.other)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .accessibilityLabel(L("値の種類"))
                    .disabled(!allowDangerousKeys)
                }
                Section {
                    switch editKind {
                    case .boolean:
                        Toggle(L("新しい値"), isOn: $editBool)
                            .disabled(!allowDangerousKeys)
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
                            .disabled(!allowDangerousKeys)
                    case .string:
                        TextField(L("新しい値"), text: $editText).autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .disabled(!allowDangerousKeys)
                    case .other:
                        TextEditor(text: $editText)
                            .font(.system(.footnote, design: .monospaced))
                            .frame(minHeight: 180)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .disabled(!allowDangerousKeys)
                    }
                } header: {
                    Text(L("新しい値"))
                } footer: {
                    if editKind == .other {
                        Text(CL("辞書・配列・データ・日付などはplist形式で編集できます。文字列・数値・ブール値への変更もできます。",
                                "Dictionary, array, data and date values can be edited in plist form, or changed to a string, number or boolean.",
                                "字典、数组、数据和日期等值可以 plist 形式编辑，也可改为字符串、数值或布尔值。",
                                "Los diccionarios, matrices, datos y fechas se pueden editar en formato plist o cambiar a texto, número o booleano."))
                    }
                }
                Section {
                    Button(L("削除を予約"), role: .destructive) { confirmingDelete = true }
                        .disabled(!allowDangerousKeys)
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
                        let target = renamedKey
                            .trimmingCharacters(in: .whitespaces)
                        if needsOverwriteConfirmation(target, excluding: key) {
                            confirmingOverwriteEdit = true
                        } else {
                            reserveEdit(key)
                        }
                    }
                    .disabled(!canReserve(key) || !allowDangerousKeys)
                }
            }
            .confirmationDialog(
                CL("このキー名で予約しますか？", "Queue With This Key Name?",
                   "要以此键名暂存吗？", "¿Poner en espera con este nombre de clave?"),
                isPresented: $confirmingOverwriteEdit, titleVisibility: .visible) {
                Button(L("予約する"), role: .destructive) { reserveEdit(key) }
                Button(L("キャンセル"), role: .cancel) {}
            } message: {
                Text(overwriteMessage(
                    renamedKey.trimmingCharacters(in: .whitespaces)))
            }
            .confirmationDialog(L("このキーの削除を予約しますか？"),
                                isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button(L("削除を予約"), role: .destructive) {
                    if store.stageField(key: key, value: .remove) {
                        reserveFailure = nil
                        editingKey = nil
                    } else {
                        reserveFailure = reserveFailureText
                    }
                }
                Button(L("キャンセル"), role: .cancel) {}
            }
            .alert(CL("予約できませんでした", "Could Not Stage",
                      "无法暂存", "No se pudo preparar"),
                   isPresented: Binding(
                       get: { reserveFailure != nil },
                       set: { if !$0 { reserveFailure = nil } })) {
                Button(CL("閉じる", "Close", "关闭", "Cerrar"),
                       role: .cancel) { reserveFailure = nil }
            } message: {
                Text(reserveFailure ?? "")
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func reserveEdit(_ key: String) {
        // Check the lock before staging anything, so a
        // rename cannot stage only its removal half.
        guard store.dangerousEditingEnabled,
              let value = editedValue(key) else {
            reserveFailure = reserveFailureText
            return
        }
        let target = renamedKey.trimmingCharacters(in: .whitespaces)
        let staged: Bool
        if !target.isEmpty && target != key {
            staged = store.stageField(key: key, value: .remove)
                && store.stageField(key: target, value: .set(value))
        } else {
            staged = store.stageField(key: key, value: .set(value))
        }
        guard staged else {
            reserveFailure = reserveFailureText
            return
        }
        reserveFailure = nil
        editingKey = nil
    }

    /// Opens the editor on the value currently in effect (the
    /// staged value when one is reserved), keeping its kind.
    private func beginEditing(_ key: String) {
        reserveFailure = nil
        let base = store.effectiveValue(for: key) ?? store.extra[key]
        editKind = Store.valueKind(of: base)
        switch editKind {
        case .boolean:
            editBool = (base as? NSNumber)?.boolValue ?? false
            editText = editBool ? "true" : "false"
        case .number:
            let described = Store.describe(base)
            if described == IndividualSettingsView.digitsOnly(described) {
                editText = described
            } else {
                // Negative or fractional: edit as plist text so
                // digits-only input cannot change the value.
                editKind = .other
                editText = GestaltValueText.text(for: base)
            }
            editBool = editText != "0" && !editText.isEmpty
        case .string:
            editText = (base as? String) ?? Store.describe(base)
            editBool = Self.truthy(editText)
        case .other:
            editText = GestaltValueText.text(for: base)
            editBool = true
        }
        renamedKey = key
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
            return GestaltValueText.parse(editText)
        }
    }

    /// Reserving is possible when the edited value differs —
    /// in value or in kind — from what is already in effect.
    private func canReserve(_ key: String) -> Bool {
        guard allowDangerousKeys, let value = editedValue(key) else { return false }
        let target = renamedKey.trimmingCharacters(in: .whitespaces)
        if !target.isEmpty && target != key { return true }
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
    @ObservedObject private var betaFeatures = BetaFeatures.shared
    @EnvironmentObject var store: Store
    /// Five quick taps on the creator name reveal the
    /// beta features for this launch only. The count
    /// resets when taps are more than a second apart,
    /// and the reveal itself is never saved, so the
    /// next launch starts hidden again.
    @State private var creatorTapCount = 0
    @State private var lastCreatorTap: Date?
    @State private var revealFeedbackCount = 0

    private func creatorNameTapped() {
        let now = Date()
        if let lastCreatorTap,
           now.timeIntervalSince(lastCreatorTap) <= 1 {
            creatorTapCount += 1
        } else {
            creatorTapCount = 1
        }
        lastCreatorTap = now
        guard creatorTapCount >= 5 else { return }
        creatorTapCount = 0
        lastCreatorTap = nil
        betaFeatures.revealForSession()
        revealFeedbackCount += 1
    }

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
                        RowIcon(symbol: "arrow.down.circle.fill", color: .gray)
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
                Text(CL("Pudd1eShareの効果音は、Kinoton「Deep Whoosh #1」、arseniiv「glass chimes loop」、ani_music「ANI - Champagne flute - Hard 1a」、BMacZero「Thud2」のCC0音源を加工して使用しています。",
                        "The Pudd1eShare sound effects are edited from the CC0 sound sources “Deep Whoosh #1” by Kinoton, “glass chimes loop” by arseniiv, “ANI - Champagne flute - Hard 1a” by ani_music, and “Thud2” by BMacZero.",
                        "Pudd1eShare 的音效由 Kinoton 的“Deep Whoosh #1”、arseniiv 的“glass chimes loop”、ani_music 的“ANI - Champagne flute - Hard 1a”和 BMacZero 的“Thud2”等 CC0 音源加工而成。",
                        "Los efectos de sonido de Pudd1eShare están editados a partir de las fuentes de sonido CC0 «Deep Whoosh #1» de Kinoton, «glass chimes loop» de arseniiv, «ANI - Champagne flute - Hard 1a» de ani_music y «Thud2» de BMacZero."))
                    .font(.footnote).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                SettingsValueRow(title: L("バージョン"),
                                 symbol: "info.circle.fill", color: .gray,
                                 value: version)
                SettingsValueRow(title: L("ライセンス"), symbol: "doc.text.fill", color: .gray,
                                 value: "GNU GPL v3")
                SettingsValueRow(title: L("対応"), symbol: "iphone", color: .gray,
                                 value: L("iOS 26以降"))
                SettingsValueRow(title: L("製作者"), symbol: "person.fill", color: .gray,
                                 value: L("プラネット・マンティス"),
                                 valueTapAction: creatorNameTapped)
            } footer: {
                Text(L("ご自身の端末でのみご利用ください。MobileGestaltのplistは、外部に共有しないでください。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("情報"))
        .tabRootSettingsButton()
        .sensoryFeedback(.success, trigger: revealFeedbackCount)
    }
}
