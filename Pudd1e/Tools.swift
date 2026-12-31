// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — tools hub: profiles, history, backups, device and
// diagnostics. Settings-style grouped lists on the
// system background; Liquid Glass comes from the system bars and the
// in-list buttons use bordered styles.
import AVFoundation
import CoreImage
import SwiftUI
import UIKit

struct ToolsView: View {
    @EnvironmentObject var router: Router
    @EnvironmentObject var store: Store
    @State private var query = ""

    private struct Item: Identifiable {
        let route: ToolRoute
        let section: String
        let title: String
        let symbol: String
        let color: IconColor
        let detail: String
        /// Names of the features inside a hub, so searching for
        /// a sub-feature (for example a ringtone or a status
        /// bar) finds the hub that contains it.
        var keywords: String = ""
        var id: ToolRoute { route }
    }
    /// The catalogue is built once per language. Building it
    /// in every view initializer re-localized every title,
    /// detail and search keyword whenever the tab content was
    /// rebuilt, which stuttered while scrolling.
    private static var cachedLanguage = ""
    private static var cachedItems: [Item] = []
    private static var cachedSections: [String] = []
    private var items: [Item] { Self.catalogue().items }
    private var sections: [String] { Self.catalogue().sections }
    /// Titles, details and search keywords, for the beta
    /// automatic tests to confirm deleted items stay absent
    /// from Tools and from search.
    static var catalogueTextForAutomaticTests: String {
        catalogue().items.flatMap {
            [$0.section, $0.title, $0.detail, $0.keywords]
        }.joined(separator: "\n")
    }
    private static func catalogue() -> (items: [Item], sections: [String]) {
        let language = L10n.resolved
        if language != cachedLanguage {
            cachedLanguage = language
            cachedItems = makeItems()
            cachedSections = [L("管理"), L("閲覧"), L("作成"),
                              CL("カスタマイズ", "Customization", "自定义", "Personalización"),
                              L("その他")]
        }
        return (cachedItems, cachedSections)
    }
    private static func makeItems() -> [Item] {
        var list: [Item] = [
        // Management first; the three customization hubs sit
        // later, after browsing and creation.
        Item(route: .individualSettings, section: L("管理"), title: L("個別設定"), symbol: "list.bullet.rectangle.fill", color: .indigo, detail: L("Gestaltの全項目を1つずつ切り替えます"),
             keywords: CL("Gestalt キー編集 危険な項目 危険な項目の有効化", "Gestalt key editing dangerous items enable dangerous items", "Gestalt 键编辑 危险项目 启用危险项目", "Gestalt edición de claves elementos peligrosos activar elementos peligrosos")),
        Item(route: .backups, section: L("管理"), title: L("バックアップ"),
             symbol: "clock.arrow.circlepath", color: .green,
             detail: CL("作成、復元、書き出し", "Create, restore and export", "创建、恢复与导出", "Crear, restaurar y exportar"),
             keywords: CL("MobileGestalt 復元 書き出し", "MobileGestalt restore export", "MobileGestalt 恢复 导出", "MobileGestalt restaurar exportar")),
        Item(route: .profilesAndCode, section: L("管理"), title: L("プロファイルと設定コード"), symbol: "person.crop.rectangle.stack.fill", color: .purple, detail: L("保存と共有"),
             keywords: CL("Pudd1eShare 設定コード 青い粒子 JSON 共有 復元 プリセット 近づけて共有 自動で受け取る Bluetooth カメラ", "Pudd1eShare settings code blue particles JSON share restore presets share by bringing close receive automatically Bluetooth camera", "Pudd1eShare 设置代码 蓝色粒子 JSON 分享 恢复 预设 靠近共享 自动接收 蓝牙 相机", "Pudd1eShare código de ajustes partículas azules JSON compartir restaurar preajustes compartir acercando recibir automáticamente Bluetooth cámara")),
        Item(route: .history, section: L("管理"), title: L("変更履歴"), symbol: "list.bullet.clipboard.fill", color: .orange, detail: L("適用と復元の記録")),
        Item(route: .spoof, section: L("管理"), title: L("機種偽装"), symbol: "iphone.gen3", color: .orange, detail: L("ProductType、機種名"),
             keywords: CL("ProductType 機種名 サブタイプ ArtworkDeviceSubType", "ProductType model name subtype ArtworkDeviceSubType", "ProductType 机型名称 子类型 ArtworkDeviceSubType", "ProductType nombre del modelo subtipo ArtworkDeviceSubType")),
        Item(route: .splashAds, section: L("管理"),
             title: MoreFeature.splashAds.title,
             symbol: MoreFeature.splashAds.symbol,
             color: MoreFeature.splashAds.color,
             detail: MoreFeature.splashAds.detail,
             keywords: CL("広告 起動画面 キャッシュ 封鎖", "ads splash cache block", "广告 启动 缓存 封锁", "anuncios inicio caché bloquear")),
        Item(route: .ringtones, section: L("管理"),
             title: MoreFeature.ringtones.title,
             symbol: MoreFeature.ringtones.symbol,
             color: MoreFeature.ringtones.color,
             detail: MoreFeature.ringtones.detail,
             keywords: CL("着信音 音声 登録", "ringtone audio register", "铃声 音频 注册", "tono audio registrar")),
        Item(route: .files, section: L("閲覧"), title: L("ファイルブラウザ"), symbol: "folder.fill", color: .blue,
             detail: CL("閲覧と編集（plist、SQLite、Hex、ZIP）", "Browse and edit (plist, SQLite, Hex, ZIP)", "浏览与编辑（plist、SQLite、Hex、ZIP）", "Explorar y editar (plist, SQLite, Hex, ZIP)"),
             keywords: CL("Library Media Containers フォルダ ファイル編集 plist SQLite Hex ZIP 圧縮 展開 テキスト", "Library Media Containers folders File Editor plist SQLite Hex ZIP compress extract text", "Library Media Containers 文件夹 文件编辑 plist SQLite Hex ZIP 压缩 解压 文本", "Library Media Containers carpetas Editor de archivos plist SQLite Hex ZIP comprimir extraer texto")),
        Item(route: .apps, section: L("閲覧"), title: L("アプリとキャッシュ"), symbol: "app.badge.fill", color: .indigo, detail: L("キャッシュ整理")),
        Item(route: .wallpaper, section: L("作成"), title: L("壁紙"), symbol: "photo.on.rectangle.angled", color: .cyan, detail: L("内容の確認と壁紙の作成"),
             keywords: CL("壁紙 tendies batter 常時表示", "wallpaper tendies batter always-on display", "壁纸 tendies batter 全天候显示", "fondo tendies batter pantalla siempre activa")),
        Item(route: .candidates, section: CL("カスタマイズ", "Customization", "自定义", "Personalización"),
             title: CL("カスタマイズ", "Customization", "自定义", "Personalización"),
             symbol: "paintpalette.fill", color: .pink,
             detail: CL("ステータスバー、バッジ、テーマなど", "Status bar, badges, themes and more", "状态栏、角标、主题等", "Barra de estado, insignias, temas y más"),
             keywords: CL("ステータスバー編集 アプリのバッジ編集 Walletカードの絵柄変更 パスコード・ダイヤル画面のテーマ アイコンテーマとホーム画面レイアウト 隠し設定のトグル集 AirDrop「すべての人」を常時有効に CarPlay壁紙 今の壁紙の取り出し アプリの起動画面・効果音の差し替え 構成プロファイル項目とOTAアップデート停止 ショートカットのバナー消し・隠しシステムアプリ Liquid Glassの調整", "Status Bar App Badges Wallet Card Artwork Passcode and Dialer Themes Icon Themes and Home Screen Layout Hidden Settings AirDrop Everyone, Always CarPlay Wallpaper Installed Wallpaper App Launch Images and Sounds Configuration Profiles and OTA Updates Shortcuts and Hidden System Apps Liquid Glass Settings", "状态栏编辑 应用角标编辑 Wallet 卡片图案 密码与拨号键盘主题 图标主题与主屏幕布局 隐藏设置开关 AirDrop 始终允许所有人 CarPlay 壁纸 导出当前壁纸 应用启动图与音效 配置描述文件与 OTA 更新 快捷指令横幅与隐藏系统应用 Liquid Glass 调整", "Barra de estado Insignias de apps Diseño de tarjetas de Wallet Temas de código y marcador Temas de iconos y pantalla de inicio Ajustes ocultos AirDrop para todos, siempre Fondo de CarPlay Fondo instalado Imágenes de inicio y sonidos Perfiles de configuración y OTA Atajos y apps del sistema ocultas Ajustes de Liquid Glass")),
        Item(route: .moreFeatures, section: CL("カスタマイズ", "Customization", "自定义", "Personalización"),
             title: CL("その他のツール", "More Tools", "更多工具", "Más herramientas"),
             symbol: "wrench.and.screwdriver.fill", color: .orange,
             detail: CL("アプリデータ、共有、診断など", "App data, sharing, diagnostics and more", "应用数据、共享、诊断等", "Datos de apps, uso compartido, diagnóstico y más"),
             keywords: CL("アプリデータのバックアップ・移行 証明書が切れる前のアプリデータ退避 Wi-Fiファイル共有 ストレージ分析と重複ファイル探し クラッシュログの確認 ボイスメモとSafariブックマークの書き出し ネットワーク診断 ショートカット連携", "App Data Backup and Transfer Evacuate App Data Before Signing Expires Wi-Fi File Sharing Storage Analysis and Duplicates Crash Logs Export Voice Memos and Safari Bookmarks Network Diagnostics Shortcuts", "应用数据备份与迁移 签名到期前暂存应用数据 Wi-Fi 文件共享 存储分析与重复文件 崩溃日志 导出语音备忘录与 Safari 书签 网络诊断 快捷指令", "Copia y transferencia de datos de apps Resguardar datos antes de que caduque la firma Compartir archivos por Wi-Fi Análisis de almacenamiento y duplicados Registros de fallos Exportar notas de voz y marcadores de Safari Diagnóstico de red Atajos")),
        Item(route: .workshops, section: CL("カスタマイズ", "Customization", "自定义", "Personalización"),
             title: CL("工房と監査", "Workshops and Audit", "工坊与审计", "Talleres y auditoría"),
             symbol: "hammer.fill", color: .indigo,
             detail: CL("部分リセット、書き出し、ロック画面、センサーなど", "Partial reset, exports, lock screen, sensors and more", "部分重置、导出、锁定屏幕、传感器等", "Restablecimiento parcial, exportaciones, pantalla bloqueada, sensores y más"),
             keywords: CL("アプリごとの部分リセット アプリごとの強制言語・地域設定 アプリ内Webデータの監査と削除 構成プロファイル工房 Pudd1e自身の代替アイコン ロック画面フットノート文字 ロック画面の挙動調整 ホーム画面と通知まわりの小物 メッセージのアーカイブと書き出し 写真ライブラリの原本監査と書き出し 留守番電話と通話履歴の書き出し Podcastとミュージックの統計と書き出し センサー工房", "Per-App Partial Reset Per-App Language and Region In-App Web Data Audit and Removal Configuration Profile Workshop Alternate Pudd1e Icon Lock Screen Footnote Lock Screen Behavior Home Screen and Notification Extras Messages Archive and Export Photo Library Originals Audit and Export Voicemail and Call History Export Podcast and Music Statistics and Export Sensor Workshop", "按应用部分重置 按应用强制语言与地区 应用内 Web 数据审计与删除 配置描述文件工坊 Pudd1e 自身的备用图标 锁定屏幕脚注文字 锁定屏幕行为调整 主屏幕与通知小调整 信息存档与导出 照片图库原图审计与导出 语音信箱与通话记录导出 播客与音乐统计与导出 传感器工坊", "Restablecimiento parcial por app Idioma y región por app Auditoría y borrado de datos web Taller de perfiles de configuración Icono alternativo de Pudd1e Texto al pie de la pantalla bloqueada Comportamiento de la pantalla bloqueada Extras de inicio y notificaciones Archivo y exportación de mensajes Auditoría y exportación de originales Exportar buzón de voz y llamadas Estadísticas y exportación de podcasts y música Taller de sensores")),
        Item(route: .feedback, section: L("その他"), title: L("フィードバック"), symbol: "paperplane.fill", color: .blue,
             detail: CL("匿名で送信、ログと解析結果、機能テスト", "Send anonymously with logs and analysis, feature tests", "匿名发送，附日志与分析结果、功能测试", "Envío anónimo con registros y análisis, prueba de funciones"),
             keywords: CL("機能テスト 結果 送信 ログ 解析 Gmail メール", "feature tests results send logs analysis email", "功能测试 结果 发送 日志 分析 邮件", "prueba de funciones resultados enviar registros análisis correo")),
        Item(route: .languageFeedback, section: L("その他"),
             title: CL("言語のフィードバック", "Language Feedback",
                       "语言反馈", "Comentarios sobre el idioma"),
             symbol: "text.bubble.fill", color: .teal,
             detail: CL("翻訳や言葉の直しを匿名で送信",
                        "Send translation and wording fixes anonymously",
                        "匿名发送翻译与措辞修正",
                        "Envía correcciones de traducción y redacción de forma anónima"),
             keywords: CL("言語 翻訳 言葉 文言 表記 修正 フィードバック",
                          "language translation wording text correction feedback",
                          "语言 翻译 措辞 文字 修正 反馈",
                          "idioma traducción redacción texto corrección comentarios")),
        Item(route: .diagnostics, section: L("その他"), title: L("診断と設定"), symbol: "stethoscope", color: .red, detail: L("経路・接続診断"),
             keywords: CL("アクセス経路 hotd0g 接続診断 デバイス情報", "access route hotd0g connection diagnostics device information", "访问路径 hotd0g 连接诊断 设备信息", "ruta de acceso hotd0g diagnóstico de conexión información del dispositivo")),
        Item(route: .appearance, section: L("その他"), title: L("外観"), symbol: "paintbrush.fill", color: .purple, detail: L("アクセントカラー"),
             keywords: CL("アクセントカラー 言語 テーマ", "accent color language theme", "强调色 语言 主题", "color de acento idioma tema")),
        Item(route: .log, section: L("その他"), title: L("ログ"), symbol: "terminal.fill", color: .gray, detail: L("アクセス層の記録")),
        ]
        // Beta builds only: the automatic tests, which
        // judge every reported problem and standing
        // instruction in the app itself; effect playback,
        // which plays every Pudd1eShare and camera effect
        // with sound on one iPhone; and the photo reading
        // test, which reads a chosen photo without staging
        // anything. A release version name has no "Beta",
        // so these items never appear there.
        if BetaBuild.isBeta {
            let autoItem = Item(
                route: .betaAutoTest, section: L("その他"),
                title: CL("自動テスト", "Automatic Tests",
                          "自动测试", "Pruebas automáticas"),
                symbol: "checkmark.shield.fill", color: .green,
                detail: CL("ベータ版のみ。アプリ自身が全項目を自動で確認します",
                           "Beta only. The app checks every item automatically",
                           "仅限测试版。应用自动确认全部项目",
                           "Solo beta. La app comprueba cada elemento automáticamente"),
                keywords: CL("自動 テスト ベータ 全項目 確認 不具合",
                             "automatic tests beta reported problems check",
                             "自动 测试 测试版 全项目 确认 问题",
                             "pruebas automáticas beta problemas informados comprobación"))
            let effectItem = Item(
                route: .betaEffectPlayback, section: L("その他"),
                title: BetaEffectPlaybackView.title,
                symbol: "sparkles", color: .blue,
                detail: BetaEffectPlaybackView.detail,
                keywords: CL("エフェクト 再生 音 Pudd1eShare カメラ ベータ 吸い込まれる 入ってくる",
                             "effect playback sound Pudd1eShare camera beta sucked in streaming in",
                             "效果 播放 声音 Pudd1eShare 相机 测试版 吸入 流入",
                             "efecto reproducción sonido Pudd1eShare cámara beta absorción entrada"))
            let photoReadItem = Item(
                route: .betaPhotoReadTest, section: L("その他"),
                title: BetaPhotoReadTestView.title,
                symbol: "camera.viewfinder", color: .green,
                detail: BetaPhotoReadTestView.detail,
                keywords: CL("読み取り テスト 写真 背景 画素 青い粒子 カメラ ベータ",
                             "read test photo background pixels blue particles camera beta",
                             "读取 测试 照片 背景 像素 蓝色粒子 相机 测试版",
                             "lectura prueba foto píxeles de fondo partículas azules cámara beta"))
            if let position = list.firstIndex(
                where: { $0.route == .languageFeedback }) {
                list.insert(autoItem, at: position + 1)
                list.insert(effectItem, at: position + 2)
                list.insert(photoReadItem, at: position + 3)
            } else {
                list.append(autoItem)
                list.append(effectItem)
                list.append(photoReadItem)
            }
        }
        return list
    }
    private func shown(_ section: String) -> [Item] {
        items.filter {
            $0.section == section &&
            (query.isEmpty || $0.title.localizedCaseInsensitiveContains(query)
             || $0.detail.localizedCaseInsensitiveContains(query)
             || $0.keywords.localizedCaseInsensitiveContains(query))
        }
    }

    @State private var confirmingRespring = false
    @State private var showingRespring = false

    private var respringShown: Bool {
        query.isEmpty
            || CL("リスプリング SpringBoard 再起動", "respring SpringBoard restart",
                  "注销 SpringBoard 重启", "respring SpringBoard reinicio")
                .localizedCaseInsensitiveContains(query)
    }

    var body: some View {
        // Filter once per pass instead of once per section check.
        let shownBySection: [String: [Item]] = Dictionary(
            uniqueKeysWithValues: sections.map { ($0, shown($0)) })
        NavigationStack(path: $router.toolsPath) {
            List {
                if respringShown {
                    Section {
                        Button { confirmingRespring = true } label: {
                            HStack(spacing: DS.rowSpacing) {
                                RowIcon(symbol: "arrow.triangle.2.circlepath",
                                        color: .orange)
                                Text(L("リスプリング"))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint(
                            L("SpringBoardを再起動します。適用や復元のあとに実行してください。反映されない場合は端末を再起動してください。"))
                    }
                }
                if shownBySection.values.allSatisfy({ $0.isEmpty }) {
                    SearchUnavailableView(query: query)
                        .listRowBackground(Color.clear)
                }
                ForEach(sections, id: \.self) { section in
                    let sectionItems = shownBySection[section] ?? []
                    if !sectionItems.isEmpty {
                        Section(section) {
                            ForEach(sectionItems) { item in
                                NavigationLink(value: item.route) {
                                    RowLabel(title: item.title,
                                             detail: item.detail,
                                             symbol: item.symbol, color: item.color)
                                }
                                .accessibilityHint(item.detail)
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(L("ツール"))
            .tabRootSettingsButton()
            .searchable(text: $query, prompt: L("ツールを検索"))
            .confirmationDialog(L("リスプリングしますか？"),
                                isPresented: $confirmingRespring,
                                titleVisibility: .visible) {
                Button(L("リスプリング")) { showingRespring = true }
                Button(L("キャンセル"), role: .cancel) {}
            } message: {
                Text(L("SpringBoardを再起動します。一時的にロック画面へ戻る場合があります。変更が反映されない場合は、端末を再起動してください。"))
            }
            .fullScreenCover(isPresented: $showingRespring) {
                NeoSpringView()
            }
            .navigationDestination(for: ToolRoute.self) { route in
                switch route {
                case .profilesAndCode: ProfilesAndCodeView()
                case .feedback: FeedbackView()
                case .languageFeedback: LanguageFeedbackView()
                case .betaAutoTest: BetaAutoTestView()
                case .betaEffectPlayback: BetaEffectPlaybackView()
                case .betaPhotoReadTest: BetaPhotoReadTestView()
                case .individualSettings: IndividualSettingsView()
                case .files: FileBrowserView()
                case .apps: AppsView()
                case .backups: BackupsView(showsSettingsButton: false)
                case .history: HistoryView()
                case .wallpaper: WallpaperView()
                case .diagnostics: DiagnosticsView()
                case .appearance: AppearanceView()
                case .log: LogView()
                case .spoof: SpoofView()
                case .candidates: CandidatesView()
                case .moreFeatures: MoreFeaturesView()
                case .workshops: WorkshopsView()
                case .splashAds: MoreDetailView(feature: .splashAds)
                case .ringtones: MoreDetailView(feature: .ringtones)
                }
            }
        }
    }
}

// MARK: - Profiles and settings code

/// One unified item for profiles and the settings code. The
/// same settings can be kept as a named profile in the app or
/// shared as JSON, as a short string, or with Pudd1eShare.
/// Inside the large Pudd1eShare frame, fine blue grains of one
/// uniform size gather into a slowly turning sphere, like
/// Quick Start; the unified string is also written into the
/// fine background pixels in subtle chrominance, in the
/// manner described by Apple's invisible-optical-label
/// patent. The sending screen keeps the same sphere
/// turning in three dimensions while it waits, with the
/// code in the background pixels behind it for the other
/// iPhone's camera, and the round sphere is sucked in
/// once settings start moving. Restoring accepts a camera
/// capture of that background code or of an older
/// blue-particle pattern, a pasted string
/// or JSON, or settings received with Pudd1eShare. Existing
/// profiles and settings codes remain readable.
struct ProfilesAndCodeView: View {
    @EnvironmentObject var store: Store
    @State private var newName = ""
    @State private var deleting: Profile?
    @State private var exportURLs: [UUID: URL] = [:]
    @State private var importText = ""
    @State private var resultText = ""
    @State private var saveResultText = ""
    @State private var showingCamera = false
    @State private var showingPudd1eShare = false
    @State private var showingCameraEffect = false
    @State private var cameraEffectPhase: ParticleTransferPhase = .idle
    @State private var cameraEffectParticles:
        [ParticleCode.DisplayParticle] = []
    @State private var cameraEffectTask: Task<Void, Never>?
    @State private var nearbySendCode = ""
    @ObservedObject private var shareReceiver =
        Pudd1eShareReceiver.shared

    private var loadFailureText: String {
        CL("読み取れませんでした。プロファイルのJSON、設定コード、またはカメラを向けた青い粒子の模様を確認してください。",
           "Could not read it. Check that it is profile JSON, a settings code, or a blue-particle pattern shown to the camera.",
           "无法读取。请确认它是配置文件 JSON、设置代码，或对准相机的蓝色粒子图案。",
           "No se pudo leer. Comprueba que sea JSON de perfil, un código de ajustes o un patrón de partículas azules mostrado a la cámara.")
    }

    @ViewBuilder
    private func stageButton(_ profile: Profile) -> some View {
        Button(L("予約する")) { store.applyProfile(profile) }
            .primaryAction()
            .fixedSize(horizontal: true, vertical: false)
    }

    @ViewBuilder
    private func shareMenu(_ profile: Profile) -> some View {
        Menu {
            ShareLink(item: codeString(for: UnifiedPayload(
                presets: nil,
                profile: store.shareableProfile(profile)))) {
                Label(L("設定コードを共有"), systemImage: "square.and.arrow.up")
            }
            .disabled(store.shareableProfile(profile).values.isEmpty)
            if let url = exportURLs[profile.id] {
                ShareLink(item: url) {
                    Label(L("JSONを共有"), systemImage: "square.and.arrow.up")
                }
                .disabled(store.shareableProfile(profile).values.isEmpty)
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "square.and.arrow.up")
                Text(L("共有")).lineLimit(1)
            }
            .fixedSize(horizontal: true, vertical: false)
        }
        .secondaryAction()
        .fixedSize(horizontal: true, vertical: false)
    }

    @ViewBuilder
    private func deleteButton(_ profile: Profile) -> some View {
        Button(role: .destructive) { deleting = profile } label: {
            Image(systemName: "trash")
        }
        .secondaryAction()
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityLabel(L("プロファイルを削除"))
    }

    /// The unified payload shared as a string or inside a PNG:
    /// the preset state and the profile values together. Either
    /// part may be absent (a saved profile shared on its own
    /// carries no preset state, so restoring it does not switch
    /// presets off).
    private struct UnifiedPayload: Codable {
        var presets: [String]?
        var profile: Profile?
    }

    /// Device-identity presets are never carried by a shared
    /// code or JSON, and are not applied
    /// when an older code that contains them is restored.
    private static let identifierPresetIDs: Set<String> = [
        "spoofDuo", "salesSuffixLLA",
    ]

    private var onIDs: [String] {
        Presets.all.filter {
            store.isPresetOn($0)
                && !Self.identifierPresetIDs.contains($0.id)
        }.map(\.id)
    }

    private func codeString(for payload: UnifiedPayload) -> String {
        guard let json = try? JSONEncoder().encode(payload),
              let text = String(data: json, encoding: .utf8) else { return "" }
        return Data(("pudd1e2:" + text).utf8).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private var currentPayload: UnifiedPayload {
        let name = newName.isEmpty ? L("無題のプロファイル") : newName
        let profile = store.currentProfile(name: name)
        let shareable = store.shareableProfile(profile)
        return UnifiedPayload(presets: onIDs,
                              profile: shareable.values.isEmpty ? nil : shareable)
    }

    private var currentCode: String { codeString(for: currentPayload) }

    /// JSON carries the same unified payload as the string:
    /// preset state and profile values
    /// together, with device-identity items left out.
    private func jsonData(for payload: UnifiedPayload) -> Data? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try? encoder.encode(payload)
    }

    private var currentJSON: String {
        guard let data = jsonData(for: currentPayload),
              let text = String(data: data, encoding: .utf8) else { return "" }
        return text
    }

    /// Sharing needs something to share: at least one preset
    /// on, or staged profile values.
    private var hasShareableContent: Bool {
        !onIDs.isEmpty || currentPayload.profile != nil
    }

    private var particleOnIndices: Set<Int> {
        Set(Presets.all.enumerated()
            .filter { store.isPresetOn($0.element)
                && !Self.identifierPresetIDs.contains($0.element.id) }
            .map { $0.offset })
    }

    var body: some View {
        List {
            Section {
                HStack {
                    TextField(L("プロファイル名"), text: $newName)
                        .submitLabel(.done)
                    Button(L("保存")) {
                        store.saveProfile(name: newName.isEmpty ? L("無題のプロファイル") : newName)
                        newName = ""
                    }
                    .primaryAction()
                    .disabled(store.staged.isEmpty)
                }
                if store.staged.isEmpty {
                    Text(L("先に変更を予約してください。"))
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if !hasShareableContent {
                    // An all-off code is still a valid code:
                    // Pudd1eShare and the other sharing forms
                    // stay available for it.
                    Label(CL("オンになっているプリセットも、予約中の変更もありません。このまま共有すると、すべてオフの状態として共有されます。",
                             "No preset is on and no change is staged. Sharing now shares the all-off state.",
                             "没有开启的预设，也没有待应用的更改。现在共享将共享全部关闭的状态。",
                             "Ningún preajuste está activado ni hay cambios en espera. Si compartes ahora, se comparte el estado con todo desactivado."),
                          systemImage: "info.circle.fill")
                        .font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                // Pudd1eShare is the large, unmistakable
                // frame on this screen, and the Quick Start
                // sphere lives inside that frame: fine blue
                // grains, all one size, gathered into a
                // slowly turning sphere, with the settings
                // code also carried invisibly by the fine
                // background-colour pixels. Only the sending
                // side presses it; the receiving iPhone is
                // simply brought close and receives by itself.
                Button {
                    nearbySendCode = currentCode
                    showingPudd1eShare = true
                } label: {
                    VStack(spacing: 16) {
                        ParticleSphereView(
                            particles: ParticleCode.displayParticles(
                                onIndices: particleOnIndices,
                                count: Presets.all.count,
                                listHash: ParticleCode.listHash(
                                    Presets.all.map(\.id))),
                            code: currentCode)
                            .frame(width: 190, height: 190)
                            .accessibilityHidden(true)
                        HStack(spacing: 14) {
                            Image(systemName: "iphone.radiowaves.left.and.right")
                                .font(.system(
                                    size: 26, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 52, height: 52)
                                .background(
                                    LinearGradient(
                                        colors: [
                                            Color.blue,
                                            Color.cyan,
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing),
                                    in: RoundedRectangle(
                                        cornerRadius: 16,
                                        style: .continuous))
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 5) {
                                Text("Pudd1eShare")
                                    .font(.title3.bold())
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                Text(CL("近づけるだけで自動共有",
                                        "Share automatically by bringing iPhones close",
                                        "靠近即可自动共享",
                                        "Comparte automáticamente al acercar los iPhone"))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                    .fixedSize(
                                        horizontal: false,
                                        vertical: true)
                                Text(CL("受け取る側は操作しません",
                                        "No action needed on the receiving iPhone",
                                        "接收方无需操作",
                                        "Sin tocar el iPhone que recibe"))
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(
                                        horizontal: false,
                                        vertical: true)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right")
                                .font(.headline.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .accessibilityHidden(true)
                        }
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity)
                    .background(
                        Color.blue.opacity(0.10),
                        in: RoundedRectangle(
                            cornerRadius: 30,
                            style: .continuous))
                    .overlay {
                        RoundedRectangle(
                            cornerRadius: 30,
                            style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color.blue.opacity(0.90),
                                        Color.cyan.opacity(0.60),
                                        Color.blue.opacity(0.38),
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing),
                                lineWidth: 2.5)
                    }
                    .shadow(color: Color.blue.opacity(0.16),
                            radius: 14, y: 5)
                    .contentShape(RoundedRectangle(
                        cornerRadius: 30, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Pudd1eShare")
                .accessibilityHint(CL(
                    "近づけるだけで自動共有。受け取る側は操作しません",
                    "Share automatically by bringing iPhones close. No action needed on the receiving iPhone",
                    "靠近即可自动共享。接收方无需操作",
                    "Comparte automáticamente al acercar los iPhone. Sin tocar el iPhone que recibe"))
                Text(currentCode)
                    .font(.system(.footnote, design: .monospaced))
                    .textSelection(.enabled)
                ShareLink(item: currentCode) {
                    Label(L("設定コードを共有"), systemImage: "square.and.arrow.up")
                }
                ShareLink(item: currentJSON) {
                    Label(L("JSONを共有"), systemImage: "square.and.arrow.up")
                }
                Button {
                    UIPasteboard.general.string = currentCode
                    saveResultText = L("コピーしました。")
                } label: {
                    Label(L("コピー"), systemImage: "doc.on.doc.fill")
                }
                if !saveResultText.isEmpty {
                    Text(saveResultText).font(.footnote).foregroundStyle(.secondary)
                }
            } header: {
                Text(L("保存と共有"))
            }

            Section {
                if store.profiles.isEmpty {
                    ContentUnavailableView(L("プロファイルはありません"),
                                           systemImage: "person.crop.rectangle.stack",
                                           description: Text(L("変更を予約してから保存すると、組み合わせを再利用できます。")))
                        .listRowBackground(Color.clear)
                }
                ForEach(store.profiles) { profile in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(profile.name)
                        Text(CL("\(profile.values.count) 件のキー · \(profile.date.localizedFormatted(date: .abbreviated, time: .shortened))",
                                "\(profile.values.count) keys · \(profile.date.localizedFormatted(date: .abbreviated, time: .shortened))",
                                "\(profile.values.count) 个键 · \(profile.date.localizedFormatted(date: .abbreviated, time: .shortened))",
                                "\(profile.values.count) claves · \(profile.date.localizedFormatted(date: .abbreviated, time: .shortened))"))
                            .font(.footnote).foregroundStyle(.secondary)
                        // Same one-line capsule rule as the
                        // backup rows: narrow rows move whole
                        // buttons down instead of wrapping text.
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: DS.rowSpacing) {
                                stageButton(profile)
                                shareMenu(profile)
                                Spacer(minLength: 0)
                                deleteButton(profile)
                            }
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(spacing: DS.rowSpacing) {
                                    stageButton(profile)
                                    shareMenu(profile)
                                }
                                deleteButton(profile)
                            }
                            VStack(alignment: .leading, spacing: 8) {
                                stageButton(profile)
                                shareMenu(profile)
                                deleteButton(profile)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            } header: {
                Text(L("保存済み"))
            }

            Section {
                // No receiving button: Pudd1eShare receiving
                // starts by itself when a sender is brought
                // close.
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    Button { showingCamera = true } label: {
                        Label(CL("カメラで読み取る", "Read with the Camera",
                                 "用相机读取", "Leer con la cámara"),
                              systemImage: "camera.viewfinder")
                    }
                }
                TextEditor(text: $importText)
                    .frame(minHeight: 80)
                    .font(.system(.footnote, design: .monospaced))
                    .accessibilityLabel(L("設定コードを貼り付け"))
                Button(L("復元を予約")) { restore(fromText: importText) }
                    .primaryAction()
                    .disabled(importText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                if !resultText.isEmpty {
                    Text(resultText).font(.footnote).foregroundStyle(.secondary)
                }
            } header: {
                Text(L("復元"))
            } footer: {
                Text(CL("カメラを向けると自動で読み取ります。文字列やJSONを貼り付けても、プロファイルか設定コードかを自動で判別して復元します。復元は予約として積まれます。適用するまでは変わりません。",
                        "Point the camera and it reads automatically. Pasting a string or JSON also detects whether it is a profile or a settings code and restores it. Restoration is staged and does not change anything until it is applied.",
                        "将相机对准后会自动读取。粘贴字符串或 JSON 也会自动判别它是配置文件还是设置代码并恢复。恢复只会暂存，在应用之前不会更改任何内容。",
                        "Apunta la cámara y leerá automáticamente. Al pegar un texto o JSON también se detecta si es un perfil o un código de ajustes para restaurarlo. La restauración queda en espera y no cambia nada hasta aplicarla."))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("プロファイルと設定コード"))
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $showingCameraEffect) {
            CameraReadEffectView(
                particles: cameraEffectParticles,
                phase: cameraEffectPhase,
                message: resultText) {
                finishCameraEffect()
            }
        }
        .onAppear {
            refreshExports()
            // Opening this screen enables Pudd1eShare
            // receiving, including the one-time Bluetooth
            // permission prompt in context. After that, the
            // receiving side presses nothing.
            shareReceiver.start(requestAuthorization: true)
            consumeReceivedCode()
        }
        .onChange(of: shareReceiver.pendingCodeToStage) { _ in
            consumeReceivedCode()
        }
        .onChange(of: store.profiles.count) { _ in refreshExports() }
        .confirmationDialog(L("プロファイルを削除しますか？"),
                            isPresented: Binding(get: { deleting != nil },
                                                 set: { if !$0 { deleting = nil } }),
                            titleVisibility: .visible) {
            Button(L("削除"), role: .destructive) {
                if let deleting { store.deleteProfile(deleting) }
                deleting = nil
            }
            Button(L("キャンセル"), role: .cancel) { deleting = nil }
        } message: {
            Text(deleting?.name ?? "")
        }
        .fullScreenCover(isPresented: $showingCamera) {
            CameraPicker(isPresented: $showingCamera) { image in
                loadFromPhoto(image)
            }
        }
        .fullScreenCover(isPresented: $showingPudd1eShare) {
            Pudd1eShareSenderView(
                code: nearbySendCode,
                particles: ParticleCode.displayParticles(
                    onIndices: particleOnIndices,
                    count: Presets.all.count,
                    listHash: ParticleCode.listHash(
                        Presets.all.map(\.id)))) { _ in }
        }
    }

    /// A code received by Pudd1eShare and confirmed on the
    /// receiving screen is staged here, through the same
    /// restore path as every other form.
    private func consumeReceivedCode() {
        if let code = shareReceiver.consumePendingCode() {
            restore(fromText: code)
        }
    }

    /// Export files are written once when the list appears, not on
    /// every view render (the old code wrote a file inside body).
    private func refreshExports() {
        var urls: [UUID: URL] = [:]
        for profile in store.profiles {
            guard let data = jsonData(for: UnifiedPayload(
                    presets: nil,
                    profile: store.shareableProfile(profile)))
            else { continue }
            // A profile name may contain "/" and other path
            // characters; keep the export file name safe.
            let safeName = profile.name
                .components(separatedBy: CharacterSet(charactersIn: "/:\\"))
                .joined(separator: "-")
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent(
                    (safeName.isEmpty ? "profile" : safeName) + ".pudd1e.json")
            try? data.write(to: url)
            urls[profile.id] = url
        }
        exportURLs = urls
    }

    // MARK: - Restoring, with automatic detection

    @discardableResult
    private func restore(ids: Set<String>) -> Int {
        var stagedCount = 0
        for preset in Presets.all {
            // Device-identity presets are not part of a shared
            // code: never switch them on or off from one.
            guard !Self.identifierPresetIDs.contains(preset.id)
            else { continue }
            let want = ids.contains(preset.id)
            if want != store.isPresetOn(preset) {
                store.togglePreset(preset)
                stagedCount += 1
            }
        }
        return stagedCount
    }

    private func sameValues(_ a: [String: ProfileValue],
                            _ b: [String: ProfileValue]) -> Bool {
        guard a.count == b.count else { return false }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return a.allSatisfy { key, value in
            guard let other = b[key],
                  let left = try? encoder.encode(value),
                  let right = try? encoder.encode(other)
            else { return false }
            return left == right
        }
    }

    /// Stages a restored profile without piling up copies:
    /// restoring the same profile again reuses the saved one
    /// instead of inserting another entry (or a duplicate
    /// identifier) every time.
    @discardableResult
    private func restoreProfile(_ imported: Profile) -> Profile {
        var profile = store.shareableProfile(imported)
        if let existing = store.profiles.first(where: {
            $0.id == profile.id
                || ($0.name == profile.name
                    && sameValues(store.shareableProfile($0).values,
                                  profile.values))
        }) {
            store.applyProfile(store.shareableProfile(existing))
            return existing
        }
        if store.profiles.contains(where: { $0.id == profile.id }) {
            profile.id = UUID()
        }
        store.addProfile(profile, applying: true)
        return profile
    }

    private func restore(payload: UnifiedPayload) {
        var stagedCount = 0
        if let presets = payload.presets {
            stagedCount += restore(ids: Set(presets))
        }
        var restoredProfile: Profile?
        if let profile = payload.profile {
            let restored = restoreProfile(profile)
            restoredProfile = restored
            stagedCount += store.shareableProfile(restored).values.count
        }
        if payload.presets != nil || payload.profile != nil {
            // Home keeps showing the items that were read
            // until another set replaces them.
            store.recordLastReadSettings(
                presetIDs: payload.presets,
                profile: restoredProfile)
        }
        resultText = L("\(stagedCount) 件の変更を予約しました。")
    }

    /// One entry for every string form: profile JSON, the
    /// unified string, and settings codes issued before the
    /// unification (including under the former name).
    private func restore(fromText rawText: String) {
        let trimmed = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        // Unified JSON: preset state and profile values together.
        if let data = trimmed.data(using: .utf8),
           let payload = try? JSONDecoder().decode(UnifiedPayload.self,
                                                   from: data),
           payload.presets != nil || payload.profile != nil {
            restore(payload: payload)
            return
        }
        // Profile JSON issued before the unification.
        if let data = trimmed.data(using: .utf8),
           let profile = store.importedProfile(from: data) {
            let restored = restoreProfile(profile)
            store.recordLastReadSettings(presetIDs: nil,
                                         profile: restored)
            resultText = L("プロファイル「\(restored.name)」を読み込み、\(store.shareableProfile(restored).values.count) 件の変更を予約しました。")
            return
        }
        var text = trimmed
            .components(separatedBy: .whitespacesAndNewlines).joined()
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        while text.count % 4 != 0 { text += "=" }
        let decoded: String
        if trimmed.hasPrefix("pudd1e") || trimmed.hasPrefix("poth0le") {
            decoded = trimmed
        } else if let data = Data(base64Encoded: text),
                  let string = String(data: data, encoding: .utf8) {
            decoded = string
        } else {
            resultText = self.loadFailureText
            return
        }
        if decoded.hasPrefix("pudd1e2:"),
           let data = String(decoded.dropFirst("pudd1e2:".count)).data(using: .utf8),
           let payload = try? JSONDecoder().decode(UnifiedPayload.self, from: data) {
            restore(payload: payload)
            return
        }
        for prefix in ["pudd1e1:", "poth0le1:"] where decoded.hasPrefix(prefix) {
            let ids = Set(decoded.dropFirst(prefix.count)
                .split(separator: ",").map(String.init))
            let stagedCount = restore(ids: ids)
            store.recordLastReadSettings(
                presetIDs: Presets.all.map(\.id).filter {
                    ids.contains($0)
                } + ids.filter { id in
                    !Presets.all.contains { $0.id == id }
                }.sorted(),
                profile: nil)
            resultText = L("\(stagedCount)件のプリセット変更を予約しました。")
            return
        }
        resultText = self.loadFailureText
    }

    // MARK: - Camera capture

    /// The fine background pixels behind the turning
    /// sphere carry the whole unified code, so a capture
    /// of the sending screen restores through the same
    /// path as a pasted string. Captures of an older
    /// blue-particle pattern still read as preset state.
    private func loadFromPhoto(_ image: UIImage) {
        if let code = TemporalPixelCode.decodePhoto(image) {
            restore(fromText: code)
            startCameraEffect(particles:
                cameraEffectParticles(forCode: code))
            return
        }
        guard let decoded = ParticleCode.decode(image) else {
            resultText = self.loadFailureText
            return
        }
        let ids: [String]
        if decoded.count == Presets.all.count,
           decoded.listHash == ParticleCode.listHash(Presets.all.map(\.id)) {
            ids = decoded.indices
                .filter { $0 >= 0 && $0 < Presets.all.count }
                .map { Presets.all[$0].id }
        } else if decoded.count < Presets.all.count,
                  decoded.listHash == ParticleCode.listHash(
                      Array(Presets.all.prefix(decoded.count)).map(\.id)) {
            // Patterns from before presets were appended carry
            // the shorter list; the indices still line up.
            ids = decoded.indices
                .filter { $0 >= 0 && $0 < decoded.count }
                .map { Presets.all[$0].id }
        } else {
            // Patterns from before the AOD low-update preset was
            // removed carry one extra entry at its old position;
            // map the remaining indices onto the current list.
            var oldIDs = Presets.all.map(\.id)
            let removedIndex = 8
            oldIDs.insert("aodLowUpdate", at: removedIndex)
            guard decoded.count == oldIDs.count,
                  decoded.listHash == ParticleCode.listHash(oldIDs) else {
                resultText = self.loadFailureText
                return
            }
            ids = decoded.indices.compactMap { index in
                if index == removedIndex { return nil }
                let mapped = index < removedIndex ? index : index - 1
                guard mapped >= 0, mapped < Presets.all.count else { return nil }
                return Presets.all[mapped].id
            }
        }
        let stagedCount = restore(ids: Set(ids))
        store.recordLastReadSettings(presetIDs: ids,
                                     profile: nil)
        resultText = L("青い配置を読み取りました。") + " "
            + L("\(stagedCount)件のプリセット変更を予約しました。")
        // The pattern the camera just read streams back in
        // as the blue sphere, with sound, before settling
        // into the staged result underneath.
        let onIndices = Set(ids.compactMap { id in
            Presets.all.firstIndex { $0.id == id }
        })
        startCameraEffect(particles:
            ParticleCode.displayParticles(
                onIndices: onIndices,
                count: Presets.all.count,
                listHash: ParticleCode.listHash(
                    Presets.all.map(\.id))))
    }

    /// Preset grains for the celebration after a
    /// background-code capture, taken from the code
    /// itself when it carries preset state.
    private func cameraEffectParticles(
        forCode code: String) -> [ParticleCode.DisplayParticle] {
        var text = code
            .components(separatedBy: .whitespacesAndNewlines)
            .joined()
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        while text.count % 4 != 0 { text += "=" }
        if let data = Data(base64Encoded: text),
           let decoded = String(data: data, encoding: .utf8),
           decoded.hasPrefix("pudd1e2:"),
           let json = String(decoded.dropFirst("pudd1e2:".count))
               .data(using: .utf8),
           let payload = try? JSONDecoder().decode(
               UnifiedPayload.self, from: json),
           let presets = payload.presets {
            let onIndices = Set(presets.compactMap { id in
                Presets.all.firstIndex { $0.id == id }
            })
            return ParticleCode.displayParticles(
                onIndices: onIndices,
                count: Presets.all.count,
                listHash: ParticleCode.listHash(
                    Presets.all.map(\.id)))
        }
        return ParticleCode.displayParticles(
            onIndices: particleOnIndices,
            count: Presets.all.count,
            listHash: ParticleCode.listHash(Presets.all.map(\.id)))
    }

    /// Camera-read celebration: the grains gather, stream
    /// in from the centre and settle into the sphere around
    /// the checkmark, reusing the Pudd1eShare receiving
    /// effect and its natural sampled sounds. It closes by
    /// itself, and can also be closed at any time.
    private func startCameraEffect(
        particles: [ParticleCode.DisplayParticle]) {
        cameraEffectTask?.cancel()
        cameraEffectParticles = particles
        cameraEffectPhase = .gathering(0.85)
        showingCameraEffect = true
        let sound = Pudd1eShareSoundPlayer.shared
        sound.playConnect()
        cameraEffectTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(550))
            guard !Task.isCancelled else { return }
            cameraEffectPhase = .transferring(0)
            sound.startTransfer(direction: .outward)
            // Update at display pace. Progress itself is
            // even; ParticleSphereView applies the
            // ease-in-out curve to the visible motion, so
            // it is slow at the start and end and faster
            // in the middle, with no visible steps.
            let startedAt = Date()
            while true {
                try? await Task.sleep(for: .milliseconds(16))
                guard !Task.isCancelled else { return }
                let elapsed = Date().timeIntervalSince(startedAt)
                if elapsed >= 1.6 { break }
                cameraEffectPhase =
                    .transferring(elapsed / 1.6)
            }
            cameraEffectPhase = .transferring(1)
            try? await Task.sleep(for: .milliseconds(80))
            guard !Task.isCancelled else { return }
            cameraEffectPhase = .complete
            sound.playSuccess()
            UINotificationFeedbackGenerator()
                .notificationOccurred(.success)
            try? await Task.sleep(for: .milliseconds(1700))
            guard !Task.isCancelled else { return }
            finishCameraEffect()
        }
    }

    private func finishCameraEffect() {
        cameraEffectTask?.cancel()
        cameraEffectTask = nil
        Pudd1eShareSoundPlayer.shared.stopTransfer()
        showingCameraEffect = false
    }

}

/// Full-screen celebration shown after the camera reads a
/// blue-particle pattern. There is no card or frame: the
/// grains, spirals, shockwaves, backdrop and Liquid Glass
/// checkmark fill the display, and the pictured screen
/// itself warps as the grains stream in. Only the result
/// text and close button float above it, readable and
/// undistorted. Grains keep the one uniform diameter;
/// Reduce Motion stills the cloud and the warp.
struct CameraReadEffectView: View {
    let particles: [ParticleCode.DisplayParticle]
    let phase: ParticleTransferPhase
    let message: String
    let onClose: () -> Void

    private var titleText: String {
        if phase == .complete {
            return CL("読み取りました。", "Pattern read.",
                      "已读取图案。", "Patrón leído.")
        }
        return CL("読み取っています…", "Reading the pattern…",
                  "正在读取图案…", "Leyendo el patrón…")
    }

    var body: some View {
        ZStack {
            ParticleSphereView(
                particles: particles, code: "",
                transferPhase: phase,
                transferDirection: .outward,
                presentation: .fullScreenWarpEffect)
                .accessibilityLabel(CL(
                    "青い粒子の球",
                    "Sphere of blue particles",
                    "蓝色粒子球",
                    "Esfera de partículas azules"))
                .animation(.easeInOut(duration: 0.18), value: phase)
                .onTapGesture { onClose() }
            VStack(spacing: 14) {
                Spacer(minLength: 0)
                VStack(spacing: 14) {
                    Text(titleText)
                        .font(.title3.bold())
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    if !message.isEmpty {
                        Text(message)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false,
                                       vertical: true)
                    }
                    Button {
                        onClose()
                    } label: {
                        Label(CL("閉じる", "Close",
                                 "关闭", "Cerrar"),
                              systemImage: "xmark.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .primaryAction()
                    .controlSize(.large)
                }
                .padding(20)
                .frame(maxWidth: 560)
                .glassEffect(
                    .regular,
                    in: RoundedRectangle(
                        cornerRadius: 28, style: .continuous))
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Backups / History

struct BackupsView: View {
    var showsSettingsButton = true
    @EnvironmentObject var store: Store
    @State private var restoring: BackupInfo?
    @State private var deleting: BackupInfo?
    var body: some View {
        List {
            Section {
                Button { store.createManualBackup() } label: {
                    Label(L("今すぐバックアップを作成"), systemImage: "clock.arrow.circlepath")
                }
                .disabled(store.busy)
                Button { store.refreshBackups() } label: {
                    Label(L("一覧を更新"), systemImage: "arrow.clockwise")
                }
            } footer: {
                Text(L("設定を変更する際には、変更前の状態が自動で保存されます。バックアップには端末の識別子が含まれるため、外部に共有しないでください。書き出す場合は、ご自身の保管用として「ファイル」などに保存してください。"))
            }
            Section {
                NavigationLink(destination: ProfilesAndCodeView()) {
                    RowLabel(title: L("プロファイルと設定コード"),
                             detail: L("保存と共有"),
                             symbol: "person.crop.rectangle.stack.fill", color: .purple)
                }
            }
            Section {
                if store.backups.isEmpty {
                    ContentUnavailableView(L("バックアップはありません"),
                                           systemImage: "clock.arrow.circlepath",
                                           description: Text(L("「今すぐバックアップを作成」をタップすると、現在のMobileGestaltが保存されます。設定を変更する際にも、変更前の状態が自動で保存されます。")))
                        .listRowBackground(Color.clear)
                }
                ForEach(store.backups) { backup in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(backup.date.localizedFormatted(date: .abbreviated, time: .shortened))
                        Text(backup.kind.label)
                            .font(.footnote).foregroundStyle(.secondary)
                        Text(ByteCountFormatter.string(fromByteCount: backup.size, countStyle: .file))
                            .font(.footnote).foregroundStyle(.secondary)
                        // Capsule labels never wrap: when the row
                        // is too narrow (longer language, larger
                        // text), whole buttons move to the next
                        // line instead of breaking their text.
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: DS.rowSpacing) {
                                restoreButton(backup)
                                exportButton(backup)
                                Spacer(minLength: 0)
                                deleteButton(backup)
                            }
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(spacing: DS.rowSpacing) {
                                    restoreButton(backup)
                                    exportButton(backup)
                                }
                                deleteButton(backup)
                            }
                            VStack(alignment: .leading, spacing: 8) {
                                restoreButton(backup)
                                exportButton(backup)
                                deleteButton(backup)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("バックアップ"))
        .navigationBarTitleDisplayMode(.inline)
        .modifier(TabRootSettingsButtonIf(showsSettingsButton))
        .onAppear { store.refreshBackups() }
        .confirmationDialog(L("このバックアップから復元しますか？"),
                            isPresented: Binding(get: { restoring != nil },
                                                 set: { if !$0 { restoring = nil } }),
                            titleVisibility: .visible) {
            Button(L("復元"), role: .destructive) {
                if let restoring { store.restoreBackup(restoring) }
                restoring = nil
            }
            Button(L("キャンセル"), role: .cancel) { restoring = nil }
        } message: {
            Text(L("復元する前の状態も自動で保存されます。復元後はリスプリングしてください。反映されない場合は端末を再起動してください。"))
        }
        .confirmationDialog(L("バックアップを削除しますか？"),
                            isPresented: Binding(get: { deleting != nil },
                                                 set: { if !$0 { deleting = nil } }),
                            titleVisibility: .visible) {
            Button(L("削除"), role: .destructive) {
                if let deleting { store.deleteBackup(deleting) }
                deleting = nil
            }
            Button(L("キャンセル"), role: .cancel) { deleting = nil }
        }
    }

    @ViewBuilder
    private func restoreButton(_ backup: BackupInfo) -> some View {
        Button(L("この状態に復元")) { restoring = backup }
            .primaryAction()
            .disabled(store.busy)
            .fixedSize(horizontal: true, vertical: false)
    }

    @ViewBuilder
    private func exportButton(_ backup: BackupInfo) -> some View {
        ShareLink(item: store.backupURL(for: backup)) {
            // Icon and title spelled out: a Label inside a
            // bordered capsule in a list row collapsed to the
            // icon alone on device, losing the title text.
            HStack(spacing: 6) {
                Image(systemName: "square.and.arrow.up")
                Text(L("書き出す")).lineLimit(1)
            }
            .fixedSize(horizontal: true, vertical: false)
            .layoutPriority(1)
        }
        .secondaryAction()
        .labelStyle(.titleAndIcon)
        .fixedSize(horizontal: true, vertical: false)
    }

    @ViewBuilder
    private func deleteButton(_ backup: BackupInfo) -> some View {
        Button(role: .destructive) { deleting = backup } label: {
            Image(systemName: "trash")
        }
        .secondaryAction()
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityLabel(L("バックアップを削除"))
    }
}

struct HistoryView: View {
    @EnvironmentObject var store: Store
    @State private var confirmingClear = false
    var body: some View {
        List {
            if store.history.isEmpty {
                ContentUnavailableView(L("履歴はありません"), systemImage: "list.bullet.clipboard",
                                       description: Text(L("適用や復元の記録がここに残ります。")))
                    .listRowBackground(Color.clear)
            }
            ForEach(store.history) { entry in
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(entry.title)
                        Spacer()
                        Text(entry.date.localizedFormatted(date: .abbreviated, time: .shortened))
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    Text(entry.detail).font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("変更履歴"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(L("履歴を消す"), role: .destructive) { confirmingClear = true }
                    .disabled(store.history.isEmpty)
            }
        }
        .confirmationDialog(L("履歴を消しますか？"),
                            isPresented: $confirmingClear, titleVisibility: .visible) {
            Button(L("削除"), role: .destructive) { store.clearHistory() }
            Button(L("キャンセル"), role: .cancel) {}
        }
    }
}

// MARK: - Device

struct DeviceInfoView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        List {
            Section {
                ForEach(rows, id: \.0) { row in
                    LabeledContent(row.0) {
                        Text(row.1).foregroundStyle(.secondary)
                            .multilineTextAlignment(.trailing)
                            .textSelection(.enabled)
                    }
                }
            } footer: {
                Text(L("識別子に注意してください。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("デバイス情報"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var rows: [(String, String)] {
        var r: [(String, String)] = []
        r.append((L("モデル識別子"), Self.machineIdentifier))
        r.append((L("機種名（Gestalt）"), Store.describe(store.extra["Z/dqyWS6OZTRy10UcmUAhw"])))
        r.append(("ProductType", Store.describe(store.extra["h9jDsbgj7xIVeIQ8S3/X3Q"])))
        r.append((L("規制モデル"), Store.describe(store.extra["97JDvERpVwO+GHtthIh7hA"])))
        r.append((L("ボードID"), Store.describe(store.extra["oYicEKzVTz4/CxxE05pEgQ"])))
        r.append(("CPU", Store.describe(store.extra["5pYKlGnYYBzGvAlIU8RjEQ"])))
        r.append((L("地域コード"), Store.describe(store.extra["h63QSdBCiT/z0WU6rdQv6Q"])))
        let v = ProcessInfo.processInfo.operatingSystemVersion
        r.append(("iOS", "\(v.majorVersion).\(v.minorVersion).\(v.patchVersion)"))
        r.append((L("ビルド"), Self.sysctlString("kern.osversion") ?? L("不明")))
        r.append((L("CPUコア数"), "\(ProcessInfo.processInfo.activeProcessorCount)"))
        r.append((L("物理メモリ"), ByteCountFormatter.string(fromByteCount: Int64(ProcessInfo.processInfo.physicalMemory), countStyle: .memory)))
        r.append((L("稼働時間"), Self.duration(ProcessInfo.processInfo.systemUptime)))
        let screen = UIScreen.main
        r.append((L("画面"), CL("\(Int(screen.bounds.width))×\(Int(screen.bounds.height)) pt @\(Int(screen.scale))x · 最大\(screen.maximumFramesPerSecond)Hz",
                                "\(Int(screen.bounds.width))×\(Int(screen.bounds.height)) pt @\(Int(screen.scale))x · up to \(screen.maximumFramesPerSecond) Hz",
                                "\(Int(screen.bounds.width))×\(Int(screen.bounds.height)) pt @\(Int(screen.scale))x · 最大\(screen.maximumFramesPerSecond)Hz",
                                "\(Int(screen.bounds.width))×\(Int(screen.bounds.height)) pt @\(Int(screen.scale))x · máx. \(screen.maximumFramesPerSecond) Hz")))
        if let values = try? URL(fileURLWithPath: NSHomeDirectory()).resourceValues(
            forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey]) {
            if let total = values.volumeTotalCapacity {
                r.append((L("ストレージ容量"), ByteCountFormatter.string(fromByteCount: Int64(total), countStyle: .file)))
            }
            if let free = values.volumeAvailableCapacityForImportantUsage {
                r.append((L("空き容量"), ByteCountFormatter.string(fromByteCount: free, countStyle: .file)))
            }
        }
        r.append((L("CacheExtraキー数"), "\(store.extra.count)"))
        r.append((L("アクセス経路"), GXCustomizationAccess.accessRouteName(forValue: store.accessRoute)))
        return r
    }

    static var machineIdentifier: String {
        var sysinfo = utsname()
        uname(&sysinfo)
        return withUnsafePointer(to: &sysinfo.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) }
        }
    }

    static func sysctlString(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else { return nil }
        return String(cString: buffer)
    }

    static func duration(_ seconds: TimeInterval) -> String {
        let h = Int(seconds) / 3600, m = (Int(seconds) % 3600) / 60
        return L("\(h)時間\(m)分")
    }
}

// MARK: - Diagnostics

struct DiagnosticsView: View {
    @EnvironmentObject var store: Store
    @State private var text = ""
    var body: some View {
        List {
            AccessRouteSection()

            Section {
                Text(text.isEmpty ? L("「再診断」を押してください。") : text)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                Button(L("再診断")) { text = store.diagnosticsText() }
            } header: {
                Text(L("接続診断"))
            }

            Section {
                Button { store.openApp("com.apple.Preferences") } label: {
                    Label(L("設定アプリを開く"), systemImage: "gearshape.fill")
                }
                Button(role: .destructive) { store.clearStaged() } label: {
                    Label(L("予約中の変更をすべて取り消す"), systemImage: "arrow.uturn.backward")
                }
            } header: {
                Text(L("その他"))
            } footer: {
                Text(L("適用後はリスプリングしてください。反映されない場合は端末を再起動してください。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("診断と設定"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { text = store.diagnosticsText() }
        .onChange(of: store.accessRoute) { _ in
            text = store.diagnosticsText()
        }
    }
}


/// Anonymous in-app delivery through a form relay (Web3Forms),
/// shared by feedback and feature-test results so both reach
/// the developer's mailbox the same way. No email address
/// appears in the app or in the public source: only the relay's
/// public access key is used, and the relay forwards
/// submissions to the mailbox. The key can also be overridden
/// through feedback.json in the releases repository, so
/// enabling delivery does not need an app update.
enum FeedbackRelay {
    /// Web3Forms relay access key. The key is a public form
    /// identifier, not the destination address.
    private static let embeddedAccessKey = "1e824f72-cbc8-481d-9c65-765faa5f70a9"
    private static let configURL = URL(
        string: "https://raw.githubusercontent.com/uirusu1234sub-dev/Pudd1e-releases/main/feedback.json")!

    static func loadKey() async -> String {
        // Offline: skip the config fetch entirely instead of
        // waiting for it to time out. The embedded key is
        // enough once the device is back online.
        if NetworkStatus.shared.isOfflineNow {
            return embeddedAccessKey
        }
        var request = URLRequest(url: configURL)
        request.timeoutInterval = 10
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let key = object["access_key"] as? String
        else { return embeddedAccessKey }
        let trimmed = key.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? embeddedAccessKey : trimmed
    }

    static func send(key: String, subject: String,
                     name: String, message: String) async -> Bool {
        guard !key.isEmpty,
              !NetworkStatus.shared.isOfflineNow,
              !message.trimmingCharacters(
                in: .whitespacesAndNewlines).isEmpty
        else { return false }
        var request = URLRequest(
            url: URL(string: "https://api.web3forms.com/submit")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 20
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"]
            as? String ?? ""
        let body: [String: String] = [
            "access_key": key,
            "subject": subject,
            "name": name.isEmpty ? "anonymous" : name,
            "message": message,
            "app_version": version,
        ]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        guard let (data, response) = try? await URLSession.shared.data(for: request)
        else { return false }
        return (response as? HTTPURLResponse)?.statusCode == 200
            && (try? JSONSerialization.jsonObject(with: data)
                as? [String: Any])?["success"] as? Bool == true
    }
}

/// Logs and analysis attached to feedback and feature-test
/// results, so a report arrives with the state that produced
/// it. The analysis is built from plain values (app and iOS
/// versions, access route, connection state, counts), and the
/// connection diagnostics shown on the diagnostics screen are
/// attached as well. Diagnostics, log and history lines are
/// redacted first — email addresses, URLs, identifiers, file
/// paths, backup file names, profile names and device-identity
/// values are hidden. MobileGestalt contents themselves are
/// never included, only how many CacheExtra keys there are.
/// The exact text is shown on the review screen before
/// anything is sent.
enum FeedbackDiagnostics {
    private static let maxAttachmentCharacters = 12000
    private static let maxLogLines = 50
    private static let maxHistoryEntries = 20

    @MainActor
    static func compose(message: String, store: Store,
                        includeDiagnostics: Bool) -> String {
        guard includeDiagnostics else { return message }
        return message + "\n\n---\n" + attachment(store: store)
    }

    @MainActor
    static func attachment(store: Store) -> String {
        let hidden = hiddenValues(store: store)
        var lines: [String] = []
        lines.append(CL("ログと解析結果", "Logs and Analysis",
                        "日志与分析结果", "Registros y análisis"))
        lines.append("")
        lines.append("[" + CL("解析結果", "Analysis",
                              "分析结果", "Análisis") + "]")
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"]
            as? String ?? "—"
        lines.append(CL("アプリのバージョン：\(version)",
                        "App version: \(version)",
                        "应用版本：\(version)",
                        "Versión de la app: \(version)"))
        let os = ProcessInfo.processInfo.operatingSystemVersion
        lines.append("iOS: \(os.majorVersion).\(os.minorVersion).\(os.patchVersion)")
        lines.append(CL("端末の種類：\(UIDevice.current.model)",
                        "Device type: \(UIDevice.current.model)",
                        "设备类型：\(UIDevice.current.model)",
                        "Tipo de dispositivo: \(UIDevice.current.model)"))
        let screen = UIScreen.main
        lines.append(CL("画面：\(Int(screen.bounds.width))×\(Int(screen.bounds.height)) pt @\(Int(screen.scale))x · 最大\(screen.maximumFramesPerSecond)Hz",
                        "Screen: \(Int(screen.bounds.width))×\(Int(screen.bounds.height)) pt @\(Int(screen.scale))x · up to \(screen.maximumFramesPerSecond)Hz",
                        "屏幕：\(Int(screen.bounds.width))×\(Int(screen.bounds.height)) pt @\(Int(screen.scale))x · 最高 \(screen.maximumFramesPerSecond)Hz",
                        "Pantalla: \(Int(screen.bounds.width))×\(Int(screen.bounds.height)) pt @\(Int(screen.scale))x · hasta \(screen.maximumFramesPerSecond)Hz"))
        lines.append(CL("表示言語：\(L10n.resolved)",
                        "Display language: \(L10n.resolved)",
                        "显示语言：\(L10n.resolved)",
                        "Idioma de visualización: \(L10n.resolved)"))
        lines.append(CL("アクセス経路：", "Access route: ",
                        "访问路径：", "Ruta de acceso: ")
            + GXCustomizationAccess.accessRouteName(forValue: store.accessRoute))
        lines.append(CL("hotd0g対応：", "hotd0g supported: ",
                        "hotd0g 支持：", "hotd0g compatible: ")
            + yesNo(GXHotd0gAccess.supported()))
        lines.append(CL("hotd0g接続：", "hotd0g connection: ",
                        "hotd0g 连接：", "Conexión hotd0g: ")
            + (GXHotd0gAccess.available()
               ? "OK"
               : CL("未接続", "Not connected", "未连接", "Sin conexión")))
        lines.append(CL("バックエンド：", "Backend: ",
                        "后端：", "Backend: ")
            + GXHotd0gAccess.backendTag())
        lines.append(CL("MobileGestaltの読み込み：",
                        "MobileGestalt loaded: ",
                        "MobileGestalt 读取：",
                        "MobileGestalt cargado: ")
            + yesNo(store.loaded))
        lines.append(CL("CacheExtraキー数：\(store.extra.count)",
                        "CacheExtra keys: \(store.extra.count)",
                        "CacheExtra 键数量：\(store.extra.count)",
                        "Claves de CacheExtra: \(store.extra.count)"))
        lines.append(CL("予約中の変更：\(store.stagedCount)件",
                        "Staged changes: \(store.stagedCount)",
                        "暂存的更改：\(store.stagedCount) 项",
                        "Cambios en espera: \(store.stagedCount)"))
        lines.append(CL("バックアップ数：\(store.backups.count)",
                        "Backups: \(store.backups.count)",
                        "备份数量：\(store.backups.count)",
                        "Copias de seguridad: \(store.backups.count)"))
        lines.append(CL("プロファイル数：\(store.profiles.count)",
                        "Profiles: \(store.profiles.count)",
                        "配置文件数量：\(store.profiles.count)",
                        "Perfiles: \(store.profiles.count)"))
        lines.append(CL("変更履歴の件数：\(store.history.count)",
                        "History entries: \(store.history.count)",
                        "更改记录数量：\(store.history.count)",
                        "Entradas del historial: \(store.history.count)"))
        lines.append(CL("ログの件数：\(store.log.count)",
                        "Log lines: \(store.log.count)",
                        "日志数量：\(store.log.count)",
                        "Líneas de registro: \(store.log.count)"))
        lines.append(CL("危険な項目の有効化：",
                        "Enable Dangerous Items: ",
                        "启用危险项目：",
                        "Activar elementos peligrosos: ")
            + onOff(UserDefaults.standard.bool(
                forKey: "poth0le.allowDangerousKeys")))

        // The same connection diagnostics as the diagnostics
        // screen (route, connection error, probe text, the
        // last grant and the plain state values), redacted:
        // paths, identifiers and the like never leave as-is.
        lines.append("")
        lines.append("[" + CL("接続診断", "Connection Diagnostics",
                              "连接诊断",
                              "Diagnóstico de conexión") + "]")
        let diagnosticsText = sanitized(store.diagnosticsText(),
                                        hiding: hidden)
        var diagnosticsCharacters = 0
        for line in diagnosticsText.components(separatedBy: "\n") {
            let clippedLine = clipped(line, limit: 300)
            diagnosticsCharacters += clippedLine.count + 1
            if diagnosticsCharacters > 4000 {
                lines.append(CL("（長いため、ここで切り捨てました）",
                                "(Truncated here because it was long.)",
                                "（因内容过长，在此截断。）",
                                "(Truncado aquí por su longitud.)"))
                break
            }
            lines.append(clippedLine)
        }

        lines.append("")
        lines.append("[" + L("ログ")
            + CL("（直近\(min(store.log.count, maxLogLines))件）",
                 " (latest \(min(store.log.count, maxLogLines)))",
                 "（最近 \(min(store.log.count, maxLogLines)) 条）",
                 " (últimas \(min(store.log.count, maxLogLines)))")
            + "]")
        if store.log.isEmpty {
            lines.append(L("ログはありません"))
        } else {
            for line in store.log.suffix(maxLogLines) {
                lines.append(clipped(sanitized(line, hiding: hidden),
                                     limit: 200))
            }
        }

        lines.append("")
        lines.append("[" + L("変更履歴")
            + CL("（直近\(min(store.history.count, maxHistoryEntries))件）",
                 " (latest \(min(store.history.count, maxHistoryEntries)))",
                 "（最近 \(min(store.history.count, maxHistoryEntries)) 条）",
                 " (últimas \(min(store.history.count, maxHistoryEntries)))")
            + "]")
        if store.history.isEmpty {
            lines.append(L("履歴はありません"))
        } else {
            for entry in store.history.prefix(maxHistoryEntries) {
                let date = entry.date.localizedFormatted(date: .abbreviated,
                                                time: .shortened)
                let title = clipped(sanitized(entry.title, hiding: hidden),
                                    limit: 80)
                let detail = clipped(sanitized(entry.detail, hiding: hidden),
                                     limit: 160)
                lines.append(detail.isEmpty
                    ? "\(date) \(title)"
                    : "\(date) \(title) — \(detail)")
            }
        }

        var text = lines.joined(separator: "\n")
        if text.count > maxAttachmentCharacters {
            text = String(text.prefix(maxAttachmentCharacters)) + "\n"
                + CL("（長いため、ここで切り捨てました）",
                     "(Truncated here because it was long.)",
                     "（因内容过长，在此截断。）",
                     "(Truncado aquí por su longitud.)")
        }
        return text
    }

    /// Values that must never leave the device, wherever they
    /// appear in a log or history line: profile names the user
    /// chose and the current device-identity values.
    @MainActor
    private static func hiddenValues(store: Store) -> [String] {
        var values = store.profiles.map(\.name)
        if let name = store.lastReadSettings?.profileName {
            values.append(name)
        }
        for key in Store.identityKeys {
            if let value = store.extra[key] {
                values.append(Store.describe(value))
            }
        }
        return values.filter { $0.count >= 3 }
            .sorted { $0.count > $1.count }
    }

    private static func sanitized(_ text: String,
                                  hiding hidden: [String]) -> String {
        let placeholder = CL("[伏せ字]", "[redacted]",
                             "[已隐藏]", "[oculto]")
        var result = text
        for value in hidden {
            result = result.replacingOccurrences(of: value,
                                                 with: placeholder)
        }
        let patterns = [
            #"https?://\S+"#,
            #"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}"#,
            #"[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}"#,
            #"[A-Za-z0-9._-]+\.plist\b"#,
            // Absolute paths, relative traversal paths from the
            // diagnostics (item = "../../../../...") and the
            // inode form (fid=123456) identify containers.
            #"(?:\.{1,2}/)+[^\s\"';]+"#,
            #"fid=\d+"#,
            #"/(?:[A-Za-z][A-Za-z0-9._~-]*)(?:/[A-Za-z0-9._~-]+)*"#,
            #"group\.[A-Za-z0-9]+(?:\.[A-Za-z0-9]+)+"#,
            #"\b(?:iPhone|iPad|iPod)\d+,\d+\b"#,
            #"[0-9A-Fa-f]{16,}"#,
            #"[A-Za-z0-9+/=_-]{32,}"#,
        ]
        for pattern in patterns {
            result = result.replacingOccurrences(
                of: pattern, with: placeholder,
                options: .regularExpression)
        }
        return result
    }

    private static func clipped(_ text: String, limit: Int) -> String {
        text.count <= limit ? text : String(text.prefix(limit)) + "…"
    }

    private static func yesNo(_ value: Bool) -> String {
        value ? CL("はい", "Yes", "是", "Sí")
              : CL("いいえ", "No", "否", "No")
    }

    private static func onOff(_ value: Bool) -> String {
        value ? CL("オン", "On", "开", "Activado")
              : CL("オフ", "Off", "关", "Desactivado")
    }
}

struct FeedbackView: View {
    @Environment(\.openURL) private var openURL
    @EnvironmentObject var store: Store
    @ObservedObject private var network = NetworkStatus.shared
    /// The feature-test records, so recorded results can ride
    /// along automatically whenever feedback is sent.
    @AppStorage("poth0le.featureTests") private var rawFeatureTests = "{}"
    /// Beta-only automatic-test records, attached the same
    /// way in beta builds. Never present in a release.
    @AppStorage(BetaAutoTest.storageKey)
    private var rawBetaAutoTest = "{}"
    @State private var name = ""
    @State private var message = ""
    @State private var includeDiagnostics = true
    @State private var sending = false
    @State private var resultText = ""
    @State private var relayKey = ""
    @State private var checkingRelay = true
    /// Snapshot taken when the review screen opens, so the
    /// text that was reviewed is exactly what is sent. It is
    /// handed to the sheet as an item: presenting with a plain
    /// flag let the sheet render with the empty initial values
    /// instead of the snapshot, so nothing could be sent.
    @State private var reviewItem: FeedbackReview?

    private var relayReady: Bool { !relayKey.isEmpty }
    private var trimmedMessage: String {
        message.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        Form {
            Section {
                TextField(L("お名前（任意・匿名可）"), text: $name)
                TextEditor(text: $message)
                    .frame(minHeight: 140)
                    .accessibilityLabel(L("フィードバックの内容"))
                Toggle(CL("ログと解析結果も送る",
                          "Include Logs and Analysis",
                          "同时发送日志与分析结果",
                          "Incluir registros y análisis"),
                       isOn: $includeDiagnostics)
            } header: {
                Text(L("フィードバック"))
            } footer: {
                Text(CL("匿名で送信できます。送信する前に、内容を確認する画面が出ます。ログと解析結果（接続診断を含みます）は、端末の識別子やパス、プロファイル名などを伏せ字にしてから添えます。MobileGestaltの内容そのものは送信されません。機能テストの結果を付けている場合は、その結果とメモも一緒に送信されます。",
                        "You can send anonymously. A review screen shows the exact contents before sending. Logs and analysis (including connection diagnostics) are attached only after device identifiers, paths, profile names and the like are redacted. MobileGestalt contents themselves are not sent. If you have recorded feature-test results, those results and memos are sent along as well.",
                        "可以匿名发送。发送前会显示确认内容的画面。日志与分析结果（包括连接诊断）会在隐藏设备标识符、路径、配置文件名称等之后附加。不会发送 MobileGestalt 内容本身。如果已记录功能测试结果，这些结果与备注也会一并发送。",
                        "Puedes enviar de forma anónima. Antes de enviar se muestra una pantalla para revisar el contenido exacto. Los registros y el análisis (incluido el diagnóstico de conexión) se adjuntan tras ocultar identificadores del dispositivo, rutas, nombres de perfiles y similares. No se envía el contenido de MobileGestalt. Si has anotado resultados de la prueba de funciones, esos resultados y notas se envían también."))
            }
            Section {
                if network.isOffline {
                    OfflineNotice()
                    Button {
                        UIPasteboard.general.string = composedMessage()
                        resultText = L("コピーしました。")
                    } label: {
                        Label(L("内容をコピー"), systemImage: "doc.on.doc.fill")
                    }
                    .disabled(trimmedMessage.isEmpty)
                } else if checkingRelay {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(L("送信先を確認しています…"))
                            .foregroundStyle(.secondary)
                    }
                } else if relayReady {
                    Button {
                        openReview()
                    } label: {
                        Text(L("送信する"))
                    }
                    .primaryAction()
                    .disabled(sending || trimmedMessage.isEmpty)
                } else {
                    Text(L("送信先の設定がまだ完了していないため、この画面からはまだ送信できません。書いた内容はコピーするか、GitHubから送ることができます。"))
                        .font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Button {
                        UIPasteboard.general.string = composedMessage()
                        resultText = L("コピーしました。")
                    } label: {
                        Label(L("内容をコピー"), systemImage: "doc.on.doc.fill")
                    }
                    .disabled(trimmedMessage.isEmpty)
                    Button {
                        if let url = githubIssueURL { openURL(url) }
                    } label: {
                        Label(L("GitHubから送る"), systemImage: "arrow.up.forward.square.fill")
                    }
                    .disabled(trimmedMessage.isEmpty || network.isOffline)
                }
                if !resultText.isEmpty {
                    Text(resultText).font(.footnote).foregroundStyle(.secondary)
                }
            }
            Section {
                NavigationLink(destination: FeatureTestsView()) {
                    RowLabel(
                        title: CL("機能テスト", "Feature Tests",
                                  "功能测试", "Prueba de funciones"),
                        detail: CL("全ての機能を開いて結果を付け、送信できます",
                                   "Open every feature, record results and send them",
                                   "打开全部功能，记录并发送结果",
                                   "Abre cada función, anota resultados y envíalos"),
                        symbol: "checklist", color: .green)
                }
                if BetaBuild.isBeta {
                    NavigationLink(destination: BetaAutoTestView()) {
                        RowLabel(
                            title: CL("自動テスト", "Automatic Tests",
                                      "自动测试", "Pruebas automáticas"),
                            detail: CL("ベータ版のみ。アプリ自身が全項目を自動で確認します",
                                       "Beta only. The app checks every item automatically",
                                       "仅限测试版。应用自动确认全部项目",
                                       "Solo beta. La app comprueba cada elemento automáticamente"),
                            symbol: "checkmark.shield.fill", color: .green)
                    }
                }
            } header: {
                Text(CL("機能テスト", "Feature Tests",
                        "功能测试", "Prueba de funciones"))
            } footer: {
                Text(CL("付けた結果とメモは、フィードバックを送信すると自動で一緒に送信されます。機能テストの画面から内容を確認して、結果だけを匿名で送信することもできます。ログと解析結果も同じように添えられます。",
                        "Recorded results and memos are sent along automatically whenever you send feedback. You can also review and send just the results anonymously from the Feature Tests screen. Logs and analysis can be attached the same way.",
                        "记录的结果与备注会在发送反馈时自动一并发送。也可以在功能测试画面确认内容后，仅匿名发送结果。日志与分析结果也可以同样附加。",
                        "Los resultados y notas anotados se envían automáticamente junto con cualquier comentario que envíes. También puedes revisar y enviar solo los resultados de forma anónima desde la pantalla de prueba de funciones. Los registros y el análisis se pueden adjuntar igual."))
            }
        }
        .navigationTitle(L("フィードバック"))
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadRelayKey() }
        .sheet(item: $reviewItem) { item in
            FeedbackReviewSheet(item: item, sending: $sending,
                                resultText: $resultText) {
                Task { await send(item) }
            }
        }
    }

    /// Recorded feature-test results ride along with every
    /// feedback message automatically; with none recorded,
    /// feedback is sent on its own as before.
    private var includesFeatureTests: Bool {
        FeatureTestSummary.hasResults(rawRecords: rawFeatureTests)
    }
    private var includesBetaAutoTest: Bool {
        BetaAutoTest.hasResults(rawRecords: rawBetaAutoTest)
    }

    @MainActor
    private func composedMessage() -> String {
        var message = trimmedMessage
        if includesFeatureTests {
            message += "\n\n---\n"
                + FeatureTestSummary.text(rawRecords: rawFeatureTests)
        }
        if includesBetaAutoTest {
            message += "\n\n---\n"
                + BetaAutoTest.text(rawRecords: rawBetaAutoTest)
        }
        return FeedbackDiagnostics.compose(
            message: message, store: store,
            includeDiagnostics: includeDiagnostics)
    }

    @MainActor
    private func openReview() {
        resultText = ""
        reviewItem = FeedbackReview(
            title: L("フィードバック"),
            name: name, message: composedMessage(),
            includesDiagnostics: includeDiagnostics,
            includesFeatureTests: includesFeatureTests,
            includesBetaAutoTest: includesBetaAutoTest)
    }

    @MainActor
    private var githubIssueURL: URL? {
        var components = URLComponents(
            string: "https://github.com/uirusu1234sub-dev/Pudd1e/issues/new")
        components?.queryItems = [
            URLQueryItem(name: "title", value: "Pudd1e feedback"),
            URLQueryItem(name: "body", value: composedMessage()),
        ]
        return components?.url
    }

    private func loadRelayKey() async {
        relayKey = await FeedbackRelay.loadKey()
        checkingRelay = false
    }

    private func send(_ item: FeedbackReview) async {
        guard relayReady, !sending, !item.message.isEmpty else { return }
        if network.isOffline {
            resultText = NetworkStatus.offlineMessage
            return
        }
        sending = true
        defer { sending = false }
        let ok = await FeedbackRelay.send(
            key: relayKey, subject: "Pudd1e feedback",
            name: item.name, message: item.message)
        resultText = ok ? L("送信しました。ありがとうございます。")
                        : L("送信できませんでした。通信環境をご確認の上、もう一度お試しください。")
        if ok {
            message = ""
            reviewItem = nil
        }
    }
}


/// Language feedback, kept as its own item apart from the
/// ordinary feedback form: translation and wording fixes,
/// sent anonymously through the same relay, with the exact
/// text reviewed before sending. Logs, analysis and
/// feature-test results are not attached to this one.
struct LanguageFeedbackView: View {
    @Environment(\.openURL) private var openURL
    @ObservedObject private var network = NetworkStatus.shared
    @State private var name = ""
    @State private var language = L10n.resolved
    @State private var location = ""
    @State private var currentWording = ""
    @State private var suggestedWording = ""
    @State private var details = ""
    @State private var sending = false
    @State private var resultText = ""
    @State private var relayKey = ""
    @State private var checkingRelay = true
    @State private var reviewItem: FeedbackReview?

    private var relayReady: Bool { !relayKey.isEmpty }
    private var title: String {
        CL("言語のフィードバック", "Language Feedback",
           "语言反馈", "Comentarios sobre el idioma")
    }
    private var hasContent: Bool {
        [currentWording, suggestedWording, details].contains {
            !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    var body: some View {
        Form {
            Section {
                TextField(L("お名前（任意・匿名可）"), text: $name)
                Picker(CL("言語", "Language", "语言", "Idioma"),
                       selection: $language) {
                    Text("日本語").tag("ja")
                    Text("English").tag("en")
                    Text("简体中文").tag("zh")
                    Text("Español").tag("es")
                    Text(CL("その他", "Other", "其他", "Otro"))
                        .tag("other")
                }
                TextField(CL("場所・画面（任意）",
                             "Place or Screen (Optional)",
                             "位置或画面（可选）",
                             "Lugar o pantalla (opcional)"),
                          text: $location)
            } header: {
                Text(title)
            } footer: {
                Text(CL("翻訳のおかしいところや、言葉の直しを送れます。普通のフィードバックとは別の項目で、ログと解析結果や機能テストの結果は添えられません。匿名で送信でき、送信する前に内容を確認する画面が出ます。",
                        "Send translation mistakes and wording fixes here. This is a separate item from ordinary feedback, and logs, analysis and feature-test results are not attached. You can send anonymously, and a review screen shows the exact contents before sending.",
                        "可以在此发送翻译错误或措辞修正。这与普通反馈是分开的项目，不会附加日志、分析结果或功能测试结果。可以匿名发送，发送前会显示确认内容的画面。",
                        "Envía aquí errores de traducción y correcciones de redacción. Es un apartado distinto de los comentarios generales, y no se adjuntan registros, análisis ni resultados de la prueba de funciones. Puedes enviar de forma anónima, y antes de enviar se muestra una pantalla para revisar el contenido exacto."))
            }
            Section {
                TextEditor(text: $currentWording)
                    .frame(minHeight: 90)
                    .accessibilityLabel(CL("今の言葉", "Current Wording",
                                           "现在的措辞", "Redacción actual"))
            } header: {
                Text(CL("今の言葉", "Current Wording",
                        "现在的措辞", "Redacción actual"))
            }
            Section {
                TextEditor(text: $suggestedWording)
                    .frame(minHeight: 90)
                    .accessibilityLabel(CL("直してほしい言葉",
                                           "Suggested Wording",
                                           "希望改成的措辞",
                                           "Redacción sugerida"))
            } header: {
                Text(CL("直してほしい言葉", "Suggested Wording",
                        "希望改成的措辞", "Redacción sugerida"))
            }
            Section {
                TextEditor(text: $details)
                    .frame(minHeight: 110)
                    .accessibilityLabel(CL("詳しい内容（任意）",
                                           "Details (Optional)",
                                           "详细内容（可选）",
                                           "Detalles (opcional)"))
            } header: {
                Text(CL("詳しい内容（任意）", "Details (Optional)",
                        "详细内容（可选）", "Detalles (opcional)"))
            }
            Section {
                if network.isOffline {
                    OfflineNotice()
                    Button {
                        UIPasteboard.general.string = composedMessage()
                        resultText = L("コピーしました。")
                    } label: {
                        Label(L("内容をコピー"), systemImage: "doc.on.doc.fill")
                    }
                    .disabled(!hasContent)
                } else if checkingRelay {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(L("送信先を確認しています…"))
                            .foregroundStyle(.secondary)
                    }
                } else if relayReady {
                    Button {
                        openReview()
                    } label: {
                        Text(L("送信する"))
                    }
                    .primaryAction()
                    .disabled(sending || !hasContent)
                } else {
                    Text(L("送信先の設定がまだ完了していないため、この画面からはまだ送信できません。書いた内容はコピーするか、GitHubから送ることができます。"))
                        .font(.footnote).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Button {
                        UIPasteboard.general.string = composedMessage()
                        resultText = L("コピーしました。")
                    } label: {
                        Label(L("内容をコピー"), systemImage: "doc.on.doc.fill")
                    }
                    .disabled(!hasContent)
                    Button {
                        if let url = githubIssueURL { openURL(url) }
                    } label: {
                        Label(L("GitHubから送る"), systemImage: "arrow.up.forward.square.fill")
                    }
                    .disabled(!hasContent)
                }
                if !resultText.isEmpty {
                    Text(resultText).font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadRelayKey() }
        .sheet(item: $reviewItem) { item in
            FeedbackReviewSheet(item: item, sending: $sending,
                                resultText: $resultText) {
                Task { await send(item) }
            }
        }
    }

    private var languageName: String {
        switch language {
        case "ja": return "日本語"
        case "en": return "English"
        case "zh": return "简体中文"
        case "es": return "Español"
        default: return CL("その他", "Other", "其他", "Otro")
        }
    }

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func composedMessage() -> String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"]
            as? String ?? ""
        var lines = [
            title,
            "",
            CL("言語：\(languageName)", "Language: \(languageName)",
               "语言：\(languageName)", "Idioma: \(languageName)"),
            CL("アプリの表示言語：\(L10n.resolved)",
               "App display language: \(L10n.resolved)",
               "应用显示语言：\(L10n.resolved)",
               "Idioma de visualización de la app: \(L10n.resolved)"),
            CL("バージョン：\(version)", "Version: \(version)",
               "版本：\(version)", "Versión: \(version)"),
        ]
        let fields: [(String, String)] = [
            (CL("場所・画面", "Place or Screen", "位置或画面",
                "Lugar o pantalla"), location),
            (CL("今の言葉", "Current Wording", "现在的措辞",
                "Redacción actual"), currentWording),
            (CL("直してほしい言葉", "Suggested Wording",
                "希望改成的措辞", "Redacción sugerida"),
             suggestedWording),
            (CL("詳しい内容", "Details", "详细内容", "Detalles"),
             details),
        ]
        for (label, value) in fields where !trimmed(value).isEmpty {
            lines.append("")
            lines.append(label + CL("：", ": ", "：", ": "))
            lines.append(trimmed(value))
        }
        return lines.joined(separator: "\n")
    }

    private func openReview() {
        resultText = ""
        reviewItem = FeedbackReview(
            title: title,
            name: name, message: composedMessage(),
            includesDiagnostics: false,
            includesFeatureTests: false)
    }

    private var githubIssueURL: URL? {
        var components = URLComponents(
            string: "https://github.com/uirusu1234sub-dev/Pudd1e/issues/new")
        components?.queryItems = [
            URLQueryItem(name: "title", value: "Pudd1e language feedback"),
            URLQueryItem(name: "body", value: composedMessage()),
        ]
        return components?.url
    }

    private func loadRelayKey() async {
        relayKey = await FeedbackRelay.loadKey()
        checkingRelay = false
    }

    private func send(_ item: FeedbackReview) async {
        guard relayReady, !sending, !item.message.isEmpty else { return }
        if network.isOffline {
            resultText = NetworkStatus.offlineMessage
            return
        }
        sending = true
        defer { sending = false }
        let ok = await FeedbackRelay.send(
            key: relayKey, subject: "Pudd1e language feedback",
            name: item.name, message: item.message)
        resultText = ok ? L("送信しました。ありがとうございます。")
                        : L("送信できませんでした。通信環境をご確認の上、もう一度お試しください。")
        if ok {
            location = ""
            currentWording = ""
            suggestedWording = ""
            details = ""
            reviewItem = nil
        }
    }
}

/// One feedback message ready to review and send.
struct FeedbackReview: Identifiable {
    let id = UUID()
    let title: String
    let name: String
    let message: String
    let includesDiagnostics: Bool
    let includesFeatureTests: Bool
    var includesBetaAutoTest = false
}

/// Review-before-send sheet: the exact name and text that
/// will be sent, including any recorded feature-test results
/// and the logs and analysis when the toggle is on. Sending state and the result come through
/// bindings so the sheet always shows the current values.
struct FeedbackReviewSheet: View {
    @ObservedObject private var network = NetworkStatus.shared
    let item: FeedbackReview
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
                if !item.name.trimmingCharacters(
                    in: .whitespacesAndNewlines).isEmpty {
                    Section {
                        LabeledContent(
                            CL("お名前", "Name", "姓名", "Nombre"),
                            value: item.name)
                    }
                }
                if item.includesFeatureTests {
                    Section {
                        LabeledContent(
                            CL("機能テストの結果", "Feature Test Results",
                               "功能测试结果",
                               "Resultados de la prueba de funciones"),
                            value: CL("一緒に送信されます", "Sent along",
                                      "一并发送", "Se envían también"))
                    }
                }
                if item.includesBetaAutoTest {
                    Section {
                        LabeledContent(
                            CL("自動テストの結果",
                               "Automatic Test Results",
                               "自动测试结果",
                               "Resultados de la prueba automática"),
                            value: CL("一緒に送信されます", "Sent along",
                                      "一并发送", "Se envían también"))
                    }
                }
                Section {
                    Text(item.message)
                        .font(.footnote)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                } header: {
                    Text(CL("送信する内容", "Contents to Send",
                            "要发送的内容", "Contenido a enviar"))
                } footer: {
                    Text(item.includesDiagnostics
                        ? CL("匿名で送信されます。ログと解析結果（接続診断を含みます）は、端末の識別子やパス、プロファイル名などを伏せ字にしてあります。MobileGestaltの内容そのものは含まれていません。",
                             "Sent anonymously. In the logs and analysis (including connection diagnostics), device identifiers, paths, profile names and the like are redacted. MobileGestalt contents themselves are not included.",
                             "将匿名发送。日志与分析结果（包括连接诊断）中已隐藏设备标识符、路径、配置文件名称等。不包含 MobileGestalt 内容本身。",
                             "Se envía de forma anónima. En los registros y el análisis (incluido el diagnóstico de conexión) están ocultos los identificadores del dispositivo, las rutas, los nombres de perfiles y similares. No se incluye el contenido de MobileGestalt.")
                        : CL("匿名で送信されます。端末の識別子やMobileGestaltの内容は送信されません。",
                             "Sent anonymously. Device identifiers and MobileGestalt contents are not sent.",
                             "将匿名发送。不会发送设备标识符或 MobileGestalt 内容。",
                             "Se envía de forma anónima. No se envían identificadores del dispositivo ni contenido de MobileGestalt."))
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
            .navigationTitle(item.title)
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
                    .disabled(sending || item.message.isEmpty
                              || network.isOffline)
                }
            }
            .interactiveDismissDisabled(sending)
        }
        .presentationDetents([.large])
    }
}

/// The settings code as a cloud of fine blue grains gathered
/// into a slowly turning sphere, in the spirit of Apple's
/// Quick Start pattern. Every grain is drawn at exactly the
/// same diameter; only its position, opacity and shade vary,
/// so the whole cloud reads as three-dimensional while each
/// grain stays a flat dot. There is no glow and no hard rim:
/// most grains sit in a dense shell, enough fill the interior
/// that the centre is not hollow, and a sparse halo makes the
/// edge dissolve, as in the original pattern.
///
/// The unified string is also written into the background
/// itself in the manner described by Apple's
/// invisible-optical-label patent (US 9,022,291): a fine
/// 128 by 214 grid of background pixels carries two bits
/// per pixel in two opposing chrominance axes of matched
/// luminance, at a strength a person can barely pick out.
/// The sign of each axis is steady, with only a gentle
/// frame-to-frame breathing of its strength, so a camera
/// still recovers the chunk however its exposure falls
/// across frames. Every bit is repeated as many times
/// as the code leaves room for, with parity bytes for
/// error correction, in places spread over the
/// background, clearest where the sphere and panels
/// do not cover it, so the grains turning in front
/// cannot take the code with them.
///
/// Pudd1eShare drives the same cloud through a transfer
/// effect. While the sending screen waits, the sphere
/// keeps its characteristic three-dimensional turn
/// unchanged; once settings start moving, that round
/// sphere spirals into the centre with fine trails, as
/// if sucked in. On the
/// receiving iPhone the grains stream in from the centre
/// and settle back into the round sphere. On completion
/// the cloud bursts back into the sphere around a
/// checkmark. Grains keep the one uniform diameter
/// throughout; only position, opacity and shade change.
/// Reduce Motion replaces the motion with a still,
/// contracted sphere and the checkmark. The camera-read
/// celebration keeps its own full-display warp.
enum ParticleTransferPhase: Equatable {
    case idle
    /// The other iPhone is nearby; the value is how strongly
    /// the cloud is pulled inward, from 0 to 1.
    case gathering(Double)
    /// Settings are moving; the value is progress, 0 to 1.
    case transferring(Double)
    case complete

    var kind: Int {
        switch self {
        case .idle: return 0
        case .gathering: return 1
        case .transferring: return 2
        case .complete: return 3
        }
    }

    var intensity: Double {
        switch self {
        case .idle: return 0
        case .gathering(let value): return min(1, max(0, value))
        case .transferring, .complete: return 1
        }
    }

    var progress: Double {
        switch self {
        case .transferring(let value):
            return min(1, max(0, value))
        case .complete: return 1
        case .idle, .gathering: return 0
        }
    }
}

/// The one easing curve used by every effect. It is a
/// smootherstep ease-in-out, in the same spirit as the
/// system animations: very slow at the start and end,
/// faster through the middle, and with zero velocity at
/// both ends so phases join without a visible seam.
enum ParticleEffectMotion {
    static let transitionDuration = 0.65

    static func clamped(_ value: Double) -> Double {
        min(1, max(0, value))
    }

    static func easeInOut(_ value: Double) -> Double {
        let x = clamped(value)
        return x * x * x * (x * (x * 6 - 15) + 10)
    }

    static func transition(elapsed: Double) -> Double {
        easeInOut(elapsed / transitionDuration)
    }

    static func mix(_ from: Double, _ to: Double,
                    _ weight: Double) -> Double {
        from + (to - from) * clamped(weight)
    }
}

enum ParticleTransferDirection {
    /// Grains are sucked into the centre.
    case inward
    /// Grains stream in from the centre and settle into
    /// the sphere.
    case outward
}

/// How the cloud is presented. The Pudd1eShare entry on
/// the profiles screen keeps the small framed sphere.
/// The sending and receiving screens show the same round
/// sphere turning in three dimensions over the whole
/// display, sucked in on one side and streaming in on
/// the other. Only the camera-read celebration warps
/// the whole pictured display.
enum ParticleSpherePresentation {
    case framed
    case roundEffect
    case fullScreenWarpEffect

    var fillsDisplay: Bool { self != .framed }
    var isRoundEffect: Bool { self == .roundEffect }
}

struct ParticleSphereView: View, Animatable {
    let particles: [ParticleCode.DisplayParticle]
    let chunks: [[UInt8]]
    /// The fine background-colour layer for each chunk and
    /// phase, rendered once as a small bitmap and scaled up
    /// without smoothing. Drawing thousands of separate
    /// blocks every frame would make scrolling stutter.
    let invisibleImages: [CGImage]
    let transferPhase: ParticleTransferPhase
    let transferDirection: ParticleTransferDirection
    let presentation: ParticleSpherePresentation
    /// Whether a code rides in the background pixels.
    /// Screens with nothing to share draw no layer.
    let hasBackgroundCode: Bool
    /// Displayed intensity and progress. Parents animate
    /// changes to the phase with an ease-in-out curve, and
    /// SwiftUI interpolates these two values, so chunky
    /// Bluetooth progress and signal-strength changes move
    /// smoothly instead of jumping.
    var displayedIntensity: Double
    var displayedProgress: Double

    var animatableData: AnimatablePair<Double, Double> {
        get {
            AnimatablePair(displayedIntensity, displayedProgress)
        }
        set {
            displayedIntensity = newValue.first
            displayedProgress = newValue.second
        }
    }

    init(particles: [ParticleCode.DisplayParticle], code: String,
         transferPhase: ParticleTransferPhase = .idle,
         transferDirection: ParticleTransferDirection = .inward,
         presentation: ParticleSpherePresentation = .framed) {
        self.particles = particles
        self.transferPhase = transferPhase
        self.transferDirection = transferDirection
        self.presentation = presentation
        self.hasBackgroundCode = !code.isEmpty
        self.displayedIntensity = transferPhase.intensity
        self.displayedProgress = transferPhase.progress
        let chunks = TemporalPixelCode.chunks(for: code)
        self.chunks = chunks
        self.invisibleImages = chunks.flatMap { chunk in
            [0, 1].compactMap {
                TemporalPixelCode.overlayImage(for: chunk, phase: $0)
            }
        }
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @State private var isVisible = false
    @State private var transferPhaseStartedAt = Date()
    @State private var previousTransferPhase:
        ParticleTransferPhase = .idle
    @State private var previousPhaseElapsedAtTransition = 0.0
    @State private var phaseTransitionStartedAt = Date()

    struct Grain {
        var x: Double
        var y: Double
        var z: Double
        var alpha: Double
        var shade: Double
        var phase: Double
        var speed: Double
    }

    private struct Projected {
        var x: Double
        var y: Double
        var alpha: Double
        var shade: Double
        var trailX: Double
        var trailY: Double
        var hasTrail: Bool
    }

    /// Fine decorative grains, fixed once so the cloud keeps
    /// its shape while it turns. Most sit near the surface,
    /// which makes the limb dense and the centre filled, with
    /// a sparse halo past the edge like the original pattern.
    /// No grain carries a size: every grain is drawn at the
    /// one uniform diameter.
    static let decorativeGrains: [Grain] = {
        var seed: UInt64 = 0x51AB3C9D27E4F608
        func rand() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double((seed >> 33) % 100000) / 100000
        }
        var grains: [Grain] = []
        grains.reserveCapacity(13000)
        for _ in 0..<13000 {
            let u = 2 * rand() - 1
            let theta = 2 * Double.pi * rand()
            let ring = sqrt(max(0, 1 - u * u))
            let roll = rand()
            let distance: Double
            let alpha: Double
            if roll < 0.12 {
                // Sparse halo just past the surface.
                distance = 1.01 + 0.13 * rand()
                alpha = 0.10 + 0.30 * rand()
            } else if roll < 0.50 {
                // Interior grains, so the middle is filled.
                distance = pow(rand(), 0.38)
                alpha = 0.22 + 0.42 * rand()
            } else {
                // The shell that gives the sphere its edge.
                distance = 0.78 + 0.22 * pow(rand(), 0.45)
                alpha = 0.28 + 0.50 * rand()
            }
            grains.append(Grain(
                x: distance * ring * cos(theta),
                y: distance * u,
                z: distance * ring * sin(theta),
                alpha: alpha,
                shade: rand(),
                phase: rand(),
                speed: 0.92 + 0.16 * rand()))
        }
        return grains
    }()

    /// The sphere is round on every presentation: one
    /// radius from the shorter side, used for both axes,
    /// never stretched to the display's height. Effect
    /// screens sit it a little above centre, clear of the
    /// status panel along the bottom.
    static func sphereRadius(
        for size: CGSize,
        presentation: ParticleSpherePresentation) -> Double {
        let side = Double(min(size.width, size.height))
        switch presentation {
        case .framed:
            return side * 0.425
        case .roundEffect:
            return side * 0.465
        case .fullScreenWarpEffect:
            return side * 0.54
        }
    }

    static func sceneCenter(
        for size: CGSize,
        presentation: ParticleSpherePresentation) -> CGPoint {
        CGPoint(
            x: size.width / 2,
            y: size.height * (presentation.isRoundEffect
                ? 0.42 : 0.5))
    }

    /// The characteristic turn of the sphere, kept
    /// exactly as it has always been: one slow turn in
    /// about forty seconds around the vertical axis, with
    /// a gentle nod. The background code was added behind
    /// this motion; the motion itself does not change
    /// for it, on any screen.
    static func rotationAngleY(time: Double) -> Double {
        -0.42 + time * 0.16
    }

    static func rotationAngleX(time: Double,
                               reduceMotion: Bool) -> Double {
        0.20 + (reduceMotion ? 0 : sin(time * 0.11) * 0.05)
    }

    /// Where the fine background pixels sit: a rectangle
    /// fixed to the sphere, wider than the sphere and
    /// reaching above and below it, so most of the code
    /// lies in background the turning grains do not
    /// cover. The camera reader maps the same rectangle
    /// from the sphere it finds in the capture.
    static func backgroundCodeRect(
        for size: CGSize,
        presentation: ParticleSpherePresentation) -> CGRect {
        let center = sceneCenter(
            for: size, presentation: presentation)
        let radius = sphereRadius(
            for: size, presentation: presentation)
        let width = TemporalPixelCode.codeWidthInRadii * radius
        let height = TemporalPixelCode.codeHeightInRadii * radius
        return CGRect(
            x: Double(center.x) - width / 2,
            y: Double(center.y)
                + TemporalPixelCode.codeCenterYOffsetInRadii
                    * radius - height / 2,
            width: width, height: height)
    }

    /// The whole round sphere's size through a transfer:
    /// it shrinks as it is sucked in on the sending side
    /// and grows back as it streams in on the receiving
    /// side, eased slow-fast-slow like every other part
    /// of the effect. Individual grains spiral inside it.
    static func transferRadialScale(
        phase: ParticleTransferPhase,
        direction: ParticleTransferDirection,
        intensity: Double, progress: Double) -> Double {
        switch phase {
        case .idle:
            return 1
        case .gathering:
            let eased = ParticleEffectMotion.easeInOut(intensity)
            return direction == .inward
                ? 1 - 0.06 * eased
                : 0.78 + 0.14 * eased
        case .transferring:
            let eased = ParticleEffectMotion.easeInOut(progress)
            return direction == .inward
                ? ParticleEffectMotion.mix(1, 0.16, eased)
                : ParticleEffectMotion.mix(0.18, 1, eased)
        case .complete:
            return 1
        }
    }

    var body: some View {
        Group {
            if presentation.fillsDisplay {
                fullScreenScene
            } else {
                scene
                    .aspectRatio(1, contentMode: .fit)
                    .background(
                        Color(uiColor:
                                .secondarySystemGroupedBackground),
                        in: RoundedRectangle(
                            cornerRadius: DS.imageRadius,
                            style: .continuous))
                    .clipShape(RoundedRectangle(
                        cornerRadius: DS.imageRadius,
                        style: .continuous))
            }
        }
        .onAppear { isVisible = true }
        .onDisappear { isVisible = false }
        .task(id: phaseTransitionStartedAt) {
            // Once the blend has finished, drop the outgoing
            // phase so timelines can pause or slow down
            // instead of running at effect pace while idle.
            try? await Task.sleep(for: .milliseconds(700))
            guard !Task.isCancelled else { return }
            previousTransferPhase = .idle
        }
        .onChange(of: transferPhase) { oldPhase, newPhase in
            if oldPhase.kind != newPhase.kind {
                // Keep the outgoing phase alive briefly and
                // blend it into the incoming one. This is
                // what makes gathering to transferring,
                // transferring to complete, and the warp
                // reversing direction on the receiving side
                // join seamlessly instead of snapping.
                previousTransferPhase = oldPhase
                previousPhaseElapsedAtTransition = max(
                    0, Date().timeIntervalSince(
                        transferPhaseStartedAt))
                phaseTransitionStartedAt = Date()
                transferPhaseStartedAt = Date()
            }
        }
    }

    private var scene: some View {
        ZStack {
            // The information lives in the fine pixels of
            // the background, underneath the grains, in
            // the framed entry and on the sending screen
            // alike. Only this layer needs 60 fps for its
            // gentle breathing; the cloud itself turns at
            // 30 fps, so the expensive grain drawing is
            // not doubled. The sphere in front of it keeps
            // turning exactly as before.
            if hasBackgroundCode {
                TimelineView(.animation(minimumInterval: 1.0 / 60.0,
                                        paused: !isVisible || reduceMotion)) { timeline in
                    Canvas { context, size in
                        drawInvisibleCode(in: &context, size: size,
                                          date: timeline.date)
                    }
                }
            }
            TimelineView(.animation(
                minimumInterval: presentation.fillsDisplay
                    && (transferPhase != .idle
                        || previousTransferPhase != .idle)
                    ? 1.0 / 60.0 : 1.0 / 30.0,
                paused: ParticleCode.sphereAnimationPaused(
                    reduceMotion: reduceMotion,
                    isVisible: isVisible))) { timeline in
                Canvas { context, size in
                    draw(in: &context, size: size, date: timeline.date)
                }
            }
            if transferPhase != .idle
                || previousTransferPhase != .idle {
                transferOverlay
            }
        }
    }

    /// The effect scene at display size. Pudd1eShare keeps
    /// its round sphere on a quiet backdrop; only the
    /// camera-read celebration remaps the backdrop, grains,
    /// spirals, trails, core and checkmark together with a
    /// Metal distortion shader, so that pictured screen
    /// itself twists and opens back outward. Controls and
    /// status text sit above this view in each effect
    /// screen and stay readable.
    private var fullScreenScene: some View {
        GeometryReader { geometry in
            TimelineView(.animation(
                minimumInterval: transferPhase == .idle
                    && previousTransferPhase == .idle
                    ? 1.0 / 30.0 : 1.0 / 60.0,
                paused: reduceMotion || !isVisible)) { timeline in
                scene
                    .frame(width: geometry.size.width,
                           height: geometry.size.height)
                    .background(fullScreenBackdrop)
                    .distortionEffect(
                        ShaderLibrary.default.pudd1eScreenWarp(
                            .float2(geometry.size),
                            .float(Float(screenWarpStrength(
                                date: timeline.date))),
                            .float(Float(
                                timeline.date
                                    .timeIntervalSinceReferenceDate
                                    .truncatingRemainder(
                                        dividingBy: 1000)))),
                        maxSampleOffset: geometry.size,
                        isEnabled: presentation
                            == .fullScreenWarpEffect
                            && !reduceMotion
                            && (transferPhase != .idle
                                || previousTransferPhase != .idle))
            }
        }
        .ignoresSafeArea()
    }

    private var fullScreenBackdrop: some View {
        // The round Pudd1eShare sphere sits on a neutral
        // backdrop, near-black or near-white, so the blue
        // grains and the fine background pixels behind
        // them read cleanly to a camera. The camera-read
        // celebration keeps its deep blue field.
        LinearGradient(
            colors: presentation.isRoundEffect
                ? (colorScheme == .dark
                    ? [Color(red: 0.02, green: 0.02, blue: 0.03),
                       Color.black,
                       Color(red: 0.03, green: 0.03, blue: 0.04)]
                    // One even light level, not a gradient
                    // and not clipped white: the fine
                    // background pixels sit on a single
                    // known backdrop, so the other camera
                    // measures their colour differences
                    // against the same level everywhere.
                    : [Color(red: 0.94, green: 0.95, blue: 0.96),
                       Color(red: 0.94, green: 0.95, blue: 0.96),
                       Color(red: 0.94, green: 0.95, blue: 0.96)])
                : (colorScheme == .dark
                    ? [Color(red: 0.005, green: 0.015, blue: 0.055),
                       Color(red: 0.01, green: 0.05, blue: 0.16),
                       Color.black]
                    : [Color(red: 0.90, green: 0.96, blue: 1),
                       Color(red: 0.74, green: 0.88, blue: 1),
                       Color(red: 0.94, green: 0.98, blue: 1)]),
            startPoint: .topLeading,
            endPoint: .bottomTrailing)
        .ignoresSafeArea()
    }

    private func transitionElapsed(date: Date) -> Double {
        max(0, date.timeIntervalSince(phaseTransitionStartedAt))
    }

    private func transitionWeight(date: Date) -> Double {
        if reduceMotion { return 1 }
        return ParticleEffectMotion.transition(
            elapsed: transitionElapsed(date: date))
    }

    private func previousPhaseElapsed(date: Date) -> Double {
        previousPhaseElapsedAtTransition
            + transitionElapsed(date: date)
    }

    private func screenWarpStrength(date: Date) -> Double {
        guard !reduceMotion else { return 0 }
        let current = Self.screenWarpStrength(
            phase: transferPhase,
            direction: transferDirection,
            elapsed: max(
                0, date.timeIntervalSince(
                    transferPhaseStartedAt)),
            intensity: displayedIntensity,
            progress: displayedProgress)
        let weight = transitionWeight(date: date)
        guard weight < 1,
              previousTransferPhase != transferPhase else {
            return current
        }
        let previous = Self.screenWarpStrength(
            phase: previousTransferPhase,
            direction: transferDirection,
            elapsed: previousPhaseElapsed(date: date),
            intensity: previousTransferPhase.intensity,
            progress: previousTransferPhase.progress)
        return ParticleEffectMotion.mix(previous, current, weight)
    }

    /// Positive values suck the pictured screen into the
    /// centre; negative values open it back outward. The
    /// gathering phase always pulls inward as the other
    /// iPhone approaches. Completion releases with a small
    /// rebound instead of snapping flat.
    static func screenWarpStrength(
        phase: ParticleTransferPhase,
        direction: ParticleTransferDirection,
        elapsed: Double,
        intensity: Double? = nil,
        progress: Double? = nil) -> Double {
        switch phase {
        case .idle:
            return 0
        case .gathering(let value):
            let eased = ParticleEffectMotion.easeInOut(
                intensity ?? value)
            return 0.18 + 0.52 * eased
        case .transferring(let value):
            // Slow at both ends and strongest through the
            // middle. The start and end strengths match the
            // gathering and completion values, so the warp
            // does not jump when the phase changes.
            let eased = ParticleEffectMotion.easeInOut(
                progress ?? value)
            let strength = 0.58
                + 0.42 * sin(Double.pi * eased)
            return direction == .inward
                ? strength : -strength * 0.82
        case .complete:
            let time = max(0, elapsed)
            let release = 0.58
                * (1 - ParticleEffectMotion.easeInOut(
                    time / 1.15))
                + 0.10 * exp(-time * 2.2) * sin(time * 7)
            return direction == .inward
                ? release : -release
        }
    }

    /// The bright core, contracting spiral arms and, on
    /// completion, the checkmark. The grains themselves are
    /// transformed in the main drawing; this layer only
    /// adds the centre they are sucked into.
    @ViewBuilder
    private var transferOverlay: some View {
        TimelineView(.animation(
            minimumInterval: presentation.fillsDisplay
                && (transferPhase != .idle
                    || previousTransferPhase != .idle)
                ? 1.0 / 60.0 : 1.0 / 30.0,
            paused: ParticleCode.sphereAnimationPaused(
                reduceMotion: reduceMotion,
                isVisible: isVisible))) { timeline in
            GeometryReader { geometry in
                ZStack {
                    Circle()
                        .fill(RadialGradient(
                            colors: [
                                Color.blue.opacity(
                                    0.20 * overlayIntensity(
                                        date: timeline.date)),
                                Color.cyan.opacity(
                                    0.08 * overlayIntensity(
                                        date: timeline.date)),
                                Color.blue.opacity(0),
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: min(geometry.size.width,
                                           geometry.size.height) / 2))
                        .frame(
                            width: min(geometry.size.width,
                                       geometry.size.height),
                            height: min(geometry.size.width,
                                        geometry.size.height))
                        .offset(y: Self.sceneCenter(
                            for: geometry.size,
                            presentation: presentation).y
                            - geometry.size.height / 2)
                    if !reduceMotion {
                        Canvas { context, size in
                            drawBlendedTransferSpirals(
                                in: &context, size: size,
                                date: timeline.date)
                        }
                    }
                    Circle()
                        .fill(RadialGradient(
                            colors: [
                                Color.white.opacity(0.95),
                                Color(red: 0.35, green: 0.72, blue: 1)
                                    .opacity(0.75),
                                Color.blue.opacity(0),
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: coreDiameter(
                                side: min(geometry.size.width,
                                          geometry.size.height),
                                date: timeline.date) / 2))
                        .frame(
                            width: coreDiameter(
                                side: min(geometry.size.width,
                                          geometry.size.height),
                                date: timeline.date),
                            height: coreDiameter(
                                side: min(geometry.size.width,
                                          geometry.size.height),
                                date: timeline.date))
                        .blur(radius: 14)
                        .opacity(coreOpacity(date: timeline.date))
                        .offset(y: Self.sceneCenter(
                            for: geometry.size,
                            presentation: presentation).y
                            - geometry.size.height / 2)
                    if transferPhase == .complete {
                        Image(systemName: "checkmark")
                            .font(.system(size: 40, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 84, height: 84)
                            .background(
                                Color.blue.opacity(0.82), in: .circle)
                            .glassEffect(.regular, in: .circle)
                            .scaleEffect(checkmarkScale(
                                date: timeline.date))
                            .opacity(checkmarkOpacity(
                                date: timeline.date))
                            .offset(y: Self.sceneCenter(
                                for: geometry.size,
                                presentation: presentation).y
                                - geometry.size.height / 2)
                    }
                }
                .frame(width: geometry.size.width,
                       height: geometry.size.height)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func overlayIntensity(date: Date) -> Double {
        let weight = transitionWeight(date: date)
        guard weight < 1,
              previousTransferPhase != transferPhase else {
            return displayedIntensity
        }
        return ParticleEffectMotion.mix(
            previousTransferPhase.intensity,
            displayedIntensity, weight)
    }

    private func drawBlendedTransferSpirals(
        in context: inout GraphicsContext,
        size: CGSize, date: Date) {
        let weight = transitionWeight(date: date)
        if weight < 1,
           previousTransferPhase != transferPhase {
            drawTransferSpirals(
                in: &context, size: size,
                phase: previousTransferPhase,
                elapsed: previousPhaseElapsed(date: date),
                intensity: previousTransferPhase.intensity,
                progress: previousTransferPhase.progress,
                opacityScale: 1 - weight)
        }
        drawTransferSpirals(
            in: &context, size: size,
            phase: transferPhase,
            elapsed: max(
                0, date.timeIntervalSince(
                    transferPhaseStartedAt)),
            intensity: displayedIntensity,
            progress: displayedProgress,
            opacityScale: weight)
    }

    private func coreDiameter(side: CGFloat, date: Date) -> CGFloat {
        let current = coreDiameterValue(
            phase: transferPhase,
            elapsed: max(
                0, date.timeIntervalSince(
                    transferPhaseStartedAt)),
            intensity: displayedIntensity,
            progress: displayedProgress)
        let weight = transitionWeight(date: date)
        guard weight < 1,
              previousTransferPhase != transferPhase else {
            return side * CGFloat(max(0, current))
        }
        let previous = coreDiameterValue(
            phase: previousTransferPhase,
            elapsed: previousPhaseElapsed(date: date),
            intensity: previousTransferPhase.intensity,
            progress: previousTransferPhase.progress)
        return side * CGFloat(max(
            0, ParticleEffectMotion.mix(
                previous, current, weight)))
    }

    private func coreDiameterValue(
        phase: ParticleTransferPhase, elapsed: Double,
        intensity: Double, progress: Double) -> Double {
        let pulse = reduceMotion
            ? 0 : 0.035 * sin(elapsed * 5.2)
        let base: Double
        switch phase {
        case .idle:
            base = 0
        case .gathering:
            base = 0.16 + 0.20
                * ParticleEffectMotion.easeInOut(intensity)
        case .transferring:
            base = 0.34 + 0.22
                * ParticleEffectMotion.easeInOut(progress)
        case .complete:
            if elapsed < 0.22 {
                base = ParticleEffectMotion.mix(
                    0.56, 0.64,
                    ParticleEffectMotion.easeInOut(
                        elapsed / 0.22))
            } else {
                base = ParticleEffectMotion.mix(
                    0.64, 0.42,
                    ParticleEffectMotion.easeInOut(
                        (elapsed - 0.22) / 0.78))
            }
        }
        return base + pulse
    }

    private func coreOpacity(date: Date) -> Double {
        let current = coreOpacityValue(
            phase: transferPhase,
            elapsed: max(
                0, date.timeIntervalSince(
                    transferPhaseStartedAt)),
            intensity: displayedIntensity)
        let weight = transitionWeight(date: date)
        guard weight < 1,
              previousTransferPhase != transferPhase else {
            return current
        }
        let previous = coreOpacityValue(
            phase: previousTransferPhase,
            elapsed: previousPhaseElapsed(date: date),
            intensity: previousTransferPhase.intensity)
        return ParticleEffectMotion.mix(
            previous, current, weight)
    }

    private func coreOpacityValue(
        phase: ParticleTransferPhase, elapsed: Double,
        intensity: Double) -> Double {
        switch phase {
        case .idle:
            return 0
        case .gathering:
            return 0.25 + 0.45
                * ParticleEffectMotion.easeInOut(intensity)
        case .transferring:
            return 0.92
        case .complete:
            return 1 - 0.45
                * ParticleEffectMotion.easeInOut(elapsed / 0.8)
        }
    }

    private func checkmarkScale(date: Date) -> Double {
        if reduceMotion { return 1 }
        let elapsed = max(
            0, date.timeIntervalSince(transferPhaseStartedAt))
        let value = ParticleEffectMotion.easeInOut(
            (elapsed - 0.10) / 0.50)
        // A small overshoot that settles exactly at 1.
        return 0.72 + 0.28 * value
            + 0.06 * sin(value * Double.pi)
    }

    private func checkmarkOpacity(date: Date) -> Double {
        if reduceMotion { return 1 }
        let elapsed = max(
            0, date.timeIntervalSince(transferPhaseStartedAt))
        return ParticleEffectMotion.easeInOut(
            (elapsed - 0.08) / 0.34)
    }

    /// Five spiral arms turning into the centre while
    /// settings move, drawn under the grains' own trails.
    private func drawTransferSpirals(
        in context: inout GraphicsContext,
        size: CGSize, phase: ParticleTransferPhase,
        elapsed: Double, intensity rawIntensity: Double,
        progress: Double, opacityScale: Double) {
        let side = Double(min(size.width, size.height))
        let center = Self.sceneCenter(for: size, presentation: presentation)
        let intensity = rawIntensity * opacityScale
        guard intensity > 0.001 else { return }
        let direction: Double
        switch transferDirection {
        case .inward: direction = 1
        case .outward: direction = -1
        }
        // Every orbit is a circle around the sphere's own
        // centre, measured from the shorter side for both
        // axes, and it shrinks or grows with the round
        // sphere itself through the transfer.
        let overallScale = Self.transferRadialScale(
            phase: phase, direction: transferDirection,
            intensity: rawIntensity, progress: progress)
        for arm in 0..<5 {
            var path = Path()
            let steps = 80
            for step in 0...steps {
                let fraction = Double(step) / Double(steps)
                let spiralOuter =
                    presentation == .fullScreenWarpEffect
                    ? 0.60
                    : presentation.isRoundEffect ? 0.47 : 0.43
                let radiusFraction = (0.025
                    + spiralOuter * fraction)
                    * overallScale
                    * (1 - 0.10
                       * ParticleEffectMotion.easeInOut(progress))
                let angle = Double(arm) * 2 * Double.pi / 5
                    + direction * (elapsed * 2.4
                                   + fraction * 5.6)
                let point = CGPoint(
                    x: Double(center.x)
                        + side * radiusFraction
                        * cos(angle),
                    y: Double(center.y)
                        + side * radiusFraction
                        * sin(angle))
                if step == 0 {
                    path.move(to: point)
                } else {
                    path.addLine(to: point)
                }
            }
            // A wide faint pass under a narrow bright one
            // gives the arms a glowing edge.
            context.stroke(
                path,
                with: .color(Color(
                    red: 0.15, green: 0.55, blue: 1)
                    .opacity(0.16 * intensity)),
                style: StrokeStyle(
                    lineWidth: max(3, side * 0.011),
                    lineCap: .round))
            context.stroke(
                path,
                with: .color(Color(
                    red: 0.45, green: 0.80, blue: 1)
                    .opacity(0.42 * intensity)),
                style: StrokeStyle(
                    lineWidth: max(1.2, side * 0.004),
                    lineCap: .round))
        }
        // Speed lines racing along the transfer direction:
        // inward on the sending iPhone, outward on the
        // receiving one.
        if case .transferring = phase {
            var streaks = Path()
            for index in 0..<42 {
                let seed = Double(index) * 0.61803398875
                let cycleRaw = seed + elapsed * 0.85
                let cycle = ParticleEffectMotion.easeInOut(
                    cycleRaw - floor(cycleRaw))
                let angle = seed * 2 * Double.pi
                    + direction * elapsed * 0.45
                let outer = (presentation
                    == .fullScreenWarpEffect ? 0.66 : 0.50)
                    * overallScale
                let inner = (presentation
                    == .fullScreenWarpEffect ? 0.08 : 0.06)
                    * overallScale
                let head = direction > 0
                    ? outer - (outer - inner) * cycle
                    : inner + (outer - inner) * cycle
                let tail = direction > 0
                    ? head + 0.075
                    : head - 0.075
                streaks.move(to: CGPoint(
                    x: Double(center.x)
                        + side * tail * cos(angle),
                    y: Double(center.y)
                        + side * tail * sin(angle)))
                streaks.addLine(to: CGPoint(
                    x: Double(center.x)
                        + side * head * cos(angle),
                    y: Double(center.y)
                        + side * head * sin(angle)))
            }
            context.stroke(
                streaks,
                with: .color(Color(
                    red: 0.55, green: 0.85, blue: 1)
                    .opacity(0.38 * intensity)),
                style: StrokeStyle(
                    lineWidth: max(1, side * 0.0032),
                    lineCap: .round))
        }
        // Shockwave rings bursting out on completion.
        if phase == .complete {
            for ringIndex in 0..<3 {
                let rawValue = (elapsed
                    - Double(ringIndex) * 0.14) / 0.85
                guard rawValue > 0, rawValue < 1 else { continue }
                let value = ParticleEffectMotion.easeInOut(rawValue)
                let radiusFraction =
                    presentation == .fullScreenWarpEffect
                    ? 0.05 + 0.62 * value
                    : 0.08 + 0.44 * value
                let radiusX = side * radiusFraction
                let radiusY = side * radiusFraction
                var wave = Path()
                wave.addEllipse(in: CGRect(
                    x: Double(center.x) - radiusX,
                    y: Double(center.y) - radiusY,
                    width: radiusX * 2, height: radiusY * 2))
                context.stroke(
                    wave,
                    with: .color(Color(
                        red: 0.45, green: 0.80, blue: 1)
                        .opacity(0.55 * (1 - value))),
                    style: StrokeStyle(
                        lineWidth: max(
                            1, side * 0.006 * (1 - value)),
                        lineCap: .round))
            }
        }
        // A dashed ring contracting toward the core.
        let ringFraction = (presentation
            == .fullScreenWarpEffect
            ? 0.64 - 0.18 * intensity
            : 0.49 - 0.10 * intensity)
            * overallScale
            * (1 + 0.018 * sin(elapsed * 5))
        let ringRadiusX = side * ringFraction
        let ringRadiusY = side * ringFraction
        var ring = Path()
        ring.addEllipse(in: CGRect(
            x: Double(center.x) - ringRadiusX,
            y: Double(center.y) - ringRadiusY,
            width: ringRadiusX * 2, height: ringRadiusY * 2))
        context.stroke(
            ring,
            with: .color(Color.blue.opacity(0.28 * intensity)),
            style: StrokeStyle(
                lineWidth: max(1, side * 0.003),
                lineCap: .round,
                dash: [2, 7],
                dashPhase: CGFloat(elapsed * 26 * direction)))
    }

    /// Faint rings and spokes reaching every edge of an
    /// effect screen. They are part of the warped scene, so
    /// the bending of the screen itself is visible even
    /// where no grain happens to be.
    private func drawFullScreenBackdrop(
        in context: inout GraphicsContext,
        size: CGSize, date: Date) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let intensity = overlayIntensity(date: date)
        let elapsed = reduceMotion ? 0 : max(
            0, date.timeIntervalSince(transferPhaseStartedAt))
        let direction: Double =
            transferDirection == .inward ? 1 : -1
        var rings = Path()
        for index in 1...9 {
            let fraction = Double(index) / 9 * 0.78
            let radiusX = Double(size.width) * fraction
            let radiusY = Double(size.height) * fraction
            rings.addEllipse(in: CGRect(
                x: Double(center.x) - radiusX,
                y: Double(center.y) - radiusY,
                width: radiusX * 2, height: radiusY * 2))
        }
        context.stroke(
            rings,
            with: .color(Color.blue.opacity(
                (colorScheme == .dark ? 0.10 : 0.08)
                    + 0.10 * intensity)),
            style: StrokeStyle(lineWidth: 1))
        var spokes = Path()
        for index in 0..<24 {
            let angle = Double(index) * Double.pi / 12
                + direction * elapsed * 0.08
            spokes.move(to: center)
            spokes.addLine(to: CGPoint(
                x: Double(center.x)
                    + Double(size.width) * 0.78 * cos(angle),
                y: Double(center.y)
                    + Double(size.height) * 0.78 * sin(angle)))
        }
        context.stroke(
            spokes,
            with: .color(Color.cyan.opacity(
                (colorScheme == .dark ? 0.055 : 0.045)
                    + 0.07 * intensity)),
            style: StrokeStyle(lineWidth: 1))
    }

    /// The fine background layer. Each chunk is drawn
    /// as one bitmap of exactly columns by rows pixels,
    /// scaled up without smoothing into the rectangle
    /// fixed to the sphere. Two phases breathe gently
    /// around the same steady sign, so the layer is hard
    /// for a person to pick out, does not flicker, and a
    /// camera still reads the same sign however its
    /// exposure falls across frames. Reduce Motion holds
    /// the mean strength still.
    private func drawInvisibleCode(in context: inout GraphicsContext,
                                   size: CGSize, date: Date) {
        guard hasBackgroundCode, !chunks.isEmpty,
              invisibleImages.count == chunks.count * 2 else { return }
        let frame = Int(date.timeIntervalSinceReferenceDate * 60)
        let pair = frame / 2
        let phase = reduceMotion ? 0 : frame % 2
        let image = invisibleImages[(pair % chunks.count) * 2 + phase]
        var context = context
        if reduceMotion {
            context.opacity = TemporalPixelCode.meanAlpha
                / TemporalPixelCode.phaseAlpha(0)
        }
        context.draw(
            Image(decorative: image, scale: 1).interpolation(.none),
            in: Self.backgroundCodeRect(
                for: size, presentation: presentation))
    }

    private func draw(in context: inout GraphicsContext,
                      size: CGSize, date: Date) {
        let center = Self.sceneCenter(
            for: size, presentation: presentation)
        // One radius from the shorter side for both axes:
        // the cloud is a round sphere on every screen,
        // never stretched to the display's height.
        let sphereRadius = Self.sphereRadius(
            for: size, presentation: presentation)
        // One diameter for every grain on screen: decorative,
        // data and sync grains alike, near or far.
        let grainDiameter = max(
            1.35, Double(min(size.width, size.height))
                * (presentation.isRoundEffect ? 0.0085
                   : presentation == .fullScreenWarpEffect
                   ? 0.0052 : 0.0046))
        let blendWeight = transitionWeight(date: date)
        let time = reduceMotion
            ? 0 : date.timeIntervalSinceReferenceDate
        // The characteristic three-dimensional turn,
        // unchanged: one slow turn in about forty
        // seconds, with a gentle nod, so the cloud always
        // reads as a sphere and never settles into a
        // flat disc. It turns while waiting, gathering,
        // transferring and complete alike.
        let angleY = Self.rotationAngleY(time: time)
        let angleX = Self.rotationAngleX(
            time: time, reduceMotion: reduceMotion)
        let dark = colorScheme == .dark

        func project(x: Double, y: Double, z: Double,
                     alpha: Double, shade: Double,
                     turn: Double) -> Projected {
            let cosY = cos(turn), sinY = sin(turn)
            let x1 = x * cosY + z * sinY
            let z1 = -x * sinY + z * cosY
            let cosX = cos(angleX), sinX = sin(angleX)
            let y1 = y * cosX - z1 * sinX
            let z2 = y * sinX + z1 * cosX
            let perspective = 3.4 / (3.4 - z2)
            let depth = min(1, max(0, (z2 + 1.15) / 2.3))
            return Projected(
                x: Double(center.x)
                    + x1 * sphereRadius * perspective,
                y: Double(center.y)
                    + y1 * sphereRadius * perspective,
                alpha: alpha * (0.16 + 0.84 * pow(depth, 1.35)),
                shade: min(1, max(0, shade * 0.75 + depth * 0.25)),
                trailX: Double(center.x), trailY: Double(center.y),
                hasTrail: false)
        }

        // Pudd1eShare transfer effect. The sending iPhone's
        // grains spiral into the centre; the receiving
        // iPhone's grains stream out of the centre and settle
        // into the sphere. Every grain keeps the uniform
        // diameter: the streak behind it is a trail, not a
        // larger grain.
        let transferElapsed = reduceMotion ? 0 : max(
            0, date.timeIntervalSince(transferPhaseStartedAt))
        func transferPoint(
            _ grain: Projected, radialScale: Double,
            twist: Double) -> (x: Double, y: Double) {
            let dx = grain.x - Double(center.x)
            let dy = grain.y - Double(center.y)
            let cosTwist = cos(twist)
            let sinTwist = sin(twist)
            return (
                Double(center.x)
                    + (dx * cosTwist - dy * sinTwist) * radialScale,
                Double(center.y)
                    + (dx * sinTwist + dy * cosTwist) * radialScale)
        }
        func transformed(
            _ grain: Projected, grainPhase: Double,
            speed: Double, index: Int,
            phase: ParticleTransferPhase, elapsed: Double,
            intensity: Double, progress: Double) -> Projected {
            var result = grain
            switch phase {
            case .idle:
                return result
            case .gathering:
                let easedIntensity =
                    ParticleEffectMotion.easeInOut(intensity)
                let pull = reduceMotion ? easedIntensity
                    : easedIntensity
                    * (0.72 + 0.28 * sin(
                        time * 2.2
                        + grainPhase * 2 * Double.pi))
                let point = transferPoint(
                    grain,
                    radialScale: Self.transferRadialScale(
                        phase: phase,
                        direction: transferDirection,
                        intensity: intensity, progress: progress)
                        * (1 - 0.07 * pull),
                    twist: reduceMotion
                        ? 0.18 * easedIntensity
                        : 0.28 * pull * sin(
                            time * 1.5
                            + grainPhase * 2 * Double.pi))
                result.x = point.x
                result.y = point.y
                result.alpha = min(
                    1, grain.alpha
                        * (1 + 0.35 * easedIntensity))
                result.shade = min(
                    1, grain.shade + 0.18 * easedIntensity)
                return result
            case .transferring:
                let easedProgress =
                    ParticleEffectMotion.easeInOut(progress)
                if reduceMotion {
                    let point = transferPoint(
                        grain,
                        radialScale: Self.transferRadialScale(
                            phase: phase,
                            direction: transferDirection,
                            intensity: intensity,
                            progress: progress),
                        twist: transferDirection == .outward
                            ? -0.35 * easedProgress
                            : 0.35 * easedProgress)
                    result.x = point.x
                    result.y = point.y
                    result.alpha = min(
                        1, grain.alpha
                            * (1 + 0.25 * easedProgress))
                    return result
                }
                let inward = transferDirection == .inward
                let cycleRaw = grainPhase
                    + elapsed * (0.34 + 0.24 * speed)
                    + easedProgress * 0.55
                let cycle = cycleRaw - floor(cycleRaw)
                // Each grain's journey is slow at both ends
                // and faster through the middle. Its alpha
                // is zero at the wrap point, so the loop
                // itself has no visible seam.
                let easedCycle =
                    ParticleEffectMotion.easeInOut(cycle)
                let overallScale = Self.transferRadialScale(
                    phase: phase, direction: transferDirection,
                    intensity: intensity, progress: progress)
                func radialAndTwist(
                    _ value: Double) -> (Double, Double) {
                    if inward {
                        return (
                            (pow(1 - value, 1.45) * 0.98 + 0.015)
                                * overallScale,
                            value * value * 6.8
                                + elapsed * 0.75)
                    }
                    return (
                        (pow(value, 0.72) * 0.98 + 0.015)
                            * overallScale,
                        -(value * value * 6.8
                          + elapsed * 0.75))
                }
                let (radialScale, twist) =
                    radialAndTwist(easedCycle)
                let point = transferPoint(
                    grain, radialScale: radialScale, twist: twist)
                result.x = point.x
                result.y = point.y
                let fade = pow(sin(Double.pi * cycle), 0.35)
                let brightness = inward
                    ? 0.38 + 1.05 * easedCycle
                    : 1.22 - 0.42 * easedCycle
                result.alpha = min(
                    1, grain.alpha * fade * brightness * 1.35)
                result.shade = min(
                    1, grain.shade
                        + (inward ? 0.38 * easedCycle
                           : 0.38 * (1 - easedCycle)))
                // Trails on alternate decorative grains and
                // every data grain: dense enough to read as
                // streams, without doubling the drawing work.
                if index % 2 == 0 || index >= 13000 {
                    let previous = max(0, cycle - 0.09)
                    let (previousScale, previousTwist) =
                        radialAndTwist(
                            ParticleEffectMotion.easeInOut(
                                previous))
                    let trail = transferPoint(
                        grain, radialScale: previousScale,
                        twist: previousTwist)
                    result.trailX = trail.x
                    result.trailY = trail.y
                    result.hasTrail = true
                }
                return result
            case .complete:
                if reduceMotion { return result }
                let radialScale: Double
                let twist: Double
                if elapsed < 0.22 {
                    let value = ParticleEffectMotion.easeInOut(
                        elapsed / 0.22)
                    radialScale = ParticleEffectMotion.mix(
                        0.42, 0.10, value)
                    twist = value * 1.8
                } else {
                    let value = ParticleEffectMotion.easeInOut(
                        (elapsed - 0.22) / 0.78)
                    radialScale = 0.10 + 0.90 * value
                        + 0.045 * sin(value * Double.pi)
                    twist = (1 - value) * 1.8
                }
                let point = transferPoint(
                    grain, radialScale: radialScale, twist: twist)
                result.x = point.x
                result.y = point.y
                result.alpha = min(1, grain.alpha * 1.18)
                result.shade = min(1, grain.shade + 0.16)
                if index % 2 == 0 || index >= 13000 {
                    let trail = transferPoint(
                        grain,
                        radialScale: max(0.03, radialScale * 0.82),
                        twist: twist - 0.16)
                    result.trailX = trail.x
                    result.trailY = trail.y
                    result.hasTrail = elapsed < 0.9
                }
                return result
            }
        }

        // Blend the outgoing and incoming phase for every
        // grain. Positions, alpha, shade and trails all
        // cross over with the same ease-in-out weight, so
        // no grain teleports when the phase changes.
        let previousElapsed = reduceMotion ? 0
            : previousPhaseElapsed(date: date)
        func blendedTransformed(
            _ grain: Projected, grainPhase: Double,
            speed: Double, index: Int) -> Projected {
            let current = transformed(
                grain, grainPhase: grainPhase, speed: speed,
                index: index, phase: transferPhase,
                elapsed: transferElapsed,
                intensity: displayedIntensity,
                progress: displayedProgress)
            guard blendWeight < 1,
                  previousTransferPhase != transferPhase else {
                return current
            }
            let previous = transformed(
                grain, grainPhase: grainPhase, speed: speed,
                index: index, phase: previousTransferPhase,
                elapsed: previousElapsed,
                intensity: previousTransferPhase.intensity,
                progress: previousTransferPhase.progress)
            return Projected(
                x: ParticleEffectMotion.mix(
                    previous.x, current.x, blendWeight),
                y: ParticleEffectMotion.mix(
                    previous.y, current.y, blendWeight),
                alpha: ParticleEffectMotion.mix(
                    previous.alpha, current.alpha, blendWeight),
                shade: ParticleEffectMotion.mix(
                    previous.shade, current.shade, blendWeight),
                trailX: ParticleEffectMotion.mix(
                    previous.trailX, current.trailX, blendWeight),
                trailY: ParticleEffectMotion.mix(
                    previous.trailY, current.trailY, blendWeight),
                hasTrail: previous.hasTrail || current.hasTrail)
        }

        var projected: [Projected] = []
        projected.reserveCapacity(Self.decorativeGrains.count
                                  + particles.count)
        for (index, grain) in Self.decorativeGrains.enumerated() {
            // Slightly different speeds, faster at the equator,
            // so the cloud swirls instead of turning rigidly.
            let swirl = angleY * grain.speed
                + (reduceMotion ? 0 : time * 0.012 * (1 - grain.y * grain.y))
            let breathe = reduceMotion ? 1
                : 1 + 0.012 * sin(time * 0.7 + grain.phase * 2 * Double.pi)
            projected.append(blendedTransformed(
                project(
                    x: grain.x * breathe, y: grain.y * breathe,
                    z: grain.z * breathe,
                    alpha: grain.alpha, shade: grain.shade,
                    turn: swirl),
                grainPhase: grain.phase, speed: grain.speed,
                index: index))
        }
        // The data and sync grains ride on the sphere's surface,
        // keeping the arrangement that the flat photo carries,
        // at the same diameter as every other grain.
        for (offset, particle) in particles.enumerated() {
            let r2 = particle.x * particle.x + particle.y * particle.y
            let z = sqrt(max(0, 1 - r2)) * 0.86
            projected.append(blendedTransformed(
                project(
                    x: particle.x * 0.96, y: particle.y * 0.96, z: z,
                    alpha: 0.88, shade: 0.35, turn: angleY),
                grainPhase: particle.phase, speed: 1,
                index: 13000 + offset))
        }

        if presentation == .fullScreenWarpEffect {
            drawFullScreenBackdrop(
                in: &context, size: size, date: date)
        }
        // Thousands of grains are grouped by shade and opacity
        // into a few dozen paths, faint grains first, so the
        // cloud can stay dense without redrawing every grain
        // as its own shape each frame.
        // Trails first, under the grains, grouped the same
        // way so thousands of streaks stay a few dozen paths.
        var trailBuckets = [Path](repeating: Path(), count: 24)
        for grain in projected where grain.hasTrail {
            let alphaBucket = min(5, max(0, Int(grain.alpha * 6)))
            let shadeBucket = min(3, max(0, Int(grain.shade * 4)))
            var trail = Path()
            trail.move(to: CGPoint(x: grain.trailX, y: grain.trailY))
            trail.addLine(to: CGPoint(x: grain.x, y: grain.y))
            trailBuckets[alphaBucket * 4 + shadeBucket]
                .addPath(trail)
        }
        for (index, path) in trailBuckets.enumerated()
        where !path.isEmpty {
            let shade = (Double(index % 4) + 0.5) / 4
            let alpha = (Double(index / 4) + 0.5) / 6
            context.stroke(
                path,
                with: .color(Color(
                    red: 0.08 + 0.28 * shade,
                    green: 0.42 + 0.36 * shade,
                    blue: 1.0).opacity(alpha * 0.55)),
                style: StrokeStyle(
                    lineWidth: grainDiameter * 0.68,
                    lineCap: .round))
        }
        var buckets = [Path](repeating: Path(), count: 72)
        for grain in projected {
            let alphaBucket = min(5, max(0, Int(grain.alpha * 6)))
            let shadeBucket = min(11, max(0, Int(grain.shade * 12)))
            let rect = CGRect(x: grain.x - grainDiameter / 2,
                              y: grain.y - grainDiameter / 2,
                              width: grainDiameter,
                              height: grainDiameter)
            buckets[alphaBucket * 12 + shadeBucket].addEllipse(in: rect)
        }
        for (index, path) in buckets.enumerated() where !path.isEmpty {
            let shade = (Double(index % 12) + 0.5) / 12
            let alpha = (Double(index / 12) + 0.5) / 6
            let red = (dark ? 0.05 : 0.0)
                + ((dark ? 0.35 : 0.25) - (dark ? 0.05 : 0.0)) * shade
            let green = (dark ? 0.35 : 0.32)
                + ((dark ? 0.78 : 0.65) - (dark ? 0.35 : 0.32)) * shade
            context.fill(
                path,
                with: .color(Color(red: red, green: green, blue: 1.0)
                    .opacity(alpha)))
        }
    }
}

/// The blue particle code.
///
/// There is no QR code. Every visible particle has exactly
/// the same size; the preset state lives in the arrangement
/// of uniform blue dots on spiral rings — a dot is present or
/// absent in each data cell — in the spirit of Apple's Quick
/// Start pattern. The innermost and outermost rings are a
/// known sync pattern used to find the disc (centre, size,
/// rotation, squash and perspective) in a photo, so the
/// pattern can also be captured with the camera. The payload
/// (magic, version, preset count, a hash of the preset list,
/// the on/off bitmask and a CRC) is repeated across the
/// rings, interleaved, and decoded by soft majority vote; if
/// the CRC does not match, the least certain bits are flipped
/// in turn and rechecked. The CRC must match before anything
/// is restored. Patterns from the earlier size-coded format
/// (version 2, two bits in each particle's size) and from the
/// first flat format (version 1) are still read by the camera.

enum ParticleCode {
    /// The sphere and its invisible layer both stop when
    /// the view is off screen or Reduce Motion is on.
    static func sphereAnimationPaused(reduceMotion: Bool,
                                      isVisible: Bool) -> Bool {
        !isVisible || reduceMotion
    }
    static let dataRadii: [Double] = [0.36, 0.44, 0.52, 0.60, 0.68, 0.76, 0.84]
    /// The one radius of every visible particle in the flat
    /// pattern: decorative, data and sync alike. It is
    /// deliberately large — twice the earlier radius — so
    /// the pixels that carry the information survive a
    /// camera capture at guide-circle distance, with blur,
    /// moiré and compression, instead of vanishing between
    /// sensor pixels.
    static let uniformRadius: Double = 0.021
    /// Radii at which a cell is sampled to measure its particle
    /// in patterns from the earlier size-coded format:
    /// inside the small particle, between small and medium, and
    /// between medium and large.
    static let bandRadii: [Double] = [0.007, 0.0185, 0.028]
    /// Expected summed band score per size level, calibrated
    /// against the particle colour (the outer bands of a particle
    /// are darker, so the sums fall short of the level number).
    static let levelCentres: [Double] = [0, 1.0, 1.75, 2.6]
    static var dataSectors: [Int] {
        dataRadii.map { Int((2 * Double.pi * $0 / 0.08).rounded()) }
    }
    /// (radius, sectors, seed) of the known sync rings.
    static let syncRings: [(Double, Int, UInt64)] = [(0.28, 22, 11), (0.94, 74, 29)]
    static var capacity: Int { dataSectors.reduce(0, +) }

    static func hashBit(seed: UInt64, _ index: Int) -> Bool {
        var x = seed &* 0x9E3779B97F4A7C15 &+ UInt64(index + 1) &* 0xBF58476D1CE4E5B9
        x ^= x >> 30
        x = x &* 0xBF58476D1CE4E5B9
        x ^= x >> 27
        x = x &* 0x94D049BB133111EB
        x ^= x >> 31
        return x & 1 == 1
    }

    static func listHash(_ ids: [String]) -> UInt8 {
        var h: UInt32 = 2166136261
        for id in ids {
            for byte in id.utf8 {
                h ^= UInt32(byte)
                h = h &* 16777619
            }
            h ^= 0x2c
            h = h &* 16777619
        }
        return UInt8(truncatingIfNeeded: (h >> 16) ^ h)
    }

    private static func twist(_ radius: Double) -> Double {
        (radius - 0.28) * 2.2
    }

    private static func cellPosition(radius: Double, sectors: Int,
                                     index: Int) -> (Double, Double) {
        let angle = 2 * Double.pi * (Double(index) + 0.5) / Double(sectors)
            + twist(radius)
        return (radius * cos(angle), radius * sin(angle))
    }

    static func crc16(_ bytes: [UInt8]) -> UInt16 {
        var crc: UInt16 = 0xFFFF
        for byte in bytes {
            crc ^= UInt16(byte) << 8
            for _ in 0..<8 {
                crc = crc & 0x8000 != 0 ? (crc << 1) ^ 0x1021 : crc << 1
            }
        }
        return crc
    }

    private static func frameBits(onIndices: Set<Int>, count: Int,
                                  listHash: UInt8, version: UInt8) -> [Bool] {
        var mask = [UInt8](repeating: 0, count: (count + 7) / 8)
        for index in onIndices where index >= 0 && index < count {
            mask[index / 8] |= UInt8(1 << (index % 8))
        }
        var body: [UInt8] = [0x50, 0x44, version,
                             UInt8(truncatingIfNeeded: count), listHash]
        body.append(contentsOf: mask)
        let crc = crc16(body)
        let frame = body + [UInt8(crc >> 8), UInt8(crc & 0xFF)]
        var bits: [Bool] = []
        for byte in frame {
            for shift in stride(from: 7, through: 0, by: -1) {
                bits.append(byte >> UInt8(shift) & 1 == 1)
            }
        }
        return bits
    }

    /// Presence per data cell. The version 1 frame is repeated
    /// as many times as fits at one bit per cell, interleaved
    /// across the rings; a present uniform dot is a set bit.
    /// Cells past the last full repetition carry the start of
    /// the frame again: older readers ignore them, and the
    /// current reader counts them as extra votes.
    private static func presenceCells(onIndices: Set<Int>, count: Int,
                                      listHash: UInt8) -> [Bool] {
        let frame = frameBits(onIndices: onIndices, count: count,
                              listHash: listHash, version: 1)
        let repetitions = max(1, capacity / frame.count)
        let order = (0..<capacity).sorted {
            ($0 * 137) % capacity < ($1 * 137) % capacity
        }
        var cells = [Bool](repeating: false, count: capacity)
        for position in 0..<(repetitions * frame.count) {
            cells[order[position]] = frame[position % frame.count]
        }
        for position in (repetitions * frame.count)..<capacity {
            cells[order[position]] = frame[position % frame.count]
        }
        return cells
    }

    /// One data or sync grain in disc coordinates, for the
    /// animated sphere shown in the app. Grains carry no size:
    /// the sphere draws every grain at one uniform diameter.
    struct DisplayParticle {
        var x: Double
        var y: Double
        var phase: Double
    }

    static func displayParticles(onIndices: Set<Int>, count: Int,
                                 listHash: UInt8) -> [DisplayParticle] {
        var particles: [DisplayParticle] = []
        let cells = presenceCells(onIndices: onIndices, count: count,
                                  listHash: listHash)
        var index = 0
        for (ring, ringRadius) in dataRadii.enumerated() {
            let sectors = dataSectors[ring]
            for sector in 0..<sectors {
                if cells[index] {
                    let (x, y) = cellPosition(radius: ringRadius,
                                              sectors: sectors,
                                              index: sector)
                    particles.append(DisplayParticle(
                        x: x, y: y,
                        phase: Double((index * 37) % 101) / 101))
                }
                index += 1
            }
        }
        for (ringRadius, sectors, syncSeed) in syncRings {
            for sector in 0..<sectors where hashBit(seed: syncSeed, sector) {
                let (x, y) = cellPosition(radius: ringRadius,
                                          sectors: sectors, index: sector)
                particles.append(DisplayParticle(
                    x: x, y: y,
                    phase: Double((sector * 53) % 103) / 103))
            }
        }
        return particles
    }

    // MARK: Rendering

    /// Last rendered pattern. The profile screen re-renders on
    /// every keystroke; drawing 1600x1600 particles each time
    /// made it stutter, so an unchanged pattern is reused.
    private static var renderCache: (key: String, image: UIImage)?

    static func render(onIndices: Set<Int>, count: Int,
                       listHash: UInt8, dark: Bool = false) -> UIImage? {
        let cacheKey = "\(count)-\(listHash)-\(dark)-"
            + onIndices.sorted().map(String.init).joined(separator: ",")
        if let renderCache, renderCache.key == cacheKey {
            return renderCache.image
        }
        let size: CGFloat = 1600
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(
            size: CGSize(width: size, height: size), format: format)
        // One blue and one size for every particle: colour
        // and size carry no information. Only arrangement
        // does.
        let particleBlue = UIColor(red: 0.02, green: 0.34,
                                   blue: 1.00, alpha: 1)
        // The background follows the system appearance in both
        // light and dark mode. The decoder measures how
        // much bluer than red/green each point is, which a white
        // or near-black background does not affect, so both
        // appearances read back the same.
        let traits = UITraitCollection(
            userInterfaceStyle: dark ? .dark : .light)
        let background = UIColor.secondarySystemGroupedBackground
            .resolvedColor(with: traits)
        let image = renderer.image { ctx in
            background.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))
            let center = size / 2
            let radius = size * 0.44
            var seed: UInt64 = 0x123456789ABCDEF
            func rand() -> Double {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return Double((seed >> 33) % 100000) / 100000
            }
            // A flat blue particle, like the Quick Start
            // pattern. Every particle is drawn at the same
            // radius; only its position and opacity vary.
            func dot(x: Double, y: Double,
                     color: UIColor, alpha: Double) {
                let cx = center + CGFloat(x * Double(radius))
                let cy = center + CGFloat(y * Double(radius))
                let rp = CGFloat(uniformRadius * Double(radius))
                let rect = CGRect(x: cx - rp, y: cy - rp,
                                  width: 2 * rp, height: 2 * rp)
                color.withAlphaComponent(CGFloat(alpha)).setFill()
                ctx.cgContext.fillEllipse(in: rect)
            }
            // Pale decorative particles between the data cells, in
            // the middle and around the outside, so the whole
            // disc reads as one swirling cloud. They never sit
            // on a data centre.
            for (ring, ringRadius) in dataRadii.enumerated() {
                let sectors = dataSectors[ring]
                for sector in 0..<sectors {
                    let angle = 2 * Double.pi * Double(sector) / Double(sectors)
                        + twist(ringRadius) + 0.03
                    let rr = ringRadius - 0.04
                    dot(x: rr * cos(angle), y: rr * sin(angle),
                        color: particleBlue,
                        alpha: 0.10)
                    let outerAngle = angle + Double.pi / Double(sectors)
                    let outerRR = ringRadius + 0.04
                    dot(x: outerRR * cos(outerAngle),
                        y: outerRR * sin(outerAngle),
                        color: particleBlue,
                           alpha: 0.08)
                }
            }
            for _ in 0..<260 {
                let angle = rand() * 2 * Double.pi
                let rr = 0.22 * sqrt(rand())
                dot(x: rr * cos(angle), y: rr * sin(angle),
                    color: particleBlue,
                    alpha: 0.08 + rand() * 0.12)
            }
            for _ in 0..<220 {
                let angle = rand() * 2 * Double.pi
                let rr = 0.985 + rand() * 0.045
                dot(x: rr * cos(angle), y: rr * sin(angle),
                    color: particleBlue,
                    alpha: 0.08 + rand() * 0.12)
            }
            // Data particles: present or absent, all one size.
            let cells = presenceCells(onIndices: onIndices, count: count,
                                      listHash: listHash)
            var index = 0
            for (ring, ringRadius) in dataRadii.enumerated() {
                let sectors = dataSectors[ring]
                for sector in 0..<sectors {
                    if cells[index] {
                        let (x, y) = cellPosition(radius: ringRadius,
                                                  sectors: sectors,
                                                  index: sector)
                        dot(x: x, y: y,
                            color: particleBlue, alpha: 1)
                    }
                    index += 1
                }
            }
            // Sync rings: the known pattern, same size again.
            for (ringRadius, sectors, syncSeed) in syncRings {
                for sector in 0..<sectors where hashBit(seed: syncSeed, sector) {
                    let (x, y) = cellPosition(radius: ringRadius,
                                              sectors: sectors, index: sector)
                    dot(x: x, y: y,
                        color: particleBlue,
                        alpha: 1)
                }
            }
        }
        renderCache = (cacheKey, image)
        return image
    }

    // MARK: Decoding

    struct Decoded {
        var indices: [Int]
        var count: Int
        var listHash: UInt8
    }

    struct Geometry {
        var cx: Double
        var cy: Double
        var radius: Double
        var theta: Double
        var squash: Double
        var phi: Double
        var mirror: Bool
        var gx: Double = 0
        var gy: Double = 0
    }

    struct Sampler {
        var width: Int
        var height: Int
        var bytes: [UInt8]

        /// Bilinear sampling. The fine background pixels
        /// are only a few camera pixels across, so taking
        /// the single nearest sensor pixel makes the
        /// measured colour jump with sub-pixel alignment;
        /// interpolating between the four neighbours lets
        /// the alignment search settle between pixels and
        /// keeps a steadier sign from frame to frame.
        func rgb(_ x: Double, _ y: Double)
            -> (Double, Double, Double) {
            guard x >= -1, y >= -1,
                  x <= Double(width), y <= Double(height)
            else { return (0, 0, 0) }
            let x0 = Int(floor(x)), y0 = Int(floor(y))
            let fx = x - Double(x0), fy = y - Double(y0)
            func channel(_ ix: Int, _ iy: Int, _ component: Int)
                -> Double {
                let cx = min(width - 1, max(0, ix))
                let cy = min(height - 1, max(0, iy))
                return Double(bytes[(cy * width + cx) * 4
                                    + component])
            }
            func value(_ component: Int) -> Double {
                let top = channel(x0, y0, component) * (1 - fx)
                    + channel(x0 + 1, y0, component) * fx
                let bottom = channel(x0, y0 + 1, component)
                    * (1 - fx)
                    + channel(x0 + 1, y0 + 1, component) * fx
                return top * (1 - fy) + bottom * fy
            }
            return (value(0), value(1), value(2))
        }

        func raw(_ x: Double, _ y: Double) -> Double {
            let (r, g, b) = rgb(x, y)
            return max(0, (b - max(r, g)) / 255)
        }

        func sample(_ x: Double, _ y: Double, _ d: Double) -> Double {
            (raw(x, y) + raw(x - d, y) + raw(x + d, y)
                + raw(x, y - d) + raw(x, y + d)) / 5
        }
    }

    private static var syncCells: [((Double, Double), Bool)] {
        var cells: [((Double, Double), Bool)] = []
        for (ringRadius, sectors, seed) in syncRings {
            for sector in 0..<sectors {
                cells.append((cellPosition(radius: ringRadius,
                                           sectors: sectors, index: sector),
                              hashBit(seed: seed, sector)))
            }
        }
        return cells
    }

    private static var dataCells: [(Double, Double)] {
        var cells: [(Double, Double)] = []
        for (ring, ringRadius) in dataRadii.enumerated() {
            let sectors = dataSectors[ring]
            for sector in 0..<sectors {
                cells.append(cellPosition(radius: ringRadius,
                                          sectors: sectors, index: sector))
            }
        }
        return cells
    }

    /// Linear part of the geometry transform, computed
    /// once per score so searching thousands of geometries
    /// does not repeat the same trigonometry per sample.
    struct TransformCoefficients {
        var m11: Double
        var m12: Double
        var m21: Double
        var m22: Double
    }

    static func coefficients(
        for geometry: Geometry) -> TransformCoefficients {
        let mirror = geometry.mirror ? -1.0 : 1.0
        let ct = cos(geometry.theta), st = sin(geometry.theta)
        let cp = cos(geometry.phi), sp = sin(geometry.phi)
        // R(-phi) * squash * R(phi) * R(theta) * mirror.
        let a11 = ct * mirror, a12 = -st
        let a21 = st * mirror, a22 = ct
        let b11 = cp * a11 + sp * a21
        let b12 = cp * a12 + sp * a22
        let b21 = geometry.squash * (-sp * a11 + cp * a21)
        let b22 = geometry.squash * (-sp * a12 + cp * a22)
        return TransformCoefficients(
            m11: cp * b11 - sp * b21,
            m12: cp * b12 - sp * b22,
            m21: sp * b11 + cp * b21,
            m22: sp * b12 + cp * b22)
    }

    static func transform(
        _ point: (Double, Double), _ geometry: Geometry,
        _ coefficients: TransformCoefficients) -> (Double, Double) {
        let x = coefficients.m11 * point.0
            + coefficients.m12 * point.1
        let y = coefficients.m21 * point.0
            + coefficients.m22 * point.1
        let denominator = 1 + geometry.gx * x + geometry.gy * y
        return (geometry.cx + x * geometry.radius / denominator,
                geometry.cy + y * geometry.radius / denominator)
    }

    private static func transform(_ point: (Double, Double),
                                  _ geometry: Geometry) -> (Double, Double) {
        transform(point, geometry, coefficients(for: geometry))
    }

    /// How blue a cell centre is, measured inside the
    /// information pixel itself. The earlier reader averaged
    /// points 0.012 disc radii away in a cross, which sat
    /// outside the then-small pixels and diluted every
    /// reading toward the background; with the centre
    /// measured properly, present and absent cells separate
    /// cleanly. A median ring around the cell is subtracted
    /// at reduced weight, so glow, decorative grains and a
    /// colour cast in the photo cancel instead of counting
    /// as information.
    private static func centreScore(
        _ sampler: Sampler, _ geometry: Geometry,
        _ point: (Double, Double),
        coefficients: TransformCoefficients? = nil,
        subtractBackground: Bool = true) -> Double {
        let coefficients = coefficients
            ?? self.coefficients(for: geometry)
        let offsets: [(Double, Double)] = [
            (0, 0), (0.0045, 0), (-0.0045, 0),
            (0, 0.0045), (0, -0.0045),
            (0.0032, 0.0032), (0.0032, -0.0032),
            (-0.0032, 0.0032), (-0.0032, -0.0032),
        ]
        var centre = 0.0
        for offset in offsets {
            let (x, y) = transform(
                (point.0 + offset.0, point.1 + offset.1),
                geometry, coefficients)
            centre += sampler.raw(x, y)
        }
        centre /= Double(offsets.count)
        guard subtractBackground else { return centre }
        var ring: [Double] = []
        for step in 0..<8 {
            let angle = Double(step) * Double.pi / 4
            let (x, y) = transform(
                (point.0 + 0.032 * cos(angle),
                 point.1 + 0.032 * sin(angle)),
                geometry, coefficients)
            ring.append(sampler.raw(x, y))
        }
        ring.sort()
        let background = (ring[3] + ring[4]) / 2
        return centre - 0.35 * background
    }

    /// Coarse sync score for searching: the centre plus a
    /// ring just inside the information pixel. It stays
    /// informative while the geometry is still a few
    /// percent off, where a centre-only score has already
    /// fallen off the pixel.
    private static func syncScoreCoarse(
        _ sampler: Sampler, _ geometry: Geometry,
        _ cells: [((Double, Double), Bool)]) -> Double {
        let coefficients = coefficients(for: geometry)
        var total = 0.0
        for (point, bit) in cells {
            var value = 0.0
            let (cx, cy) = transform(point, geometry, coefficients)
            value += sampler.raw(cx, cy)
            for step in 0..<8 {
                let angle = Double(step) * Double.pi / 4
                let (x, y) = transform(
                    (point.0 + 0.01 * cos(angle),
                     point.1 + 0.01 * sin(angle)),
                    geometry, coefficients)
                value += sampler.raw(x, y)
            }
            value /= 9
            total += bit ? value : -value
        }
        return total / Double(cells.count)
    }

    /// Fine sync score for refining: centre measurements
    /// only, so the optimum sits exactly on the pixels.
    private static func syncScoreFine(
        _ sampler: Sampler, _ geometry: Geometry,
        _ cells: [((Double, Double), Bool)]) -> Double {
        let coefficients = coefficients(for: geometry)
        var total = 0.0
        for (point, bit) in cells {
            let value = centreScore(
                sampler, geometry, point,
                coefficients: coefficients,
                subtractBackground: false)
            total += bit ? value : -value
        }
        return total / Double(cells.count)
    }

    private static func syncScore(_ sampler: Sampler,
                                  _ geometry: Geometry,
                                  _ cells: [((Double, Double), Bool)]) -> Double {
        syncScoreCoarse(sampler, geometry, cells)
            + syncScoreFine(sampler, geometry, cells)
    }

    private static func refine(_ sampler: Sampler, _ start: Geometry,
                               _ cells: [((Double, Double), Bool)])
        -> (Geometry, Double) {
        var geometry = start
        var steps = [0.025, 0.025, 0.025, 0.025, 0.03, 0.12, 0.04, 0.04]
        var best = syncScore(sampler, geometry, cells)
        for _ in 0..<60 {
            var improved = false
            for parameter in 0..<8 {
                for sign in [1.0, -1.0] {
                    var candidate = geometry
                    switch parameter {
                    case 0: candidate.cx += sign * steps[parameter] * geometry.radius
                    case 1: candidate.cy += sign * steps[parameter] * geometry.radius
                    case 2: candidate.radius *= 1 + sign * steps[parameter]
                    case 3: candidate.theta += sign * steps[parameter]
                    case 4:
                        candidate.squash = min(1, max(0.55,
                            candidate.squash + sign * steps[parameter]))
                    case 5: candidate.phi += sign * steps[parameter]
                    case 6:
                        candidate.gx = min(0.45, max(-0.45,
                            candidate.gx + sign * steps[parameter]))
                    default:
                        candidate.gy = min(0.45, max(-0.45,
                            candidate.gy + sign * steps[parameter]))
                    }
                    let score = syncScore(sampler, candidate, cells)
                    if score > best + 1e-6 {
                        geometry = candidate
                        best = score
                        improved = true
                    }
                }
            }
            if !improved {
                steps = steps.map { $0 * 0.55 }
                if steps[3] < 0.0007 { break }
            }
        }
        return (geometry, best)
    }

    /// Median blue score on a ring of the given radius around a
    /// cell centre. Sampling a ring, rather than the centre
    /// point, measures how large the particle in the cell is and
    /// is not thrown off by a single sample point. Each
    /// sample point goes through the same geometry transform as
    /// the centre, so rotation, squash and perspective in a
    /// camera photo are accounted for.
    private static func bandScore(_ sampler: Sampler,
                                  _ geometry: Geometry,
                                  _ point: (Double, Double),
                                  _ bandRadius: Double) -> Double {
        var values: [Double] = []
        for step in 0..<8 {
            let angle = Double(step) * Double.pi / 4
            let (x, y) = transform(
                (point.0 + bandRadius * cos(angle),
                 point.1 + bandRadius * sin(angle)), geometry)
            values.append(sampler.raw(x, y))
        }
        values.sort()
        return (values[3] + values[4]) / 2
    }

    /// Votes to frame bytes, checking the magic, version, count
    /// and CRC. If the CRC fails, the least certain bits are
    /// flipped — singly, then in pairs among the weakest — and
    /// rechecked, which recovers a frame that blur, shrinking
    /// or JPEG compression left one or two bits short.
    private static func frameFromVotes(_ votes: [Double],
                                       version: UInt8,
                                       count: Int,
                                       recoverHeader: Bool = false)
        -> Decoded? {
        let frameBytes = votes.count / 8
        func valid(_ bytes: [UInt8]) -> Bool {
            bytes[0] == 0x50 && bytes[1] == 0x44
                && bytes[2] == version && Int(bytes[3]) == count
                && crc16(Array(bytes.dropLast(2)))
                    == UInt16(bytes[frameBytes - 2]) << 8
                        | UInt16(bytes[frameBytes - 1])
        }
        var bytes = [UInt8](repeating: 0, count: frameBytes)
        for i in 0..<votes.count where votes[i] > 0 {
            bytes[i / 8] |= UInt8(1 << (7 - i % 8))
        }
        if !valid(bytes) {
            // Normally only search flips when the header
            // already reads correctly, so a frame of a
            // different length or version is never flipped
            // into a false match. The recovery pass, run
            // after every plain reading has failed, also
            // flips the weakest header bits: the magic,
            // version, count and CRC together still have to
            // match exactly, so a wrong frame cannot be
            // flipped into a false one.
            if !recoverHeader {
                guard bytes[0] == 0x50, bytes[1] == 0x44,
                      bytes[2] == version,
                      Int(bytes[3]) == count else { return nil }
            }
            let weakest = votes.indices
                .sorted { abs(votes[$0]) < abs(votes[$1]) }
            var candidates: [[Int]] = weakest.prefix(16).map { [$0] }
            let pairPool = Array(weakest.prefix(16))
            for i in 0..<pairPool.count {
                for j in (i + 1)..<pairPool.count {
                    candidates.append([pairPool[i], pairPool[j]])
                }
            }
            if recoverHeader {
                let triplePool = Array(weakest.prefix(12))
                for i in 0..<triplePool.count {
                    for j in (i + 1)..<triplePool.count {
                        for k in (j + 1)..<triplePool.count {
                            candidates.append(
                                [triplePool[i], triplePool[j],
                                 triplePool[k]])
                        }
                    }
                }
            }
            var recovered: [UInt8]?
            for flips in candidates {
                var candidate = bytes
                for i in flips {
                    candidate[i / 8] ^= UInt8(1 << (7 - i % 8))
                }
                if valid(candidate) {
                    recovered = candidate
                    break
                }
            }
            guard let recovered else { return nil }
            bytes = recovered
        }
        let indices = (0..<count).filter {
            bytes[5 + $0 / 8] >> UInt8($0 % 8) & 1 == 1
        }
        return Decoded(indices: indices, count: count,
                       listHash: bytes[4])
    }

    private static func tryDecode(_ sampler: Sampler,
                                  _ geometry: Geometry) -> Decoded? {
        // Sync statistics per sampling band, from the known
        // large particles and the known empty sync cells. These
        // calibrate each band against the particle colour and
        // the photo's exposure and background.
        var bandOnes: [[Double]] = bandRadii.map { _ in [] }
        var bandZeros: [[Double]] = bandRadii.map { _ in [] }
        var centreOnes: [Double] = []
        var centreZeros: [Double] = []
        for (point, bit) in syncCells {
            for (band, bandRadius) in bandRadii.enumerated() {
                let value = bandScore(sampler, geometry, point,
                                      bandRadius)
                if bit { bandOnes[band].append(value) }
                else { bandZeros[band].append(value) }
            }
            let centre = centreScore(sampler, geometry, point)
            if bit { centreOnes.append(centre) }
            else { centreZeros.append(centre) }
        }
        guard !centreOnes.isEmpty, !centreZeros.isEmpty else { return nil }
        func mean(_ values: [Double]) -> Double {
            values.reduce(0, +) / Double(values.count)
        }
        func median(_ values: [Double]) -> Double {
            let sorted = values.sorted()
            let middle = sorted.count / 2
            return sorted.count % 2 == 1
                ? sorted[middle]
                : (sorted[middle - 1] + sorted[middle]) / 2
        }
        let bandMean1 = bandOnes.map(mean)
        let bandMean0 = bandZeros.map(mean)
        // Medians, not means: a few sync cells under a
        // decorative grain or a reflection must not move
        // the threshold for every data cell.
        let centreMean1 = median(centreOnes)
        let centreMean0 = median(centreZeros)
        guard bandMean1[0] - bandMean0[0] >= 0.08
                || centreMean1 - centreMean0 >= 0.06 else { return nil }

        // Measured size of the particle in each data cell, as the
        // summed calibrated band scores.
        let sizes: [Double] = dataCells.map { point in
            var total = 0.0
            for (band, bandRadius) in bandRadii.enumerated() {
                let span = bandMean1[band] - bandMean0[band]
                guard span > 0.01 else { continue }
                total += (bandScore(sampler, geometry, point,
                                    bandRadius) - bandMean0[band]) / span
            }
            return total
        }
        // Centre scores, for the flat presence format.
        let centreScores: [Double] = dataCells.map { point in
            centreScore(sampler, geometry, point)
        }
        let order = (0..<capacity).sorted {
            ($0 * 137) % capacity < ($1 * 137) % capacity
        }
        for count in 1...96 {
            let frameBytes = 5 + (count + 7) / 8 + 2
            let frameBitCount = frameBytes * 8

            // Version 2: two bits per cell in the particle size,
            // Gray-coded as 00, 01, 11, 10 for absent, small,
            // medium and large.
            let repetitions2 = capacity * 2 / frameBitCount
            if repetitions2 >= 1 {
                var votes = [Double](repeating: 0, count: frameBitCount)
                for position in 0..<(repetitions2 * frameBitCount) {
                    let size = sizes[order[position / 2]]
                    let evidence: Double
                    if position % 2 == 0 {
                        // High bit: medium and large are 1.
                        evidence = min(abs(size - levelCentres[0]),
                                       abs(size - levelCentres[1]))
                            - min(abs(size - levelCentres[2]),
                                  abs(size - levelCentres[3]))
                    } else {
                        // Low bit: small and medium are 1.
                        evidence = min(abs(size - levelCentres[0]),
                                       abs(size - levelCentres[3]))
                            - min(abs(size - levelCentres[1]),
                                  abs(size - levelCentres[2]))
                    }
                    votes[position % frameBitCount] += evidence
                }
                if let decoded = frameFromVotes(votes, version: 2,
                                                count: count) {
                    return decoded
                }
            }

            // Version 1: flat particles, presence only.
            if let decoded = presenceDecode(
                centreScores: centreScores, order: order,
                centreMean1: centreMean1, centreMean0: centreMean0,
                count: count, recoverHeader: false) {
                return decoded
            }
        }
        // Recovery pass: every plain reading failed, so
        // allow the weakest header bits to flip as well,
        // most plausible preset counts first. The magic,
        // version, count and CRC must still all match.
        for count in (1...96).sorted(
            by: { abs($0 - 64) < abs($1 - 64) }) {
            if let decoded = presenceDecode(
                centreScores: centreScores, order: order,
                centreMean1: centreMean1, centreMean0: centreMean0,
                count: count, recoverHeader: true) {
                return decoded
            }
        }
        return nil
    }

    /// Presence-format decoding for one preset count.
    /// Evidence from each cell is clipped, so one cell
    /// under a reflection or a decorative grain cannot
    /// outvote the repetitions. Cells past the last full
    /// repetition carry the start of the frame again and
    /// count as extra votes, after the plain reading.
    private static func presenceDecode(
        centreScores: [Double], order: [Int],
        centreMean1: Double, centreMean0: Double,
        count: Int, recoverHeader: Bool) -> Decoded? {
        let frameBytes = 5 + (count + 7) / 8 + 2
        let frameBitCount = frameBytes * 8
        let repetitions = capacity / frameBitCount
        guard repetitions >= 1,
              centreMean1 - centreMean0 >= 0.06 else { return nil }
        let threshold = (centreMean1 + centreMean0) / 2
        let span = centreMean1 - centreMean0
        func votes(through end: Int) -> [Double] {
            var result = [Double](
                repeating: 0, count: frameBitCount)
            for position in 0..<end {
                let evidence = (centreScores[order[position]]
                    - threshold) / span
                result[position % frameBitCount]
                    += min(1.5, max(-1.5, evidence))
            }
            return result
        }
        if !recoverHeader,
           let decoded = frameFromVotes(
            votes(through: repetitions * frameBitCount),
            version: 1, count: count) {
            return decoded
        }
        return frameFromVotes(
            votes(through: capacity), version: 1, count: count,
            recoverHeader: recoverHeader)
    }

    /// Centre, size, squash and tilt estimated from the
    /// strongly blue pixels, weighted by blueness, so a
    /// camera photo taken at an angle still starts close
    /// enough for the sync search. The threshold sits above
    /// decorative grains and glow, so mostly the
    /// information pixels themselves vote.
    static func momentsInitial(_ sampler: Sampler)
        -> (Double, Double, Double, Double, Double)? {
        var weight = 0.0
        var sumX = 0.0, sumY = 0.0
        var points: [(Double, Double, Double)] = []
        var y = 0
        while y < sampler.height {
            var x = 0
            while x < sampler.width {
                let value = sampler.raw(Double(x), Double(y))
                if value > 0.25 {
                    let w = value * value
                    points.append((Double(x), Double(y), w))
                    weight += w
                    sumX += Double(x) * w
                    sumY += Double(y) * w
                }
                x += 2
            }
            y += 2
        }
        guard points.count >= 80, weight > 0 else { return nil }
        let cx = sumX / weight
        let cy = sumY / weight
        var sxx = 0.0, syy = 0.0, sxy = 0.0
        for point in points {
            let dx = point.0 - cx, dy = point.1 - cy
            sxx += point.2 * dx * dx
            syy += point.2 * dy * dy
            sxy += point.2 * dx * dy
        }
        sxx /= weight; syy /= weight; sxy /= weight
        let trace = sxx + syy
        let disc = sqrt(max(0, (sxx - syy) * (sxx - syy) / 4 + sxy * sxy))
        let lambdaMax = trace / 2 + disc
        let lambdaMin = max(1, trace / 2 - disc)
        let phi = 0.5 * atan2(2 * sxy, sxx - syy)
        return (cx, cy, 2 * sqrt(lambdaMax),
                sqrt(lambdaMin / lambdaMax), phi)
    }

    static func makeSampler(_ image: UIImage) -> Sampler? {
        // Redraw upright (camera photos carry an orientation) and
        // downscale only to 2400 on the long side. The
        // earlier 1600 threw away sensor pixels the fine
        // background code needs when the sending screen
        // fills only part of the capture; the search
        // samples the same number of points either way.
        let longest = max(image.size.width, image.size.height)
        guard longest > 0 else { return nil }
        let scale = min(1, 2400 / longest)
        let size = CGSize(width: max(1, image.size.width * scale),
                          height: max(1, image.size.height * scale))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let upright = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        guard let cgImage = upright.cgImage else { return nil }
        let width = cgImage.width, height = cgImage.height
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        guard let context = CGContext(
            data: &bytes, width: width, height: height,
            bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        context.draw(cgImage, in: CGRect(x: 0, y: 0,
                                         width: width, height: height))
        return Sampler(width: width, height: height, bytes: bytes)
    }

    /// Reads the older blue-particle pattern. With an
    /// expected centre and radius from the live camera
    /// guide circle, the search starts there at small
    /// tilts only, so live frames can be checked
    /// continuously; without them, the whole photo is
    /// searched as before.
    static func decode(
        _ image: UIImage,
        expectedCenter: CGPoint? = nil,
        expectedRadiusFraction: CGFloat? = nil) -> Decoded? {
        guard let sampler = makeSampler(image) else { return nil }
        let cells = syncCells
        // Starting geometries: the weighted blue moments at
        // three radii, where the camera guide circle puts
        // the pattern in a capture, and the image centre at
        // two sizes. The earlier reader tried one moments
        // estimate and the image centre only; when the
        // estimate was a few percent off in centre or
        // radius, every rotation scored near zero and the
        // refinement never found the pattern.
        var initials: [(Double, Double, Double, Double, Double)] = []
        let live = expectedCenter != nil
            && expectedRadiusFraction != nil
        if let expectedCenter, let expectedRadiusFraction {
            let cx = Double(expectedCenter.x)
                * Double(sampler.width)
            let cy = Double(expectedCenter.y)
                * Double(sampler.height)
            let radius = Double(expectedRadiusFraction)
                * Double(sampler.width)
            for scale in [0.92, 1.0, 1.08] {
                initials.append((cx, cy, radius * scale, 1, 0))
            }
        }
        if let moments = momentsInitial(sampler) {
            initials.append(moments)
            if !live {
                initials.append((moments.0, moments.1,
                                 moments.2 * 0.92, 1, 0))
                initials.append((moments.0, moments.1,
                                 moments.2 * 1.06, 1, 0))
            }
        }
        if !live {
            initials.append((Double(sampler.width) / 2,
                             Double(sampler.height) * 0.36,
                             Double(sampler.width) * 0.25, 1, 0))
            initials.append((Double(sampler.width) / 2,
                             Double(sampler.height) / 2,
                             Double(min(sampler.width, sampler.height)) * 0.34,
                             1, 0))
            initials.append((Double(sampler.width) / 2,
                             Double(sampler.height) / 2,
                             Double(min(sampler.width, sampler.height)) * 0.44,
                             1, 0))
        }
        for mirror in [false, true] {
            // Score every starting geometry over all
            // rotations with the coarse score, keep the
            // strongest peaks across all of them, and refine
            // those. A peak from the right neighbourhood
            // outscores every wrong one by a wide margin.
            var candidates: [(Double, Geometry)] = []
            for (cx, cy, radius, squash, phi) in initials {
                let variants = [(squash, phi), (1.0, 0.0)]
                var seen = Set<String>()
                for (variantSquash, variantPhi) in variants {
                    let key = "\(Int(variantSquash * 100))-\(Int(variantPhi * 100))"
                    guard seen.insert(key).inserted else { continue }
                    var scored: [(Double, Int)] = []
                    let rotations = live
                        ? Array(stride(from: -18, through: 18,
                                       by: 3))
                        : Array(stride(from: 0, to: 360, by: 2))
                    for degree in rotations {
                        let geometry = Geometry(
                            cx: cx, cy: cy, radius: radius,
                            theta: Double(degree) * Double.pi / 180,
                            squash: variantSquash, phi: variantPhi,
                            mirror: mirror)
                        scored.append(
                            (syncScoreCoarse(sampler, geometry, cells),
                             degree))
                    }
                    scored.sort { $0.0 > $1.0 }
                    var peaks: [Int] = []
                    for (score, degree) in scored {
                        if peaks.allSatisfy({
                            min(abs(degree - $0), 360 - abs(degree - $0)) > 10
                        }) {
                            peaks.append(degree)
                            candidates.append((score, Geometry(
                                cx: cx, cy: cy, radius: radius,
                                theta: Double(degree) * Double.pi / 180,
                                squash: variantSquash, phi: variantPhi,
                                mirror: mirror)))
                        }
                        if peaks.count >= 3 { break }
                    }
                }
            }
            candidates.sort { $0.0 > $1.0 }
            var seen = Set<String>()
            var refined = 0
            for (_, start) in candidates {
                let key = "\(Int(start.cx / 20))-\(Int(start.cy / 20))"
                    + "-\(Int(start.radius / 20))"
                    + "-\(Int(start.theta * 180 / Double.pi / 10))"
                    + "-\(Int(start.squash * 100))"
                    + "-\(Int(start.phi * 100))"
                guard seen.insert(key).inserted else { continue }
                refined += 1
                if refined > (live ? 6 : 14) { break }
                let (geometry, _) = refine(sampler, start, cells)
                if let decoded = tryDecode(sampler, geometry) {
                    return decoded
                }
            }
        }
        return nil
    }
}

/// The code carried in the fine background pixels behind
/// the turning sphere.
///
/// The background rectangle fixed to the sphere is divided
/// into 128 by 214 pixels. Each pixel carries two bits in
/// two chrominance axes of matched luminance — red against
/// blue, and green against magenta — at a strength a person
/// can barely pick out against the backdrop. The sign of
/// each axis is steady and only its strength breathes
/// gently between frames, so the layer does not flicker
/// and a camera still recovers the same sign however its
/// exposure falls across frames. This follows the
/// mechanism of Apple's invisible optical label patent
/// (US 9,022,291): opposing colours, constant luminance,
/// embedded in the background of a moving image.
///
/// Known pilot pixels are spread over the whole rectangle.
/// A camera reader finds the sphere, maps the rectangle
/// from it, aligns itself on the pilots, and calibrates
/// each axis against them, so exposure and white balance
/// cancel. The alignment peak is only about one fine
/// pixel wide, so the reader searches centre, size and
/// tilt on a fine grid around each starting geometry
/// instead of trusting a coarse estimate: a starting
/// radius a few percent off otherwise scores the same
/// as noise and no hill climb finds the peak. That is
/// what made even a screenshot of the whole sending
/// screen unreadable. Measurements whose colour is far
/// more saturated than the faint tint — a blue grain
/// turning in front — are treated as covered and left
/// out, instead of voting with a strong wrong sign.
///
/// The header is repeated seven times. A data bit is
/// repeated as many times as the chunk leaves room
/// for, from three for the longest chunk to nine for a
/// typical settings code, in places ordered from the
/// clearest background — outside the sphere and the
/// panels — to the most covered, and spread out within
/// each band. Forty-eight parity bytes ride with the
/// data: the least reliable bytes are treated as
/// erasures and solved back from the parity, so a
/// handful of covered or compressed bytes cannot take
/// the code. A CRC must still match before anything
/// is restored. One chunk holds 2,123 bytes of the
/// code. Longer codes cycle through chunks for a
/// reader that collects frames; one camera still
/// carries one whole chunk. Captures of the earlier
/// three-repetition form are still read.
enum TemporalPixelCode {
    static let columns = 128
    static let rows = 214
    static let repetitions = 3
    static let headerRepetitions = 7
    /// Parity bytes after the data in each chunk, used
    /// to solve back the least reliable bytes.
    static let parityByteCount = 48
    /// The background rectangle in sphere radii, shared by
    /// the drawing and the camera reader.
    static let codeWidthInRadii = 2.15
    static let codeHeightInRadii = 3.6
    static let codeCenterYOffsetInRadii = 0.3
    /// Mean strength of the layer, and the two breathing
    /// phases around it. The sign never changes.
    /// Raised from a mean of 24: on the always-light
    /// sending screen the colour difference has to
    /// survive another camera's exposure, tone mapping
    /// and chroma subsampling, and the extra strength
    /// is what keeps the sign readable at guide-circle
    /// distance. It stays a faint tint a person has to
    /// look for, with no flicker: the sign is steady
    /// and only the strength breathes.
    static let meanAlpha = 32.0
    static func phaseAlpha(_ phase: Int) -> Double {
        phase == 0 ? 36 : 28
    }

    static var cellCount: Int { columns * rows }
    static var slotCount: Int { cellCount * 2 }
    /// Magic, version, index, count and a two-byte length.
    private static let headerBytes = 9
    private static var headerSlotCount: Int {
        headerBytes * 8 * headerRepetitions
    }
    static var dataCapacity: Int {
        dataSlots.count / repetitions / 8 - 2
            - parityByteCount
    }

    /// How many times each data bit is repeated for a
    /// chunk whose data, parity and CRC take this many
    /// bits. Short chunks use the room they leave for
    /// more copies instead of balanced filler, which is
    /// what makes a typical settings code survive
    /// grains, panels and camera compression.
    static func dataRepetitions(
        forDataBitCount bitCount: Int) -> Int {
        guard bitCount > 0 else { return repetitions }
        return min(9, max(repetitions,
                          dataSlots.count / bitCount))
    }

    private static func hash64(_ value: UInt64) -> UInt64 {
        var z = value &+ 0x9E37_79B9_7F4A_7C15
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// Centre of a cell in sphere radii.
    static func cellCenter(_ cell: Int) -> (Double, Double) {
        let column = cell % columns
        let row = cell / columns
        return (
            -codeWidthInRadii / 2
                + (Double(column) + 0.5) * codeWidthInRadii
                    / Double(columns),
            codeCenterYOffsetInRadii - codeHeightInRadii / 2
                + (Double(row) + 0.5) * codeHeightInRadii
                    / Double(rows))
    }

    /// How clear a cell's background is expected to be on
    /// the sending screen: outside the sphere and the
    /// panels is clearest, under the turning grains is
    /// covered, and under the status panel is worst.
    static func quality(cell: Int) -> Double {
        let (x, y) = cellCenter(cell)
        if abs(x) < 0.92, y > 1.5, y < 2.4 { return 0.05 }
        if abs(x) < 0.75, y < -1.32 { return 0.35 }
        let distance = sqrt(x * x + y * y)
        if distance < 1 { return 0.30 }
        if distance < 1.12 { return 0.65 }
        return 1
    }

    private static func qualityTier(cell: Int) -> Int {
        let quality = quality(cell: cell)
        if quality >= 0.99 { return 0 }
        if quality >= 0.6 { return 1 }
        if quality >= 0.25 { return 2 }
        return 3
    }

    /// Known pixels spread over the rectangle, one axis
    /// at a time, for alignment and calibration.
    static let pilotSlots: [Int] = {
        var slots: [Int] = []
        var cell = 0
        var turn = 0
        while cell < cellCount {
            slots.append(cell * 2 + turn % 2)
            cell += 13
            turn += 1
        }
        return slots
    }()

    static func pilotBit(slot: Int) -> Bool {
        hash64(UInt64(slot) &+ 0x51AB_3C9D_27E4_F608) >> 63 == 1
    }

    /// Every non-pilot slot, clearest background first and
    /// spread out within each band, so the copies of one
    /// bit land far apart and the first copy sits in the
    /// clearest background available.
    private static let orderedSlots: [Int] = {
        let pilots = Set(pilotSlots)
        return (0..<slotCount)
            .filter { !pilots.contains($0) }
            .map { slot in
                (tier: qualityTier(cell: slot / 2),
                 hash: hash64(UInt64(slot)
                              &+ 0x6A09_E667_F3BC_C909),
                 slot: slot)
            }
            .sorted {
                $0.tier != $1.tier
                    ? $0.tier < $1.tier : $0.hash < $1.hash
            }
            .map { $0.slot }
    }()

    static let headerSlots: [Int] =
        Array(orderedSlots.prefix(headerSlotCount))
    static let dataSlots: [Int] =
        Array(orderedSlots.dropFirst(headerSlotCount))

    static func chunks(for text: String) -> [[UInt8]] {
        let payload = [UInt8](text.utf8)
        guard payload.count <= dataCapacity * 65535 else { return [] }
        let count = max(1, (payload.count + dataCapacity - 1)
                        / dataCapacity)
        return (0..<count).map { index in
            let start = index * dataCapacity
            let end = min(payload.count, start + dataCapacity)
            let data = Array(payload[start..<end])
            var chunk: [UInt8] = [
                0x50, 0x57, 4,
                UInt8(index >> 8), UInt8(index & 0xFF),
                UInt8(count >> 8), UInt8(count & 0xFF),
                UInt8(data.count >> 8), UInt8(data.count & 0xFF),
            ]
            chunk += data
            chunk += parityBytes(for: data)
            let crc = ParticleCode.crc16(chunk)
            chunk += [UInt8(crc >> 8), UInt8(crc & 0xFF)]
            return chunk
        }
    }

    // MARK: Parity

    /// GF(256) tables for the parity bytes. Each parity
    /// byte is a fixed pseudo-random combination of all
    /// the data bytes, so any set of erased data bytes
    /// up to the number of surviving parity equations
    /// can be solved back by Gaussian elimination,
    /// whatever the chunk length.
    private static let gfExp: [UInt8] = {
        var table = [UInt8](repeating: 0, count: 512)
        var value = 1
        for index in 0..<255 {
            table[index] = UInt8(value)
            value <<= 1
            if value & 0x100 != 0 { value ^= 0x11D }
        }
        for index in 255..<512 {
            table[index] = table[index - 255]
        }
        return table
    }()
    private static let gfLog: [Int] = {
        var table = [Int](repeating: 0, count: 256)
        var value = 1
        for index in 0..<255 {
            table[value] = index
            value <<= 1
            if value & 0x100 != 0 { value ^= 0x11D }
        }
        return table
    }()

    private static func gfMultiply(
        _ a: UInt8, _ b: UInt8) -> UInt8 {
        if a == 0 || b == 0 { return 0 }
        return gfExp[gfLog[Int(a)] + gfLog[Int(b)]]
    }

    private static func gfDivide(
        _ a: UInt8, _ b: UInt8) -> UInt8 {
        if a == 0 { return 0 }
        return gfExp[(gfLog[Int(a)] - gfLog[Int(b)] + 255) % 255]
    }

    private static func parityCoefficient(
        row: Int, column: Int) -> UInt8 {
        let value = UInt8(truncatingIfNeeded: hash64(
            0xA076_1D64_78BD_642F
                ^ (UInt64(row) << 32) ^ UInt64(column)))
        return value == 0 ? 1 : value
    }

    private static func parityBytes(
        for data: [UInt8]) -> [UInt8] {
        (0..<parityByteCount).map { row in
            var result: UInt8 = 0
            for (column, byte) in data.enumerated() {
                result ^= gfMultiply(
                    parityCoefficient(row: row, column: column),
                    byte)
            }
            return result
        }
    }

    /// Solves erased data bytes back from the parity.
    /// `body` is data followed by parity, as read;
    /// `erased` holds data indices treated as unknown
    /// and `unusableRows` parity rows whose own byte
    /// was among the least reliable, so their equation
    /// cannot be trusted. Returns the repaired data,
    /// or nil when the surviving equations do not
    /// determine it; the caller still checks the CRC.
    private static func repairingErasures(
        body: [UInt8], length: Int,
        erased: [Int], unusableRows: Set<Int>) -> [UInt8]? {
        guard body.count >= length + parityByteCount
        else { return nil }
        var data = Array(body[0..<length])
        let unknownCount = erased.count
        if unknownCount == 0 { return data }
        let usableRows = (0..<parityByteCount)
            .filter { !unusableRows.contains($0) }
        guard usableRows.count >= unknownCount else {
            return nil
        }
        let erasedSet = Set(erased)
        // A random combination matrix is invertible with
        // overwhelming probability; if one choice of
        // rows is not, the next choice is tried.
        for rowStart in 0...(usableRows.count - unknownCount) {
            var matrix: [[UInt8]] = []
            var rhs: [UInt8] = []
            for row in usableRows[
                rowStart..<(rowStart + unknownCount)] {
                matrix.append(erased.map {
                    parityCoefficient(row: row, column: $0)
                })
                var known: UInt8 = 0
                for column in 0..<length
                where !erasedSet.contains(column) {
                    known ^= gfMultiply(
                        parityCoefficient(
                            row: row, column: column),
                        data[column])
                }
                rhs.append(body[length + row] ^ known)
            }
            var solved = true
            for column in 0..<unknownCount {
                guard let pivot = (column..<unknownCount)
                    .first(where: { matrix[$0][column] != 0 })
                else {
                    solved = false
                    break
                }
                if pivot != column {
                    matrix.swapAt(pivot, column)
                    rhs.swapAt(pivot, column)
                }
                let inverse = gfDivide(1, matrix[column][column])
                for index in column..<unknownCount {
                    matrix[column][index] = gfMultiply(
                        matrix[column][index], inverse)
                }
                rhs[column] = gfMultiply(rhs[column], inverse)
                for row in 0..<unknownCount
                where row != column
                    && matrix[row][column] != 0 {
                    let factor = matrix[row][column]
                    for index in column..<unknownCount {
                        matrix[row][index] ^= gfMultiply(
                            factor, matrix[column][index])
                    }
                    rhs[row] ^= gfMultiply(factor, rhs[column])
                }
            }
            if solved {
                for (index, column) in erased.enumerated() {
                    data[column] = rhs[index]
                }
                return data
            }
        }
        return nil
    }

    private static func bits(of bytes: [UInt8]) -> [Bool] {
        var bits: [Bool] = []
        bits.reserveCapacity(bytes.count * 8)
        for byte in bytes {
            for shift in stride(from: 7, through: 0, by: -1) {
                bits.append(byte >> UInt8(shift) & 1 == 1)
            }
        }
        return bits
    }

    /// The bit in every slot for one chunk. Unused slots
    /// carry balanced pseudo-random bits, so the layer
    /// looks the same whatever the code is.
    static func slotBits(for chunk: [UInt8]) -> [Bool] {
        var slots = (0..<slotCount).map {
            hash64(UInt64($0) &+ 0x1234_5678_9ABC_DEF0) >> 63 == 1
        }
        for slot in pilotSlots {
            slots[slot] = pilotBit(slot: slot)
        }
        guard chunk.count >= headerBytes + 2 else { return slots }
        let headerBits = bits(of: Array(chunk[0..<headerBytes]))
        for copy in 0..<headerRepetitions {
            for (offset, bit) in headerBits.enumerated() {
                let position = copy * headerBits.count + offset
                if position < headerSlots.count {
                    slots[headerSlots[position]] = bit
                }
            }
        }
        let dataBits = bits(of: Array(chunk[headerBytes...]))
        // Earlier chunks repeat every bit three times;
        // current chunks use all the room they leave.
        let copies = chunk[2] >= 4
            ? dataRepetitions(forDataBitCount: dataBits.count)
            : repetitions
        for copy in 0..<copies {
            for (offset, bit) in dataBits.enumerated() {
                let position = copy * dataBits.count + offset
                if position < dataSlots.count {
                    slots[dataSlots[position]] = bit
                }
            }
        }
        return slots
    }

    /// The two axis values of every cell for one chunk, as
    /// a perfect camera would measure them: one or minus
    /// one. The automatic tests corrupt copies of this to
    /// stand in for grains covering the background.
    static func softValues(for chunk: [UInt8])
        -> (a: [Double], b: [Double]) {
        let slots = slotBits(for: chunk)
        var a: [Double] = []
        var b: [Double] = []
        a.reserveCapacity(cellCount)
        b.reserveCapacity(cellCount)
        for cell in 0..<cellCount {
            a.append(slots[cell * 2] ? 1 : -1)
            b.append(slots[cell * 2 + 1] ? 1 : -1)
        }
        return (a, b)
    }

    /// One breathing phase of the background layer as a
    /// bitmap of exactly columns by rows pixels, to be
    /// scaled up without smoothing. The four colours are
    /// premultiplied at the phase strength and matched in
    /// luminance, so no pixel is brighter or darker than
    /// another; only its faint tint differs.
    static func overlayImage(for chunk: [UInt8],
                             phase: Int) -> CGImage? {
        let slots = slotBits(for: chunk)
        let alpha = phaseAlpha(phase)
        var pixels = [UInt8](repeating: 0,
                              count: columns * rows * 4)
        for cell in 0..<cellCount {
            let a = slots[cell * 2] ? 1.0 : -1.0
            let b = slots[cell * 2 + 1] ? 1.0 : -1.0
            let red = 128 + 60 * a - 60 * b
            let green = 128 - 19 * a + 42 * b
            let blue = 128 - 60 * a - 60 * b
            let offset = cell * 4
            pixels[offset] = UInt8(
                (red * alpha / 255).rounded())
            pixels[offset + 1] = UInt8(
                (green * alpha / 255).rounded())
            pixels[offset + 2] = UInt8(
                (blue * alpha / 255).rounded())
            pixels[offset + 3] = UInt8(alpha)
        }
        guard let context = CGContext(
            data: &pixels, width: columns, height: rows,
            bitsPerComponent: 8, bytesPerRow: columns * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        return context.makeImage()
    }

    /// Decodes one chunk from measured axis values, one
    /// per cell. The pilots calibrate each axis, so the
    /// values may arrive at any exposure or white balance
    /// as long as the signs survive. Covered copies are
    /// clipped and outvoted by the clear ones, and the
    /// weakest bits are flipped in turn if the CRC is a
    /// few bits short.
    /// Every set of up to `maxFlips` indices from a
    /// pool, smallest sets first, for the weakest-bit
    /// recovery in the decoder.
    private static func flipCandidates(
        pool: [Int], maxFlips: Int) -> [[Int]] {
        var result: [[Int]] = []
        func build(start: Int, current: [Int], size: Int) {
            if current.count == size {
                result.append(current)
                return
            }
            guard start < pool.count else { return }
            for index in start..<pool.count {
                if pool.count - index < size - current.count {
                    break
                }
                build(start: index + 1,
                      current: current + [pool[index]],
                      size: size)
            }
        }
        for size in 1...max(1, maxFlips) {
            build(start: 0, current: [], size: size)
        }
        return result
    }

    static func chunk(fromSoftA softA: [Double],
                      softB: [Double])
        -> (index: Int, count: Int, data: [UInt8])? {
        guard softA.count >= cellCount,
              softB.count >= cellCount else { return nil }
        var soft = [Double](repeating: 0, count: slotCount)
        for cell in 0..<cellCount {
            soft[cell * 2] = softA[cell]
            soft[cell * 2 + 1] = softB[cell]
        }
        // Calibrate each axis against its clear-background
        // pilots: midpoint and scale from the known plus
        // and minus pixels, away from the grains' bias.
        for axis in 0..<2 {
            var plus: [Double] = []
            var minus: [Double] = []
            for slot in pilotSlots
            where slot % 2 == axis
                && quality(cell: slot / 2) >= 0.65 {
                if pilotBit(slot: slot) {
                    plus.append(soft[slot])
                } else {
                    minus.append(soft[slot])
                }
            }
            guard plus.count > 40, minus.count > 40 else {
                return nil
            }
            func median(_ values: [Double]) -> Double {
                let sorted = values.sorted()
                return sorted[sorted.count / 2]
            }
            let plusMedian = median(plus)
            let minusMedian = median(minus)
            let scale = (plusMedian - minusMedian) / 2
            guard scale > 0.12 else { return nil }
            let midpoint = (plusMedian + minusMedian) / 2
            for cell in 0..<cellCount {
                let slot = cell * 2 + axis
                soft[slot] = (soft[slot] - midpoint) / scale
            }
        }
        func votes(slots: [Int], copies: Int,
                   bitCount: Int) -> [Double] {
            var result = [Double](repeating: 0, count: bitCount)
            for copy in 0..<copies {
                for offset in 0..<bitCount {
                    let position = copy * bitCount + offset
                    guard position < slots.count else { break }
                    let slot = slots[position]
                    let cellQuality = quality(cell: slot / 2)
                    result[offset] += cellQuality * cellQuality
                        * min(1, max(-1, soft[slot]))
                }
            }
            return result
        }
        func bytes(from votes: [Double]) -> [UInt8] {
            var bytes = [UInt8](repeating: 0,
                                 count: votes.count / 8)
            for index in votes.indices where votes[index] > 0 {
                bytes[index / 8] |= UInt8(1 << (7 - index % 8))
            }
            return bytes
        }
        func headerIsValid(_ header: [UInt8]) -> Bool {
            guard header.count == headerBytes,
                  header[0] == 0x50, header[1] == 0x57,
                  header[2] == 3 || header[2] == 4
            else { return false }
            let index = Int(header[3]) << 8 | Int(header[4])
            let count = Int(header[5]) << 8 | Int(header[6])
            let length = Int(header[7]) << 8 | Int(header[8])
            // The earlier form carried no parity, so its
            // chunks could hold a little more data.
            let capacity = header[2] == 4
                ? dataCapacity
                : dataSlots.count / repetitions / 8 - 2
            return count > 0 && index < count
                && length <= capacity
        }
        let headerVotes = votes(
            slots: headerSlots, copies: headerRepetitions,
            bitCount: headerBytes * 8)
        var header = bytes(from: headerVotes)
        if !headerIsValid(header) {
            // Flip the weakest header bits, singly and in
            // pairs, and keep only a header that reads
            // exactly; the data CRC still has to match.
            let weakest = headerVotes.indices
                .sorted { abs(headerVotes[$0])
                    < abs(headerVotes[$1]) }
            let candidates = flipCandidates(
                pool: Array(weakest.prefix(14)), maxFlips: 3)
            var recovered: [UInt8]?
            for flips in candidates {
                var candidate = header
                for flip in flips {
                    candidate[flip / 8] ^=
                        UInt8(1 << (7 - flip % 8))
                }
                if headerIsValid(candidate) {
                    recovered = candidate
                    break
                }
            }
            guard let recovered else { return nil }
            header = recovered
        }
        let index = Int(header[3]) << 8 | Int(header[4])
        let count = Int(header[5]) << 8 | Int(header[6])
        let length = Int(header[7]) << 8 | Int(header[8])
        let parityCount = header[2] == 4 ? parityByteCount : 0
        let bodyByteCount = length + parityCount + 2
        let copies = header[2] == 4
            ? dataRepetitions(
                forDataBitCount: bodyByteCount * 8)
            : repetitions
        let dataVotes = votes(
            slots: dataSlots, copies: copies,
            bitCount: bodyByteCount * 8)
        func dataIsValid(_ data: [UInt8]) -> Bool {
            guard data.count == bodyByteCount else {
                return false
            }
            let crc = ParticleCode.crc16(
                header + Array(data[0..<(length + parityCount)]))
            return crc == UInt16(data[length + parityCount]) << 8
                | UInt16(data[length + parityCount + 1])
        }
        var data = bytes(from: dataVotes)
        if !dataIsValid(data), parityCount > 0 {
            // Treat the least reliable bytes as erasures
            // and solve them back from the parity. A
            // parity byte among them simply removes its
            // equation. The CRC still has to match, so a
            // wrong repair is never accepted.
            let reliability = (0..<(length + parityCount)).map {
                byte in
                (0..<8).map {
                    abs(dataVotes[byte * 8 + $0])
                }.min() ?? 0
            }
            let leastReliable = reliability.indices
                .sorted { reliability[$0] < reliability[$1] }
            for erasureCount in
                [parityByteCount, 40, 32, 24, 16]
            where erasureCount <= length + parityCount {
                let chosen = Array(
                    leastReliable.prefix(erasureCount))
                let erased = chosen.filter { $0 < length }
                    .sorted()
                let unusableRows = Set(
                    chosen.filter { $0 >= length }
                        .map { $0 - length })
                guard let repaired = repairingErasures(
                    body: data, length: length,
                    erased: erased,
                    unusableRows: unusableRows)
                else { continue }
                var candidate = data
                candidate.replaceSubrange(
                    0..<length, with: repaired)
                if dataIsValid(candidate) {
                    data = candidate
                    break
                }
            }
        }
        if !dataIsValid(data) {
            let weakest = dataVotes.indices
                .sorted { abs(dataVotes[$0])
                    < abs(dataVotes[$1]) }
            // Up to five of the fourteen weakest bits.
            // A camera frame that is nearly readable
            // usually fails by a handful of bits, and the
            // header and CRC still have to match exactly,
            // so widening the search cannot turn a wrong
            // reading into an accepted one.
            let candidates = flipCandidates(
                pool: Array(weakest.prefix(14)), maxFlips: 5)
            var recovered: [UInt8]?
            for flips in candidates {
                var candidate = data
                for flip in flips {
                    candidate[flip / 8] ^=
                        UInt8(1 << (7 - flip % 8))
                }
                if dataIsValid(candidate) {
                    recovered = candidate
                    break
                }
            }
            guard let recovered else { return nil }
            data = recovered
        }
        return (index, count, Array(data[0..<length]))
    }

    static func assemble(_ chunks: [Int: [UInt8]],
                         count: Int) -> String? {
        guard chunks.count == count else { return nil }
        var data: [UInt8] = []
        for index in 0..<count {
            guard let part = chunks[index] else { return nil }
            data += part
        }
        return String(bytes: data, encoding: .utf8)
    }

    // MARK: Reading a camera capture

    /// What one capture or live frame yielded: the code
    /// when it read exactly, plus the measured axis
    /// values in cell coordinates and how well the pilots
    /// aligned. Live reading keeps the values from
    /// frames that nearly read and adds them together,
    /// so several imperfect frames can make one exact
    /// reading, as in the original pattern reader.
    struct PhotoEvidence {
        var code: String?
        var softA: [Double]
        var softB: [Double]
        var score: Double
    }

    /// Measured axis values at one cell centre. Fine
    /// measurements take a three-by-three neighbourhood
    /// inside the pixel and use a trimmed mean, so a
    /// blue grain turning in front of a few sample
    /// points cannot pull the whole cell with it. Coarse
    /// search measurements keep the wider cross average,
    /// whose basin a starting geometry a few pixels off
    /// can still fall into.
    private static func softAt(
        _ sampler: ParticleCode.Sampler,
        _ geometry: ParticleCode.Geometry,
        _ coefficients: ParticleCode.TransformCoefficients,
        cell: Int, smoothing: Double) -> (Double, Double) {
        let (x, y) = cellCenter(cell)
        let offsets: [(Double, Double)]
        if smoothing <= 0 {
            offsets = [(0, 0)]
        } else if smoothing > 0.006 {
            offsets = [(0, 0), (smoothing, 0),
                       (-smoothing, 0), (0, smoothing),
                       (0, -smoothing)]
        } else {
            offsets = [-smoothing, 0, smoothing].flatMap {
                dy in
                [-smoothing, 0, smoothing].map {
                    dx in (dx, dy)
                }
            }
        }
        // A sample far more saturated than the faint
        // tint can ever be is a blue grain turning in
        // front of the background, not the background
        // itself. Counting it gave covered copies a
        // strong vote for the wrong sign on both axes;
        // leaving covered samples out lets the clear
        // copies decide, and a fully covered cell
        // simply abstains.
        var samples: [(Double, Double, Double)] = []
        samples.reserveCapacity(offsets.count)
        for offset in offsets {
            let (px, py) = ParticleCode.transform(
                (x + offset.0, y + offset.1),
                geometry, coefficients)
            let rgb = sampler.rgb(px, py)
            let spread = max(rgb.0, rgb.1, rgb.2)
                - min(rgb.0, rgb.1, rgb.2)
            if spread <= 52,
               rgb.2 - max(rgb.0, rgb.1) <= 44 {
                samples.append(rgb)
            }
        }
        guard samples.count
                >= max(1, offsets.count / 3) else {
            return (0, 0)
        }
        func channelMean(_ component: Int) -> Double {
            let values = samples.map {
                component == 0 ? $0.0
                    : component == 1 ? $0.1 : $0.2
            }.sorted()
            let kept = values.count >= 5
                ? Array(values.dropFirst().dropLast())
                : values
            return kept.reduce(0, +) / Double(kept.count)
        }
        let red = channelMean(0)
        let green = channelMean(1)
        let blue = channelMean(2)
        // Undo the colour mixing at mean strength. The
        // pilot calibration in the decoder absorbs
        // whatever exposure and white balance did to the
        // overall scale.
        let a = (red - blue) / (120 * meanAlpha / 255)
        let b = ((green - (red + blue) / 2)
                 + 19 * meanAlpha / 255 * a)
            / (102 * meanAlpha / 255)
        return (a, b)
    }

    /// How well the pilots agree with a geometry, weighted
    /// toward the clear background. The right alignment
    /// stands out by a wide margin; a few percent off and
    /// the fine pixels no longer line up.
    private static func pilotScore(
        _ sampler: ParticleCode.Sampler,
        _ geometry: ParticleCode.Geometry,
        stride: Int, smoothing: Double) -> Double {
        let coefficients = ParticleCode.coefficients(
            for: geometry)
        var total = 0.0
        var weight = 0.0
        var position = 0
        while position < pilotSlots.count {
            let slot = pilotSlots[position]
            // Pilots under the sphere or the panel are
            // covered too often to judge alignment by;
            // the clear background pilots carry it.
            guard quality(cell: slot / 2) >= 0.65 else {
                position += stride
                continue
            }
            let soft = softAt(
                sampler, geometry, coefficients,
                cell: slot / 2, smoothing: smoothing)
            let value = slot % 2 == 0 ? soft.0 : soft.1
            let cellWeight = 0.35
                + 0.65 * quality(cell: slot / 2)
            total += cellWeight
                * min(1.4, max(-1.4, value))
                * (pilotBit(slot: slot) ? 1 : -1)
            weight += cellWeight
            position += stride
        }
        return weight > 0 ? total / weight : 0
    }

    /// Hill-climbs the geometry on the pilots, first
    /// with a wide neighbourhood average so the peak has
    /// a basin a starting geometry a few pixels off can
    /// fall into, then with the centre alone so the
    /// optimum sits exactly on the fine pixels.
    private static func refine(
        _ sampler: ParticleCode.Sampler,
        _ start: ParticleCode.Geometry,
        iterationLimit: Int = 60)
        -> (ParticleCode.Geometry, Double) {
        var geometry = start
        var best = pilotScore(
            sampler, geometry, stride: 2, smoothing: 0)
        for (smoothing, stride) in
            [(0.009, 4), (0.0037, 3), (0.0, 2)] {
            // Steps start inside the width of the
            // alignment peak — about one fine pixel —
            // and shrink from there.
            var steps = [0.006, 0.006, 0.006, 0.006,
                         0.01, 0.04, 0.015, 0.015]
            var stageBest = pilotScore(
                sampler, geometry, stride: stride,
                smoothing: smoothing)
            for _ in 0..<iterationLimit {
                var improved = false
                for parameter in 0..<8 {
                    for sign in [1.0, -1.0] {
                        var candidate = geometry
                        switch parameter {
                        case 0:
                            candidate.cx += sign * steps[parameter]
                                * geometry.radius
                        case 1:
                            candidate.cy += sign * steps[parameter]
                                * geometry.radius
                        case 2:
                            candidate.radius *= 1
                                + sign * steps[parameter]
                        case 3:
                            candidate.theta += sign
                                * steps[parameter]
                        case 4:
                            candidate.squash = min(
                                1, max(0.55, candidate.squash
                                       + sign * steps[parameter]))
                        case 5:
                            candidate.phi += sign
                                * steps[parameter]
                        case 6:
                            candidate.gx = min(
                                0.45, max(-0.45, candidate.gx
                                          + sign * steps[parameter]))
                        default:
                            candidate.gy = min(
                                0.45, max(-0.45, candidate.gy
                                          + sign * steps[parameter]))
                        }
                        let score = pilotScore(
                            sampler, candidate, stride: stride,
                            smoothing: smoothing)
                        if score > stageBest + 1e-6 {
                            geometry = candidate
                            stageBest = score
                            improved = true
                        }
                    }
                }
                if !improved {
                    steps = steps.map { $0 * 0.55 }
                    if steps[3] < 0.0005 { break }
                }
            }
            best = pilotScore(
                sampler, geometry, stride: 2, smoothing: 0)
        }
        return (geometry, best)
    }

    /// Removes the slowly varying local bias from one
    /// axis: backdrop gradient, vignetting, a colour
    /// cast, and the blue glow of the sphere itself all
    /// shift neighbouring cells together, while the
    /// code bits around a cell average near zero. Each
    /// cell is judged against the mean of the cells
    /// around it, itself excluded, so those shared
    /// shifts cancel instead of voting.
    private static func locallyNormalized(
        _ values: [Double]) -> [Double] {
        guard values.count >= cellCount else { return values }
        let stride = columns + 1
        var integral = [Double](
            repeating: 0, count: (rows + 1) * stride)
        for row in 0..<rows {
            var rowSum = 0.0
            for column in 0..<columns {
                rowSum += values[row * columns + column]
                integral[(row + 1) * stride + column + 1] =
                    integral[row * stride + column + 1] + rowSum
            }
        }
        func windowSum(row: Int, column: Int,
                       radius: Int) -> (Double, Int) {
            let top = max(0, row - radius)
            let bottom = min(rows - 1, row + radius)
            let left = max(0, column - radius)
            let right = min(columns - 1, column + radius)
            let sum = integral[(bottom + 1) * stride + right + 1]
                - integral[top * stride + right + 1]
                - integral[(bottom + 1) * stride + left]
                + integral[top * stride + left]
            return (sum, (bottom - top + 1) * (right - left + 1))
        }
        var result = [Double](repeating: 0, count: cellCount)
        for row in 0..<rows {
            for column in 0..<columns {
                let cell = row * columns + column
                let (sum, count) = windowSum(
                    row: row, column: column, radius: 4)
                let neighbours = max(1, count - 1)
                let localMean = (sum - values[cell])
                    / Double(neighbours)
                result[cell] = values[cell] - 0.85 * localMean
            }
        }
        return result
    }

    private static func softArrays(
        _ sampler: ParticleCode.Sampler,
        _ geometry: ParticleCode.Geometry,
        smoothing: Double) -> (a: [Double], b: [Double]) {
        let coefficients = ParticleCode.coefficients(
            for: geometry)
        var softA = [Double](repeating: 0, count: cellCount)
        var softB = [Double](repeating: 0, count: cellCount)
        for cell in 0..<cellCount {
            let soft = softAt(
                sampler, geometry, coefficients,
                cell: cell, smoothing: smoothing)
            softA[cell] = soft.0
            softB[cell] = soft.1
        }
        return (locallyNormalized(softA),
                locallyNormalized(softB))
    }

    /// The code in measured axis values, when the
    /// header and CRC check out exactly. Live reading
    /// calls this on values accumulated over frames.
    static func code(fromSoftA softA: [Double],
                     softB: [Double]) -> String? {
        guard let decoded = chunk(fromSoftA: softA,
                                  softB: softB),
              decoded.count == 1, decoded.index == 0,
              let code = String(bytes: decoded.data,
                                encoding: .utf8),
              !code.isEmpty else { return nil }
        return code
    }

    /// Clear-background pilots used by the fine grid
    /// alignment search, with everything the score
    /// needs precomputed so thousands of geometries
    /// can be tried against them.
    private static let alignmentPilots:
        [(x: Double, y: Double, axis: Int,
          sign: Double, weight: Double)] = {
        var pilots: [(Double, Double, Int, Double, Double)] = []
        for (position, slot) in pilotSlots.enumerated()
        where position % 3 == 0
            && quality(cell: slot / 2) >= 0.65 {
            let centre = cellCenter(slot / 2)
            pilots.append((
                centre.0, centre.1, slot % 2,
                pilotBit(slot: slot) ? 1 : -1,
                0.35 + 0.65 * quality(cell: slot / 2)))
        }
        return pilots
    }()

    /// Pilot agreement at one geometry, measured at
    /// the cell centres with covered samples left out.
    /// This is the score whose peak is about one fine
    /// pixel wide.
    private static func alignmentScore(
        _ sampler: ParticleCode.Sampler,
        _ geometry: ParticleCode.Geometry) -> Double {
        let coefficients = ParticleCode.coefficients(
            for: geometry)
        var total = 0.0
        var weight = 0.0
        for pilot in alignmentPilots {
            let (px, py) = ParticleCode.transform(
                (pilot.x, pilot.y), geometry, coefficients)
            let rgb = sampler.rgb(px, py)
            let spread = max(rgb.0, rgb.1, rgb.2)
                - min(rgb.0, rgb.1, rgb.2)
            weight += pilot.weight
            guard spread <= 52,
                  rgb.2 - max(rgb.0, rgb.1) <= 44
            else { continue }
            let a = (rgb.0 - rgb.2) / (120 * meanAlpha / 255)
            let b = ((rgb.1 - (rgb.0 + rgb.2) / 2)
                     + 19 * meanAlpha / 255 * a)
                / (102 * meanAlpha / 255)
            let value = pilot.axis == 0 ? a : b
            total += pilot.weight
                * min(1.4, max(-1.4, value)) * pilot.sign
        }
        return weight > 0 ? total / weight : 0
    }

    /// Searches centre, size and tilt on a fine grid
    /// around one starting geometry. A coarse starting
    /// estimate — blue moments, the guide circle, the
    /// full sending screen — is routinely a few
    /// percent off in size, which puts every pilot on
    /// the wrong fine pixel and scores like noise, so
    /// the peak has to be sampled, not climbed to.
    /// The grid steps are inside the peak's width:
    /// about half a percent in size, a few image
    /// pixels in centre, half a degree in tilt.
    private static func gridAlign(
        _ sampler: ParticleCode.Sampler,
        initial: (Double, Double, Double, Double, Double),
        mirror: Bool, live: Bool)
        -> (Double, ParticleCode.Geometry)? {
        let (cx, cy, radius, squash, phi) = initial
        guard radius > 20 else { return nil }
        // A near-round estimate carries no meaningful
        // tilt axis; only a clearly squashed one does.
        let variants = squash > 0.97
            ? [(1.0, 0.0)] : [(squash, phi), (1.0, 0.0)]
        let scales = live
            ? stride(from: 0.94, through: 1.06, by: 0.02)
            : stride(from: 0.92, through: 1.08, by: 0.01)
        let centreStep = max(2.0, radius * 0.008)
        let tiltDegrees = live
            ? stride(from: -6.0, through: 6.0, by: 1.0)
            : stride(from: -4.0, through: 4.0, by: 0.5)
        var best: (Double, ParticleCode.Geometry)?
        for (variantSquash, variantPhi) in variants {
            for scale in scales {
                for dxSteps in -2...2 {
                    for dySteps in -2...2 {
                        for degrees in tiltDegrees {
                            let geometry =
                                ParticleCode.Geometry(
                                    cx: cx + Double(dxSteps)
                                        * centreStep,
                                    cy: cy + Double(dySteps)
                                        * centreStep,
                                    radius: radius * scale,
                                    theta: degrees
                                        * Double.pi / 180,
                                    squash: variantSquash,
                                    phi: variantPhi,
                                    mirror: mirror)
                            let score = alignmentScore(
                                sampler, geometry)
                            if best == nil
                                || score > (best?.0 ?? 0) {
                                best = (score, geometry)
                            }
                        }
                    }
                }
            }
        }
        return best
    }

    /// Tries aligned geometries at a few measurement
    /// widths — the width that suits a sharp capture
    /// is not the width that suits a blurred or
    /// compressed one — then adds the best few
    /// together, since they measure the same cells
    /// and their noise differs.
    private static func evidence(
        _ sampler: ParticleCode.Sampler,
        from refined: [(Double, ParticleCode.Geometry)])
        -> PhotoEvidence? {
        var aligned: [(score: Double, a: [Double],
                       b: [Double])] = []
        for (score, geometry) in refined {
            for smoothing in [0.0028, 0.0, 0.0045] {
                let soft = softArrays(
                    sampler, geometry,
                    smoothing: smoothing)
                if smoothing == 0.0028 {
                    aligned.append((score, soft.a, soft.b))
                }
                if let code = code(fromSoftA: soft.a,
                                   softB: soft.b) {
                    return PhotoEvidence(
                        code: code, softA: soft.a,
                        softB: soft.b, score: score)
                }
            }
        }
        guard let strongest = aligned.first else {
            return nil
        }
        var combinedA = [Double](
            repeating: 0, count: cellCount)
        var combinedB = [Double](
            repeating: 0, count: cellCount)
        var totalWeight = 0.0
        for entry in aligned.prefix(4)
        where entry.score >= strongest.score * 0.55 {
            let weight = entry.score * entry.score
            totalWeight += weight
            for cell in 0..<cellCount {
                combinedA[cell] += entry.a[cell] * weight
                combinedB[cell] += entry.b[cell] * weight
            }
        }
        guard totalWeight > 0 else { return nil }
        for cell in 0..<cellCount {
            combinedA[cell] /= totalWeight
            combinedB[cell] /= totalWeight
        }
        return PhotoEvidence(
            code: code(fromSoftA: combinedA,
                       softB: combinedB),
            softA: combinedA, softB: combinedB,
            score: strongest.score)
    }

    private static func search(
        _ sampler: ParticleCode.Sampler,
        initials: [(Double, Double, Double, Double, Double)],
        rotations: [Int], mirrors: [Bool],
        refineLimit: Int,
        iterationLimit: Int) -> PhotoEvidence? {
        // Live frames arrive with the guide circle as
        // the starting geometry and a small tilt range;
        // photos may be rotated arbitrarily and fall
        // back to the coarse rotation search below.
        let live = rotations.count < 40
        var bestEvidence: PhotoEvidence?
        for mirror in mirrors {
            // Fine grid alignment around every starting
            // geometry first. This is the path that
            // reads a screenshot of the sending screen
            // and a camera frame aligned to the guide
            // circle, where the sphere is upright and
            // the starting size is a few percent off.
            var gridBest: [(Double, ParticleCode.Geometry)] =
                initials.compactMap {
                    gridAlign(sampler, initial: $0,
                              mirror: mirror, live: live)
                }
            gridBest.sort { $0.0 > $1.0 }
            if let strongest = gridBest.first,
               strongest.0 > 0.12 {
                var refined: [(Double,
                               ParticleCode.Geometry)] = []
                var seenGrid = Set<String>()
                for (_, start) in gridBest.prefix(4) {
                    let key = "\(Int(start.cx / 12))"
                        + "-\(Int(start.cy / 12))"
                        + "-\(Int(start.radius / 12))"
                    guard seenGrid.insert(key).inserted
                    else { continue }
                    let (geometry, score) = refine(
                        sampler, start,
                        iterationLimit: iterationLimit)
                    refined.append((score, geometry))
                    refined.append((
                        alignmentScore(sampler, start),
                        start))
                }
                refined.sort { $0.0 > $1.0 }
                if let found = evidence(
                    sampler, from: refined) {
                    if found.code != nil {
                        return found
                    }
                    if bestEvidence == nil
                        || found.score
                            > (bestEvidence?.score ?? 0) {
                        bestEvidence = found
                    }
                    // A live frame that aligned this well
                    // contributes its values to the
                    // accumulation; hunting rotations it
                    // cannot be at would only slow the
                    // next frame down.
                    if live {
                        return bestEvidence
                    }
                }
            }
            var candidates: [(Double, ParticleCode.Geometry)] = []
            for (cx, cy, radius, squash, phi) in initials {
                let variants = [(squash, phi), (1.0, 0.0)]
                var seen = Set<String>()
                for (variantSquash, variantPhi) in variants {
                    let key = "\(Int(variantSquash * 100))"
                        + "-\(Int(variantPhi * 100))"
                    guard seen.insert(key).inserted else { continue }
                    var scored: [(Double, Int)] = []
                    for degree in rotations {
                        let geometry = ParticleCode.Geometry(
                            cx: cx, cy: cy, radius: radius,
                            theta: Double(degree) * Double.pi / 180,
                            squash: variantSquash, phi: variantPhi,
                            mirror: mirror)
                        scored.append(
                            (pilotScore(sampler, geometry,
                                        stride: 4,
                                        smoothing: 0.009),
                             degree))
                    }
                    scored.sort { $0.0 > $1.0 }
                    var peaks: [Int] = []
                    for (score, degree) in scored {
                        if peaks.allSatisfy({
                            min(abs(degree - $0),
                                360 - abs(degree - $0)) > 10
                        }) {
                            peaks.append(degree)
                            candidates.append(
                                (score, ParticleCode.Geometry(
                                    cx: cx, cy: cy, radius: radius,
                                    theta: Double(degree)
                                        * Double.pi / 180,
                                    squash: variantSquash,
                                    phi: variantPhi,
                                    mirror: mirror)))
                        }
                        if peaks.count >= 3 { break }
                    }
                }
            }
            candidates.sort { $0.0 > $1.0 }
            var seen = Set<String>()
            var refined: [(Double, ParticleCode.Geometry)] = []
            for (_, start) in candidates {
                let key = "\(Int(start.cx / 20))"
                    + "-\(Int(start.cy / 20))"
                    + "-\(Int(start.radius / 20))"
                    + "-\(Int(start.theta * 180 / Double.pi / 10))"
                    + "-\(Int(start.squash * 100))"
                    + "-\(Int(start.phi * 100))"
                guard seen.insert(key).inserted else { continue }
                if refined.count >= refineLimit { break }
                let (geometry, score) = refine(
                    sampler, start,
                    iterationLimit: iterationLimit)
                guard score > 0.08 else { continue }
                refined.append((score, geometry))
            }
            refined.sort { $0.0 > $1.0 }
            if let found = evidence(sampler, from: refined) {
                if found.code != nil {
                    return found
                }
                if bestEvidence == nil
                    || found.score
                        > (bestEvidence?.score ?? 0) {
                    bestEvidence = found
                }
            }
        }
        return bestEvidence
    }

    /// Reads the background code from a photo of the
    /// sending screen, with the evidence behind the
    /// reading. The sphere is found from its blue
    /// grains, the background rectangle is mapped from
    /// it, and the pilots align and calibrate the
    /// reading. Only a reading whose header and CRC
    /// check out exactly returns a code.
    static func decodePhotoEvidence(
        _ image: UIImage) -> PhotoEvidence? {
        guard let sampler = ParticleCode.makeSampler(image)
        else { return nil }
        var initials: [(Double, Double, Double, Double, Double)] = []
        if let moments = ParticleCode.momentsInitial(sampler) {
            // The blue moments overstate the sphere
            // radius, because the shell grains and their
            // perspective vote hardest; the true radius
            // sits near nine tenths of it. The grid
            // search covers the remaining few percent.
            // The squash and tilt from the moments carry
            // over, since a tilted capture moves the far
            // background pixels by far more than one
            // pixel.
            for scale in [0.88, 0.92] {
                initials.append((moments.0, moments.1,
                                 moments.2 * scale,
                                 moments.3, moments.4))
            }
        }
        // The whole sending screen filling the photo —
        // a screenshot, or a capture taken square-on —
        // puts the sphere at a known place: centred
        // across, a little above the middle down, with
        // a radius of 0.465 of the width. This start is
        // exact for a screenshot, which the moments
        // estimate alone never was.
        initials.append((Double(sampler.width) / 2,
                         Double(sampler.height) * 0.42,
                         Double(sampler.width) * 0.465, 1, 0))
        initials.append((Double(sampler.width) / 2,
                         Double(sampler.height) / 2,
                         Double(min(sampler.width,
                                    sampler.height)) * 0.38,
                         1, 0))
        return search(
            sampler, initials: initials,
            rotations: Array(stride(from: 0, to: 360, by: 3)),
            mirrors: [false, true],
            refineLimit: 10, iterationLimit: 60)
    }

    static func decodePhoto(_ image: UIImage) -> String? {
        decodePhotoEvidence(image)?.code
    }

    /// One live camera frame, read continuously while
    /// the camera is pointed at the sending screen. The
    /// guide circle says roughly where the sphere is, so
    /// the search starts there, at a few sizes and small
    /// tilts, instead of hunting the whole frame; that
    /// is what lets reading run frame after frame with
    /// no shutter press. `expectedCenter` is in image
    /// coordinates (0 to 1 across and down) and
    /// `expectedRadiusFraction` is the guide radius as a
    /// fraction of the image width.
    static func decodeLiveFrame(
        _ image: UIImage, expectedCenter: CGPoint,
        expectedRadiusFraction: CGFloat) -> PhotoEvidence? {
        guard let sampler = ParticleCode.makeSampler(image)
        else { return nil }
        let cx = Double(expectedCenter.x) * Double(sampler.width)
        let cy = Double(expectedCenter.y) * Double(sampler.height)
        let radius = Double(expectedRadiusFraction)
            * Double(sampler.width)
        guard radius > 20 else { return nil }
        var initials: [(Double, Double, Double, Double, Double)] = []
        for scale in [0.94, 1.0, 1.06] {
            initials.append((cx, cy, radius * scale, 1, 0))
        }
        if let moments = ParticleCode.momentsInitial(sampler) {
            initials.append((moments.0, moments.1,
                             moments.2 * 0.90,
                             moments.3, moments.4))
        }
        return search(
            sampler, initials: initials,
            rotations: Array(stride(from: -18, through: 18,
                                    by: 3)),
            mirrors: [false, true],
            refineLimit: 6, iterationLimit: 34)
    }
}

/// Live camera reading, in the manner of the original
/// pattern reader: there is no shutter to press. While
/// the camera is pointed at the sending screen, frames
/// are read continuously as video; values from frames
/// that nearly read are added together, and the moment
/// a reading checks out exactly, the guide circle's
/// edge turns green and the screen says it read it,
/// then moves on by itself.
struct CameraPicker: View {
    @Binding var isPresented: Bool
    var onCapture: (UIImage) -> Void

    @StateObject private var reader = LiveCameraReader()
    @State private var successTask: Task<Void, Never>?

    var body: some View {
        GeometryReader { geometry in
            let guide = CameraGuideLayout.rect(
                in: geometry.size,
                safeAreaInsets: geometry.safeAreaInsets)
            ZStack {
                Color.black.ignoresSafeArea()
                CameraPreviewView(session: reader.session)
                    .ignoresSafeArea()
                Circle()
                    .strokeBorder(
                        reader.recognized
                            ? Color.green : Color.white,
                        lineWidth: reader.recognized ? 6 : 4)
                    .frame(width: guide.width,
                           height: guide.height)
                    .position(x: guide.midX, y: guide.midY)
                    .shadow(color: .black.opacity(0.45),
                            radius: 5)
                    .animation(.easeInOut(duration: 0.25),
                               value: reader.recognized)
                    .accessibilityHidden(true)
                VStack(spacing: 6) {
                    if reader.recognized {
                        Label(CL("読み取れたよ", "Got it.",
                                 "已读取。", "Leído."),
                              systemImage:
                                "checkmark.circle.fill")
                            .font(.headline)
                            .foregroundStyle(.green)
                    } else if reader.permissionDenied {
                        Text(CL("カメラの使用が許可されていません。設定で許可してください。",
                                "Camera use is not allowed. Allow it in Settings.",
                                "未允许使用相机。请在设置中允许。",
                                "No se permite usar la cámara. Permítelo en Ajustes."))
                            .font(.headline)
                            .multilineTextAlignment(.center)
                    } else if reader.unavailable {
                        Text(CL("この端末ではカメラを使えません。",
                                "The camera is not available on this device.",
                                "此设备无法使用相机。",
                                "La cámara no está disponible en este dispositivo."))
                            .font(.headline)
                            .multilineTextAlignment(.center)
                    } else {
                        Text(CL("青い円全体が入るようにカメラを向けてください",
                                "Point the camera so the whole blue circle fits inside",
                                "请将相机对准，使整个蓝色圆圈都在框内",
                                "Apunta la cámara para que todo el círculo azul quede dentro"))
                            .font(.headline)
                            .multilineTextAlignment(.center)
                        Text(CL("読み取れたら自動で進みます",
                                "It moves on by itself once it reads",
                                "读取成功后会自动继续",
                                "Avanzará solo cuando lo lea"))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .frame(maxWidth: 560)
                .glassEffect(
                    .regular,
                    in: RoundedRectangle(
                        cornerRadius: 24, style: .continuous))
                .position(
                    x: geometry.size.width / 2,
                    y: max(geometry.safeAreaInsets.top + 44,
                           guide.minY - 52))
                VStack {
                    Spacer(minLength: 0)
                    HStack {
                        Button {
                            cancel()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.headline.weight(.semibold))
                                .frame(width: 52, height: 52)
                                .glassEffect(.regular, in: .circle)
                        }
                        .accessibilityLabel(L("キャンセル"))
                        Spacer(minLength: 0)
                        if reader.permissionDenied {
                            Button {
                                if let url = URL(
                                    string: UIApplication
                                        .openSettingsURLString) {
                                    UIApplication.shared.open(url)
                                }
                            } label: {
                                Label(CL("設定を開く",
                                         "Open Settings",
                                         "打开设置",
                                         "Abrir Ajustes"),
                                      systemImage: "gearshape.fill")
                            }
                            .primaryAction()
                            .controlSize(.large)
                            Spacer(minLength: 0)
                        }
                        Button {
                            reader.flipCamera()
                        } label: {
                            Image(systemName:
                                    "arrow.triangle.2.circlepath")
                                .font(.headline.weight(.semibold))
                                .frame(width: 52, height: 52)
                                .glassEffect(.regular, in: .circle)
                        }
                        .accessibilityLabel(CL(
                            "カメラを切り替える", "Switch Camera",
                            "切换相机", "Cambiar de cámara"))
                        .disabled(reader.recognized
                                  || reader.permissionDenied
                                  || reader.unavailable)
                    }
                    .padding(.horizontal, 28)
                    .padding(.bottom,
                             max(24,
                                 geometry.safeAreaInsets.bottom
                                     + 12))
                }
            }
            .onAppear {
                reader.setGuide(viewSize: geometry.size,
                                guideRect: guide)
            }
            .onChange(of: geometry.size) { _, newSize in
                reader.setGuide(
                    viewSize: newSize,
                    guideRect: CameraGuideLayout.rect(
                        in: newSize,
                        safeAreaInsets: geometry.safeAreaInsets))
            }
        }
        // Only this reading screen is always in light
        // appearance, like the sending screen it reads.
        .preferredColorScheme(.light)
        .onAppear {
            reader.onRecognized = { image in
                successTask?.cancel()
                successTask = Task { @MainActor in
                    // Let the green edge and the message
                    // be seen before moving on.
                    try? await Task.sleep(
                        for: .milliseconds(800))
                    guard !Task.isCancelled else { return }
                    isPresented = false
                    onCapture(image)
                }
            }
            reader.start()
        }
        .onDisappear {
            successTask?.cancel()
            reader.stop()
        }
    }

    private func cancel() {
        successTask?.cancel()
        reader.stop()
        isPresented = false
    }
}

/// Where the guide circle and the floating controls sit.
/// The circle is as large as the display allows between
/// the instruction and the controls, overlapping
/// neither; the sending sphere is aligned to it, which
/// is also where the live reader starts its search.
enum CameraGuideLayout {
    static func rect(in size: CGSize,
                     safeAreaInsets: EdgeInsets) -> CGRect {
        let controlsHeight: CGFloat = 72
        let bottom = size.height - safeAreaInsets.bottom - 24
        let controlsTop = bottom - controlsHeight
        let topReserved = safeAreaInsets.top + 96
        let availableHeight = max(
            0, controlsTop - 24 - topReserved)
        let diameter = min(size.width * 0.92, availableHeight)
        let centerY = topReserved + availableHeight / 2
        return CGRect(x: (size.width - diameter) / 2,
                      y: centerY - diameter / 2,
                      width: diameter, height: diameter)
    }

    static func controlFrames(
        in size: CGSize,
        safeAreaInsets: EdgeInsets)
        -> (cancel: CGRect, flip: CGRect) {
        let side: CGFloat = 52
        let bottom = size.height - safeAreaInsets.bottom - 24
        let y = bottom - 72 + (72 - side) / 2
        return (
            CGRect(x: 28, y: y, width: side, height: side),
            CGRect(x: size.width - 28 - side, y: y,
                   width: side, height: side))
    }
}

private struct CameraPreviewView: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        view.backgroundColor = .black
        return view
    }

    func updateUIView(_ uiView: PreviewView,
                      context: Context) {
        uiView.previewLayer.session = session
        uiView.previewLayer.videoGravity = .resizeAspectFill
    }

    final class PreviewView: UIView {
        override class var layerClass: AnyClass {
            AVCaptureVideoPreviewLayer.self
        }
        var previewLayer: AVCaptureVideoPreviewLayer {
            layer as! AVCaptureVideoPreviewLayer
        }
    }
}

/// The capture session behind live reading. Frames are
/// analysed on their own queue as they arrive, at most
/// a few times a second; late frames are discarded by
/// the output itself, so analysis never piles up.
final class LiveCameraReader: NSObject, ObservableObject {
    @Published private(set) var recognized = false
    @Published private(set) var permissionDenied = false
    @Published private(set) var unavailable = false

    var onRecognized: ((UIImage) -> Void)?

    let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(
        label: "com.poth0le.app.live-camera-session")
    private let analysisQueue = DispatchQueue(
        label: "com.poth0le.app.live-camera-analysis",
        qos: .userInitiated)
    private let ciContext = CIContext(options: nil)

    private var position: AVCaptureDevice.Position = .back
    private var configured = false
    private var running = false

    // Analysis state, touched only on analysisQueue.
    private var viewSize = CGSize.zero
    private var guideRect = CGRect.zero
    private var lastAnalyzedAt = Date.distantPast
    private var analyzedFrames = 0
    private var accumulatedA: [Double] = []
    private var accumulatedB: [Double] = []
    private var accumulatedWeight = 0.0
    private var finished = false

    func setGuide(viewSize: CGSize, guideRect: CGRect) {
        analysisQueue.async { [weak self] in
            self?.viewSize = viewSize
            self?.guideRect = guideRect
        }
    }

    func start() {
        analysisQueue.async { [weak self] in
            self?.finished = false
            self?.resetAccumulation()
        }
        switch AVCaptureDevice.authorizationStatus(
            for: .video) {
        case .authorized:
            startSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) {
                [weak self] granted in
                guard let self else { return }
                if granted {
                    self.startSession()
                } else {
                    DispatchQueue.main.async {
                        self.permissionDenied = true
                    }
                }
            }
        default:
            permissionDenied = true
        }
    }

    func stop() {
        analysisQueue.async { [weak self] in
            self?.finished = true
        }
        sessionQueue.async { [weak self] in
            guard let self, self.running else { return }
            self.session.stopRunning()
            self.running = false
        }
    }

    func flipCamera() {
        sessionQueue.async { [weak self] in
            guard let self, self.configured else { return }
            let next: AVCaptureDevice.Position =
                self.position == .back ? .front : .back
            guard AVCaptureDevice.default(
                .builtInWideAngleCamera, for: .video,
                position: next) != nil else { return }
            self.position = next
            self.configureInput()
        }
        analysisQueue.async { [weak self] in
            self?.resetAccumulation()
        }
    }

    private func startSession() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if !self.configured {
                self.configured = self.configure()
            }
            guard self.configured else {
                DispatchQueue.main.async {
                    self.unavailable = true
                }
                return
            }
            if !self.running {
                self.session.startRunning()
                self.running = true
            }
        }
    }

    private func configure() -> Bool {
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        if session.canSetSessionPreset(.high) {
            session.sessionPreset = .high
        }
        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String:
                kCVPixelFormatType_32BGRA,
        ]
        output.setSampleBufferDelegate(
            self, queue: analysisQueue)
        guard session.canAddOutput(output) else { return false }
        session.addOutput(output)
        return configureInput()
    }

    @discardableResult
    private func configureInput() -> Bool {
        let wasRunning = session.isRunning
        if wasRunning { session.stopRunning() }
        session.beginConfiguration()
        for input in session.inputs {
            session.removeInput(input)
        }
        guard let device = AVCaptureDevice.default(
                .builtInWideAngleCamera, for: .video,
                position: position),
              let input = try? AVCaptureDeviceInput(
                device: device),
              session.canAddInput(input) else {
            session.commitConfiguration()
            if wasRunning { session.startRunning() }
            return false
        }
        session.addInput(input)
        if let connection = session.connections.first(
            where: { $0.output is AVCaptureVideoDataOutput }) {
            if connection.isVideoOrientationSupported {
                connection.videoOrientation = .portrait
            }
            // The analysed frames show the scene as it
            // is, never mirrored, whichever camera is in
            // use; the preview may mirror, the code must
            // not.
            if connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring
                    = false
                connection.isVideoMirrored = false
            }
        }
        session.commitConfiguration()
        if (try? device.lockForConfiguration()) != nil {
            if device.isFocusModeSupported(
                .continuousAutoFocus) {
                device.focusMode = .continuousAutoFocus
            }
            if device.isExposureModeSupported(
                .continuousAutoExposure) {
                device.exposureMode = .continuousAutoExposure
            }
            if device.isWhiteBalanceModeSupported(
                .continuousAutoWhiteBalance) {
                device.whiteBalanceMode
                    = .continuousAutoWhiteBalance
            }
            device.unlockForConfiguration()
        }
        if wasRunning { session.startRunning() }
        return true
    }

    private func resetAccumulation() {
        accumulatedA = []
        accumulatedB = []
        accumulatedWeight = 0
        analyzedFrames = 0
    }

    /// Guide circle in image coordinates. The preview
    /// fills the display and crops the frame, so the
    /// guide is mapped through the same crop the person
    /// sees.
    private func expectedGeometry(
        imageSize: CGSize)
        -> (center: CGPoint, radiusFraction: CGFloat)? {
        guard viewSize.width > 0, viewSize.height > 0,
              guideRect.width > 0,
              imageSize.width > 0, imageSize.height > 0
        else { return nil }
        let scale = max(viewSize.width / imageSize.width,
                        viewSize.height / imageSize.height)
        let offsetX = (viewSize.width
                       - imageSize.width * scale) / 2
        let offsetY = (viewSize.height
                       - imageSize.height * scale) / 2
        let center = CGPoint(
            x: ((guideRect.midX - offsetX) / scale)
                / imageSize.width,
            y: ((guideRect.midY - offsetY) / scale)
                / imageSize.height)
        let radiusFraction = (guideRect.width / 2 / scale)
            / imageSize.width
        guard center.x > 0, center.x < 1,
              center.y > 0, center.y < 1,
              radiusFraction > 0.05 else { return nil }
        return (center, radiusFraction)
    }

    private func succeed(with image: UIImage) {
        guard !finished else { return }
        finished = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.recognized = true
            UINotificationFeedbackGenerator()
                .notificationOccurred(.success)
            self.onRecognized?(image)
        }
    }

    private func analyze(_ image: UIImage) {
        guard !finished,
              let expected = expectedGeometry(
                imageSize: image.size) else { return }
        analyzedFrames += 1
        if let evidence = TemporalPixelCode.decodeLiveFrame(
            image, expectedCenter: expected.center,
            expectedRadiusFraction: expected.radiusFraction) {
            if evidence.code != nil {
                succeed(with: image)
                return
            }
            if evidence.score > 0.08,
               evidence.softA.count
                   == TemporalPixelCode.cellCount,
               evidence.softB.count
                   == TemporalPixelCode.cellCount {
                // Add this frame to the ones before it,
                // older frames fading, so a reading that
                // no single frame quite makes can still
                // check out exactly over several frames.
                let decay = 0.80
                if accumulatedA.count
                    != TemporalPixelCode.cellCount {
                    accumulatedA = [Double](
                        repeating: 0,
                        count: TemporalPixelCode.cellCount)
                    accumulatedB = [Double](
                        repeating: 0,
                        count: TemporalPixelCode.cellCount)
                    accumulatedWeight = 0
                }
                let weight = evidence.score * evidence.score
                for cell in 0..<TemporalPixelCode.cellCount {
                    accumulatedA[cell] =
                        accumulatedA[cell] * decay
                        + evidence.softA[cell] * weight
                    accumulatedB[cell] =
                        accumulatedB[cell] * decay
                        + evidence.softB[cell] * weight
                }
                accumulatedWeight =
                    accumulatedWeight * decay + weight
                if accumulatedWeight > 0 {
                    let combinedA = accumulatedA.map {
                        $0 / accumulatedWeight
                    }
                    let combinedB = accumulatedB.map {
                        $0 / accumulatedWeight
                    }
                    if TemporalPixelCode.code(
                        fromSoftA: combinedA,
                        softB: combinedB) != nil {
                        succeed(with: image)
                        return
                    }
                }
            }
        }
        // The older blue-particle pattern, checked every
        // few frames so the background code keeps the
        // analysis pace.
        if analyzedFrames % 3 == 0,
           ParticleCode.decode(
               image, expectedCenter: expected.center,
               expectedRadiusFraction:
                   expected.radiusFraction) != nil {
            succeed(with: image)
        }
    }
}

extension LiveCameraReader:
    AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection) {
        // Continuous video reading, a few frames a
        // second: often enough to feel immediate, sparse
        // enough that analysis never falls behind.
        let now = Date()
        guard !finished,
              now.timeIntervalSince(lastAnalyzedAt) >= 0.30,
              let pixelBuffer =
                CMSampleBufferGetImageBuffer(sampleBuffer)
        else { return }
        lastAnalyzedAt = now
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        guard let cgImage = ciContext.createCGImage(
            ciImage, from: ciImage.extent) else { return }
        analyze(UIImage(cgImage: cgImage))
    }
}
