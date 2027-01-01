// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — feature test checklist. One list covering every
// feature, including the customization and more-tools catalogues,
// so each can be opened and marked from a single place. It lives
// inside Feedback instead of taking a sixth tab or a separate
// Tools entry: the five system tabs stay as they are. Results
// and memos are kept in this app's defaults. They are sent
// when the user reviews them and taps Send Results, and also
// ride along automatically whenever feedback is sent, through
// the same anonymous relay, with the same redacted logs and
// analysis attached when the toggle is on. Either way the
// exact text is shown on a review screen before sending.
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

/// The recorded results as sendable text, shared by the
/// checklist screen and Feedback: sending feedback attaches
/// these results automatically whenever any are recorded, so
/// both places must build exactly the same text.
enum FeatureTestSummary {
    static func result(of item: FeatureTestItem,
                       in records: [String: FeatureTestRecord])
        -> FeatureTestResult {
        FeatureTestResult(rawValue: records[item.id]?.result ?? "")
            ?? .untested
    }
    /// Anything worth sending: a recorded result or a memo.
    static func hasResults(rawRecords: String) -> Bool {
        let records = FeatureTestStore.load(rawRecords)
        return FeatureTestCatalogue.items.contains {
            result(of: $0, in: records) != .untested
                || !(records[$0.id]?.memo ?? "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .isEmpty
        }
    }
    static func progress(rawRecords: String) -> String {
        let records = FeatureTestStore.load(rawRecords)
        let items = FeatureTestCatalogue.items
        let passed = items.filter {
            result(of: $0, in: records) == .passed
        }.count
        let failed = items.filter {
            result(of: $0, in: records) == .failed
        }.count
        return CL("\(items.count)件中、問題なし \(passed)件、問題あり \(failed)件",
                  "\(passed) of \(items.count) work, \(failed) with problems",
                  "共 \(items.count) 项，没有问题 \(passed) 项，有问题 \(failed) 项",
                  "\(passed) de \(items.count) funcionan, \(failed) con problemas")
    }
    static func text(rawRecords: String) -> String {
        let records = FeatureTestStore.load(rawRecords)
        var lines = [CL("機能テスト結果", "Feature test results",
                        "功能测试结果",
                        "Resultados de la prueba de funciones"),
                     progress(rawRecords: rawRecords), ""]
        for item in FeatureTestCatalogue.items {
            var line = "\(result(of: item, in: records).title): \(item.title)"
            if let memo = records[item.id]?.memo, !memo.isEmpty {
                line += " — \(memo)"
            }
            lines.append(line)
        }
        return lines.joined(separator: "\n")
    }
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
    case files, apps, wallpaper, spoof, appearance, alternateIcon
    case respring, profiles, history, diagnostics, log
    case developer, quickStart, effectPlayback, photoReadTest, autoTest, deviceInfo, betaChecklist
    case backups, about, feedback, languageFeedback, update, language, settings
    case candidate(CandidateFeature)
    case more(MoreFeature)
    case workshop(WorkshopFeature)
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
    static var developerSection: String { DeveloperView.title }
    /// Built once per language: rebuilding the whole
    /// catalogue on every access (the list, the progress
    /// count and the summary each asked for it) stuttered
    /// while scrolling.
    private static var cachedLanguage = ""
    private static var cachedSections: [String] = []
    private static var cachedItems: [FeatureTestItem] = []
    static var sections: [String] { catalogue().sections }
    static var items: [FeatureTestItem] { catalogue().items }
    private static func catalogue()
        -> (sections: [String], items: [FeatureTestItem]) {
        let language = L10n.resolved
        if language != cachedLanguage {
            cachedLanguage = language
            cachedSections = [basicSection, toolsSection,
                              customizationSection, moreSection,
                              workshopSection, developerSection]
            cachedItems = makeItems()
        }
        return (cachedSections, cachedItems)
    }

    private static func makeItems() -> [FeatureTestItem] {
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
                 CL("閲覧と編集（plist、SQLite、Hex、ZIP）", "Browse and edit (plist, SQLite, Hex, ZIP)", "浏览与编辑（plist、SQLite、Hex、ZIP）", "Explorar y editar (plist, SQLite, Hex, ZIP)"),
                 "folder.fill", .blue, .files),
            item("apps", toolsSection, L("アプリとキャッシュ"),
                 CL("全てのアプリをアイコンと表示名で表示し、名前順・デベロッパ別・入れた日時で並び替え、選ぶと開けます。キャッシュ整理もできます",
                    "Every app with its icon and display name, sorted by name, developer or install date; choosing one opens it. Cache cleaning is included",
                    "所有应用均以图标和显示名称显示，可按名称、开发者或安装日期排序，选择即可打开。也可清理缓存",
                    "Todas las apps con icono y nombre, ordenadas por nombre, desarrollador o fecha de instalación; al elegir una se abre. Incluye limpieza de caché"),
                 "app.badge.fill", .indigo, .apps),
            item("wallpaper", toolsSection, L("壁紙"),
                 L("内容の確認と壁紙の作成"),
                 "photo.on.rectangle.angled", .cyan, .wallpaper),
            item("spoof", toolsSection, L("機種偽装"),
                 L("ProductType、機種名"),
                 "iphone.gen3", .orange, .spoof),
            item("appearance", toolsSection, L("外観"),
                 L("アクセントカラー"),
                 "paintbrush.fill", .purple, .appearance),
            item("alternateIcon", toolsSection, AlternateIconView.title,
                 CL("設定ボタンの中から、波紋3種類と水面3色が選べます", "Choose three ripple icons and three surface colours from the settings button", "可在设置按钮中选择三种波纹图标和三种水面颜色", "Elige tres iconos de ondas y tres colores de superficie desde el botón de ajustes"),
                 "app.badge.fill", .pink, .alternateIcon),
            item("respring", toolsSection, L("リスプリング"),
                 L("SpringBoardを再起動します"),
                 "arrow.triangle.2.circlepath", .orange, .respring),
            item("profiles", toolsSection, L("プロファイルと設定コード"),
                 L("保存と共有"),
                 "person.crop.rectangle.stack.fill", .purple, .profiles),
            item("history", toolsSection, L("変更履歴"),
                 L("適用と復元の記録"),
                 "list.bullet.clipboard.fill", .orange, .history),
            item("diagnostics", developerSection, L("診断と設定"),
                 L("経路・接続診断"),
                 "stethoscope", .red, .diagnostics),
            item("log", developerSection, L("ログ"),
                 L("アクセス層の記録"),
                 "terminal.fill", .gray, .log),
            item("feedback", toolsSection, L("フィードバック"),
                 CL("匿名で送信、ログと解析結果", "Send anonymously with logs and analysis", "匿名发送，附日志与分析结果", "Envío anónimo con registros y análisis"),
                 "paperplane.fill", .blue, .feedback),
            item("languageFeedback", toolsSection,
                 CL("言語のフィードバック", "Language Feedback",
                    "语言反馈", "Comentarios sobre el idioma"),
                 CL("翻訳や言葉の直しを匿名で送信",
                    "Send translation and wording fixes anonymously",
                    "匿名发送翻译与措辞修正",
                    "Envía correcciones de traducción y redacción de forma anónima"),
                 "text.bubble.fill", .teal, .languageFeedback),
            item("update", toolsSection, L("ソフトウェアアップデート"),
                 CL("新しいバージョンの確認と取得", "Check for and get new versions", "检查并获取新版本", "Buscar y obtener versiones nuevas"),
                 "gearshape.fill", .gray, .update),
            item("language", toolsSection, L("言語"),
                 L("アプリ内の表示言語です。システムを選ぶと端末の言語に合わせます。"),
                 "globe", .blue, .language),
            item("settings", toolsSection, L("設定"),
                 CL("右上の丸い設定ボタンから開きます", "Opens from the round settings button at the top right", "从右上角的圆形设置按钮打开", "Se abre con el botón redondo de ajustes de arriba a la derecha"),
                 "gearshape.fill", .gray, .settings),
            item("developer", developerSection, DeveloperView.title,
                 DeveloperView.detail,
                 "hammer.fill", .indigo, .developer),
            item("quickStart", developerSection,
                 CL("クイックスタート", "Quick Start", "快速开始", "Inicio rápido"),
                 CL("青い粒の球とカメラ読み取り", "Blue-grain sphere and camera reading", "蓝色粒子球与相机读取", "Esfera de granos azules y lectura con la cámara"),
                 "camera.viewfinder", .blue, .quickStart),
            item("effectPlayback", developerSection,
                 BetaEffectPlaybackView.title,
                 BetaEffectPlaybackView.detail,
                 "sparkles", .purple, .effectPlayback),
            item("photoReadTest", developerSection,
                 BetaPhotoReadTestView.title,
                 BetaPhotoReadTestView.detail,
                 "photo.fill", .cyan, .photoReadTest),
            item("autoTest", developerSection,
                 CL("自動テスト", "Automatic Tests", "自动测试", "Pruebas automáticas"),
                 CL("アプリ自身が全項目を自動で確認します", "The app checks every item automatically", "应用自动确认全部项目", "La app comprueba cada elemento automáticamente"),
                 "checkmark.shield.fill", .green, .autoTest),
            item("betaChecklist", developerSection,
                 BetaChecklistView.title,
                 BetaChecklistView.detail,
                 "list.clipboard.fill", .orange, .betaChecklist),
            item("deviceInfo", developerSection, L("デバイス情報"),
                 L("機種、OS、容量"),
                 "iphone", .gray, .deviceInfo),
        ]
        for feature in CandidateFeature.allCases {
            list.append(item("candidate.\(feature.rawValue)",
                             customizationSection, feature.title,
                             feature.detail, feature.symbol,
                             feature.color, .candidate(feature)))
        }
        for feature in MoreFeature.allCases where feature != .fileEditor {
            // File editing is part of the file browser item
            // above, so it gets no separate test row.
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
    @ObservedObject private var network = NetworkStatus.shared
    @AppStorage("poth0le.featureTests") private var rawRecords = "{}"
    @State private var query = ""
    @State private var filter: FeatureTestResult? = nil
    @State private var confirmingReset = false
    @State private var includeDiagnostics = true
    /// Snapshot taken when the review sheet opens, so the
    /// text that was reviewed is exactly what is sent. It is
    /// handed to the sheet as an item: presenting with a plain
    /// flag let the sheet render with the empty initial values
    /// instead of the snapshot.
    @State private var sendReviewItem: FeatureTestSendReview?
    @State private var sendingResults = false
    @State private var sendResultText = ""

    private var records: [String: FeatureTestRecord] {
        FeatureTestStore.load(rawRecords)
    }
    private var allItems: [FeatureTestItem] { FeatureTestCatalogue.items }
    private func shown(_ section: String,
                       records: [String: FeatureTestRecord])
        -> [FeatureTestItem] {
        allItems.filter {
            $0.section == section
                && (filter == nil
                    || FeatureTestSummary.result(of: $0, in: records)
                        == filter)
                && (query.isEmpty
                    || $0.title.localizedCaseInsensitiveContains(query)
                    || $0.detail.localizedCaseInsensitiveContains(query))
        }
    }
    private var summary: String {
        FeatureTestSummary.progress(rawRecords: rawRecords)
    }
    private var summaryText: String {
        FeatureTestSummary.text(rawRecords: rawRecords)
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
        FeatureTestSummary.hasResults(rawRecords: rawRecords)
    }

    var body: some View {
        // Decode the records and build the summary once per
        // pass. The records were re-decoded from JSON for
        // every row and every filter check, which stuttered
        // while scrolling this list.
        let recordsNow = records
        let summaryNow = summary
        let summaryTextNow = summaryText
        let hasResultsNow = hasResults
        let sectionsNow = FeatureTestCatalogue.sections
        let shownBySection: [String: [FeatureTestItem]] = Dictionary(
            uniqueKeysWithValues: sectionsNow.map {
                ($0, shown($0, records: recordsNow))
            })
        List {
            Section {
                LabeledContent(
                    CL("進み具合", "Progress", "进度", "Progreso"),
                    value: summaryNow)
                Picker(CL("絞り込み", "Filter", "筛选", "Filtro"),
                       selection: $filter) {
                    Text(CL("すべて", "All", "全部", "Todo"))
                        .tag(FeatureTestResult?.none)
                    ForEach(FeatureTestResult.allCases, id: \.rawValue) {
                        Text($0.title).tag(FeatureTestResult?.some($0))
                    }
                }
                ShareLink(item: summaryTextNow) {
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
                    detail: hasResultsNow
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
                        sendReviewItem = FeatureTestSendReview(
                            summary: summaryNow,
                            text: composedSendText(),
                            includesDiagnostics: includeDiagnostics)
                    }
                    .disabled(!hasResultsNow || sendingResults
                              || network.isOffline)
                    .opacity(hasResultsNow && !network.isOffline ? 1 : 0.45)
                if network.isOffline {
                    OfflineNotice()
                }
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
                Text(CL("各項目を開くと、その機能の画面へ進んで結果とメモを付けられます。結果はこのアプリの中に保存され、「結果を送信」を押したときと、フィードバックを送信したときに一緒に送信されます。ログと解析結果（接続診断を含みます）は、端末の識別子やパス、プロファイル名などを伏せ字にしてから添えます。MobileGestaltの内容そのものは送信されません。長い内容は複数のメールに分けて送信します。",
                        "Open an item to go to that feature and record a result and memo. Results are saved in this app and sent when you tap Send Results, and also automatically along with any feedback you send. Logs and analysis (including connection diagnostics) are attached only after device identifiers, paths, profile names and the like are redacted. MobileGestalt contents themselves are not sent. Long reports are sent in several emails.",
                        "打开任一项目即可进入该功能并记录结果与备注。结果保存在本应用内，会在点按“发送结果”时发送，也会在发送反馈时自动一并发送。日志与分析结果（包括连接诊断）会在隐藏设备标识符、路径、配置文件名称等之后附加。不会发送 MobileGestalt 内容本身。较长的内容会分成多封邮件发送。",
                        "Abre un elemento para ir a esa función y anotar el resultado y una nota. Los resultados se guardan en esta app y se envían al tocar Enviar resultados, y también automáticamente junto con cualquier comentario que envíes. Los registros y el análisis (incluido el diagnóstico de conexión) se adjuntan tras ocultar identificadores del dispositivo, rutas, nombres de perfiles y similares. No se envía el contenido de MobileGestalt. Los informes largos se envían en varios correos."))
            }
            if shownBySection.values.allSatisfy({ $0.isEmpty }) {
                SearchUnavailableView(query: query)
                    .listRowBackground(Color.clear)
            }
            ForEach(sectionsNow, id: \.self) { section in
                let items = shownBySection[section] ?? []
                if !items.isEmpty {
                    Section(section) {
                        ForEach(items) { item in
                            let itemResult = FeatureTestSummary.result(
                                of: item, in: recordsNow)
                            NavigationLink {
                                FeatureTestDetailView(item: item)
                            } label: {
                                HStack(spacing: DS.rowSpacing) {
                                    RowLabel(title: item.title,
                                             detail: item.detail,
                                             symbol: item.symbol,
                                             color: item.color)
                                    Image(systemName: itemResult.symbol)
                                        .foregroundStyle(itemResult.color)
                                        .accessibilityLabel(itemResult.title)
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
        .sheet(item: $sendReviewItem) { item in
            FeatureTestSendReviewSheet(
                item: item, sending: $sendingResults,
                resultText: $sendResultText) {
                Task { await sendResults(item) }
            }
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

    private func sendResults(_ item: FeatureTestSendReview) async {
        guard hasResults, !sendingResults, !item.text.isEmpty else { return }
        if network.isOffline {
            sendResultText = NetworkStatus.offlineMessage
            return
        }
        // The snapshot from when the review sheet opened, so
        // what was reviewed is what is sent even if a record
        // changes while sending.
        let message = item.text
        sendingResults = true
        defer { sendingResults = false }
        let key = await FeedbackRelay.loadKey()
        let result = await FeedbackRelay.send(
            key: key, subject: "Pudd1e feature test results",
            name: "", message: message)
        sendResultText = result.isComplete
            ? CL("結果を送信しました。ありがとうございます。",
                 "Results sent. Thank you.",
                 "结果已发送。谢谢。",
                 "Resultados enviados. Gracias.")
            : result.isPartial
                ? FeedbackRelay.partialMessage
                : CL("送信できませんでした。通信環境をご確認の上、もう一度お試しください。",
                     "Could not send. Check your connection and try again.",
                     "无法发送。请检查网络连接后重试。",
                     "No se pudo enviar. Comprueba la conexión e inténtalo de nuevo.")
        if result.isComplete { sendReviewItem = nil }
    }
}


/// Feature-test results ready to review and send.
struct FeatureTestSendReview: Identifiable {
    let id = UUID()
    let summary: String
    let text: String
    let includesDiagnostics: Bool
}

/// Review-before-send sheet: the exact text that will be
/// sent, including progress, every result and every memo.
/// Sending state and the result come through bindings so
/// the sheet always shows the current values.
struct FeatureTestSendReviewSheet: View {
    @ObservedObject private var network = NetworkStatus.shared
    let item: FeatureTestSendReview
    @Binding var sending: Bool
    @Binding var resultText: String
    let onSend: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if network.isOffline {
                    Section { OfflineNotice() }
                }
                Section {
                    LabeledContent(
                        CL("進み具合", "Progress", "进度", "Progreso"),
                        value: item.summary)
                }
                Section {
                    Text(item.text)
                        .font(.footnote)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                } header: {
                    Text(CL("送信する内容", "Contents to Send",
                            "要发送的内容", "Contenido a enviar"))
                } footer: {
                    Text(item.includesDiagnostics
                        ? CL("匿名で送信されます。メモも含まれます。ログと解析結果（接続診断を含みます）は、端末の識別子やパス、プロファイル名などを伏せ字にしてあります。MobileGestaltの内容そのものは含まれていません。長い内容は複数のメールに分けて送信します。",
                             "Sent anonymously. Memos are included. In the logs and analysis (including connection diagnostics), device identifiers, paths, profile names and the like are redacted. MobileGestalt contents themselves are not included. Long reports are sent in several emails.",
                             "将匿名发送。备注也会包含在内。日志与分析结果（包括连接诊断）中已隐藏设备标识符、路径、配置文件名称等。不包含 MobileGestalt 内容本身。较长的内容会分成多封邮件发送。",
                             "Se envía de forma anónima. Las notas están incluidas. En los registros y el análisis (incluido el diagnóstico de conexión) están ocultos los identificadores del dispositivo, las rutas, los nombres de perfiles y similares. No se incluye el contenido de MobileGestalt. Los informes largos se envían en varios correos.")
                        : CL("匿名で送信されます。端末の識別子やMobileGestaltの内容は送信されません。メモも含まれます。長い内容は複数のメールに分けて送信します。",
                             "Sent anonymously. Device identifiers and MobileGestalt contents are not sent. Memos are included. Long reports are sent in several emails.",
                             "将匿名发送。不会发送设备标识符或 MobileGestalt 内容。备注也会包含在内。较长的内容会分成多封邮件发送。",
                             "Se envía de forma anónima. No se envían identificadores del dispositivo ni contenido de MobileGestalt. Las notas están incluidas. Los informes largos se envían en varios correos."))
                }
                if !resultText.isEmpty {
                    Section {
                        Text(resultText)
                            .font(.footnote).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(CL("結果を送信", "Send Results",
                                "发送结果", "Enviar resultados"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("キャンセル")) { dismiss() }
                        .disabled(sending)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(action: onSend) {
                        if sending { ProgressView() }
                        else { Text(L("送信する")).bold() }
                    }
                    .disabled(sending || item.text.isEmpty
                              || network.isOffline)
                }
            }
            .interactiveDismissDisabled(sending)
        }
        .presentationDetents([.large])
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
        case .alternateIcon:
            NavigationLink(destination: AlternateIconView()) {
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
        case .developer:
            NavigationLink(destination: DeveloperView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .quickStart:
            NavigationLink(destination: ProfilesAndCodeView(
                showsQuickStart: true)) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .effectPlayback:
            NavigationLink(destination: BetaEffectPlaybackView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .photoReadTest:
            NavigationLink(destination: BetaPhotoReadTestView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .autoTest:
            NavigationLink(destination: BetaAutoTestView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .betaChecklist:
            NavigationLink(destination: BetaChecklistView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .deviceInfo:
            NavigationLink(destination: DeviceInfoView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .feedback:
            NavigationLink(destination: FeedbackView()) {
                RowLabel(title: item.title, detail: item.detail,
                         symbol: item.symbol, color: item.color)
            }
        case .languageFeedback:
            NavigationLink(destination: LanguageFeedbackView()) {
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

