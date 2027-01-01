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
                version: "27.1 Beta 4",
                changes: [
                    entry("change-app-list-speed",
                          "アプリ一覧の高速化",
                          "Faster app list",
                          "应用列表加速",
                          "Lista de apps más rápida",
                          "前回の一覧をすぐ表示して裏で最新化し、起動時に先読みします。重い問い合わせも削除しました。",
                          "The previous list appears immediately and refreshes in the background, with preloading at launch. Heavy queries were removed.",
                          "立即显示上次的列表并在后台更新，启动时预加载。已删除沉重的查询。",
                          "La lista anterior aparece al instante y se actualiza en segundo plano, con precarga al iniciar. Se eliminaron las consultas pesadas."),
                    entry("change-scroll",
                          "スクロールの滑らかさ改善",
                          "Smoother scrolling",
                          "滚动更流畅",
                          "Desplazamiento más suave",
                          "検索・並び替え・絞り込みの再計算を減らし、アイコン表示のちらつきをなくしました。",
                          "Less recomputation for search, sorting and filtering, and no more icon flicker.",
                          "减少搜索、排序与筛选的重复计算，消除图标闪烁。",
                          "Menos recálculos en búsqueda, ordenación y filtrado, y sin parpadeo de iconos."),
                    entry("change-symbol-opacity",
                          "シンボルの不透明度を若干強化",
                          "Symbols slightly stronger",
                          "符号不透明度略有增强",
                          "Símbolos ligeramente más intensos",
                          "アプリ内のSFシンボルの薄い階層の不透明度を少し上げました。公式の絵柄と太さ、背景色は変えていません。",
                          "The faint layers of in-app SF Symbols are slightly more opaque. The official glyphs, weights and background colors are unchanged.",
                          "应用内 SF Symbols 的浅色层不透明度略有提高。官方图形、粗细与背景色未改变。",
                          "Las capas tenues de los SF Symbols de la app son ligeramente más opacas. Los glifos oficiales, grosores y colores de fondo no cambian."),
                    entry("change-size",
                          "軽量化",
                          "Smaller app size",
                          "体积减小",
                          "Tamaño reducido",
                          "効果音をAACにし、アイコンとプレビュー画像を圧縮し、不要なシンボルとレンディションを削除しました。",
                          "Sound effects are now AAC, icon and preview images are compressed, and unneeded symbols and renditions were removed.",
                          "音效改为 AAC，压缩了图标与预览图，并删除了不需要的符号与渲染图。",
                          "Los efectos de sonido ahora son AAC, las imágenes de iconos y vistas previas están comprimidas y se eliminaron símbolos y rendiciones innecesarios."),
                    entry("change-icon-names",
                          "アイコン名の統一",
                          "Icon names unified",
                          "图标名称统一",
                          "Nombres de iconos unificados",
                          "波紋・青色（標準）、波紋・紫色、波紋・黄色、水面・青色、水面・紫色、水面・黄色に揃えました。",
                          "Names are now Ripple · Blue (Default), Ripple · Purple, Ripple · Yellow, Surface · Blue, Surface · Purple and Surface · Yellow.",
                          "名称统一为波纹·蓝色（默认）、波纹·紫色、波纹·黄色、水面·蓝色、水面·紫色、水面·黄色。",
                          "Los nombres ahora son Ondas · azul (predeterminado), Ondas · morado, Ondas · amarillo, Superficie · azul, Superficie · morado y Superficie · amarillo."),
                ],
                checks: [
                    entry("check-app-list-speed",
                          "アプリ一覧の表示速度",
                          "App list loading speed",
                          "应用列表显示速度",
                          "Velocidad de la lista de apps",
                          "アプリ一覧を初回、2回目、アプリ再起動後に開き、表示までの速さと、裏の最新化で入れた・消したアプリが反映されるか確認します。",
                          "Open the app list the first time, a second time, and after relaunching; confirm how fast it appears and that installed or removed apps are reflected after the background refresh.",
                          "首次、第二次以及重新启动应用后打开应用列表，确认显示速度，以及后台更新后新装或删除的应用是否反映。",
                          "Abre la lista de apps la primera vez, una segunda vez y tras reiniciar la app; confirma la rapidez y que las apps instaladas o eliminadas se reflejan tras la actualización en segundo plano."),
                    entry("check-scroll",
                          "スクロールの滑らかさ",
                          "Scrolling smoothness",
                          "滚动流畅度",
                          "Suavidad del desplazamiento",
                          "プリセット、ツール、アプリ一覧をスクロールし、引っかかりやアイコンのちらつきがないか確認します。検索入力中と並び替え切替時も確認します。",
                          "Scroll presets, tools and the app list; confirm there is no stutter or icon flicker, including while searching and switching sort order.",
                          "滚动预设、工具和应用列表，确认没有卡顿或图标闪烁，包括搜索输入和切换排序时。",
                          "Desplázate por ajustes, herramientas y la lista de apps; confirma que no hay tirones ni parpadeo de iconos, también al buscar y cambiar el orden."),
                    entry("check-symbols",
                          "シンボルの見え方",
                          "Symbol appearance",
                          "符号的外观",
                          "Aspecto de los símbolos",
                          "アプリ内のシンボルがライトとダークの両方で見やすくなったか、特に黄色・シアン・グレーを確認します。",
                          "Confirm in-app symbols are easier to see in both light and dark appearance, especially yellow, cyan and gray.",
                          "确认应用内符号在浅色和深色外观下都更易看清，尤其是黄色、青色和灰色。",
                          "Confirma que los símbolos de la app se ven mejor en apariencia clara y oscura, especialmente amarillo, cian y gris."),
                    entry("check-icon-appearance",
                          "アイコンの見え方",
                          "Icon appearance",
                          "图标的外观",
                          "Aspecto de los iconos",
                          "6種のアイコンをライト、ダーク、色合いの各表示で確認し、ホーム画面で荒く見えないか確認します。",
                          "Check all six icons in light, dark and tinted appearance, and confirm they do not look rough on the Home Screen.",
                          "在浅色、深色和色调外观下确认全部六种图标，并确认在主屏幕上不显得粗糙。",
                          "Comprueba los seis iconos en apariencia clara, oscura y con tinte, y confirma que no se ven ásperos en la pantalla de inicio."),
                    entry("check-icon-names",
                          "アイコン名の表示",
                          "Icon name display",
                          "图标名称显示",
                          "Nombres de los iconos",
                          "設定のアイコン画面で、波紋・青色（標準）から水面・黄色まで名前と見出しが揃って表示されるか確認します。",
                          "On the icon settings screen, confirm the names from Ripple · Blue (Default) to Surface · Yellow and the headings are consistent.",
                          "在图标设置画面中，确认从波纹·蓝色（默认）到水面·黄色的名称与标题统一显示。",
                          "En la pantalla de iconos, confirma que los nombres de Ondas · azul (predeterminado) a Superficie · amarillo y los encabezados son coherentes."),
                    entry("check-sounds",
                          "効果音",
                          "Sound effects",
                          "音效",
                          "Efectos de sonido",
                          "Pudd1eShareの接続、共有中、完了、失敗の音が自然に鳴るか、転送音のループの継ぎ目が気にならないか確認します。",
                          "Confirm the Pudd1eShare connecting, sharing, completion and failure sounds play naturally, and that the transfer loop seam is not noticeable.",
                          "确认 Pudd1eShare 的连接、共享中、完成、失败音效自然播放，且传输音循环的接缝不明显。",
                          "Confirma que los sonidos de conexión, uso compartido, finalización y error de Pudd1eShare suenan naturales y que la unión del bucle de transferencia no se nota."),
                    entry("check-size",
                          "IPAの容量",
                          "IPA size",
                          "IPA 体积",
                          "Tamaño del IPA",
                          "このベータ版のIPAが以前より小さくなっているか、インストール後の容量も確認します。",
                          "Confirm this beta's IPA is smaller than before, including its installed size.",
                          "确认此测试版的 IPA 比以前更小，包括安装后的体积。",
                          "Confirma que el IPA de esta beta es más pequeño que antes, incluido su tamaño instalado."),
                    entry("check-launch",
                          "起動できるか",
                          "App launches",
                          "能否启动",
                          "La app se inicia",
                          "アプリが正常に起動し、ホーム、ツール、情報の各画面が開けるか確認します。",
                          "Confirm the app launches normally and Home, Tools and Info all open.",
                          "确认应用能正常启动，主页、工具和信息画面都能打开。",
                          "Confirma que la app se inicia con normalidad y que Inicio, Herramientas e Información se abren."),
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
