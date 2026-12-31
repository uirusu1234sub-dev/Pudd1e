// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — feature test checklist. One list covering every
// feature, including the customization and more-tools catalogues,
// so each can be opened and marked from a single place. It lives
// inside Feedback instead of taking a sixth tab or a separate
// Tools entry: the five system tabs stay as they are. Results
// and memos are kept in this app's defaults, and are sent only
// when the user reviews them and taps Send, through the same
// anonymous relay as feedback, with the same redacted logs and
// analysis attached when the toggle is on.
import SwiftUI

enum FeatureTestResult: String, CaseIterable {
    case untested, passed, failed

    var title: String {
        switch self {
        case .untested:
            return CL("未確認", "Not checked", "未确认", "Sin comprobar")
        case .passed:
            return CL("問題なし", "Works", "没有问题", "Funciona")
        case .failed:
            return CL("問題あり", "Problem", "有问题", "Con problemas")
        }
    }
    var symbol: String {
        switch self {
        case .untested: return "circle"
        case .passed: return "checkmark.circle.fill"
        case .failed: return "exclamationmark.circle.fill"
        }
    }
    var color: Color {
        switch self {
        case .untested: return .secondary
        case .passed: return .green
        case .failed: return .orange
        }
    }
}

struct FeatureTestRecord: Codable {
    var result: String = FeatureTestResult.untested.rawValue
    var memo: String = ""
}

enum FeatureTestStore {
    static func load(_ raw: String) -> [String: FeatureTestRecord] {
        guard let data = raw.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(
                [String: FeatureTestRecord].self, from: data)
        else { return [:] }
        return decoded
    }
    static func save(_ records: [String: FeatureTestRecord]) -> String {
        guard let data = try? JSONEncoder().encode(records),
              let text = String(data: data, encoding: .utf8)
        else { return "{}" }
        return text
    }
}

/// Where a checklist item leads. Tab items switch tabs (the
/// checklist stays in the Tools stack, so coming back to Tools
/// returns to it); the rest push the feature's own screen, or
/// show the control itself when the feature is a single row.
enum FeatureTestTarget {
    case tab(Int)
    case home, presets, packs, individual, keys, island, tools
    case files, apps, wallpaper, daemons, spoof, appearance
    case respring, profiles, history, diagnostics, log
    case backups, about, feedback, update, language, settings
    case candidate(CandidateFeature)
    case more(MoreFeature)
    case workshop(WorkshopFeature)
    case watchFace(String)
}

struct FeatureTestItem: Identifiable {
    let id: String
    let section: String
    let title: String
    let detail: String
    let symbol: String
    let color: IconColor
    let target: FeatureTestTarget
}

enum FeatureTestCatalogue {
    static var basicSection: String {
        CL("基本", "Basics", "基本", "Básico")
    }
    static var toolsSection: String { L("ツール") }
    static var customizationSection: String {
        CL("カスタマイズ", "Customization", "自定义", "Personalización")
    }
    static var moreSection: String {
        CL("その他のツール", "More Tools", "更多工具", "Más herramientas")
    }
    static var workshopSection: String {
        CL("工房と監査", "Workshops and Audit", "工坊与审计", "Talleres y auditoría")
    }
    static var sections: [String] {
        [basicSection, toolsSection, customizationSection, moreSection, workshopSection]
    }

    static var items: [FeatureTestItem] {
        var list: [FeatureTestItem] = [
            item("home", basicSection, L("ホーム"),
                 CL("状態の表示、再読み込み、バックアップ", "Status, reload and backup", "状态、重新加载与备份", "Estado, recarga y copia"),
                 "house.fill", .blue, .tab(0)),
            item("presets", basicSection, L("プリセット"),
                 CL("各プリセットの切り替えと適用", "Toggle and apply presets", "切换并应用各预设", "Activar y aplicar preajustes"),
                 "slider.horizontal.3", .indigo, .tab(1)),
            item("packs", basicSection, L("パック"),
                 L("まとめて切り替える設定"),
                 "shippingbox.fill", .indigo, .packs),
            item("individual", basicSection, L("個別設定"),
                 L("Gestaltの全項目を1つずつ切り替えます"),
                 "list.bullet.rectangle.fill", .indigo, .individual),
            item("keys", basicSection, L("キー編集"),
                 L("全キーの編集"),
                 "key.fill", .yellow, .keys),
            item("island", basicSection, L("Dynamic Islandを常に描画"),
                 L("何も表示されていないときもDynamic Islandを描画"),
                 "capsule.fill", .blue, .island),
            item("tools", basicSection, L("ツール"),
                 CL("ツール一覧の表示と検索", "Tool list and search", "工具列表与搜索", "Lista de herramientas y búsqueda"),
                 "wrench.and.screwdriver.fill", .orange, .tab(2)),
            item("backups", basicSection, L("バックアップ"),
                 CL("作成、復元、設定コード", "Create, restore and settings code", "创建、恢复与设置代码", "Crear, restaurar y código de ajustes"),
                 "clock.arrow.circlepath", .green, .tab(3)),
            item("about", basicSection, L("情報"),
                 CL("バージョン、機能、クレジット", "Version, features and credits", "版本、功能与致谢", "Versión, funciones y créditos"),
                 "info.circle.fill", .gray, .tab(4)),

            item("files", toolsSection, L("ファイルブラウザ"),
                 L("読み取り専用"),
                 "folder.fill", .blue, .files),
            item("apps", toolsSection, L("アプリとキャッシュ"),
                 L("キャッシュ整理"),
                 "app.badge.fill", .indigo, .apps),
            item("wallpaper", toolsSection, L("壁紙"),
                 L("内容の確認と壁紙の作成"),
                 "photo.on.rectangle.angled", .cyan, .wallpaper),
            item("watch.hermes", toolsSection,
                 CL("エルメス文字盤", "Hermès Watch Faces", "Hermès 表盘", "Esferas Hermès"),
                 CL("同期でApple Watchへ追加します", "Add to Apple Watch by sync", "通过同步添加到 Apple Watch", "Añadir al Apple Watch por sincronización"),
                 "applewatch", .orange, .watchFace("hermes")),
            item("watch.faceFile", toolsSection,
                 CL("文字盤ファイルの取り込み", "Import a Watch Face File", "导入表盘文件", "Importar un archivo de esfera"),
                 CL(".watchfaceファイルを確認して追加します", "Review and add a .watchface file", "查看并添加 .watchface 文件", "Revisar y añadir un archivo .watchface"),
                 "square.and.arrow.down.fill", .cyan, .watchFace("faceFile")),
            item("daemons", toolsSection, L("デーモン無効化"),
                 CL("選んで下のボタンで適用", "Choose, then apply below", "选择后点按下方应用", "Elige y aplica abajo"),
                 "gearshape.2.fill", .gray, .daemons),
            item("spoof", toolsSection, L("機種偽装"),
                 L("ProductType、機種名"),
                 "iphone.gen3", .orange, .spoof),
            item("appearance", toolsSection, L("外観"),
                 L("アクセントカラー"),
                 "paintbrush.fill", .purple, .appearance),
            item("respring", toolsSection, L("リスプリング"),
                 L("SpringBoardを再起動します"),
                 "arrow.triangle.2.circlepath", .orange, .respring),
            item("profiles", toolsSection, L("プロファイルと設定コード"),
                 L("保存と共有"),
                 "person.crop.rectangle.stack.fill", .purple, .profiles),
            item("history", toolsSection, L("変更履歴"),
                 L("適用と復元の記録"),
                 "list.bullet.clipboard.fill", .orange, .history),
            item("diagnostics", toolsSection, L("診断と設定"),
                 L("経路・接続診断"),
                 "stethoscope", .red, .diagnostics),
            item("log", toolsSection, L("ログ"),
                 L("アクセス層の記録"),
                 "terminal.fill", .gray, .log),
            item("feedback", toolsSection, L("フィードバック"),
                 CL("匿名で送信、機能テスト", "Send anonymously, feature tests", "匿名发送、功能测试", "Envío anónimo, prueba de funciones"),
                 "paperplane.fill", .blue, .feedback),
            item("update", toolsSection, L("ソフトウェアアップデート"),
                 CL("新しいバージョンの確認と取得", "Check for and get new versions", "检查并获取新版本", "Buscar y obtener versiones nuevas"),
                 "gearshape.fill", .gray, .update),
            item("language", toolsSection, L("言語"),
                 L("アプリ内の表示言語です。システムを選ぶと端末の言語に合わせます。"),
                 "globe", .blue, .language),
            item("settings", toolsSection, L("設定"),
                 CL("右上の丸い設定ボタンから開きます", "Opens from the round settings button at the top right", "从右上角的圆形设置按钮打开", "Se abre con el botón redondo de ajustes de arriba a la derecha"),
                 "gearshape.fill", .gray, .settings),
        ]
        for feature in CandidateFeature.allCases {
            list.append(item("candidate.\(feature.rawValue)",
                             customizationSection, feature.title,
                             feature.detail, feature.symbol,
                             feature.color, .candidate(feature)))
        }
        for feature in MoreFeature.allCases {
            list.append(item("more.\(feature.rawValue)",
                             moreSection, feature.title,
                             feature.detail, feature.symbol,
                             feature.color, .more(feature)))
        }
        for feature in WorkshopFeature.allCases {
            list.append(item("workshop.\(feature.rawValue)",
                             workshopSection, feature.title,
                             feature.detail, feature.symbol,
                             feature.color, .workshop(feature)))
        }
        return list
    }

    private static func item(_ id: String, _ section: String,
                             _ title: String, _ detail: String,
                             _ symbol: String, _ color: IconColor,
                             _ target: FeatureTestTarget)
        -> FeatureTestItem {
        FeatureTestItem(id: id, section: section, title: title,
                        detail: detail, symbol: symbol,
                        color: color, target: target)
    }
}

struct FeatureTestsView: View {
    @EnvironmentObject var store: Store
    @AppStorage("poth0le.featureTests") private var rawRecords = "{}"
    @State private var query = ""
    @State private var filter: FeatureTestResult? = nil
    @State private var confirmingReset = false
    @State private var showingSendReview = false
    @State private var includeDiagnostics = true
    /// Snapshot taken when the review sheet opens, so the
    /// text that was reviewed is exactly what is sent.
    @State private var pendingSendText = ""
    @State private var sendingResults = false
    @State private var sendResultText = ""

    private var records: [String: FeatureTestRecord] {
        FeatureTestStore.load(rawRecords)
    }
    private func result(of item: FeatureTestItem) -> FeatureTestResult {
        FeatureTestResult(rawValue: records[item.id]?.result ?? "")
            ?? .untested
    }
    private var allItems: [FeatureTestItem] { FeatureTestCatalogue.items }
    private func shown(_ section: String) -> [FeatureTestItem] {
        allItems.filter {
            $0.section == section
                && (filter == nil || result(of: $0) == filter)
                && (query.isEmpty
                    || $0.title.localizedCaseInsensitiveContains(query)
                    || $0.detail.localizedCaseInsensitiveContains(query))
        }
    }
    private var summary: String {
        let passed = allItems.filter { result(of: $0) == .passed }.count
        let failed = allItems.filter { result(of: $0) == .failed }.count
        return CL("\(allItems.count)件中、問題なし \(passed)件、問題あり \(failed)件",
                  "\(passed) of \(allItems.count) work, \(failed) with problems",
                  "共 \(allItems.count) 项，没有问题 \(passed) 项，有问题 \(failed) 项",
                  "\(passed) de \(allItems.count) funcionan, \(failed) con problemas")
    }
    private var summaryText: String {
        var lines = [CL("機能テスト結果", "Feature test results",
                        "功能测试结果", "Resultados de la prueba de funciones"),
                     summary, ""]
        for item in allItems {
            var line = "\(result(of: item).title): \(item.title)"
            if let memo = records[item.id]?.memo, !memo.isEmpty {
                line += " — \(memo)"
            }
            lines.append(line)
        }
        return lines.joined(separator: "\n")
    }
    /// Results plus, when the toggle is on, the same redacted
    /// logs and analysis that feedback attaches.
    @MainActor
    private func composedSendText() -> String {
        FeedbackDiagnostics.compose(
            message: summaryText, store: store,
            includeDiagnostics: includeDiagnostics)
    }
    /// Anything worth sending: a recorded result or a memo.
    /// With neither, sending stays disabled.
    private var hasResults: Bool {
        allItems.contains {
            result(of: $0) != .untested
                || !(records[$0.id]?.memo ?? "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .isEmpty
        }
    }

    var body: some View {
        List {
            Section {
                LabeledContent(
                    CL("進み具合", "Progress", "进度", "Progreso"),
                    value: summary)
                Picker(CL("絞り込み", "Filter", "筛选", "Filtro"),
                       selection: $filter) {
                    Text(CL("すべて", "All", "全部", "Todo"))
                        .tag(FeatureTestResult?.none)
                    ForEach(FeatureTestResult.allCases, id: \.rawValue) {
                        Text($0.title).tag(FeatureTestResult?.some($0))
                    }
                }
                ShareLink(item: summaryText) {
                    RowLabel(
                        title: CL("結果を共有", "Share Results",
                                  "分享结果", "Compartir resultados"),
                        detail: CL("全ての結果とメモを書き出します",
                                   "Export every result and memo",
                                   "导出全部结果与备注",
                                   "Exportar todos los resultados y notas"),
                        symbol: "square.and.arrow.up.fill", color: .blue)
                }
                Toggle(CL("ログと解析結果も送る",
                          "Include Logs and Analysis",
                          "同时发送日志与分析结果",
                          "Incluir registros y análisis"),
                       isOn: $includeDiagnostics)
                SettingsActionRow(
                    title: CL("結果を送信", "Send Results",
                              "发送结果", "Enviar resultados"),
                    detail: hasResults
                        ? CL("内容を確認してから匿名で送信します",
                             "Review the contents, then send anonymously",
                             "确认内容后匿名发送",
                             "Revisa el contenido y envíalo de forma anónima")
                        : CL("結果を付けると送信できます",
                             "Record a result to send",
                             "记录结果后即可发送",
                             "Anota un resultado para poder enviarlo"),
                    symbol: "paperplane.fill", color: .blue,
                    showChevron: true) {
                        pendingSendText = composedSendText()
                        showingSendReview = true
                    }
                    .disabled(!hasResults || sendingResults)
                    .opacity(hasResults ? 1 : 0.45)
                if sendingResults {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("送信しています…", "Sending…",
                                "正在发送…", "Enviando…"))
                            .foregroundStyle(.secondary)
                    }
                } else if !sendResultText.isEmpty {
                    Text(sendResultText)
                        .font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                SettingsActionRow(
                    title: CL("結果をすべて消す", "Clear All Results",
                              "清除全部结果", "Borrar todos los resultados"),
                    symbol: "trash.fill", color: .red,
                    role: .destructive) { confirmingReset = true }
            } footer: {
                Text(CL("各項目を開くと、その機能の画面へ進んで結果とメモを付けられます。結果はこのアプリの中に保存され、「結果を送信」を押したときだけ送信されます。ログと解析結果は、端末の識別子やパス、プロファイル名などを伏せ字にしてから添えます。MobileGestaltの内容そのものは送信されません。",
                        "Open an item to go to that feature and record a result and memo. Results are saved in this app and sent only when you tap Send Results. Logs and analysis are attached only after device identifiers, paths, profile names and the like are redacted. MobileGestalt contents themselves are not sent.",
                        "打开任一项目即可进入该功能并记录结果与备注。结果保存在本应用内，仅在点按“发送结果”时发送。日志与分析结果会在隐藏设备标识符、路径、配置文件名称等之后附加。不会发送 MobileGestalt 内容本身。",
                        "Abre un elemento para ir a esa función y anotar el resultado y una nota. Los resultados se guardan en esta app y solo se envían al tocar Enviar resultados. Los registros y el análisis se adjuntan tras ocultar identificadores del dispositivo, rutas, nombres de perfiles y similares. No se envía el contenido de MobileGestalt."))
            }
            if FeatureTestCatalogue.sections.allSatisfy({ shown($0).isEmpty }) {
                ContentUnavailableView.search(text: query)
                    .listRowBackground(Color.clear)
            }
            ForEach(FeatureTestCatalogue.sections, id: \.self) { section in
                let items = shown(section)
                if !items.isEmpty {
                    Section(section) {
                        ForEach(items) { item in
                            NavigationLink {
                                FeatureTestDetailView(item: item)
                            } label: {
                                HStack(spacing: DS.rowSpacing) {
                                    RowLabel(title: item.title,
                                             detail: item.detail,
                                             symbol: item.symbol,
                                             color: item.color)
                                    Image(systemName: result(of: item).symbol)
                                        .foregroundStyle(result(of: item).color)
                                        .accessibilityLabel(result(of: item).title)
                                    InfoButton(title: item.title,
                                               message: item.detail)
                                }
                            }
                            .accessibilityHint(item.detail)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(CL("機能テスト", "Feature Tests",
                            "功能测试", "Prueba de funciones"))
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query,
                    prompt: CL("機能を検索", "Search features",
                               "搜索功能", "Buscar funciones"))
        .sheet(isPresented: $showingSendReview) {
            sendReviewSheet
        }
        .confirmationDialog(
            CL("結果をすべて消しますか？", "Clear all results?",
               "要清除全部结果吗？", "¿Borrar todos los resultados?"),
            isPresented: $confirmingReset, titleVisibility: .visible) {
            Button(CL("すべて消す", "Clear All", "全部清除", "Borrar todo"),
                   role: .destructive) { rawRecords = "{}" }
            Button(L("キャンセル"), role: .cancel) {}
        }
    }

    /// Review-before-send sheet: the exact text that will be
    /// sent, including progress, every result and every memo.
    private var sendReviewSheet: some View {
        NavigationStack {
            List {
                Section {
                    LabeledContent(
                        CL("進み具合", "Progress", "进度", "Progreso"),
                        value: summary)
                }
                Section {
                    Text(pendingSendText.isEmpty
                         ? summaryText : pendingSendText)
                        .font(.footnote)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                } header: {
                    Text(CL("送信する内容", "Contents to Send",
                            "要发送的内容", "Contenido a enviar"))
                } footer: {
                    Text(includeDiagnostics
                        ? CL("匿名で送信されます。メモも含まれます。ログと解析結果は、端末の識別子やパス、プロファイル名などを伏せ字にしてあります。MobileGestaltの内容そのものは含まれていません。",
                             "Sent anonymously. Memos are included. In the logs and analysis, device identifiers, paths, profile names and the like are redacted. MobileGestalt contents themselves are not included.",
                             "将匿名发送。备注也会包含在内。日志与分析结果中已隐藏设备标识符、路径、配置文件名称等。不包含 MobileGestalt 内容本身。",
                             "Se envía de forma anónima. Las notas están incluidas. En los registros y el análisis están ocultos los identificadores del dispositivo, las rutas, los nombres de perfiles y similares. No se incluye el contenido de MobileGestalt.")
                        : CL("匿名で送信されます。端末の識別子やMobileGestaltの内容は送信されません。メモも含まれます。",
                             "Sent anonymously. Device identifiers and MobileGestalt contents are not sent. Memos are included.",
                             "将匿名发送。不会发送设备标识符或 MobileGestalt 内容。备注也会包含在内。",
                             "Se envía de forma anónima. No se envían identificadores del dispositivo ni contenido de MobileGestalt. Las notas están incluidas."))
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(CL("結果を送信", "Send Results",
                                "发送结果", "Enviar resultados"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("キャンセル")) { showingSendReview = false }
                        .disabled(sendingResults)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task { await sendResults() }
                    } label: {
                        if sendingResults { ProgressView() }
                        else { Text(L("送信する")).bold() }
                    }
                    .disabled(!hasResults || sendingResults)
                }
            }
            .interactiveDismissDisabled(sendingResults)
        }
        .presentationDetents([.large])
    }

    private func sendResults() async {
        guard hasResults, !sendingResults else { return }
        // The snapshot from when the review sheet opened, so
        // what was reviewed is what is sent even if a record
        // changes while sending.
        let message = pendingSendText.isEmpty
            ? summaryText : pendingSendText
        sendingResults = true
        defer { sendingResults = false }
        let key = await FeedbackRelay.loadKey()
        let ok = await FeedbackRelay.send(
            key: key, subject: "Pudd1e feature test results",
            name: "", message: message)
        sendResultText = ok
            ? CL("結果を送信しました。ありがとうございます。",
                 "Results sent. Thank you.",
                 "结果已发送。谢谢。",
                 "Resultados enviados. Gracias.")
            : CL("送信できませんでした。通信環境をご確認の上、もう一度お試しください。",
                 "Could not send. Check your connection and try again.",
                 "无法发送。请检查网络连接后重试。",
                 "No se pudo enviar. Comprueba la conexión e inténtalo de nuevo.")
        if ok { showingSendReview = false }
    }
}

struct FeatureTestDetailView: View {
    let item: FeatureTestItem
    @EnvironmentObject var router: Router
    @EnvironmentObject var store: Store
    @AppStorage("poth0le.featureTests") private var rawRecords = "{}"
    @State private var showingSettings = false

    private var record: FeatureTestRecord {
        FeatureTestStore.load(rawRecords)[item.id] ?? FeatureTestRecord()
    }
    private func update(_ change: (inout FeatureTestRecord) -> Void) {
        var records = FeatureTestStore.load(rawRecords)
        var current = records[item.id] ?? FeatureTestRecord()
        change(&current)
        records[item.id] = current
        rawRecords = FeatureTestStore.save(records)
    }

    var body: some View {
        List {
            if case .language = item.target {
                // The language picker is a section of its own.
                LanguagePickerSection()
            } else {
                Section {
                    openRow
                } header: {
                    Text(CL("画面を開く", "Open", "打开画面", "Abrir"))
                } footer: {
                    if case .tab = item.target {
                        Text(CL("タブを切り替えます。ツールタブに戻ると、この一覧に戻れます。",
                                "This switches tabs. Returning to the Tools tab brings you back to this list.",
                                "这会切换标签页。回到工具标签页即可返回此列表。",
                                "Esto cambia de pestaña. Al volver a Herramientas regresarás a esta lista."))
                    }
                }
            }
            Section {
                Picker(CL("結果", "Result", "结果", "Resultado"),
                       selection: Binding(
                        get: { FeatureTestResult(
                            rawValue: record.result) ?? .untested },
                        set: { value in
                            update { $0.result = value.rawValue }
                        })) {
                    ForEach(FeatureTestResult.allCases, id: \.rawValue) {
                        Text($0.title).tag($0)
                    }
                }
                .pickerStyle(.segmented)
                TextField(text: Binding(
                            get: { record.memo },
                            set: { value in update { $0.memo = value } }),
                          axis: .vertical) {
                    Text(CL("メモ", "Memo", "备注", "Nota"))
                }
                    .lineLimit(1...4)
            } header: {
                Text(CL("テスト結果", "Test Result",
                        "测试结果", "Resultado de la prueba"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingSettings) {
            SettingsSheet().environmentObject(store)
        }
    }

    @ViewBuilder
    private var openRow: some View {
        switch item.target {
        case .tab(let index):
            SettingsActionRow(
                title: CL("タブを開く", "Open Tab",
                          "打开标签页", "Abrir pestaña"),
                detail: item.detail, symbol: item.symbol,
                color: item.color, showChevron: true) {
                router.openTab(index)
            }
        case .packs:
            NavigationLink(destination: PackPresetsView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .individual:
            NavigationLink(destination: IndividualSettingsView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .keys:
            NavigationLink(destination: FieldsView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .island:
            IslandToggleRow()
        case .files:
            NavigationLink(destination: FileBrowserView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .apps:
            NavigationLink(destination: AppsView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .wallpaper:
            NavigationLink(destination: WallpaperView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .daemons:
            NavigationLink(destination: DaemonPlanView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .spoof:
            NavigationLink(destination: SpoofView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .appearance:
            NavigationLink(destination: AppearanceView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .respring:
            RespringActionRow()
        case .profiles:
            NavigationLink(destination: ProfilesAndCodeView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .history:
            NavigationLink(destination: HistoryView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .diagnostics:
            NavigationLink(destination: DiagnosticsView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .log:
            NavigationLink(destination: LogView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .feedback:
            NavigationLink(destination: FeedbackView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .update:
            NavigationLink(destination: SoftwareUpdateView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .language:
            LanguagePickerSection()
        case .settings:
            SettingsActionRow(
                title: L("設定"), detail: item.detail,
                symbol: item.symbol, color: item.color,
                showChevron: true) { showingSettings = true }
        case .candidate(let feature):
            NavigationLink(destination: CandidateDetailView(feature: feature)) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .more(let feature):
            NavigationLink(destination: MoreDetailView(feature: feature)) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .workshop(let feature):
            NavigationLink(destination: WorkshopDetailView(feature: feature)) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .watchFace(let page):
            NavigationLink(destination: watchFaceDestination(page)) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .home, .presets, .tools, .backups, .about:
            // Covered by .tab above; kept so the switch stays
            // exhaustive if a target is ever split out.
            SettingsActionRow(
                title: item.title, detail: item.detail,
                symbol: item.symbol, color: item.color,
                showChevron: true) { router.openTab(2) }
        }
    }
}


extension FeatureTestDetailView {
    @ViewBuilder
    func watchFaceDestination(_ page: String) -> some View {
        switch page {
        case "faceFile": WatchFaceFileView()
        default: WatchHermesFacesView()
        }
    }
}
