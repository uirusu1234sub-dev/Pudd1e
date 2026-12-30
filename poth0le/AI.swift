// SPDX-License-Identifier: GPL-3.0-only
// poth0le — AI guide: say what you want to do in natural language and
// jump straight to the matching preset / key / screen.
//
// Real language models only, no imitation AI:
//  1. Built-in SLM (Qwen2.5-1.5B-Instruct via llama.cpp, see
//     SLM.swift) once its model file is downloaded — free and
//     fully on-device.
//  2. Apple Foundation Models — the on-device LLM behind Apple
//     Intelligence (iOS 26+), fully offline, no key, no account.
//  3. Optional user-configured remote endpoint (OpenAI-compatible
//     chat completions). Each user sets their own endpoint / model /
//     key; the key lives in the Keychain and is never embedded in
//     the app. The guide never connects to anyone's personal
//     account — it speaks as poth0le's own dedicated assistant.
// If neither model is available, a plain keyword search is used and
// clearly labelled as such (not presented as AI).
import SwiftUI
import FoundationModels
import Security

// MARK: - Routing

enum ToolRoute: String, Hashable, CaseIterable {
    case feedback, keys, files, apps, profiles, backups, history, diff
    case device, battery, fps, health, wallpaper, icon
    case daemons, diagnostics, appearance, log, ai
    case ipa, sources, appid, daemonPlan, poster, refresh, spoof
}

@MainActor
final class Router: ObservableObject {
    @Published var tab = 0
    @Published var presetQuery = ""
    @Published var fieldQuery = ""
    @Published var toolsPath: [ToolRoute] = []

    func openPreset(_ preset: Preset) {
        presetQuery = preset.title
        tab = 1
    }
    func openKey(_ key: String) {
        fieldQuery = key
        tab = 2
    }
    func openTool(_ route: ToolRoute) {
        toolsPath = [route]
        tab = 3
    }
    func openTab(_ index: Int) { tab = index }
}

// MARK: - Destination catalog

struct AIDestination: Identifiable {
    enum Kind {
        case preset(Preset)
        case tool(ToolRoute)
        case key(String)
        case tab(Int)
    }
    let id: String
    let title: String
    let detail: String
    let symbol: String
    let color: IconColor
    let kind: Kind
    var keywords: String = ""
}

enum AICatalog {
    static var all: [AIDestination] {
        var list: [AIDestination] = []
        for preset in Presets.all {
            list.append(AIDestination(
                id: "preset:" + preset.id,
                title: preset.title,
                detail: preset.detail,
                symbol: preset.symbol,
                color: categoryColor(preset.category),
                kind: .preset(preset),
                keywords: preset.category))
        }
        let tools: [(ToolRoute, String, String, String, IconColor, String)] = [
            (.files, L("ファイルブラウザ"), L("Library / Media / Containers を読み取り専用で閲覧"), "folder.fill", .blue, L("ファイル フォルダ 中身 見る")),
            (.apps, L("アプリとキャッシュ"), L("アプリ一覧とキャッシュ整理で空き容量を増やす"), "app.badge.fill", .indigo, L("容量 空き ストレージ 整理 消す 軽く")),
            (.profiles, L("プロファイル"), L("変更の組み合わせを保存と共有・読み込み"), "person.crop.rectangle.stack.fill", .purple, L("保存 共有 組み合わせ セット")),
            (.backups, L("バックアップ"), L("バックアップの作成、復元、書き出し"), "clock.arrow.circlepath", .green, L("戻す 復元 元に戻す 失敗")),
            (.history, L("変更履歴"), L("適用・復元などの記録"), "list.bullet.clipboard.fill", .orange, L("履歴 記録 何した")),
            (.diff, L("変更の差分"), L("予約中の変更を適用前に最終確認"), "arrow.left.arrow.right", .teal, L("確認 差分 適用前")),
            (.device, L("デバイス情報"), L("機種・OS・ストレージ・画面などの情報"), "iphone", .gray, L("機種 モデル 情報 スペック")),
            (.battery, L("バッテリーと温度"), L("電池残量・充電状態・発熱状態をライブ表示"), "battery.75percent", .green, L("電池 バッテリー 熱い 発熱 充電")),
            (.fps, L("画面更新の測定"), L("描画フレームレートの実測とフレーム時間"), "gauge.with.dots.needle.67percent", .blue, L("fps リフレッシュレート Hz 滑らか カクカク")),
            (.health, L("状態の確認"), L("いまの端末の状態を読み取り専用で確認"), "heart.text.square.fill", .pink, L("状態 確認 チェック 有効 無効")),
            (.wallpaper, L("壁紙とPosterBoard"), L(".tendies の中身確認と壁紙画像メーカー"), "photo.on.rectangle.angled", .cyan, L("壁紙 ロック画面 tendies posterboard")),
            (.icon, L("アイコン作成"), L("Liquid Glass風アイコンを作成して書き出します"), "app.gift.fill", .orange, L("アイコン 画像 作る")),
            (.daemons, L("デーモン一覧"), L("止められる／止められないデーモンの解説"), "gearshape.2.fill", .gray, L("デーモン 止める 無効化 thermalmonitord 熱")),
            (.diagnostics, L("診断と設定"), L("アクセス経路の切り替えと接続診断。リスプリングはツールタブから実行できます"), "stethoscope", .red, L("診断 接続 エラー hotd0g 経路 リスプリング respring SpringBoard 再起動")),
            (.appearance, L("外観"), L("アクセントカラーを変える"), "paintbrush.fill", .purple, L("色 外観 アクセント テーマ")),
            (.log, L("ログ"), L("アクセス層のログ"), "terminal.fill", .gray, L("ログ エラー 記録")),
        ]
        for tool in tools {
            list.append(AIDestination(
                id: "tool:" + tool.0.rawValue, title: tool.1, detail: tool.2,
                symbol: tool.3, color: tool.4, kind: .tool(tool.0), keywords: tool.5))
        }
        for (key, name) in KnownKeys.names.sorted(by: { $0.value < $1.value }) {
            list.append(AIDestination(
                id: "key:" + key, title: name + L("（キー編集）"),
                detail: L("CacheExtraキー ") + key + L(" を直接編集"),
                symbol: "key.fill", color: .brown, kind: .key(key),
                keywords: L("キー 直接 編集 ") + key))
        }
        return list
    }

    static func promptCatalog() -> String {
        all.map { "\($0.id) | \($0.title) | \($0.detail)" }.joined(separator: "\n")
    }
}

// MARK: - AI engine

struct AIAnswer {
    var message: String
    var destinations: [AIDestination]
    var engineName: String
}

enum AIEngine {
    static var foundationAvailabilityText: String {
        switch SystemLanguageModel.default.availability {
        case .available:
            return L("利用できます（オンデバイスLLM）")
        case .unavailable(.deviceNotEligible):
            return L("この端末では利用できません（Apple Intelligence非対応判定）")
        case .unavailable(.appleIntelligenceNotEnabled):
            return L("Apple Intelligenceがオフです")
        case .unavailable(.modelNotReady):
            return L("モデルを準備中です（ダウンロード待ち）")
        case .unavailable:
            return L("利用できません")
        }
    }

    static var foundationAvailable: Bool {
        SystemLanguageModel.default.isAvailable
    }

    private static var instructions: String {
        L("あなたは「poth0le専用アシスタント」です。iPhoneカスタマイズアプリ「poth0le」の案内だけを担当する、独立した人格として振る舞ってください。")
            + L("ご利用の方が、ご希望を自然な言葉で入力します。")
            + L("messageは、Appleの案内のような丁寧で簡潔な言葉遣いに統一してください。")
            + L("下のカタログから、目的に合う項目を最大5件、合う順に選んでください。")
            + L("カタログにない項目を作ってはいけません。IDは正確にコピーしてください。")
            + L("ご利用いただけない機能は、messageで正直に伝えた上で、最も近い項目を選んでください。")
            + L("返答は次のJSONだけにしてください。説明文やコードブロックは付けないでください。")
            + "{\"message\":\"" + L("短いご案内（2文まで）") + "\",\"ids\":[\"id1\",\"id2\"]}"
    }

    static func ask(_ question: String, mode: AIMode) async -> AIAnswer {
        let catalog = AICatalog.all
        // 1. Built-in SLM: the free default once downloaded.
        if mode == .slm || (mode == .auto && SLMModel.isDownloaded) {
            if SLMModel.isDownloaded {
                let candidates = preselect(question, catalog: catalog)
                let shortCatalog = candidates
                    .map { "\($0.id) | \($0.title) | \($0.detail)" }
                    .joined(separator: "\n")
                if let answer = try? await SLMEngine.shared.generate(
                    system: instructions,
                    user: L("カタログ:\n\(shortCatalog)\n\nご希望: \(question)")) {
                    return resolve(answer, catalog: catalog,
                                   engine: L("内蔵SLM（Qwen2.5-1.5B・端末内）"))
                }
            }
            if mode == .slm {
                return keywordFallback(question, catalog: catalog,
                    note: L("内蔵SLMのモデルがまだダウンロードされていないため、キーワード検索でお探ししました。下の「内蔵SLM」からダウンロードできます。"))
            }
        }
        // 2. Remote model, if the user configured one and chose it,
        //    or in auto mode when on-device AI is unavailable.
        if mode == .remote || (mode == .auto && !foundationAvailable && RemoteAI.isConfigured) {
            if let answer = try? await RemoteAI.ask(question, instructions: instructions,
                                                    catalog: AICatalog.promptCatalog()) {
                return resolve(answer, catalog: catalog, engine: L("リモートAI（ご自身の接続先）"))
            }
            if mode == .remote {
                return keywordFallback(question, catalog: catalog,
                                       note: L("リモートAIに接続できなかったため、キーワード検索でお探ししました。"))
            }
        }
        // 3. On-device Foundation Models LLM.
        if foundationAvailable {
            do {
                let session = LanguageModelSession(instructions: instructions)
                let prompt = L("カタログ:\n\(AICatalog.promptCatalog())\n\nご希望: \(question)")
                let response = try await session.respond(to: prompt)
                return resolve(response.content, catalog: catalog,
                               engine: L("Apple Foundation Models（オンデバイスAI）"))
            } catch {
                return keywordFallback(question, catalog: catalog,
                                       note: L("オンデバイスAIが応答しなかったため、キーワード検索でお探ししました。"))
            }
        }
        // 4. Honest non-AI fallback.
        return keywordFallback(question, catalog: catalog,
                               note: L("この端末ではオンデバイスAIをご利用いただけないため、キーワード検索でお探ししました（AIではありません）。「ツール」＞「AIに相談」の設定でリモートAIに接続すると、AIによるご案内をご利用いただけます。"))
    }

    /// Narrows the catalog for the SLM's context window: keyword
    /// overlap first, then the head of the catalog to fill up.
    private static func preselect(_ question: String,
                                  catalog: [AIDestination]) -> [AIDestination] {
        let terms = question
            .components(separatedBy: CharacterSet(charactersIn: L(" 　、。・！？!?「」")))
            .filter { $0.count >= 2 }
        func score(_ d: AIDestination) -> Int {
            let haystack = d.title + " " + d.detail + " " + d.keywords
            return terms.reduce(0) {
                $0 + (haystack.localizedCaseInsensitiveContains($1) ? 1 : 0)
            }
        }
        let ranked = catalog.sorted { score($0) > score($1) }
        var picked = Array(ranked.prefix(24))
        if picked.count < 24 {
            for d in catalog where !picked.contains(where: { $0.id == d.id }) {
                picked.append(d)
                if picked.count >= 24 { break }
            }
        }
        return picked
    }

    private static func resolve(_ raw: String, catalog: [AIDestination], engine: String) -> AIAnswer {
        var message = ""
        var ids: [String] = []
        if let start = raw.firstIndex(of: "{"), let end = raw.lastIndex(of: "}"),
           let data = String(raw[start...end]).data(using: .utf8),
           let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            message = obj["message"] as? String ?? ""
            ids = obj["ids"] as? [String] ?? []
        }
        if ids.isEmpty {
            // Salvage any catalog IDs mentioned in the reply.
            ids = catalog.filter { raw.contains($0.id) }.map(\.id)
        }
        let byID = Dictionary(uniqueKeysWithValues: catalog.map { ($0.id, $0) })
        let destinations = ids.compactMap { byID[$0] }
        if destinations.isEmpty {
            return keywordFallback(raw, catalog: catalog,
                                   note: L("AIの回答から該当項目を特定できなかったため、キーワード検索でお探ししました。"))
        }
        return AIAnswer(message: message.isEmpty ? L("ご希望に合う設定をご案内します。") : message,
                        destinations: destinations, engineName: engine)
    }

    static func keywordFallback(_ question: String, catalog: [AIDestination], note: String) -> AIAnswer {
        let terms = question
            .components(separatedBy: CharacterSet(charactersIn: L(" 　、。・！？!?「」")))
            .filter { $0.count >= 2 }
        func score(_ d: AIDestination) -> Int {
            let haystack = d.title + " " + d.detail + " " + d.keywords
            var s = 0
            for term in terms where haystack.localizedCaseInsensitiveContains(term) {
                s += d.title.localizedCaseInsensitiveContains(term) ? 3 : 1
            }
            // Common intent synonyms.
            let synonyms: [(String, [String])] = [
                (L("電池"), [L("省電力"), L("充電"), "AOD", L("常時表示")]),
                (L("熱"), [L("バッテリーと温度"), L("デーモン")]),
                (L("容量"), [L("キャッシュ"), L("アプリとキャッシュ")]),
                (L("島"), ["Dynamic Island", L("ホームバー")]),
                ("Siri", ["Apple Intelligence", L("生成モデル"), "Siri AI"]),
                (L("壁紙"), [L("壁紙"), L("視差")]),
                (L("戻"), [L("バックアップ"), L("差分")]),
            ]
            for (needle, boosts) in synonyms where question.contains(needle) {
                if boosts.contains(where: { d.title.contains($0) }) { s += 2 }
            }
            return s
        }
        let ranked = catalog.map { ($0, score($0)) }
            .filter { $0.1 > 0 }
            .sorted { $0.1 > $1.1 }
            .prefix(5)
            .map(\.0)
        return AIAnswer(message: note,
                        destinations: Array(ranked),
                        engineName: L("キーワード検索（AI利用不可時の代替）"))
    }
}

enum AIMode: String, CaseIterable {
    case auto, slm, onDevice, remote
    var label: String {
        switch self {
        case .auto: return L("自動")
        case .slm: return L("内蔵SLM")
        case .onDevice: return L("オンデバイス")
        case .remote: return L("リモート")
        }
    }
}

// MARK: - Optional user-configured remote model (no embedded credentials)

enum RemoteAI {
    static var endpoint: String {
        get { UserDefaults.standard.string(forKey: "poth0le.ai.endpoint") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "poth0le.ai.endpoint") }
    }
    static var model: String {
        get { UserDefaults.standard.string(forKey: "poth0le.ai.model") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "poth0le.ai.model") }
    }
    static var isConfigured: Bool { !endpoint.isEmpty && !model.isEmpty }

    static func ask(_ question: String, instructions: String, catalog: String) async throws -> String {
        guard let url = URL(string: endpoint), isConfigured else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let key = Keychain.read(), !key.isEmpty {
            request.setValue("Bearer " + key, forHTTPHeaderField: "Authorization")
        }
        let body: [String: Any] = [
            "model": model,
            "temperature": 0.2,
            "messages": [
                ["role": "system", "content": instructions],
                ["role": "user", "content": L("カタログ:\n\(catalog)\n\nご希望: \(question)")],
            ],
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
              let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = obj["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw URLError(.badServerResponse)
        }
        return content
    }
}

enum Keychain {
    private static let service = "com.poth0le.app.ai"
    private static let account = "remote-api-key"

    static func save(_ value: String) {
        delete()
        guard !value.isEmpty, let data = value.data(using: .utf8) else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        SecItemAdd(query as CFDictionary, nil)
    }

    static func read() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func delete() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
    }
}

// MARK: - AI guide screen

struct AIGuideView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var router: Router
    @State private var question = ""
    @State private var asking = false
    @State private var answer: AIAnswer?
    @AppStorage("poth0le.ai.mode") private var modeRaw = AIMode.auto.rawValue
    @FocusState private var inputFocused: Bool

    private let examples = [
        L("電池持ちを良くしたい"),
        L("ロック画面を常時表示にしたいけど省電力で"),
        L("Dynamic Islandとホームバーを付けたい"),
        L("Apple Intelligenceを使えるようにしたい"),
        L("容量を空けたい"),
        L("変更を元に戻したい"),
    ]

    var body: some View {
        List {
            Section {
                TextField(L("どのようなことをご希望ですか？"), text: $question, axis: .vertical)
                    .lineLimit(2...4)
                    .focused($inputFocused)
                    .submitLabel(.search)
                    .onSubmit { ask() }
                Button {
                    ask()
                } label: {
                    if asking {
                        HStack { ProgressView(); Text(L("考え中…")) }
                            .frame(maxWidth: .infinity)
                    } else {
                        Label(L("AIに相談"), systemImage: "sparkles")
                            .frame(maxWidth: .infinity)
                    }
                }
                .primaryAction()
                .disabled(asking || question.trimmingCharacters(in: .whitespaces).isEmpty)
            } header: {
                Text(L("ご希望を入力してください"))
            }

            // Suggestion chips as real glass capsules (pattern from
            // GonzaloFuentes28/LiquidGlassCheatsheet, MIT): one
            // GlassEffectContainer so nearby glass blends, official
            // .glassEffect(.regular.interactive()) on each chip.
            Section(L("例")) {
                ScrollView(.horizontal, showsIndicators: false) {
                    GlassEffectContainer(spacing: 8) {
                        HStack(spacing: 8) {
                            ForEach(examples, id: \.self) { example in
                                Button(example) { question = example; ask() }
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 9)
                                    .glassEffect(.regular.interactive(), in: .capsule)
                            }
                        }
                        .padding(.vertical, 4)
                        .padding(.horizontal, 2)
                    }
                }
                .listRowInsets(EdgeInsets(top: 4, leading: 12, bottom: 4, trailing: 12))
                .listRowBackground(Color.clear)
            }

            if let answer {
                Section {
                    Text(answer.message)
                        .fixedSize(horizontal: false, vertical: true)
                    if answer.destinations.isEmpty {
                        Text(L("該当する項目が見つかりませんでした。言い方を変えてみてください。"))
                            .foregroundStyle(.secondary)
                    }
                    ForEach(answer.destinations) { destination in
                        destinationRow(destination)
                    }
                } header: {
                    Text(L("案内"))
                } footer: {
                    Text(L("使用エンジン：") + answer.engineName)
                }
            }

            Section {
                LabeledContent(L("オンデバイスAI")) {
                    Text(AIEngine.foundationAvailabilityText)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.trailing)
                }
                Picker(L("使うAI"), selection: $modeRaw) {
                    ForEach(AIMode.allCases, id: \.rawValue) { mode in
                        Text(mode.label).tag(mode.rawValue)
                    }
                }
                NavigationLink(destination: SLMSettingsView()) {
                    RowLabel(title: L("内蔵SLM"),
                             detail: SLMModel.isDownloaded
                                 ? L("ダウンロード済み・無料で利用できます")
                                 : L("未ダウンロード・約1.1GB"),
                             symbol: "cpu", color: .green)
                }
                NavigationLink(destination: RemoteAISettingsView()) {
                    RowLabel(title: L("リモートAI"), detail: L("任意・ご自身の接続先"),
                             symbol: "network", color: .blue)
                }
            } header: {
                Text(L("AIの利用状況"))
            } footer: {
                Text(L("内蔵SLMとオンデバイスAIは、通信なし・キー不要で無料です。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("AIに相談"))
        .navigationBarTitleDisplayMode(.inline)
        .scrollDismissesKeyboard(.interactively)
    }

    @ViewBuilder
    private func destinationRow(_ destination: AIDestination) -> some View {
        if case .preset(let preset) = destination.kind {
            HStack(spacing: 4) {
                PresetToggleRow(preset: preset,
                                isOn: Binding(get: { store.isPresetOn(preset) },
                                              set: { _ in store.togglePreset(preset) }),
                                disabled: !store.loaded)
                Button { open(destination) } label: {
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .frame(width: 28, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L("\(preset.title)を開く"))
            }
        } else {
            Button { open(destination) } label: {
                HStack(spacing: 8) {
                    RowLabel(title: destination.title, detail: shortDetail(destination),
                             symbol: destination.symbol, color: destination.color)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private func shortDetail(_ destination: AIDestination) -> String {
        // One short line in the row; the full text is in the catalog.
        let first = destination.detail.split(separator: "。").first.map(String.init) ?? destination.detail
        return first.count > 24 ? String(first.prefix(24)) + "…" : first
    }

    private func open(_ destination: AIDestination) {
        switch destination.kind {
        case .preset(let preset): router.openPreset(preset)
        case .tool(let route): router.openTool(route)
        case .key(let key): router.openKey(key)
        case .tab(let index): router.openTab(index)
        }
    }

    private func ask() {
        let q = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty, !asking else { return }
        inputFocused = false
        asking = true
        let mode = AIMode(rawValue: modeRaw) ?? .auto
        Task {
            let result = await AIEngine.ask(q, mode: mode)
            await MainActor.run {
                answer = result
                asking = false
            }
        }
    }
}

/// Remote endpoint settings on their own pushed screen, like Settings
/// sub-pages, instead of cluttering the guide screen.
struct RemoteAISettingsView: View {
    @State private var endpoint = RemoteAI.endpoint
    @State private var model = RemoteAI.model
    @State private var apiKey = ""
    @State private var savedNote = ""
    @State private var confirmingDelete = false

    var body: some View {
        List {
            Section {
                TextField(L("エンドポイントURL（OpenAI互換）"), text: $endpoint)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .keyboardType(.URL)
                    .font(.system(.footnote, design: .monospaced))
                TextField(L("モデル名"), text: $model)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                SecureField(L("APIキー（任意）"), text: $apiKey)
                Button(L("接続先を保存")) {
                    RemoteAI.endpoint = endpoint.trimmingCharacters(in: .whitespaces)
                    RemoteAI.model = model.trimmingCharacters(in: .whitespaces)
                    if !apiKey.isEmpty { Keychain.save(apiKey); apiKey = "" }
                    savedNote = L("保存しました。")
                }
                .disabled(endpoint.trimmingCharacters(in: .whitespaces).isEmpty
                          || model.trimmingCharacters(in: .whitespaces).isEmpty)
                if !savedNote.isEmpty {
                    Text(savedNote).font(.footnote).foregroundStyle(.green)
                }
            } footer: {
                Text(L("キーはKeychainにだけ保存されます。アプリには埋め込まれていません。"))
            }
            if RemoteAI.isConfigured {
                Section {
                    Button(role: .destructive) { confirmingDelete = true } label: {
                        Label(L("接続先を消す"), systemImage: "trash")
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("リモートAI"))
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(L("接続先を消しますか？"),
                            isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button(L("削除"), role: .destructive) {
                RemoteAI.endpoint = ""; RemoteAI.model = ""
                endpoint = ""; model = ""
                Keychain.delete()
                savedNote = L("接続先を消しました。")
            }
            Button(L("キャンセル"), role: .cancel) {}
        }
    }
}


/// Built-in SLM model management: download (with size shown first),
/// verify, delete. The model is Qwen2.5-1.5B-Instruct Q4_K_M
/// (Apache-2.0); the runtime is llama.cpp (MIT).
struct SLMSettingsView: View {
    @ObservedObject private var downloader = SLMDownloader.shared
    @State private var confirmingDelete = false
    @State private var downloaded = SLMModel.isDownloaded

    var body: some View {
        List {
            Section {
                LabeledContent(L("モデル"), value: SLMModel.displayName)
                LabeledContent(L("状態"),
                               value: downloaded ? L("ダウンロード済み")
                                                 : L("未ダウンロード"))
                if downloader.downloading {
                    ProgressView(value: downloader.progress) {
                        Text(L("ダウンロード中… \(Int(downloader.progress * 100))%"))
                    }
                    Button(L("キャンセル"), role: .cancel) { downloader.cancel() }
                } else if !downloaded {
                    Button(L("モデルをダウンロード（約1.1GB）")) {
                        downloader.start()
                    }
                    .primaryAction()
                }
                if !downloader.errorText.isEmpty {
                    Text(downloader.errorText)
                        .font(.footnote).foregroundStyle(.red)
                }
            } header: {
                Text(L("内蔵SLM"))
            } footer: {
                Text(L("端末内だけで動作する小規模言語モデルです。ダウンロード後は通信なし・無料で、AI案内の既定として使われます。Wi-Fiでのダウンロードをおすすめします。"))
            }
            if downloaded {
                Section {
                    Button(role: .destructive) { confirmingDelete = true } label: {
                        Label(L("モデルを削除"), systemImage: "trash")
                    }
                }
            }
            Section {
                Text(L("モデル：Qwen2.5-1.5B-Instruct（Qwenチーム、Apache License 2.0）。ランタイム：llama.cpp（MIT License）。"))
                    .font(.footnote).foregroundStyle(.secondary)
            } header: {
                Text(L("ライセンス"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("内蔵SLM"))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: downloader.downloading) { _, active in
            if !active { downloaded = SLMModel.isDownloaded }
        }
        .confirmationDialog(L("モデルを削除しますか？"),
                            isPresented: $confirmingDelete,
                            titleVisibility: .visible) {
            Button(L("削除"), role: .destructive) {
                SLMModel.delete()
                downloaded = false
            }
            Button(L("キャンセル"), role: .cancel) {}
        }
    }
}
