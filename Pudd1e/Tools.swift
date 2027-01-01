// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — tools hub: profiles, history, backups, device and
// diagnostics. Settings-style grouped lists on the
// system background; Liquid Glass comes from the system bars and the
// in-list buttons use bordered styles.
import SwiftUI
import UIKit

struct ToolsView: View {
    @EnvironmentObject var router: Router
    @EnvironmentObject var store: Store
    @ObservedObject private var betaFeatures = BetaFeatures.shared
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
    private static let catalogueLock = NSLock()
    private nonisolated(unsafe) static var cachedLanguage = ""
    private nonisolated(unsafe) static var cachedBetaVisible: Bool?
    private nonisolated(unsafe) static var cachedItems: [Item] = []
    private nonisolated(unsafe) static var cachedSections: [String] = []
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
        // Also read by automatic tests off the main thread.
        catalogueLock.lock()
        defer { catalogueLock.unlock() }
        let language = L10n.resolved
        let betaVisible = BetaFeatures.shared.isVisible
        if language != cachedLanguage
            || betaVisible != cachedBetaVisible {
            cachedLanguage = language
            cachedBetaVisible = betaVisible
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
        Item(route: .recipeImport, section: L("管理"),
             title: MoreFeature.recipeImport.title,
             symbol: MoreFeature.recipeImport.symbol,
             color: MoreFeature.recipeImport.color,
             detail: MoreFeature.recipeImport.detail,
             keywords: CL("改造レシピ 取り込み cowperation Cowabunga PureKFD tweak.json 差分 プレビュー 適用 復元 危険な項目", "modification recipe import cowperation Cowabunga PureKFD tweak.json diff preview apply restore dangerous items", "修改配方 导入 cowperation Cowabunga PureKFD tweak.json 差异 预览 应用 恢复 危险项目", "receta de modificación importar cowperation Cowabunga PureKFD tweak.json diferencias vista previa aplicar restaurar elementos peligrosos")),
        Item(route: .backups, section: L("管理"), title: L("バックアップ"),
             symbol: "clock.arrow.circlepath", color: .green,
             detail: CL("作成、復元、書き出し", "Create, restore and export", "创建、恢复与导出", "Crear, restaurar y exportar"),
             keywords: CL("MobileGestalt 復元 書き出し", "MobileGestalt restore export", "MobileGestalt 恢复 导出", "MobileGestalt restaurar exportar")),
        Item(route: .profilesAndCode, section: L("管理"), title: L("プロファイルと設定コード"), symbol: "person.crop.rectangle.stack.fill", color: .purple, detail: L("保存と共有"),
             keywords: CL("Pudd1eShare 設定コード JSON 共有 復元 プリセット 近づけて共有 自動で受け取る Bluetooth", "Pudd1eShare settings code JSON share restore presets share by bringing close receive automatically Bluetooth", "Pudd1eShare 设置代码 JSON 分享 恢复 预设 靠近共享 自动接收 蓝牙", "Pudd1eShare código de ajustes JSON compartir restaurar preajustes compartir acercando recibir automáticamente Bluetooth")),
        Item(route: .history, section: L("管理"), title: L("変更履歴"), symbol: "list.bullet.clipboard.fill", color: .orange, detail: L("適用と復元の記録")),
        Item(route: .spoof, section: L("管理"), title: L("機種偽装"), symbol: "iphone.gen3", color: .orange, detail: L("ProductType、機種名"),
             keywords: CL("ProductType 機種名 サブタイプ ArtworkDeviceSubType", "ProductType model name subtype ArtworkDeviceSubType", "ProductType 机型名称 子类型 ArtworkDeviceSubType", "ProductType nombre del modelo subtipo ArtworkDeviceSubType")),
        Item(route: .splashAds, section: L("管理"),
             title: MoreFeature.splashAds.title,
             symbol: MoreFeature.splashAds.symbol,
             color: MoreFeature.splashAds.color,
             detail: MoreFeature.splashAds.detail,
             keywords: CL("広告 起動画面 キャッシュ 封鎖", "ads splash cache block", "广告 启动 缓存 封锁", "anuncios inicio caché bloquear")),
        Item(route: .screenTime, section: L("管理"),
             title: MoreFeature.screenTime.title,
             symbol: MoreFeature.screenTime.symbol,
             color: MoreFeature.screenTime.color,
             detail: MoreFeature.screenTime.detail,
             keywords: CL("スクリーンタイム ScreenTimeAgent 無効化 制限 再起動", "Screen Time ScreenTimeAgent disable restrictions restart", "屏幕使用时间 ScreenTimeAgent 禁用 限制 重启", "Tiempo de uso ScreenTimeAgent desactivar restricciones reinicio")),
        Item(route: .resolution, section: L("管理"),
             title: MoreFeature.resolution.title,
             symbol: MoreFeature.resolution.symbol,
             color: MoreFeature.resolution.color,
             detail: MoreFeature.resolution.detail,
             keywords: CL("解像度 キャンバス 画面サイズ プリセット 手動 縦横比 リスプリング 再起動", "resolution canvas display size presets manual aspect ratio respring restart", "分辨率 画布 屏幕尺寸 预设 手动 纵横比 注销 重启", "resolución lienzo tamaño de pantalla preajustes manual relación de aspecto respring reinicio")),
        Item(route: .alertBehavior, section: L("管理"),
             title: MoreFeature.alertBehavior.title,
             symbol: MoreFeature.alertBehavior.symbol,
             color: MoreFeature.alertBehavior.color,
             detail: MoreFeature.alertBehavior.detail,
             keywords: CL("警告 SIMカード 画面共有 通知バナー App Switcher スナップショット SBSuppressNoSimAlert SBAllowNotificationsDuringScreenSharing SBDisableSnapshots リスプリング 再起動", "alerts No SIM screen sharing notification banners App Switcher snapshots SBSuppressNoSimAlert SBAllowNotificationsDuringScreenSharing SBDisableSnapshots respring restart", "警告 SIM 卡 屏幕共享 通知横幅 App 切换器 快照 SBSuppressNoSimAlert SBAllowNotificationsDuringScreenSharing SBDisableSnapshots 注销 重启", "avisos sin SIM pantalla compartida banners selector de apps instantáneas SBSuppressNoSimAlert SBAllowNotificationsDuringScreenSharing SBDisableSnapshots respring reinicio")),
        Item(route: .watchPairing, section: L("管理"),
             title: MoreFeature.watchPairing.title,
             symbol: MoreFeature.watchPairing.symbol,
             color: MoreFeature.watchPairing.color,
             detail: MoreFeature.watchPairing.detail,
             keywords: CL("Apple Watch ペアリング 互換 watchOS NanoRegistry 古い 新しい 再起動", "Apple Watch pairing compatibility watchOS NanoRegistry older newer restart", "Apple Watch 配对 兼容性 watchOS NanoRegistry 旧款 更新 重启", "Apple Watch enlace compatibilidad watchOS NanoRegistry antiguo nuevo reinicio")),
        Item(route: .ringtones, section: L("管理"),
             title: MoreFeature.ringtones.title,
             symbol: MoreFeature.ringtones.symbol,
             color: MoreFeature.ringtones.color,
             detail: MoreFeature.ringtones.detail,
             keywords: CL("着信音 音声 登録", "ringtone audio register", "铃声 音频 注册", "tono audio registrar")),
        Item(route: .files, section: L("閲覧"), title: L("ファイルブラウザ"), symbol: "folder.fill", color: .blue,
             detail: CL("閲覧と編集（plist、SQLite、Hex、ZIP）", "Browse and edit (plist, SQLite, Hex, ZIP)", "浏览与编辑（plist、SQLite、Hex、ZIP）", "Explorar y editar (plist, SQLite, Hex, ZIP)"),
             keywords: CL("Library Media Containers フォルダ ファイル編集 plist SQLite Hex ZIP 圧縮 展開 テキスト", "Library Media Containers folders File Editor plist SQLite Hex ZIP compress extract text", "Library Media Containers 文件夹 文件编辑 plist SQLite Hex ZIP 压缩 解压 文本", "Library Media Containers carpetas Editor de archivos plist SQLite Hex ZIP comprimir extraer texto")),
        Item(route: .apps, section: L("閲覧"), title: L("アプリとキャッシュ"), symbol: "app.badge.fill", color: .indigo, detail: L("キャッシュ整理"),
             keywords: CL("アプリ一覧 アイコン 表示名 名前順 デベロッパ別 入れた日時 並び順 開く キャッシュ", "app list icon display name sort name developer install date open cache", "应用列表 图标 显示名称 排序 名称 开发者 安装日期 打开 缓存", "lista de apps icono nombre ordenar desarrollador fecha de instalación abrir caché")),
        Item(route: .wallpaper, section: L("作成"), title: L("壁紙"), symbol: "photo.on.rectangle.angled", color: .cyan, detail: L("内容の確認と壁紙の作成"),
             keywords: CL("壁紙 tendies batter 常時表示", "wallpaper tendies batter always-on display", "壁纸 tendies batter 全天候显示", "fondo tendies batter pantalla siempre activa")),
        Item(route: .fontProfile, section: L("作成"),
             title: MoreFeature.fontProfile.title,
             symbol: MoreFeature.fontProfile.symbol,
             color: MoreFeature.fontProfile.color,
             detail: MoreFeature.fontProfile.detail,
             keywords: CL("フォント プロファイル 構成プロファイル ttf otf TrueType OpenType インストール", "font profile configuration profile ttf otf TrueType OpenType install", "字体 描述文件 配置描述文件 ttf otf TrueType OpenType 安装", "fuente perfil perfil de configuración ttf otf TrueType OpenType instalar")),
        Item(route: .candidates, section: CL("カスタマイズ", "Customization", "自定义", "Personalización"),
             title: CL("カスタマイズ", "Customization", "自定义", "Personalización"),
             symbol: "paintpalette.fill", color: .pink,
             detail: CL("ステータスバー、バッジ、テーマなど", "Status bar, badges, themes and more", "状态栏、角标、主题等", "Barra de estado, insignias, temas y más"),
             keywords: CL("ステータスバー編集 アプリのバッジ編集 Walletカードの絵柄変更 パスコード・ダイヤル画面のテーマ アイコンテーマとホーム画面レイアウト 隠し設定のトグル集 AirDrop「すべての人」を常時有効に CarPlay壁紙 今の壁紙の取り出し アプリの起動画面・効果音の差し替え 構成プロファイル項目とOTAアップデート停止 ショートカットのバナー消し・隠しシステムアプリ Liquid Glassの調整", "Status Bar App Badges Wallet Card Artwork Passcode and Dialer Themes Icon Themes and Home Screen Layout Hidden Settings AirDrop Everyone, Always CarPlay Wallpaper Installed Wallpaper App Launch Images and Sounds Configuration Profiles and OTA Updates Shortcuts and Hidden System Apps Liquid Glass Settings", "状态栏编辑 应用角标编辑 Wallet 卡片图案 密码与拨号键盘主题 图标主题与主屏幕布局 隐藏设置开关 AirDrop 始终允许所有人 CarPlay 壁纸 导出当前壁纸 应用启动图与音效 配置描述文件与 OTA 更新 快捷指令横幅与隐藏系统应用 Liquid Glass 调整", "Barra de estado Insignias de apps Diseño de tarjetas de Wallet Temas de código y marcador Temas de iconos y pantalla de inicio Ajustes ocultos AirDrop para todos, siempre Fondo de CarPlay Fondo instalado Imágenes de inicio y sonidos Perfiles de configuración y OTA Atajos y apps del sistema ocultas Ajustes de Liquid Glass")),
        Item(route: .moreFeatures, section: CL("カスタマイズ", "Customization", "自定义", "Personalización"),
             title: CL("その他のツール", "More Tools", "更多工具", "Más herramientas"),
             symbol: "wrench.and.screwdriver.fill", color: .orange,
             detail: CL("アプリデータ、共有、診断など", "App data, sharing, diagnostics and more", "应用数据、共享、诊断等", "Datos de apps, uso compartido, diagnóstico y más"),
             keywords: CL("スクリーンタイムの無効化 解像度変更 iPad向け表示調整 フローティングタブバー Stage Manager Dock ウィンドウ アニメーション速度 警告と共有の挙動 アプリデータのバックアップ・移行 証明書が切れる前のアプリデータ退避 Wi-Fiファイル共有 ストレージ分析と重複ファイル探し クラッシュログの確認 ボイスメモとSafariブックマークの書き出し ネットワーク診断 ショートカット連携 暗号化ファイル金庫 パスワード 暗号化 保管", "Disable Screen Time Display Resolution iPad Display Settings floating tab bar Stage Manager Dock windows Animation Speed Alerts and Sharing Behaviour App Data Backup and Transfer Evacuate App Data Before Signing Expires Wi-Fi File Sharing Storage Analysis and Duplicates Crash Logs Export Voice Memos and Safari Bookmarks Network Diagnostics Shortcuts Encrypted File Vault password encrypt keep", "禁用屏幕使用时间 分辨率更改 iPad 显示设置 浮动标签栏 台前调度 程序坞 窗口 动画速度 警告与共享行为 应用数据备份与迁移 签名到期前暂存应用数据 Wi-Fi 文件共享 存储分析与重复文件 崩溃日志 导出语音备忘录与 Safari 书签 网络诊断 快捷指令 加密文件金库 密码 加密 保管", "Desactivar Tiempo de uso Resolución de pantalla Ajustes de pantalla del iPad barra de pestañas flotante Organizador visual Dock ventanas Velocidad de animación Comportamiento de avisos y uso compartido Copia y transferencia de datos de apps Resguardar datos antes de que caduque la firma Compartir archivos por Wi-Fi Análisis de almacenamiento y duplicados Registros de fallos Exportar notas de voz y marcadores de Safari Diagnóstico de red Atajos Caja fuerte de archivos cifrados contraseña cifrar guardar")),
        Item(route: .workshops, section: CL("カスタマイズ", "Customization", "自定义", "Personalización"),
             title: CL("工房と監査", "Workshops and Audit", "工坊与审计", "Talleres y auditoría"),
             symbol: "hammer.fill", color: .indigo,
             detail: CL("部分リセット、書き出し、ロック画面、センサーなど", "Partial reset, exports, lock screen, sensors and more", "部分重置、导出、锁定屏幕、传感器等", "Restablecimiento parcial, exportaciones, pantalla bloqueada, sensores y más"),
             keywords: CL("アプリごとの部分リセット アプリごとの強制言語・地域設定 アプリ内Webデータの監査と削除 構成プロファイル工房 ロック画面フットノート文字 ロック画面の挙動調整 ホーム画面と通知まわりの小物 メッセージのアーカイブと書き出し 写真ライブラリの原本監査と書き出し 留守番電話と通話履歴の書き出し Podcastとミュージックの統計と書き出し センサー工房", "Per-App Partial Reset Per-App Language and Region In-App Web Data Audit and Removal Configuration Profile Workshop Lock Screen Footnote Lock Screen Behavior Home Screen and Notification Extras Messages Archive and Export Photo Library Originals Audit and Export Voicemail and Call History Export Podcast and Music Statistics and Export Sensor Workshop", "按应用部分重置 按应用强制语言与地区 应用内 Web 数据审计与删除 配置描述文件工坊 锁定屏幕脚注文字 锁定屏幕行为调整 主屏幕与通知小调整 信息存档与导出 照片图库原图审计与导出 语音信箱与通话记录导出 播客与音乐统计与导出 传感器工坊", "Restablecimiento parcial por app Idioma y región por app Auditoría y borrado de datos web Taller de perfiles de configuración Texto al pie de la pantalla bloqueada Comportamiento de la pantalla bloqueada Extras de inicio y notificaciones Archivo y exportación de mensajes Auditoría y exportación de originales Exportar buzón de voz y llamadas Estadísticas y exportación de podcasts y música Taller de sensores")),
        Item(route: .animationSpeed, section: CL("カスタマイズ", "Customization", "自定义", "Personalización"),
             title: MoreFeature.animationSpeed.title,
             symbol: MoreFeature.animationSpeed.symbol,
             color: MoreFeature.animationSpeed.color,
             detail: MoreFeature.animationSpeed.detail,
             keywords: CL("アニメーション 速度 速い 遅い UIAnimationDragCoefficient リスプリング 再起動", "animation speed faster slower UIAnimationDragCoefficient respring restart", "动画 速度 更快 更慢 UIAnimationDragCoefficient 注销 重启", "animación velocidad más rápida más lenta UIAnimationDragCoefficient respring reinicio")),
        Item(route: .feedback, section: L("その他"), title: L("フィードバック"), symbol: "paperplane.fill", color: .blue,
             detail: CL("匿名で送信、ログと解析結果", "Send anonymously with logs and analysis", "匿名发送，附日志与分析结果", "Envío anónimo con registros y análisis"),
             keywords: CL("結果 送信 ログ 解析 Gmail メール", "results send logs analysis email", "结果 发送 日志 分析 邮件", "resultados enviar registros análisis correo")),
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
        Item(route: .appearance, section: L("その他"), title: L("外観"), symbol: "paintbrush.fill", color: .purple, detail: L("アクセントカラー"),
             keywords: CL("アクセントカラー 言語 テーマ", "accent color language theme", "强调色 语言 主题", "color de acento idioma tema")),
        ]
        // Developer features: one item holding the tests,
        // diagnostics, log, device information and the
        // Quick Start items. They appear in beta builds,
        // and in a release build only after the creator
        // name in Info has been tapped five times in a
        // row during this launch.
        if BetaFeatures.shared.isVisible {
            list.append(Item(
                route: .developer, section: L("その他"),
                title: DeveloperView.title,
                symbol: "hammer.fill", color: .indigo,
                detail: DeveloperView.detail,
                keywords: DeveloperView.keywords))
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
                case .developer: DeveloperView()
                case .files: FileBrowserView()
                case .apps: AppsView()
                case .backups: BackupsView(showsSettingsButton: false)
                case .history: HistoryView()
                case .wallpaper: WallpaperView()
                case .appearance: AppearanceView()
                case .spoof: SpoofView()
                case .candidates: CandidatesView()
                case .moreFeatures: MoreFeaturesView()
                case .workshops: WorkshopsView()
                case .splashAds: MoreDetailView(feature: .splashAds)
                case .ringtones: MoreDetailView(feature: .ringtones)
                case .screenTime: MoreDetailView(feature: .screenTime)
                case .resolution: MoreDetailView(feature: .resolution)
                case .animationSpeed: MoreDetailView(feature: .animationSpeed)
                case .recipeImport: MoreDetailView(feature: .recipeImport)
                case .alertBehavior: MoreDetailView(feature: .alertBehavior)
                case .watchPairing: MoreDetailView(feature: .watchPairing)
                case .fontProfile: MoreDetailView(feature: .fontProfile)
                }
            }
        }
    }
}

// MARK: - Profiles and settings code

/// One unified item for profiles and the settings code. The
/// same settings can be kept as a named profile in the app or
/// shared as JSON, as a short string, or with Pudd1eShare.
/// Restoring accepts a pasted string or JSON, or settings
/// received with Pudd1eShare. Existing profiles and settings
/// codes remain readable. The Developer item opens this same
/// screen with the Quick Start sphere and camera reading
/// added; the ordinary screen never shows them.
struct ProfilesAndCodeView: View {
    var showsQuickStart = false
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
        if showsQuickStart {
            return CL("読み取れませんでした。プロファイルのJSON、設定コード、またはカメラを向けた青い粒子の模様を確認してください。",
                      "Could not read it. Check that it is profile JSON, a settings code, or a blue-particle pattern shown to the camera.",
                      "无法读取。请确认它是配置文件 JSON、设置代码，或对准相机的蓝色粒子图案。",
                      "No se pudo leer. Comprueba que sea JSON de perfil, un código de ajustes o un patrón de partículas azules mostrado a la cámara.")
        }
        return CL("読み込めませんでした。プロファイルのJSON、または設定コードを確認してください。",
                  "Could not load it. Check that it is profile JSON or a settings code.",
                  "无法载入。请确认它是配置文件 JSON 或设置代码。",
                  "No se pudo cargar. Comprueba que sea JSON de perfil o un código de ajustes.")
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

    /// The unified payload shared as a string or JSON:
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
                // frame on this screen. Only the sending
                // side presses it; the receiving iPhone is
                // simply brought close and receives by itself.
                Button {
                    nearbySendCode = currentCode
                    showingPudd1eShare = true
                } label: {
                    VStack(spacing: 16) {
                        if showsQuickStart {
                            ParticleSphereView(
                                particles: ParticleCode.displayParticles(
                                    onIndices: particleOnIndices,
                                    count: Presets.all.count,
                                    listHash: ParticleCode.listHash(
                                        Presets.all.map(\.id))),
                                code: currentCode)
                                .frame(width: 190, height: 190)
                                .accessibilityHidden(true)
                        }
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
                // close. Camera reading is part of the
                // Developer Quick Start variant only.
                if showsQuickStart,
                   UIImagePickerController.isSourceTypeAvailable(.camera) {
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
                if showsQuickStart {
                    Text(CL("カメラを向けると自動で読み取ります。文字列やJSONを貼り付けても、プロファイルか設定コードかを自動で判別して復元します。復元は予約として積まれます。適用するまでは変わりません。",
                            "Point the camera and it reads automatically. Pasting a string or JSON also detects whether it is a profile or a settings code and restores it. Restoration is staged and does not change anything until it is applied.",
                            "将相机对准后会自动读取。粘贴字符串或 JSON 也会自动判别它是配置文件还是设置代码并恢复。恢复只会暂存，在应用之前不会更改任何内容。",
                            "Apunta la cámara y leerá automáticamente. Al pegar un texto o JSON también se detecta si es un perfil o un código de ajustes para restaurarlo. La restauración queda en espera y no cambia nada hasta aplicarla."))
                } else {
                    Text(CL("文字列やJSONを貼り付けると、プロファイルか設定コードかを自動で判別して復元します。Pudd1eShareで受け取った設定も、確認してから復元を予約します。復元は予約として積まれます。適用するまでは変わりません。",
                            "Pasting a string or JSON detects whether it is a profile or a settings code and restores it. Settings received with Pudd1eShare are also staged only after confirmation. Restoration is staged and does not change anything until it is applied.",
                            "粘贴字符串或 JSON 后，会自动判别它是配置文件还是设置代码并恢复。通过 Pudd1eShare 接收的设置也会在确认后暂存恢复。恢复只会暂存，在应用之前不会更改任何内容。",
                            "Al pegar un texto o JSON se detecta si es un perfil o un código de ajustes para restaurarlo. Los ajustes recibidos con Pudd1eShare también se preparan solo tras confirmarlos. La restauración queda en espera y no cambia nada hasta aplicarla."))
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(showsQuickStart
            ? CL("クイックスタート", "Quick Start",
                 "快速开始", "Inicio rápido")
            : L("プロファイルと設定コード"))
        .navigationBarTitleDisplayMode(.inline)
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
        .fullScreenCover(isPresented: $showingCameraEffect) {
            CameraReadEffectView(
                particles: cameraEffectParticles,
                phase: cameraEffectPhase,
                message: resultText) {
                finishCameraEffect()
            }
        }
        .fullScreenCover(isPresented: $showingCamera) {
            CameraPicker(isPresented: $showingCamera) { image in
                loadFromPhoto(image)
            }
        }
        .fullScreenCover(isPresented: $showingPudd1eShare) {
            Pudd1eShareSenderView(
                code: nearbySendCode,
                quickStartParticles: showsQuickStart
                    ? ParticleCode.displayParticles(
                        onIndices: particleOnIndices,
                        count: Presets.all.count,
                        listHash: ParticleCode.listHash(
                            Presets.all.map(\.id)))
                    : nil) { _ in }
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
            // The identifier keeps same-named profiles
            // from overwriting each other's export file.
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent(
                    (safeName.isEmpty ? "profile" : safeName)
                        + "-" + profile.id.uuidString
                        + ".pudd1e.json")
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
        // A matching identifier alone is not a duplicate:
        // the contents must match too, so a different
        // profile that happens to carry the same
        // identifier is kept as its own entry below.
        if let existing = store.profiles.first(where: {
            ($0.id == profile.id || $0.name == profile.name)
                && sameValues(store.shareableProfile($0).values,
                              profile.values)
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
            // Home keeps showing the items that were
            // received until another set replaces them.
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
///
/// Long reports are not sent as one very large message. The
/// main text goes first in a short message of its own, and
/// test results and diagnostics follow in numbered parts.
/// A single multi-thousand-character log-like message was
/// delivered to the mailbox's spam folder, while the short
/// language-feedback messages reached the inbox.
enum FeedbackRelay {
    struct Result {
        let sentParts: Int
        let totalParts: Int

        var isComplete: Bool {
            totalParts > 0 && sentParts == totalParts
        }
        var isPartial: Bool {
            sentParts > 0 && sentParts < totalParts
        }
    }

    /// Character limits for one relay submission. The first
    /// part is kept especially short so the sender's own
    /// words are not buried in attached test output.
    static let primaryPartLimit = 1600
    static let detailPartLimit = 2800

    static var partialMessage: String {
        CL("一部だけ送信されました。時間をおいて、もう一度お試しください。",
           "Only part of it was sent. Please wait a while and try again.",
           "只发送了一部分。请稍等一会儿再重试。",
           "Solo se envió una parte. Espera un poco e inténtalo de nuevo.")
    }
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

    /// Splits a reviewed report into relay-sized parts. When
    /// the main text is followed by a separator and attached
    /// details, the main text is always the whole first part;
    /// details never fill the rest of that first message.
    static func parts(for message: String) -> [String] {
        let separator = "\n\n---\n"
        if message.count <= primaryPartLimit {
            return [message]
        }
        if let range = message.range(of: separator) {
            let primary = String(message[..<range.lowerBound])
            let details = String(message[range.upperBound...])
            if !primary.isEmpty,
               primary.count <= primaryPartLimit,
               !details.trimmingCharacters(
                    in: .whitespacesAndNewlines).isEmpty {
                return [primary]
                    + chunks(details, limit: detailPartLimit)
            }
        }
        let contentLimit = max(200, primaryPartLimit - 48)
        var prefix = String(message.prefix(contentLimit))
        if message.count > contentLimit,
           let newline = prefix.lastIndex(of: "\n"),
           prefix.distance(from: prefix.startIndex,
                           to: newline) > contentLimit / 2 {
            prefix = String(prefix[..<newline])
        }
        let primary = prefix.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard !primary.isEmpty else {
            return chunks(message, limit: detailPartLimit)
        }
        let remainder = String(message.dropFirst(prefix.count))
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if remainder.isEmpty { return [primary] }
        return [primary] + chunks(remainder,
                                  limit: detailPartLimit)
    }

    private static func chunks(_ text: String,
                               limit: Int) -> [String] {
        // Leave room for the part header added when sending.
        let contentLimit = max(200, limit - 48)
        var result: [String] = []
        var current = ""

        func flush() {
            let trimmed = current.trimmingCharacters(
                in: .whitespacesAndNewlines)
            if !trimmed.isEmpty { result.append(trimmed) }
            current = ""
        }

        for rawLine in text.components(separatedBy: "\n") {
            var line = rawLine
            while line.count > contentLimit {
                flush()
                let segment = String(line.prefix(contentLimit))
                if !segment.trimmingCharacters(
                    in: .whitespacesAndNewlines).isEmpty {
                    result.append(segment)
                }
                line = String(line.dropFirst(contentLimit))
            }
            let candidate = current.isEmpty
                ? line : current + "\n" + line
            if candidate.count <= contentLimit {
                current = candidate
            } else {
                flush()
                current = line
            }
        }
        flush()
        return result
    }

    static func send(key: String, subject: String,
                     name: String, message: String) async -> Result {
        let messageParts = parts(for: message)
        guard !key.isEmpty,
              !NetworkStatus.shared.isOfflineNow,
              !message.trimmingCharacters(
                in: .whitespacesAndNewlines).isEmpty,
              !messageParts.isEmpty
        else {
            return Result(sentParts: 0,
                          totalParts: messageParts.count)
        }
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"]
            as? String ?? ""
        var sentParts = 0
        for (index, part) in messageParts.enumerated() {
            if index > 0 {
                // Space the parts out so a long report does
                // not look like a burst of form submissions.
                try? await Task.sleep(for: .milliseconds(800))
            }
            guard !NetworkStatus.shared.isOfflineNow,
                  await sendPart(
                    key: key,
                    subject: subjectLine(subject, part: index + 1,
                                     total: messageParts.count,
                                     version: version),
                    name: name,
                    message: partBody(part, part: index + 1,
                                      total: messageParts.count),
                    version: version)
            else { break }
            sentParts += 1
        }
        return Result(sentParts: sentParts,
                      totalParts: messageParts.count)
    }

    private static func subjectLine(_ base: String, part: Int,
                                total: Int,
                                version: String) -> String {
        var subject = base
        if !version.isEmpty {
            subject += " (\(version))"
        }
        if total > 1 {
            subject += " \(part)/\(total)"
        }
        return subject
    }

    private static func partBody(_ part: String, part number: Int,
                                 total: Int) -> String {
        guard total > 1 else { return part }
        return "Pudd1e \(number)/\(total)\n\n" + part
    }

    private static func sendPart(key: String, subject: String,
                                 name: String, message: String,
                                 version: String) async -> Bool {
        var request = URLRequest(
            url: URL(string: "https://api.web3forms.com/submit")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 20
        let body: [String: String] = [
            "access_key": key,
            "subject": subject,
            "from_name": "Pudd1e",
            "name": name.trimmingCharacters(
                in: .whitespacesAndNewlines).isEmpty
                ? "anonymous" : name,
            "message": message,
            "app_version": version,
            "botcheck": "",
        ]
        guard let httpBody = try? JSONSerialization.data(
            withJSONObject: body)
        else { return false }
        request.httpBody = httpBody
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let object = try? JSONSerialization.jsonObject(with: data)
                as? [String: Any],
              object["success"] as? Bool == true
        else { return false }
        // The relay also answers success for its placeholder
        // key while sending no email. Never report that as a
        // delivered report.
        let responseMessage = ((object["body"] as? [String: Any])?["message"]
            as? String ?? object["message"] as? String ?? "")
            .lowercased()
        return !responseMessage.contains("insert your actual")
            && !responseMessage.contains("your_access_key")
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
    private static let maxAttachmentCharacters = 8000
    private static let maxLogLines = 35
    private static let maxHistoryEntries = 15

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
            if diagnosticsCharacters > 3000 {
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
    @ObservedObject private var betaFeatures = BetaFeatures.shared
    /// The feature-test records, so recorded results can ride
    /// along automatically whenever feedback is sent.
    @AppStorage("poth0le.featureTests") private var rawFeatureTests = "{}"
    /// Beta automatic-test records, attached the same way
    /// while beta features are visible. Hidden again on
    /// the next launch of a release build.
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
                Text(CL("匿名で送信できます。送信する前に、内容を確認する画面が出ます。ログと解析結果（接続診断を含みます）は、端末の識別子やパス、プロファイル名などを伏せ字にしてから添えます。MobileGestaltの内容そのものは送信されません。機能テストの結果を付けている場合は、その結果とメモも一緒に送信されます。長い内容は、本文を先に、詳細を続けて複数のメールに分けて送信します。",
                        "You can send anonymously. A review screen shows the exact contents before sending. Logs and analysis (including connection diagnostics) are attached only after device identifiers, paths, profile names and the like are redacted. MobileGestalt contents themselves are not sent. If you have recorded feature-test results, those results and memos are sent along as well. Long reports are sent in several emails, with the main text first and the details following.",
                        "可以匿名发送。发送前会显示确认内容的画面。日志与分析结果（包括连接诊断）会在隐藏设备标识符、路径、配置文件名称等之后附加。不会发送 MobileGestalt 内容本身。如果已记录功能测试结果，这些结果与备注也会一并发送。较长的内容会分成多封邮件发送，先发送正文，再发送详细内容。",
                        "Puedes enviar de forma anónima. Antes de enviar se muestra una pantalla para revisar el contenido exacto. Los registros y el análisis (incluido el diagnóstico de conexión) se adjuntan tras ocultar identificadores del dispositivo, rutas, nombres de perfiles y similares. No se envía el contenido de MobileGestalt. Si has anotado resultados de la prueba de funciones, esos resultados y notas se envían también. Los informes largos se envían en varios correos, primero el texto principal y después los detalles."))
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
        var attachments: [(name: String, text: String)] = []
        if includesFeatureTests {
            attachments.append((
                CL("機能テストの結果", "Feature Test Results",
                   "功能测试结果",
                   "Resultados de la prueba de funciones"),
                FeatureTestSummary.text(rawRecords: rawFeatureTests)))
        }
        if includesBetaAutoTest {
            attachments.append((
                CL("自動テストの結果", "Automatic Test Results",
                   "自动测试结果",
                   "Resultados de la prueba automática"),
                BetaAutoTest.text(rawRecords: rawBetaAutoTest)))
        }
        if includeDiagnostics {
            attachments.append((
                CL("ログと解析結果", "Logs and Analysis",
                   "日志与分析结果", "Registros y análisis"),
                FeedbackDiagnostics.attachment(store: store)))
        }
        guard !attachments.isEmpty else { return trimmedMessage }
        let names = attachments.map(\.name).joined(
            separator: CL("、", ", ", "、", ", "))
        var message = trimmedMessage + "\n\n"
            + CL("詳細はこの後に続きます：\(names)",
                 "Details follow: \(names)",
                 "详细内容如下：\(names)",
                 "Los detalles siguen a continuación: \(names)")
        for attachment in attachments {
            message += "\n\n---\n" + attachment.text
        }
        return message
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
        let result = await FeedbackRelay.send(
            key: relayKey, subject: "Pudd1e feedback",
            name: item.name, message: item.message)
        resultText = result.isComplete
            ? L("送信しました。ありがとうございます。")
            : result.isPartial
                ? FeedbackRelay.partialMessage
                : L("送信できませんでした。通信環境をご確認の上、もう一度お試しください。")
        if result.isComplete {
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
                Text(CL("翻訳のおかしいところや、言葉の直しを送れます。普通のフィードバックとは別の項目で、ログと解析結果や機能テストの結果は添えられません。匿名で送信でき、送信する前に内容を確認する画面が出ます。長い内容は複数のメールに分けて送信します。",
                        "Send translation mistakes and wording fixes here. This is a separate item from ordinary feedback, and logs, analysis and feature-test results are not attached. You can send anonymously, and a review screen shows the exact contents before sending. Long reports are sent in several emails.",
                        "可以在此发送翻译错误或措辞修正。这与普通反馈是分开的项目，不会附加日志、分析结果或功能测试结果。可以匿名发送，发送前会显示确认内容的画面。较长的内容会分成多封邮件发送。",
                        "Envía aquí errores de traducción y correcciones de redacción. Es un apartado distinto de los comentarios generales, y no se adjuntan registros, análisis ni resultados de la prueba de funciones. Puedes enviar de forma anónima, y antes de enviar se muestra una pantalla para revisar el contenido exacto. Los informes largos se envían en varios correos."))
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
        let result = await FeedbackRelay.send(
            key: relayKey, subject: "Pudd1e language feedback",
            name: item.name, message: item.message)
        resultText = result.isComplete
            ? L("送信しました。ありがとうございます。")
            : result.isPartial
                ? FeedbackRelay.partialMessage
                : L("送信できませんでした。通信環境をご確認の上、もう一度お試しください。")
        if result.isComplete {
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
                        ? CL("匿名で送信されます。ログと解析結果（接続診断を含みます）は、端末の識別子やパス、プロファイル名などを伏せ字にしてあります。MobileGestaltの内容そのものは含まれていません。長い内容は、本文を先に、詳細を続けて複数のメールに分けて送信します。",
                             "Sent anonymously. In the logs and analysis (including connection diagnostics), device identifiers, paths, profile names and the like are redacted. MobileGestalt contents themselves are not included. Long reports are sent in several emails, with the main text first and the details following.",
                             "将匿名发送。日志与分析结果（包括连接诊断）中已隐藏设备标识符、路径、配置文件名称等。不包含 MobileGestalt 内容本身。较长的内容会分成多封邮件发送，先发送正文，再发送详细内容。",
                             "Se envía de forma anónima. En los registros y el análisis (incluido el diagnóstico de conexión) están ocultos los identificadores del dispositivo, las rutas, los nombres de perfiles y similares. No se incluye el contenido de MobileGestalt. Los informes largos se envían en varios correos, primero el texto principal y después los detalles.")
                        : CL("匿名で送信されます。端末の識別子やMobileGestaltの内容は送信されません。長い内容は複数のメールに分けて送信します。",
                             "Sent anonymously. Device identifiers and MobileGestalt contents are not sent. Long reports are sent in several emails.",
                             "将匿名发送。不会发送设备标识符或 MobileGestalt 内容。较长的内容会分成多封邮件发送。",
                             "Se envía de forma anónima. No se envían identificadores del dispositivo ni contenido de MobileGestalt. Los informes largos se envían en varios correos."))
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
