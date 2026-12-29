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
struct RowIcon: View {
    let symbol: String
    var color: Color = .accentColor
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(.white)
            .frame(width: 29, height: 29)
            .background(color, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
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
                if let detail {
                    Text(detail).font(.footnote).foregroundStyle(.secondary)
                }
            }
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

// MARK: - Main

struct ContentView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @AppStorage("poth0le.accent") private var accentRaw = AccentChoice.cyan.rawValue

    var body: some View {
        TabView(selection: $router.tab) {
            Tab("ホーム", systemImage: "house.fill", value: 0) {
                NavigationStack { HomeView() }
            }
            Tab("プリセット", systemImage: "slider.horizontal.3", value: 1) {
                NavigationStack { PresetsView() }
            }
            Tab("キー編集", systemImage: "list.bullet.rectangle", value: 2) {
                NavigationStack { FieldsView() }
            }
            Tab("ツール", systemImage: "wrench.and.screwdriver.fill", value: 3) {
                ToolsView()
            }
            Tab("情報", systemImage: "info.circle.fill", value: 4) {
                NavigationStack { AboutView() }
            }
        }
        .tint((AccentChoice(rawValue: accentRaw) ?? .cyan).color)
        .onAppear { store.loadExtras(); if !store.loaded { store.load() } }
        .alert("poth0le", isPresented: Binding(get: { store.message != nil },
                                              set: { if !$0 { store.message = nil } })) {
            Button("OK") { store.message = nil }
        } message: { Text(store.message ?? "") }
        .safeAreaInset(edge: .bottom) {
            if !store.staged.isEmpty { ApplyBar() }
        }
    }
}

/// Floating apply bar: real Liquid Glass via GlassEffectContainer +
/// .glassEffect(.regular.interactive()), glass button styles inside.
struct ApplyBar: View {
    @EnvironmentObject var store: Store
    var body: some View {
        GlassEffectContainer(spacing: 12) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("変更 \(store.staged.count) 件").font(.headline)
                    Text("適用前に自動でバックアップ").font(.caption).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Button("取り消す") { store.clearStaged() }
                    .buttonStyle(.glass)
                Button {
                    store.apply()
                } label: {
                    if store.busy { ProgressView() } else { Text("適用する").bold() }
                }
                .buttonStyle(.glassProminent)
                .disabled(store.busy || !store.loaded)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 28))
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 56)
        .sensoryFeedback(.selection, trigger: store.staged.count)
    }
}

// MARK: - Home

struct HomeView: View {
    @EnvironmentObject var store: Store
    private var hero: Preset { Presets.all[0] }

    var body: some View {
        List {
            Section {
                VStack(spacing: 8) {
                    Image(systemName: "circle.dashed.inset.filled")
                        .font(.system(size: 40))
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 76, height: 76)
                        .glassEffect(.regular.interactive(), in: .circle)
                    Text("poth0le").font(.largeTitle.bold())
                    Text("道路の穴ぼこから、端末を掘り直す。")
                        .foregroundStyle(.secondary)
                    Text(store.deviceSummary).font(.footnote).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 12, leading: 0, bottom: 4, trailing: 0))
            }

            Section {
                NavigationLink(destination: AIGuideView()) {
                    RowLabel(title: "AIに聞く",
                             detail: "「どんなことをしたい？」と言うだけで設定へ案内",
                             symbol: "sparkles", color: .purple)
                }
            }

            Section {
                Toggle(isOn: Binding(get: { store.isPresetOn(hero) },
                                     set: { _ in store.togglePreset(hero) })) {
                    RowLabel(title: hero.title, detail: hero.detail,
                             symbol: hero.symbol, color: categoryColor(hero.category))
                }
                .disabled(!store.loaded)
            } header: {
                Text("おすすめ")
            } footer: {
                Text("正直な限界：SEの液晶は60Hz固定でLTPOがありません。パネル自体のリフレッシュレートは下げられず、減らせるのはロック画面の描画更新だけです。バックライトは点いたままなので、画面オフより電池を使うことがあります。")
            }

            Section {
                HStack(spacing: 12) {
                    RowIcon(symbol: store.loaded ? "checkmark.seal.fill" : "hourglass",
                            color: store.loaded ? .green : .orange)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.loaded ? "MobileGestalt 読み込み済み" : "まだ読み込めていません")
                        Text(store.loaded
                             ? "CacheExtra \(store.extra.count) 件。変更を予約して下のバーから適用してください。適用後は再起動が必要です。"
                             : "iOS 27.3以降はhotd0g経由でアクセスします。署名にApp Groupが含まれている必要があります。")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if store.busy { ProgressView() }
                }
                Button { store.load() } label: {
                    Label("読み直す", systemImage: "arrow.clockwise")
                }
                Button { store.restoreLatestBackup() } label: {
                    Label("バックアップに戻す", systemImage: "clock.arrow.circlepath")
                }
            } header: {
                Text("状態")
            }
            .disabled(store.busy)

            Section {
                LabeledContent("プリセット", value: "\(Presets.all.count)件")
                LabeledContent("キー", value: "\(store.extra.count)件")
                LabeledContent("予約中", value: "\(store.staged.count)件")
            } footer: {
                Text("変更前に必ずバックアップを取ります。MobileGestaltのplistには端末の識別子が含まれるため、外部に共有しないでください。")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("poth0le")
        .refreshable { store.load() }
    }
}

// MARK: - Presets

struct PresetsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    private var query: String { router.presetQuery }

    private func shown(_ category: String) -> [Preset] {
        Presets.all.filter {
            $0.category == category &&
            (query.isEmpty || $0.title.localizedCaseInsensitiveContains(query)
             || $0.detail.localizedCaseInsensitiveContains(query))
        }
    }

    var body: some View {
        List {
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
        .refreshable { store.load() }
        .searchable(text: $router.presetQuery, prompt: "プリセットを検索")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("全て外す") { store.stageRemoveAllPresets() }
                    .disabled(!store.loaded)
            }
        }
    }
}

struct PresetRow: View {
    @EnvironmentObject var store: Store
    let preset: Preset
    var body: some View {
        Toggle(isOn: Binding(get: { store.isPresetOn(preset) },
                             set: { _ in store.togglePreset(preset) })) {
            HStack(spacing: 12) {
                RowIcon(symbol: preset.symbol, color: categoryColor(preset.category))
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        Text(preset.title)
                        if preset.caution {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.caption).foregroundStyle(.yellow)
                        }
                    }
                    Text(preset.detail).font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .disabled(!store.loaded)
    }
}

// MARK: - Field editor

struct FieldsView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    private var query: String { router.fieldQuery }
    @State private var editingKey: String?
    @State private var editText = ""
    @State private var newKey = ""
    @State private var newValue = ""
    @State private var favoritesOnly = false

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
                Toggle("お気に入りだけ表示", isOn: $favoritesOnly)
            } footer: {
                Text(store.loaded
                     ? "CacheExtraの全キーです。行をタップして編集できます。数字は整数、true / false は真偽値、それ以外は文字列として書き込みます。"
                     : "まだ読み込めていません。ホームで「読み直す」を押してください。")
            }

            Section {
                ForEach(keys, id: \.self) { key in
                    HStack(spacing: 10) {
                        Button {
                            editingKey = key
                            editText = Store.describe(store.extra[key])
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                if let known = KnownKeys.names[key] {
                                    Text(known).foregroundStyle(.primary)
                                }
                                Text(key).font(.system(.footnote, design: .monospaced))
                                    .foregroundStyle(.primary).lineLimit(1)
                                Text(stagedDescription(key))
                                    .font(.caption)
                                    .foregroundStyle(store.staged[key] == nil
                                                     ? Color.secondary : Color.accentColor)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Button {
                            store.toggleFavorite(key)
                        } label: {
                            Image(systemName: store.favoriteKeys.contains(key) ? "star.fill" : "star")
                                .foregroundStyle(.yellow)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Section("キーを追加") {
                TextField("キー名", text: $newKey).autocorrectionDisabled()
                    .font(.system(.body, design: .monospaced))
                TextField("値（数字 / true / false / 文字列）", text: $newValue)
                    .autocorrectionDisabled()
                Button("追加を予約する") {
                    guard !newKey.isEmpty else { return }
                    store.stage(key: newKey, value: .set(parse(newValue)))
                    newKey = ""; newValue = ""
                }
                .disabled(newKey.isEmpty)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("キー編集")
        .refreshable { store.load() }
        .searchable(text: $router.fieldQuery, prompt: "キー名・日本語名で検索")
        .sheet(item: Binding(get: { editingKey.map { KeyItem(id: $0) } },
                             set: { editingKey = $0?.id })) { item in
            NavigationStack {
                Form {
                    Section {
                        LabeledContent("キー") {
                            Text(item.id).font(.system(.footnote, design: .monospaced))
                                .multilineTextAlignment(.trailing)
                        }
                        LabeledContent("現在の値", value: Store.describe(store.extra[item.id]))
                    }
                    Section("新しい値") {
                        TextField("新しい値", text: $editText).autocorrectionDisabled()
                    }
                    Section {
                        Button("削除を予約", role: .destructive) {
                            store.stage(key: item.id, value: .remove); editingKey = nil
                        }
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
                            store.stage(key: item.id, value: .set(parse(editText)))
                            editingKey = nil
                        }
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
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
    var body: some View {
        List {
            if store.log.isEmpty {
                ContentUnavailableView("ログはありません", systemImage: "terminal",
                                       description: Text("アクセス層の動作がここに記録されます。"))
                    .listRowBackground(Color.clear)
            }
            ForEach(Array(store.log.enumerated()), id: \.offset) { _, line in
                Text(line).font(.system(.caption, design: .monospaced))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("ログ")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("消す") { store.log.removeAll() }
                    .disabled(store.log.isEmpty)
            }
        }
    }
}

struct AboutView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        List {
            Section {
                VStack(spacing: 8) {
                    Image(systemName: "circle.dashed.inset.filled")
                        .font(.system(size: 40))
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 76, height: 76)
                        .glassEffect(.regular.interactive(), in: .circle)
                    Text("poth0le").font(.title.bold())
                    Text("道路の穴ぼこから、端末を掘り直す。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 12, leading: 0, bottom: 4, trailing: 0))
            }

            Section("名前の由来") {
                Text("potholeは道路の穴ぼこ。誰もが避けて通る日常の嫌なものです。でも脱獄界では「穴」こそが入口で、hotd0gやworse_queryのようなexploitの穴を通って、非脱獄でも端末を掘り直せます。poth0leはその穴ぼこを、oを0に置き換える脱獄界のノリ（unc0ver、hotd0g）で名付けた万能カスタマイズアプリです。避けるはずの穴に、あえて落ちてみる。")
            }

            Section("できること") {
                Text("・プリセット\(Presets.all.count)件（パック、常時表示の低更新モード、Dynamic Island、Apple Intelligenceなど）\n・MobileGestalt（CacheExtra）の全キー編集、お気に入り、日本語名検索\n・プロファイル保存・共有・読み込み、変更履歴、バックアップ一覧と復元\n・ファイルブラウザ（Library / Media / Containers、読み取り専用）\n・アプリ一覧とキャッシュ整理、デバイス情報、電池・熱のライブ表示\n・.tendies／.batterの中身確認、壁紙・アイコン画像メーカー\n・アクセス経路（hotd0g / worse_query）の切り替えと診断\n・画面更新の実測（FPS計測）、変更の差分確認、状態チェック、外観のアクセントカラー")
            }

            Section("できないこと（正直に）") {
                Text("・SEの液晶パネルは60Hz固定でLTPOがありません。パネル自体のリフレッシュレートは下げられません。減らせるのはロック画面の描画更新だけです。\n・デーモンの無効化はblobswap＋ペアリング経由の別経路が必要で、このアプリではできません（デーモン図鑑参照）。\n・PosterBoardへの壁紙直接インストールはiOS 27.3では未対応です。\n・電池の最大容量・サイクル数は非脱獄では取得できません。")
            }

            Section {
                Text("UIとアプリ本体は新規実装です。MobileGestaltへのアクセス層はGestaltX（huamidev、GPL-3.0）の実装を参考に組み込んでいます。hotd0gはlostfnm、worse_queryはforcequitOS / Taj C、キー対応表はMGKeys / Nuggetを参照しました。")
                LabeledContent("ライセンス", value: "GNU GPL v3")
            } header: {
                Text("クレジット")
            } footer: {
                Text("セキュリティ研究と教育目的に限ります。自分が所有している端末でのみ使ってください。変更前にバックアップを取り、自己責任で適用してください。MobileGestaltのplistには端末の識別子が含まれるため、外部に共有しないでください。")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("情報")
    }
}
