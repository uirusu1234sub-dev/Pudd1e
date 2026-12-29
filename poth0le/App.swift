// SPDX-License-Identifier: GPL-3.0-only
// poth0le — original SwiftUI interface (Liquid Glass style, Japanese UI).
import SwiftUI

@main
struct Poth0leApp: App {
    @StateObject private var store = Store()
    var body: some Scene {
        WindowGroup { ContentView().environmentObject(store) }
    }
}

// MARK: - Glass helpers

extension View {
    @ViewBuilder func glassCard(corner: CGFloat = 24) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: RoundedRectangle(cornerRadius: corner))
        } else {
            self.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: corner))
                .overlay(RoundedRectangle(cornerRadius: corner).strokeBorder(.white.opacity(0.25)))
        }
    }
}

struct AuroraBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.05, green: 0.05, blue: 0.16),
                                    Color(red: 0.10, green: 0.12, blue: 0.38),
                                    Color(red: 0.02, green: 0.35, blue: 0.45)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle().fill(Color.cyan.opacity(0.35)).frame(width: 340).blur(radius: 90)
                .offset(x: 130, y: -260)
            Circle().fill(Color.purple.opacity(0.35)).frame(width: 300).blur(radius: 90)
                .offset(x: -140, y: 300)
            Circle().fill(Color.pink.opacity(0.22)).frame(width: 220).blur(radius: 80)
                .offset(x: 120, y: 360)
        }
        .ignoresSafeArea()
    }
}

// MARK: - Main

struct ContentView: View {
    @EnvironmentObject var store: Store
    @AppStorage("poth0le.accent") private var accentRaw = AccentChoice.cyan.rawValue
    @State private var tab = 0

    var body: some View {
        ZStack {
            AuroraBackground()
            TabView(selection: $tab) {
                HomeView().tabItem { Label("ホーム", systemImage: "house.fill") }.tag(0)
                PresetsView().tabItem { Label("プリセット", systemImage: "slider.horizontal.3") }.tag(1)
                FieldsView().tabItem { Label("キー編集", systemImage: "list.bullet.rectangle") }.tag(2)
                ToolsView().tabItem { Label("ツール", systemImage: "wrench.and.screwdriver.fill") }.tag(3)
                AboutView().tabItem { Label("情報", systemImage: "info.circle.fill") }.tag(4)
            }
            .tint((AccentChoice(rawValue: accentRaw) ?? .cyan).color)
        }
        .preferredColorScheme(.dark)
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

struct ApplyBar: View {
    @EnvironmentObject var store: Store
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("変更 \(store.staged.count) 件").font(.headline)
                Text("適用前に自動でバックアップします").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button("取り消す") { store.clearStaged() }
                .buttonStyle(.bordered)
            Button {
                store.apply()
            } label: {
                if store.busy { ProgressView() } else { Text("適用する").bold() }
            }
            .buttonStyle(.borderedProminent).tint(.cyan)
            .disabled(store.busy || !store.loaded)
        }
        .padding(16)
        .glassCard(corner: 28)
        .padding(.horizontal, 16)
        .padding(.bottom, 56)
    }
}

// MARK: - Home

struct HomeView: View {
    @EnvironmentObject var store: Store
    private var hero: Preset { Presets.all[0] }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 6) {
                    Image(systemName: "circle.dashed.inset.filled")
                        .font(.system(size: 44)).foregroundStyle(.cyan)
                    Text("poth0le").font(.system(size: 42, weight: .bold, design: .rounded))
                    Text("道路の穴ぼこから、端末を掘り直す。")
                        .foregroundStyle(.secondary)
                    Text(store.deviceSummary).font(.caption).foregroundStyle(.secondary)
                }
                .padding(.top, 24)

                // Hero: AOD low-update
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: hero.symbol).font(.title2).foregroundStyle(.cyan)
                        Text(hero.title).font(.title3.bold())
                        Spacer()
                        Toggle("", isOn: Binding(get: { store.isPresetOn(hero) },
                                                 set: { _ in store.togglePreset(hero) }))
                            .labelsHidden().tint(.cyan)
                            .disabled(!store.loaded)
                    }
                    Text(hero.detail).font(.subheadline).foregroundStyle(.secondary)
                    Label("正直な限界：SEの液晶は60Hz固定でLTPOがありません。パネル自体のリフレッシュレートは下げられず、減らせるのはロック画面の描画更新だけです。バックライトは点いたままなので、画面オフより電池を使うことがあります。",
                          systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote).foregroundStyle(.yellow)
                }
                .padding(20).glassCard()

                // Status
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: store.loaded ? "checkmark.seal.fill" : "hourglass")
                            .foregroundStyle(store.loaded ? .green : .orange)
                        Text(store.loaded ? "MobileGestalt 読み込み済み" : "まだ読み込めていません")
                            .font(.headline)
                        Spacer()
                        if store.busy { ProgressView() }
                    }
                    Text(store.loaded
                         ? "CacheExtra \(store.extra.count) 件。プリセットやキー編集で変更を予約し、下のバーから適用してください。適用後は再起動が必要です。"
                         : "iOS 27.3以降はhotd0g経由でアクセスします。署名にApp Groupが含まれている必要があります。")
                        .font(.subheadline).foregroundStyle(.secondary)
                    HStack {
                        Button { store.load() } label: { Label("読み直す", systemImage: "arrow.clockwise") }
                            .buttonStyle(.borderedProminent).tint(.cyan)
                        Button { store.restoreLatestBackup() } label: { Label("バックアップに戻す", systemImage: "clock.arrow.circlepath") }
                            .buttonStyle(.bordered)
                    }
                    .disabled(store.busy)
                }
                .padding(20).glassCard()

                HStack(spacing: 12) {
                    statCard("プリセット", "\(Presets.all.count)件", "slider.horizontal.3")
                    statCard("キー", "\(store.extra.count)件", "list.bullet.rectangle")
                    statCard("予約中", "\(store.staged.count)件", "tray.full.fill")
                }

                Text("変更前に必ずバックアップを取ります。MobileGestaltのplistには端末の識別子が含まれるため、外部に共有しないでください。")
                    .font(.caption).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center).padding(.horizontal)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 120)
        }
    }
}

func statCard(_ title: String, _ value: String, _ symbol: String) -> some View {
    VStack(spacing: 5) {
        Image(systemName: symbol).foregroundStyle(.cyan)
        Text(value).font(.headline)
        Text(title).font(.caption).foregroundStyle(.secondary)
    }
    .frame(maxWidth: .infinity)
    .padding(.vertical, 14)
    .glassCard(corner: 20)
}

// MARK: - Presets

struct PresetsView: View {
    @EnvironmentObject var store: Store
    @State private var query = ""
    private func shown(_ category: String) -> [Preset] {
        Presets.all.filter {
            $0.category == category &&
            (query.isEmpty || $0.title.localizedCaseInsensitiveContains(query)
             || $0.detail.localizedCaseInsensitiveContains(query))
        }
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    Text("プリセット").font(.largeTitle.bold())
                    Spacer()
                    Button("全て外す") { store.stageRemoveAllPresets() }
                        .buttonStyle(.bordered).disabled(!store.loaded)
                }.padding(.top, 16)
                TextField("プリセットを検索", text: $query)
                    .textFieldStyle(.roundedBorder).autocorrectionDisabled()
                ForEach(Presets.categories, id: \.self) { category in
                    if !shown(category).isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(category).font(.title3.bold()).foregroundStyle(.cyan)
                            ForEach(shown(category)) { preset in
                                PresetRow(preset: preset)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 18).padding(.bottom, 120)
        }
    }
}

struct PresetRow: View {
    @EnvironmentObject var store: Store
    let preset: Preset
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: preset.symbol)
                .font(.title3).foregroundStyle(.cyan).frame(width: 34)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(preset.title).font(.headline)
                    if preset.caution {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption).foregroundStyle(.yellow)
                    }
                }
                Text(preset.detail).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer()
            Toggle("", isOn: Binding(get: { store.isPresetOn(preset) },
                                     set: { _ in store.togglePreset(preset) }))
                .labelsHidden().tint(.cyan)
                .disabled(!store.loaded)
        }
        .padding(16).glassCard(corner: 20)
    }
}

// MARK: - Field editor

struct FieldsView: View {
    @EnvironmentObject var store: Store
    @State private var query = ""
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
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("キー編集").font(.largeTitle.bold()).padding(.top, 16)
                Text("CacheExtraの全キーです。値をタップして編集できます。数字は整数、true / false は真偽値、それ以外は文字列として書き込みます。")
                    .font(.footnote).foregroundStyle(.secondary)
                TextField("キー名・日本語名で検索", text: $query)
                    .textFieldStyle(.roundedBorder)
                    .autocorrectionDisabled()
                Toggle("お気に入りだけ表示", isOn: $favoritesOnly).tint(.cyan)
                if !store.loaded {
                    Text("まだ読み込めていません。ホームで「読み直す」を押してください。")
                        .foregroundStyle(.secondary)
                }
                ForEach(keys, id: \.self) { key in
                    Button {
                        editingKey = key
                        editText = Store.describe(store.extra[key])
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                if let known = KnownKeys.names[key] {
                                    Text(known).font(.subheadline.bold()).foregroundStyle(.primary)
                                }
                                Text(key).font(.system(.footnote, design: .monospaced))
                                    .foregroundStyle(.primary).lineLimit(1)
                                Text(stagedDescription(key)).font(.caption).foregroundStyle(.cyan)
                            }
                            Spacer()
                            Button {
                                store.toggleFavorite(key)
                            } label: {
                                Image(systemName: store.favoriteKeys.contains(key) ? "star.fill" : "star")
                                    .foregroundStyle(.yellow)
                            }
                            .buttonStyle(.plain)
                            Image(systemName: "pencil").foregroundStyle(.secondary)
                        }
                        .padding(14).glassCard(corner: 18)
                    }
                    .buttonStyle(.plain)
                }
                VStack(alignment: .leading, spacing: 10) {
                    Text("キーを追加").font(.headline)
                    TextField("キー名", text: $newKey).textFieldStyle(.roundedBorder).autocorrectionDisabled()
                    TextField("値（数字 / true / false / 文字列）", text: $newValue).textFieldStyle(.roundedBorder).autocorrectionDisabled()
                    Button("追加を予約する") {
                        guard !newKey.isEmpty else { return }
                        store.stage(key: newKey, value: .set(parse(newValue)))
                        newKey = ""; newValue = ""
                    }.buttonStyle(.borderedProminent).tint(.cyan)
                }
                .padding(16).glassCard(corner: 20)
            }
            .padding(.horizontal, 18).padding(.bottom, 120)
        }
        .sheet(item: Binding(get: { editingKey.map { KeyItem(id: $0) } },
                             set: { editingKey = $0?.id })) { item in
            VStack(alignment: .leading, spacing: 16) {
                Text("キーを編集").font(.title2.bold())
                Text(item.id).font(.system(.footnote, design: .monospaced)).foregroundStyle(.secondary)
                Text("現在の値：" + Store.describe(store.extra[item.id])).font(.subheadline)
                TextField("新しい値", text: $editText).textFieldStyle(.roundedBorder).autocorrectionDisabled()
                HStack {
                    Button("削除を予約") { store.stage(key: item.id, value: .remove); editingKey = nil }
                        .buttonStyle(.bordered).tint(.red)
                    Spacer()
                    Button("キャンセル") { editingKey = nil }.buttonStyle(.bordered)
                    Button("予約する") {
                        store.stage(key: item.id, value: .set(parse(editText)))
                        editingKey = nil
                    }.buttonStyle(.borderedProminent).tint(.cyan)
                }
                Spacer()
            }
            .padding(22)
            .presentationDetents([.medium])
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
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("ログ").font(.largeTitle.bold())
                    Spacer()
                    Button("消す") { store.log.removeAll() }.buttonStyle(.bordered)
                }.padding(.top, 16)
                if store.log.isEmpty {
                    Text("まだログはありません。").foregroundStyle(.secondary)
                }
                ForEach(Array(store.log.enumerated()), id: \.offset) { _, line in
                    Text(line).font(.system(.caption, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 18).padding(.bottom, 120)
        }
    }
}

struct AboutView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("poth0le について").font(.largeTitle.bold()).padding(.top, 16)
                VStack(alignment: .leading, spacing: 10) {
                    Text("名前の由来").font(.headline).foregroundStyle(.cyan)
                    Text("potholeは道路の穴ぼこ。誰もが避けて通る日常の嫌なものです。でも脱獄界では「穴」こそが入口で、hotd0gやworse_queryのようなexploitの穴を通って、非脱獄でも端末を掘り直せます。poth0leはその穴ぼこを、oを0に置き換える脱獄界のノリ（unc0ver、hotd0g）で名付けた万能カスタマイズアプリです。避けるはずの穴に、あえて落ちてみる。")
                    Text("できること").font(.headline).foregroundStyle(.cyan)
                    Text("・プリセット\(Presets.all.count)件（パック、常時表示の低更新モード、Dynamic Island、Apple Intelligenceなど）\n・MobileGestalt（CacheExtra）の全キー編集、お気に入り、日本語名検索\n・プロファイル保存・共有・読み込み、変更履歴、バックアップ一覧と復元\n・ファイルブラウザ（Library / Media / Containers、読み取り専用）\n・アプリ一覧とキャッシュ整理、デバイス情報、電池・熱のライブ表示\n・.tendies／.batterの中身確認、壁紙・アイコン画像メーカー\n・アクセス経路（hotd0g / worse_query）の切り替えと診断\n・画面更新の実測（FPS計測）、変更の差分確認、状態チェック、外観のアクセントカラー")
                    Text("できないこと（正直に）").font(.headline).foregroundStyle(.cyan)
                    Text("・SEの液晶パネルは60Hz固定でLTPOがありません。パネル自体のリフレッシュレートは下げられません。減らせるのはロック画面の描画更新だけです。\n・デーモンの無効化はblobswap＋ペアリング経由の別経路が必要で、このアプリではできません（デーモン図鑑参照）。\n・PosterBoardへの壁紙直接インストールはiOS 27.3では未対応です。\n・電池の最大容量・サイクル数は非脱獄では取得できません。")
                }.padding(18).glassCard()

                VStack(alignment: .leading, spacing: 10) {
                    Text("クレジット").font(.headline).foregroundStyle(.cyan)
                    Text("UIとアプリ本体は新規実装です。MobileGestaltへのアクセス層はGestaltX（huamidev、GPL-3.0）の実装を参考に組み込んでいます。hotd0gはlostfnm、worse_queryはforcequitOS / Taj C、キー対応表はMGKeys / Nuggetを参照しました。")
                    Text("ライセンス：GNU GPL v3").font(.footnote).foregroundStyle(.secondary)
                    Text("セキュリティ研究と教育目的に限ります。自分が所有している端末でのみ使ってください。変更前にバックアップを取り、自己責任で適用してください。MobileGestaltのplistには端末の識別子が含まれるため、外部に共有しないでください。")
                        .font(.footnote).foregroundStyle(.secondary)
                }.padding(18).glassCard()
            }
            .padding(.horizontal, 18).padding(.bottom, 120)
        }
    }
}
