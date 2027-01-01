// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — beta checklist. Beta builds carry a checklist
// inside the Developer item: what changed in this beta and
// what to check on a real device, numbered, with a result
// and a memo per item, saved in the app and shareable as
// text. It is shown in beta builds only; a release build
// never shows it, even after the Developer item itself is
// revealed. The contents are data (BetaChecklistData), so
// each new beta only replaces the newest entry there.
import SwiftUI

struct BetaChecklistEntry: Identifiable {
    let id: String
    let title: String
    let detail: String
}

struct BetaChecklistRelease {
    let version: String
    let changes: [BetaChecklistEntry]
    let checks: [BetaChecklistEntry]
}

/// The checklist contents, newest beta first. To publish a
/// new beta, add one entry at the top with that version's
/// changes and the points to check on a real device; the
/// screen, saving and sharing follow automatically.
enum BetaChecklistData {
    private static var cachedLanguage = ""
    private static var cachedReleases: [BetaChecklistRelease] = []

    static var releases: [BetaChecklistRelease] {
        let language = L10n.resolved
        if language != cachedLanguage {
            cachedLanguage = language
            cachedReleases = makeReleases()
        }
        return cachedReleases
    }

    static var current: BetaChecklistRelease? { releases.first }

    private static func entry(
        _ id: String,
        _ ja: String, _ en: String, _ zh: String, _ es: String,
        _ jaDetail: String, _ enDetail: String,
        _ zhDetail: String, _ esDetail: String
    ) -> BetaChecklistEntry {
        BetaChecklistEntry(
            id: id,
            title: CL(ja, en, zh, es),
            detail: CL(jaDetail, enDetail, zhDetail, esDetail))
    }

    private static func makeReleases() -> [BetaChecklistRelease] {
        [
            BetaChecklistRelease(
                version: "27.1 Beta 3",
                changes: [
                    entry("change-beta-checklist",
                          "ベータ版チェック表を追加",
                          "Beta Checklist added",
                          "新增测试版检查表",
                          "Lista de comprobación beta añadida",
                          "デベロッパーの中に、そのベータ版の変更点と実機で確認するところを番号付きで表示し、結果とメモを保存・共有できます。正式版には表示されません。",
                          "Inside Developer, the changes in this beta and the points to check on a device are listed numbered, with results and memos that can be saved and shared. It never appears in a release build.",
                          "在开发者项目中，以编号列出此测试版的变更点与需要在真机确认的地方，可保存并分享结果与备注。正式版中不会显示。",
                          "Dentro de Desarrollador, los cambios de esta beta y los puntos a comprobar en el dispositivo se listan numerados, con resultados y notas que se pueden guardar y compartir. Nunca aparece en una versión final."),
                    entry("change-nfc-removed",
                          "NFCタグ読み書きを削除",
                          "NFC tag reading and writing removed",
                          "已删除 NFC 标签读写",
                          "Lectura y escritura de etiquetas NFC eliminadas",
                          "その他のツールから項目を削除しました。",
                          "The item has been removed from More Tools.",
                          "已从更多工具中删除该项目。",
                          "El elemento se ha eliminado de Más herramientas."),
                    entry("change-liquid-glass-symbols",
                          "SF SymbolsをLiquid Glass仕様に統一",
                          "SF Symbols unified in Liquid Glass style",
                          "SF Symbols 统一为 Liquid Glass 规格",
                          "SF Symbols unificados con estilo Liquid Glass",
                          "階層表示とグラデーション描画で全てのシンボルを揃えました。",
                          "Every symbol now shares hierarchical gradient rendering.",
                          "所有符号统一使用分层渐变渲染。",
                          "Todos los símbolos comparten renderizado jerárquico con degradado."),
                    entry("change-fast-information",
                          "情報取得の高速化",
                          "Faster information reads",
                          "信息读取加速",
                          "Lectura de información más rápida",
                          "アクセス権限を保持して再利用し、よく使う場所を先に取得します。",
                          "Access grants are kept and reused, and common locations are acquired ahead of time.",
                          "保留并复用访问权限，并提前获取常用位置。",
                          "Los permisos de acceso se conservan y reutilizan, y las ubicaciones comunes se adquieren por adelantado."),
                    entry("change-fast-files",
                          "ファイル取得の高速化",
                          "Faster file reads",
                          "文件读取加速",
                          "Lectura de archivos más rápida",
                          "ファイル走査を一括取得にし、重複確認とバックアップ一覧を並列化しました。",
                          "File scans use one prefetched pass; duplicate checks and backup lists run in parallel.",
                          "文件扫描使用一次预取遍历，重复检查与备份列表并行进行。",
                          "Los escaneos usan una sola pasada con valores precargados; duplicados y copias se leen en paralelo."),
                    entry("change-banner-button",
                          "ショートカットのバナーを消すボタンの移設",
                          "Shortcut banner button moved",
                          "移除快捷指令横幅按钮已移位",
                          "Botón de banners de Atajos reubicado",
                          "一覧に被らないよう、通知バナーの項目の中へ移しました。",
                          "The button now sits inside the notification banner section instead of floating over the list.",
                          "按钮已移入通知横幅项目内，不再遮挡列表。",
                          "El botón está dentro de la sección de banners y ya no tapa la lista."),
                    entry("change-app-list",
                          "アプリ一覧の改善",
                          "App list improvements",
                          "应用列表改进",
                          "Mejoras en la lista de apps",
                          "全てのアプリをアイコンと表示名で表示し、名前順・デベロッパ別・入れた日時で並び替えられ、選ぶと開けます。",
                          "Every app is listed with its icon and display name, sorted by name, developer or install date, and opens when chosen.",
                          "所有应用均以图标和显示名称列出，可按名称、开发者或安装日期排序，选择即可打开。",
                          "Todas las apps se muestran con icono y nombre, ordenadas por nombre, desarrollador o fecha de instalación, y se abren al elegirlas."),
                    entry("change-debug-fixes",
                          "不具合の修正",
                          "Bug fixes",
                          "问题修复",
                          "Corrección de errores",
                          "権限の保持、復元とロールバック、アプリ一覧、Wi-Fi共有などの不具合を修正しました。",
                          "Fixes for access grants, restore and rollback, the app list, Wi-Fi sharing and more.",
                          "修复了访问权限、恢复与回滚、应用列表、Wi-Fi 共享等问题。",
                          "Correcciones en permisos de acceso, restauración y reversión, lista de apps, uso compartido por Wi-Fi y más."),
                    entry("change-localization",
                          "多言語化の拡充",
                          "Expanded localization",
                          "本地化扩充",
                          "Localización ampliada",
                          "ショートカットと権限の説明文も4言語に対応しました。",
                          "Shortcuts and permission descriptions are now in all four languages.",
                          "快捷指令与权限说明也已支持四种语言。",
                          "Atajos y descripciones de permisos ahora están en los cuatro idiomas."),
                    entry("change-wording",
                          "説明文の整理",
                          "Wording cleanup",
                          "说明文字整理",
                          "Redacción revisada",
                          "アプリ内とREADMEの説明文を一般向けの書き方に揃えました。",
                          "In-app and README wording has been aligned to a general-audience style.",
                          "应用内与 README 的说明已统一为通用写法。",
                          "La redacción de la app y del README se ha alineado a un estilo general."),
                ],
                checks: [
                    entry("check-speed-screens",
                          "各画面の表示速度",
                          "Screen loading speed",
                          "各画面显示速度",
                          "Velocidad de carga de pantallas",
                          "ホーム、ツール、情報の各画面を開いたとき、以前より速く表示されるか確認します。",
                          "Open Home, Tools and Info and confirm they appear faster than before.",
                          "打开主页、工具与信息画面，确认显示比以前更快。",
                          "Abre Inicio, Herramientas e Información y confirma que aparecen más rápido que antes."),
                    entry("check-speed-files",
                          "ファイル取得の速度",
                          "File reading speed",
                          "文件读取速度",
                          "Velocidad de lectura de archivos",
                          "ファイルブラウザ、ストレージ分析、バックアップ一覧が速く表示されるか確認します。",
                          "Confirm the file browser, storage analysis and backup list load quickly.",
                          "确认文件浏览器、存储分析和备份列表能快速显示。",
                          "Confirma que el explorador de archivos, el análisis de almacenamiento y la lista de copias cargan rápido."),
                    entry("check-symbols",
                          "SF Symbolsの見え方",
                          "SF Symbols appearance",
                          "SF Symbols 的外观",
                          "Aspecto de los SF Symbols",
                          "設定項目、タブ、ボタンのシンボルが階層表示とグラデーションで揃い、大きさと中央揃えが崩れていないか確認します。",
                          "Confirm symbols in settings rows, tabs and buttons share the hierarchical gradient style with size and centering intact.",
                          "确认设置行、标签页和按钮中的符号统一为分层渐变，且大小与居中无异常。",
                          "Confirma que los símbolos de filas, pestañas y botones comparten el estilo jerárquico con degradado, con tamaño y centrado correctos."),
                    entry("check-app-list-icons",
                          "アプリ一覧のアイコンと表示名",
                          "App list icons and names",
                          "应用列表的图标与名称",
                          "Iconos y nombres en la lista de apps",
                          "全てのアプリが実アイコンと表示名で並び、Bundle IDのままの行がないか確認します。",
                          "Confirm every app shows its real icon and display name, with no rows left as a bare Bundle ID.",
                          "确认所有应用都显示真实图标和显示名称，没有只显示 Bundle ID 的行。",
                          "Confirma que todas las apps muestran su icono real y nombre, sin filas con solo el Bundle ID."),
                    entry("check-app-list-sort",
                          "アプリ一覧の並び替え",
                          "App list sorting",
                          "应用列表排序",
                          "Ordenación de la lista de apps",
                          "名前順・デベロッパ別・入れた日時の3つに切り替えられ、順序が正しいか確認します。",
                          "Switch between name, developer and install date and confirm each order is correct.",
                          "在名称、开发者、安装日期三种顺序间切换，确认排序正确。",
                          "Cambia entre nombre, desarrollador y fecha de instalación y confirma que cada orden es correcto."),
                    entry("check-app-open",
                          "アプリを開けるか",
                          "Opening apps from the list",
                          "能否打开应用",
                          "Abrir apps desde la lista",
                          "通常のアプリと隠しシステムアプリを選び、開けるか、開けない場合は自然な文で知らせるか確認します。",
                          "Choose a regular app and a hidden system app; confirm they open, or that a natural message explains when they cannot.",
                          "选择普通应用和隐藏的系统应用，确认能打开，或在无法打开时以自然的文字说明。",
                          "Elige una app normal y una app del sistema oculta; confirma que se abren o que un mensaje natural explica cuándo no pueden."),
                    entry("check-banner-button",
                          "バナーを消すボタンの位置",
                          "Banner button position",
                          "横幅按钮的位置",
                          "Posición del botón de banners",
                          "ショートカットのバナー消し画面で、ボタンが一覧に被らず、確認ダイアログ付きで実行できるか確認します。",
                          "On the shortcut banner screen, confirm the button no longer covers the list and runs with a confirmation dialog.",
                          "在移除快捷指令横幅画面中，确认按钮不再遮挡列表，且执行时有确认对话框。",
                          "En la pantalla de banners de Atajos, confirma que el botón ya no tapa la lista y se ejecuta con diálogo de confirmación."),
                    entry("check-nfc-removed",
                          "NFC項目が消えているか",
                          "NFC item removed",
                          "NFC 项目已删除",
                          "Elemento NFC eliminado",
                          "その他のツールと検索のどちらにもNFCタグ読み書きが出ないか確認します。",
                          "Confirm NFC tag reading and writing appears neither in More Tools nor in search.",
                          "确认更多工具和搜索中都不出现 NFC 标签读写。",
                          "Confirma que la lectura y escritura de etiquetas NFC no aparece ni en Más herramientas ni en la búsqueda."),
                    entry("check-apply-restore",
                          "適用と復元",
                          "Apply and restore",
                          "应用与恢复",
                          "Aplicar y restaurar",
                          "プリセットやトグルを適用し、元に戻せるか、現在値の表示が実物と合っているか確認します。",
                          "Apply a preset or toggle, restore it, and confirm current values match the real state.",
                          "应用一个预设或开关并恢复，确认当前值与实际状态一致。",
                          "Aplica un ajuste o interruptor, restáuralo y confirma que los valores actuales coinciden con el estado real."),
                    entry("check-backup-restore",
                          "バックアップと復元",
                          "Backup and restore",
                          "备份与恢复",
                          "Copia y restauración",
                          "バックアップを作成して復元でき、一覧の表示が速いか確認します。",
                          "Create and restore a backup, and confirm the list appears quickly.",
                          "创建并恢复备份，确认列表显示迅速。",
                          "Crea y restaura una copia, y confirma que la lista aparece rápido."),
                    entry("check-wifi-sharing",
                          "Wi-Fi共有",
                          "Wi-Fi sharing",
                          "Wi-Fi 共享",
                          "Uso compartido por Wi-Fi",
                          "共有の開始、受け取り、停止ができ、大きなファイルでも固まらないか確認します。",
                          "Start sharing, receive a file and stop; confirm large files do not freeze the app.",
                          "开始共享、接收文件并停止，确认大文件也不会卡住。",
                          "Inicia el uso compartido, recibe un archivo y deténlo; confirma que los archivos grandes no congelan la app."),
                    entry("check-languages",
                          "4言語の表示",
                          "Four-language display",
                          "四种语言显示",
                          "Visualización en cuatro idiomas",
                          "日本語、English、简体中文、Españolに切り替え、未訳や言語の混じりがないか確認します。",
                          "Switch between Japanese, English, Simplified Chinese and Spanish and confirm nothing is untranslated or mixed.",
                          "在日语、英语、简体中文和西班牙语之间切换，确认没有未翻译或语言混杂。",
                          "Cambia entre japonés, inglés, chino simplificado y español y confirma que nada queda sin traducir ni mezclado."),
                    entry("check-scroll",
                          "スクロールの滑らかさ",
                          "Scrolling smoothness",
                          "滚动流畅度",
                          "Suavidad del desplazamiento",
                          "プリセット、ツール、アプリ一覧をスクロールし、引っかかりや残像がないか確認します。",
                          "Scroll presets, tools and the app list; confirm there is no stutter or ghosting.",
                          "滚动预设、工具和应用列表，确认没有卡顿或残影。",
                          "Desplázate por ajustes, herramientas y la lista de apps; confirma que no hay tirones ni estelas."),
                    entry("check-search",
                          "検索",
                          "Search",
                          "搜索",
                          "Búsqueda",
                          "ツールの検索で項目が見つかり、結果なしの表示も言語に合っているか確認します。",
                          "Confirm tool search finds items and the no-results view matches the selected language.",
                          "确认工具搜索能找到项目，且无结果显示与所选语言一致。",
                          "Confirma que la búsqueda de herramientas encuentra elementos y que la vista sin resultados coincide con el idioma elegido."),
                    entry("check-developer-hidden",
                          "デベロッパー項目の表示",
                          "Developer item visibility",
                          "开发者项目的显示",
                          "Visibilidad del elemento Desarrollador",
                          "ベータ版ではデベロッパー項目とこのチェック表が最初から表示されるか確認します。",
                          "Confirm the Developer item and this checklist are shown from the start in the beta build.",
                          "确认测试版中开发者项目和此检查表从一开始就显示。",
                          "Confirma que el elemento Desarrollador y esta lista se muestran desde el inicio en la versión beta."),
                    entry("check-checklist-save-share",
                          "チェック表の保存と共有",
                          "Checklist saving and sharing",
                          "检查表的保存与分享",
                          "Guardar y compartir la lista",
                          "結果とメモを付け、アプリを開き直しても残り、共有できるか確認します。",
                          "Record results and memos, relaunch the app, and confirm they remain and can be shared.",
                          "记录结果与备注，重新打开应用后确认仍保留且可以分享。",
                          "Anota resultados y notas, vuelve a abrir la app y confirma que permanecen y se pueden compartir."),
                ]),
        ]
    }
}

struct BetaChecklistRecord: Codable, Equatable {
    var result: String = FeatureTestResult.untested.rawValue
    var memo: String = ""
}

enum BetaChecklistStore {
    static func storageKey(version: String) -> String {
        "poth0le.betaChecklist."
            + version.replacingOccurrences(of: " ", with: "-")
    }
    static func load(_ raw: String) -> [String: BetaChecklistRecord] {
        guard let data = raw.data(using: .utf8),
              let records = try? JSONDecoder().decode(
                [String: BetaChecklistRecord].self, from: data)
        else { return [:] }
        return records
    }
    static func save(_ records: [String: BetaChecklistRecord]) -> String {
        guard let data = try? JSONEncoder().encode(records),
              let text = String(data: data, encoding: .utf8)
        else { return "{}" }
        return text
    }
    static func result(
        of entry: BetaChecklistEntry,
        in records: [String: BetaChecklistRecord]
    ) -> FeatureTestResult {
        FeatureTestResult(rawValue: records[entry.id]?.result ?? "")
            ?? .untested
    }
    /// The whole checklist as shareable text: changes first,
    /// then every check with its result and memo.
    static func text(release: BetaChecklistRelease,
                     records: [String: BetaChecklistRecord]) -> String {
        var lines: [String] = []
        lines.append("Pudd1e \(release.version) "
            + CL("チェック表", "Checklist", "检查表", "Lista de comprobación"))
        lines.append("")
        lines.append(CL("変更点", "Changes", "变更点", "Cambios"))
        for (index, change) in release.changes.enumerated() {
            lines.append("\(index + 1). \(change.title)")
            lines.append("   \(change.detail)")
        }
        lines.append("")
        lines.append(CL("チェックするところ", "Points to check",
                        "需要检查的地方", "Puntos a comprobar"))
        for (index, check) in release.checks.enumerated() {
            let result = result(of: check, in: records)
            lines.append("\(index + 1). [\(result.title)] \(check.title)")
            lines.append("   \(check.detail)")
            let memo = (records[check.id]?.memo ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !memo.isEmpty {
                lines.append("   "
                    + CL("メモ", "Memo", "备注", "Nota")
                    + ": \(memo)")
            }
        }
        return lines.joined(separator: "\n")
    }
}

struct BetaChecklistView: View {
    static var title: String {
        CL("ベータ版チェック表", "Beta Checklist",
           "测试版检查表", "Lista de comprobación beta")
    }
    static var detail: String {
        CL("このベータ版の変更点と、実機で確認するところ",
           "What changed in this beta and what to check on a device",
           "此测试版的变更点与需要在真机确认的地方",
           "Qué cambió en esta beta y qué comprobar en el dispositivo")
    }
    static var keywords: String {
        CL("チェック表 ベータ 変更点 確認 実機",
           "checklist beta changes check device",
           "检查表 测试版 变更点 确认 真机",
           "lista beta cambios comprobación dispositivo")
    }

    private var release: BetaChecklistRelease? {
        BetaChecklistData.current
    }
    @AppStorage private var rawRecords: String
    @State private var confirmingReset = false

    init() {
        let version = BetaChecklistData.current?.version ?? ""
        _rawRecords = AppStorage(
            wrappedValue: "{}",
            BetaChecklistStore.storageKey(version: version))
    }

    private var records: [String: BetaChecklistRecord] {
        BetaChecklistStore.load(rawRecords)
    }

    private func update(_ entry: BetaChecklistEntry,
                        result: FeatureTestResult? = nil,
                        memo: String? = nil) {
        var next = records
        var record = next[entry.id] ?? BetaChecklistRecord()
        if let result { record.result = result.rawValue }
        if let memo { record.memo = memo }
        next[entry.id] = record
        rawRecords = BetaChecklistStore.save(next)
    }

    var body: some View {
        Group {
            // Beta builds only: a release build never shows
            // this, even with the Developer item revealed.
            if BetaBuild.isBeta, let release {
                content(release)
            }
        }
        .navigationTitle(BetaBuild.isBeta ? Self.title : "")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func content(_ release: BetaChecklistRelease) -> some View {
        let recordsNow = records
        let passed = release.checks.filter {
            BetaChecklistStore.result(of: $0, in: recordsNow) == .passed
        }.count
        let failed = release.checks.filter {
            BetaChecklistStore.result(of: $0, in: recordsNow) == .failed
        }.count
        return List {
            Section {
                LabeledContent(
                    CL("バージョン", "Version", "版本", "Versión"),
                    value: release.version)
                LabeledContent(
                    CL("進み具合", "Progress", "进度", "Progreso"),
                    value: CL("\(release.checks.count)件中、問題なし \(passed)件、問題あり \(failed)件",
                              "\(passed) of \(release.checks.count) work, \(failed) with problems",
                              "共 \(release.checks.count) 件，没有问题 \(passed) 件，有问题 \(failed) 件",
                              "\(passed) de \(release.checks.count) funcionan, \(failed) con problemas"))
                ShareLink(item: BetaChecklistStore.text(
                    release: release, records: recordsNow)) {
                    RowLabel(
                        title: CL("結果を共有", "Share Results",
                                  "分享结果", "Compartir resultados"),
                        detail: CL("変更点と全ての結果・メモを書き出します",
                                   "Export the changes and every result and memo",
                                   "导出变更点与全部结果和备注",
                                   "Exporta los cambios y todos los resultados y notas"),
                        symbol: "square.and.arrow.up.fill", color: .blue)
                }
                SettingsActionRow(
                    title: CL("結果をすべて消す", "Clear All Results",
                              "清除全部结果", "Borrar todos los resultados"),
                    symbol: "trash.fill", color: .red,
                    role: .destructive) { confirmingReset = true }
            } footer: {
                Text(CL("結果とメモはこのアプリの中に保存されます。共有するときだけ外に出ます。",
                        "Results and memos are saved in this app and leave it only when you share them.",
                        "结果与备注保存在本应用内，仅在分享时才会传出。",
                        "Los resultados y notas se guardan en esta app y solo salen cuando los compartes."))
            }

            Section {
                ForEach(Array(release.changes.enumerated()),
                        id: \.element.id) { index, change in
                    VStack(alignment: .leading, spacing: DS.textSpacing) {
                        Text("\(index + 1). \(change.title)")
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(change.detail)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 2)
                }
            } header: {
                Text(CL("変更点", "Changes", "变更点", "Cambios"))
            }

            Section {
                ForEach(Array(release.checks.enumerated()),
                        id: \.element.id) { index, check in
                    checkRow(index: index, check: check,
                             records: recordsNow)
                }
            } header: {
                Text(CL("チェックするところ", "Points to check",
                        "需要检查的地方", "Puntos a comprobar"))
            }
        }
        .listStyle(.insetGrouped)
        .confirmationDialog(
            CL("結果をすべて消しますか？", "Clear all results?",
               "清除全部结果吗？", "¿Borrar todos los resultados?"),
            isPresented: $confirmingReset,
            titleVisibility: .visible) {
            Button(CL("消す", "Clear", "清除", "Borrar"),
                   role: .destructive) { rawRecords = "{}" }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
        }
    }

    private func checkRow(
        index: Int, check: BetaChecklistEntry,
        records: [String: BetaChecklistRecord]
    ) -> some View {
        let result = BetaChecklistStore.result(of: check, in: records)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: DS.rowSpacing) {
                Image(systemName: result.symbol)
                    .foregroundStyle(result.color)
                    .font(.system(size: 21))
                VStack(alignment: .leading, spacing: DS.textSpacing) {
                    Text("\(index + 1). \(check.title)")
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(check.detail)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Picker(
                CL("結果", "Result", "结果", "Resultado"),
                selection: Binding(
                    get: { result },
                    set: { update(check, result: $0) })) {
                ForEach(FeatureTestResult.allCases, id: \.rawValue) {
                    Text($0.title).tag($0)
                }
            }
            .pickerStyle(.segmented)
            TextField(
                CL("メモ", "Memo", "备注", "Nota"),
                text: Binding(
                    get: { records[check.id]?.memo ?? "" },
                    set: { update(check, memo: $0) }),
                axis: .vertical)
                .font(.footnote)
        }
        .padding(.vertical, 4)
    }
}
