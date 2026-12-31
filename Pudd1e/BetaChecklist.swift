// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — beta-only full checklist. Every bug reported so
// far, checked one item at a time: confirm it, mark it, and
// the next item appears. It is built into beta builds only:
// the entry points check the version name, so a release
// version (27, 27.2.3, …) never shows it, while every beta
// (27 Beta 12, 27.2.3 Beta 4, …) does. Results and memos are
// kept in this app's defaults, can be shared as text, and
// ride along with feedback in beta builds, reviewed in full
// before sending like everything else.
import SwiftUI

enum BetaBuild {
    static var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"]
            as? String ?? ""
    }
    static var isBeta: Bool { isBeta(version: version) }
    static func isBeta(version: String) -> Bool {
        version.localizedCaseInsensitiveContains("beta")
    }
}

struct BetaCheckItem: Identifiable {
    let id: String
    let title: String
    let detail: String
}

enum BetaChecklist {
    /// Built once per language, like the other catalogues:
    /// rebuilding and re-localizing every item on each pass
    /// stuttered while scrolling.
    private static var cachedLanguage = ""
    private static var cachedItems: [BetaCheckItem] = []
    static var items: [BetaCheckItem] {
        let language = L10n.resolved
        if language != cachedLanguage {
            cachedLanguage = language
            cachedItems = makeItems()
        }
        return cachedItems
    }
    private static func item(_ id: String, _ title: String,
                             _ detail: String) -> BetaCheckItem {
        BetaCheckItem(id: id, title: title, detail: detail)
    }
    private static func makeItems() -> [BetaCheckItem] { [
        item("watch-absent-tools",
             CL("Watch文字盤の項目がない", "No Watch Faces item",
                "没有 Watch 表盘项目", "Sin elemento de esferas de Watch"),
             CL("ツール ＞ 作成を開き、壁紙だけがあり、Watch文字盤と文字盤ファイルの取り込みがないことを確認します。",
                "Open Tools > Create and confirm only Wallpaper is there, with no Watch Faces or watch-face file import.",
                "打开“工具 > 创建”，确认只有壁纸，没有 Watch 表盘和表盘文件导入。",
                "Abre Herramientas > Crear y confirma que solo está Fondo, sin esferas de Watch ni importación de archivos de esfera.")),
        item("watch-search-absent",
             CL("文字盤で検索しても出てこない", "Searching for watch faces finds nothing",
                "搜索表盘无结果", "Buscar esferas no da resultados"),
             CL("ツールの検索に「文字盤」と入れ、Watch文字盤の項目が出てこないことを確認します。",
                "Search Tools for watch faces and confirm no Watch Faces item appears.",
                "在工具中搜索“表盘”，确认不出现 Watch 表盘项目。",
                "Busca esferas en Herramientas y confirma que no aparece ningún elemento de esferas de Watch.")),
        item("feedback-review",
             CL("フィードバックの確認画面に中身が出る", "Feedback review shows its contents",
                "反馈确认画面显示内容", "La revisión de comentarios muestra el contenido"),
             CL("フィードバックに文章を書いて送信へ進み、確認画面に全文が出て「送信する」が押せることを確認します。",
                "Write feedback, continue to send, and confirm the review shows the full text and Send is enabled.",
                "填写反馈并进入发送，确认确认画面显示全文且“发送”可用。",
                "Escribe un comentario, continúa para enviar y confirma que la revisión muestra todo el texto y Enviar está activado.")),
        item("feedback-feature-results",
             CL("機能テストの結果が一緒に送られる", "Feature-test results are sent along",
                "功能测试结果一并发送", "Los resultados de la prueba se envían también"),
             CL("機能テストで結果を1つ付け、フィードバックの確認画面にその結果とメモが含まれることを確認します。",
                "Record one feature-test result and confirm it and its memo appear in the feedback review.",
                "记录一项功能测试结果，确认它和备注出现在反馈确认画面中。",
                "Anota un resultado de la prueba de funciones y confirma que aparece con su nota en la revisión de comentarios.")),
        item("feedback-diagnostics",
             CL("診断情報が伏せ字で入る", "Diagnostics are included, redacted",
                "诊断信息已隐藏后包含", "El diagnóstico se incluye oculto"),
             CL("「ログと解析結果も送る」をオンにし、確認画面に接続診断が入り、パスや識別子が伏せ字になっていることを確認します。",
                "Turn on Include Logs and Analysis and confirm connection diagnostics appear with paths and identifiers redacted.",
                "开启“同时发送日志与分析结果”，确认包含连接诊断，且路径和标识符已隐藏。",
                "Activa Incluir registros y análisis y confirma que el diagnóstico de conexión aparece con rutas e identificadores ocultos.")),
        item("language-feedback-independent",
             CL("言語のフィードバックが独立している", "Language Feedback is separate",
                "语言反馈是独立项目", "Los comentarios sobre el idioma son independientes"),
             CL("ツール ＞ その他に、フィードバックとは別に「言語のフィードバック」があることを確認します。",
                "Confirm Language Feedback appears separately from Feedback in Tools > More.",
                "确认“工具 > 其他”中“语言反馈”与“反馈”分开显示。",
                "Confirma que Comentarios sobre el idioma aparece separado de Comentarios en Herramientas > Más.")),
        item("keyboard-minimize",
             CL("キーボードの最小化ボタン", "Keyboard minimize button",
                "键盘最小化按钮", "Botón para minimizar el teclado"),
             CL("文字入力の画面でキーボードを開き、上の下向き矢印を押すとキーボードが閉じることを確認します。検索欄とシートでも確認します。",
                "Open the keyboard on a text screen and confirm the down chevron above it hides it. Check search fields and sheets too.",
                "在文字输入画面打开键盘，确认上方下箭头可关闭键盘。搜索栏和表单中也确认。",
                "Abre el teclado en una pantalla de texto y confirma que la flecha hacia abajo lo oculta. Compruébalo también en búsqueda y hojas.")),
        item("keyboard-scroll",
             CL("スクロールでキーボードが閉じる", "Scrolling dismisses the keyboard",
                "滚动可关闭键盘", "Desplazar oculta el teclado"),
             CL("キーボードを開いたまま画面をスクロールし、キーボードが閉じることを確認します。",
                "With the keyboard open, scroll the screen and confirm the keyboard dismisses.",
                "键盘打开时滚动画面，确认键盘关闭。",
                "Con el teclado abierto, desplaza la pantalla y confirma que el teclado se oculta.")),
        item("wifi-share-intuitive",
             CL("Wi-Fiファイル共有が直感的", "Wi-Fi sharing is intuitive",
                "Wi-Fi 文件共享直观易用", "Compartir por Wi-Fi es intuitivo"),
             CL("Wi-Fiファイル共有でファイル、写真、動画、カメラ撮影を選んで開始し、パソコンから開けることを確認します。",
                "In Wi-Fi File Sharing, choose files, photos, videos or a camera capture, start sharing, and open them from a computer.",
                "在 Wi-Fi 文件共享中选择文件、照片、视频或相机拍摄，开始共享并从电脑打开。",
                "En Compartir archivos por Wi-Fi, elige archivos, fotos, vídeos o una captura, inicia y ábrelos desde un ordenador.")),
        item("wifi-share-safety",
             CL("Wi-Fi共有の安全と受け渡し", "Wi-Fi sharing safety and transfer",
                "Wi-Fi 共享的安全与传输", "Seguridad y transferencia por Wi-Fi"),
             CL("暗証番号、10分での自動停止、画面を離れたときの停止、日本語ファイル名でのダウンロードと複数アップロードを確認します。",
                "Check the PIN, automatic stop after 10 minutes, stopping when leaving the screen, downloads with Japanese filenames and multiple uploads.",
                "确认密码、10 分钟自动停止、离开画面时停止、日文文件名下载和多文件上传。",
                "Comprueba el PIN, la detención automática a los 10 minutos, al salir de la pantalla, descargas con nombres en japonés y subidas múltiples.")),
        item("file-browser-editor",
             CL("ファイルブラウザと編集が合成されている", "File browser and editor are combined",
                "文件浏览器与编辑已合并", "Explorador y editor de archivos combinados"),
             CL("ツール ＞ 閲覧 ＞ ファイルブラウザからファイルを開き、そのまま plist、SQLite、テキスト、Hex、ZIP の編集や復元へ進めることを確認します。",
                "Open a file from Tools > Browse > File Browser and confirm plist, SQLite, text, Hex and ZIP editing and restore are reachable directly.",
                "从“工具 > 浏览 > 文件浏览器”打开文件，确认可直接进入 plist、SQLite、文本、Hex、ZIP 编辑与恢复。",
                "Abre un archivo desde Herramientas > Explorar > Explorador de archivos y confirma que puedes editar y restaurar plist, SQLite, texto, Hex y ZIP directamente.")),
        item("file-editor-safety",
             CL("ファイル編集の警告と復元", "File-editing warnings and restore",
                "文件编辑警告与恢复", "Avisos y restauración al editar archivos"),
             CL("危険な編集では赤い警告とロックが出て、変更前の自動バックアップと失敗時の復元が用意されていることを確認します。",
                "Confirm dangerous edits show the red warning and lock, with an automatic backup before changes and restore on failure.",
                "确认危险编辑显示红色警告和锁定，并有更改前自动备份和失败时恢复。",
                "Confirma que las ediciones peligrosas muestran el aviso rojo y el bloqueo, con copia automática previa y restauración si falla.")),
        item("apply-bar-hidden",
             CL("変更していないとき適用バーが出ない", "No apply bar without changes",
                "未更改时不显示应用栏", "Sin barra de aplicar si no hay cambios"),
             CL("ホーム画面と通知まわりの小物などトグルの画面を開き、何も選んでいないときに下の適用バーが出ないことを確認します。",
                "Open a toggle screen such as Home Screen and Notification Extras and confirm no apply bar appears before anything is chosen.",
                "打开“主屏幕与通知小调整”等开关画面，确认未选择任何内容时不显示下方应用栏。",
                "Abre una pantalla de interruptores, como Extras de inicio y notificaciones, y confirma que no aparece la barra de aplicar sin elegir nada.")),
        item("toggle-revert-bar",
             CL("トグルを戻すと適用バーが消える", "Reverting a toggle hides the apply bar",
                "还原开关后应用栏消失", "Al revertir un interruptor, la barra desaparece"),
             CL("トグルをオンにして適用バーを出し、オフに戻すと件数とバーが消えることを確認します。",
                "Turn a toggle on to show the apply bar, turn it back off, and confirm the count and bar disappear.",
                "打开一个开关显示应用栏，再关掉，确认计数和应用栏消失。",
                "Activa un interruptor para mostrar la barra, desactívalo y confirma que el recuento y la barra desaparecen.")),
        item("preset-no-scroll-jump",
             CL("プリセットでスクロールが飛ばない", "Presets do not jump the scroll position",
                "预设不会跳动滚动位置", "Los preajustes no hacen saltar el desplazamiento"),
             CL("プリセットを下の方までスクロールして切り替え、表示位置が先頭へ飛ばないことを確認します。",
                "Scroll down in Presets, toggle one, and confirm the view does not jump to the top.",
                "在预设中向下滚动并切换一项，确认画面不会跳回顶部。",
                "Desplázate en Preajustes, cambia uno y confirma que la vista no salta al principio.")),
        item("preset-revert-count",
             CL("プリセットを戻すと予約が消える", "Reverting a preset clears the reservation",
                "还原预设后取消暂存", "Al revertir un preajuste se cancela la reserva"),
             CL("プリセットをオンにしてからオフに戻し、適用バーと件数が消えることを確認します。",
                "Turn a preset on and back off, and confirm the apply bar and count disappear.",
                "打开预设再关掉，确认应用栏和计数消失。",
                "Activa un preajuste y desactívalo; confirma que la barra y el recuento desaparecen.")),
        item("candidate-bar-selected",
             CL("実行バーは選んだときだけ出る", "Action bars appear only after choosing",
                "操作栏仅在选择后显示", "Las barras de acción aparecen solo tras elegir"),
             CL("候補画面で何も選んでいないとき主ボタンが出ず、選ぶと出ることを確認します。選択なしで使える副ボタンは残ります。",
                "On a candidate screen, confirm the main button is hidden until something is chosen, while secondary buttons usable without a choice remain.",
                "在候选画面确认未选择时主按钮不显示，选择后显示；无需选择的副按钮仍保留。",
                "En una pantalla candidata, confirma que el botón principal se oculta hasta elegir algo y que los secundarios utilizables sin elegir permanecen.")),
        item("locked-bar-hidden",
             CL("ロック中も変更なしではバーが出ない", "No bar while locked without changes",
                "锁定且未更改时不显示栏", "Sin barra bloqueado y sin cambios"),
             CL("危険な項目がロックされたトグル画面で、変更がないときに適用バーが出ず、上部の赤い警告だけが出ることを確認します。",
                "On a locked toggle screen with no changes, confirm no apply bar appears and only the red warning at the top remains.",
                "在危险项目锁定的开关画面且未更改时，确认不显示应用栏，只显示顶部红色警告。",
                "En una pantalla bloqueada sin cambios, confirma que no aparece la barra y solo queda el aviso rojo superior.")),
        item("liquid-glass-apply",
             CL("Liquid Glassの調整が適用できる", "Liquid Glass settings apply",
                "Liquid Glass 调整可应用", "Los ajustes de Liquid Glass se aplican"),
             CL("Liquid Glassの調整を1つ選んで適用し、権限エラーにならず、選択が残ることを確認します。",
                "Choose one Liquid Glass setting, apply it, and confirm there is no permission error and the selection remains.",
                "选择一项 Liquid Glass 调整并应用，确认没有权限错误且选择保留。",
                "Elige un ajuste de Liquid Glass, aplícalo y confirma que no hay error de permisos y la selección permanece.")),
        item("liquid-glass-respring",
             CL("Liquid Glassにリスプリングがある", "Liquid Glass has a respring button",
                "Liquid Glass 有注销按钮", "Liquid Glass tiene botón de respring"),
             CL("Liquid Glassの調整画面の右上に、プリセットの「すべて解除」の横と同じリスプリングのアイコンがあることを確認します。",
                "Confirm the Liquid Glass screen has the same respring icon at the top right as beside Clear All in Presets.",
                "确认 Liquid Glass 调整画面右上角有与预设“全部解除”旁相同的注销图标。",
                "Confirma que la pantalla de Liquid Glass tiene arriba a la derecha el mismo icono de respring que junto a Borrar todo en Preajustes.")),
        item("subtype-labels",
             CL("サブタイプに機種名が出る", "Subtypes show model names",
                "子类型显示机型名称", "Los subtipos muestran nombres de modelo"),
             CL("サブタイプの一覧で、2436、2556、2736、2796、2976、2622、2868 に機種名が出て、2670 には対応機種名が未確認である旨の説明が出ることを確認します。",
                "Confirm subtypes 2436, 2556, 2736, 2796, 2976, 2622 and 2868 show model names, and 2670 explains that its model is not confirmed.",
                "确认子类型 2436、2556、2736、2796、2976、2622、2868 显示机型名称，2670 显示机型未确认的说明。",
                "Confirma que los subtipos 2436, 2556, 2736, 2796, 2976, 2622 y 2868 muestran nombres de modelo y que 2670 explica que su modelo no está confirmado.")),
        item("subtype-explanations",
             CL("サブタイプの説明が揃っている", "Subtype explanations are consistent",
                "子类型说明统一", "Las explicaciones de subtipo son coherentes"),
             CL("ホームバーの説明は2436だけにあり、他のサブタイプの説明は同じ形に揃っていることを確認します。",
                "Confirm only 2436 mentions the home bar and the other subtype explanations share the same form.",
                "确认只有 2436 提到主屏幕条，其他子类型说明形式统一。",
                "Confirma que solo 2436 menciona la barra de inicio y que las demás explicaciones tienen la misma forma.")),
        item("subtype-applies",
             CL("サブタイプが実際に変わる", "The subtype actually changes",
                "子类型确实会改变", "El subtipo cambia de verdad"),
             CL("サブタイプを切り替えて適用し、リスプリングまたは再起動後に Dynamic Island の配置やホームバーの有無が変わることを確認します。元に戻せることも確認します。",
                "Change the subtype, apply, respring or restart, and confirm the Dynamic Island layout or home bar changes. Confirm you can revert it too.",
                "切换子类型并应用，注销或重启后确认 Dynamic Island 布局或主屏幕条发生变化，并确认可以还原。",
                "Cambia el subtipo, aplica, haz respring o reinicia y confirma que cambia Dynamic Island o la barra de inicio. Confirma también que puedes revertirlo.")),
        item("subtype-old-code",
             CL("古い設定コードのサブタイプが読める", "Old settings codes keep their subtype",
                "旧设置代码的子类型可读取", "Los códigos antiguos conservan el subtipo"),
             CL("以前保存したプロファイルや設定コードを読み込み、サブタイプが正しい項目として予約されることを確認します。",
                "Load an older profile or settings code and confirm its subtype is staged under the correct item.",
                "载入以前保存的配置文件或设置代码，确认子类型暂存到正确项目。",
                "Carga un perfil o código antiguo y confirma que el subtipo se prepara en el elemento correcto.")),
        item("island-always-render",
             CL("Dynamic Islandを常に描画", "Always render Dynamic Island",
                "始终绘制 Dynamic Island", "Dibujar siempre Dynamic Island"),
             CL("プリセットで「Dynamic Islandを常に描画」を予約して適用し、戻すと予約が消えることを確認します。",
                "Stage and apply Always Render Dynamic Island in Presets, and confirm reverting it clears the reservation.",
                "在预设中暂存并应用“始终绘制 Dynamic Island”，确认还原后暂存消失。",
                "Prepara y aplica Dibujar siempre Dynamic Island en Preajustes y confirma que al revertirlo se cancela la reserva.")),
        item("toggle-not-revert",
             CL("適用したトグルが勝手に戻らない", "Applied toggles do not revert",
                "已应用开关不会自行还原", "Los interruptores aplicados no se revierten"),
             CL("トグルを選んで適用し、画面を開き直しても選んだ状態のままであることを確認します。",
                "Apply a toggle, reopen the screen, and confirm the chosen state remains.",
                "应用一个开关，重新打开画面，确认所选状态保留。",
                "Aplica un interruptor, reabre la pantalla y confirma que el estado elegido permanece.")),
        item("dangerous-lock-restore",
             CL("危険な項目のロックと復元", "Dangerous-item lock and restore",
                "危险项目锁定与恢复", "Bloqueo y restauración de elementos peligrosos"),
             CL("「危険な項目の有効化」がオフの間は変更できず、バックアップからの復元はできることを確認します。",
                "Confirm changes are blocked while Enable Dangerous Items is off, but restoring from a backup still works.",
                "确认“启用危险项目”关闭时不能更改，但仍可从备份恢复。",
                "Confirma que con Activar elementos peligrosos desactivado no se puede cambiar, pero sí restaurar desde una copia.")),
        item("backup-restore-export",
             CL("バックアップ、復元、書き出し", "Backup, restore and export",
                "备份、恢复与导出", "Copia, restauración y exportación"),
             CL("変更前に自動バックアップが作られ、復元と書き出しができることを確認します。",
                "Confirm an automatic backup is created before changes and that restore and export work.",
                "确认更改前会自动创建备份，且恢复和导出可用。",
                "Confirma que se crea una copia automática antes de cambiar y que restaurar y exportar funcionan.")),
        item("preset-change-list",
             CL("変更一覧と個別取り消し", "Change list and individual cancel",
                "更改列表与单独取消", "Lista de cambios y cancelación individual"),
             CL("予約件数をタップし、変更前と変更後の一覧から1件だけ取り消せることを確認します。",
                "Tap the staged count and confirm one change can be cancelled from the before-and-after list.",
                "点按暂存数量，确认可在更改前后列表中单独取消一项。",
                "Toca el recuento preparado y confirma que puedes cancelar un cambio desde la lista de antes y después.")),
        item("individual-settings",
             CL("個別設定の検索と入力", "Individual settings search and input",
                "个别设置的搜索与输入", "Búsqueda e introducción en ajustes individuales"),
             CL("個別設定で検索と分類が使え、数値の項目には数字だけ入力できることを確認します。",
                "Confirm search and categories work in Individual Settings and numeric items accept digits only.",
                "确认个别设置可搜索和分类，数值项目只能输入数字。",
                "Confirma que la búsqueda y las categorías funcionan en Ajustes individuales y que los valores numéricos solo aceptan dígitos.")),
        item("key-editor-types",
             CL("キー編集の値の種類", "Key editor value types",
                "键编辑的值类型", "Tipos de valor en el editor de claves"),
             CL("キー編集で文字列、数値、真偽、その他を選んで編集できることを確認します。",
                "Confirm the key editor can choose string, number, boolean or other value types.",
                "确认键编辑可选择字符串、数值、布尔或其他值类型。",
                "Confirma que el editor de claves permite elegir texto, número, booleano u otro tipo.")),
        item("localization-no-mixing",
             CL("多言語化で混じらない", "No language mixing",
                "多语言不混杂", "Sin mezcla de idiomas"),
             CL("言語を English、简体中文、Español に切り替え、各画面に日本語が混じらないことを確認します。",
                "Switch the language to English, Simplified Chinese and Spanish and confirm Japanese does not remain mixed in.",
                "切换到 English、简体中文、Español，确认各画面不混入日语。",
                "Cambia el idioma a English, 简体中文 y Español y confirma que no queda japonés mezclado.")),
        item("formal-names-cautions",
             CL("正式名称と注意書き", "Formal names and cautions",
                "正式名称与注意事项", "Nombres formales y avisos"),
             CL("Dynamic Island などの正式名称が使われ、注意書きが残っていることを確認します。",
                "Confirm formal names such as Dynamic Island are used and cautions remain.",
                "确认使用 Dynamic Island 等正式名称，且注意事项仍在。",
                "Confirma que se usan nombres formales como Dynamic Island y que los avisos permanecen.")),
        item("backup-export-one-line",
             CL("「書き出す」が1行で出る", "Export stays on one line",
                "“导出”保持一行", "Exportar queda en una línea"),
             CL("バックアップ画面で「書き出す」が改行されず、長い言語や大きい文字でもボタン全体が次の行へ回ることを確認します。",
                "Confirm Export does not wrap in Backups, and with long languages or large text the whole button moves to the next line instead.",
                "确认备份画面中“导出”不换行，长语言或大字体时整个按钮移到下一行。",
                "Confirma que Exportar no se parte en Copias y que con idiomas largos o texto grande todo el botón pasa a la siguiente línea.")),
        item("camera-circle",
             CL("カメラの円が被らない", "Camera circle does not overlap",
                "相机圆圈不重叠", "El círculo de la cámara no se superpone"),
             CL("設定コードのカメラ画面で、円が映像の中に収まり、シャッターボタンに被らないことを確認します。",
                "Confirm the circle fits inside the camera view and does not overlap the shutter button.",
                "确认设置代码相机画面中圆圈在画面内且不遮挡快门按钮。",
                "Confirma que el círculo cabe en la vista de la cámara y no tapa el botón del obturador.")),
        item("dangerous-name-settings",
             CL("設定の名前が新しい", "The settings name is updated",
                "设置名称已更新", "El nombre del ajuste está actualizado"),
             CL("設定に「危険な項目の有効化」と出ることを確認します。",
                "Confirm Settings shows Enable Dangerous Items.",
                "确认设置中显示“启用危险项目”。",
                "Confirma que Ajustes muestra Activar elementos peligrosos.")),
        item("dangerous-name-warnings",
             CL("警告文の名前が新しい", "Warnings use the new name",
                "警告文使用新名称", "Los avisos usan el nombre nuevo"),
             CL("各項目の赤い警告文が「危険な項目の有効化」を案内していることを確認します。",
                "Confirm each red warning refers to Enable Dangerous Items.",
                "确认各项目的红色警告都指向“启用危险项目”。",
                "Confirma que cada aviso rojo se refiere a Activar elementos peligrosos.")),
        item("daemon-absent",
             CL("デーモン無効化がない", "No daemon disabling",
                "没有守护进程禁用", "Sin desactivación de demonios"),
             CL("ツール、検索、機能テスト、アプリ内の説明にデーモン無効化がないことを確認します。",
                "Confirm daemon disabling is absent from Tools, search, Feature Tests and in-app descriptions.",
                "确认工具、搜索、功能测试和应用内说明中都没有守护进程禁用。",
                "Confirma que la desactivación de demonios no está en Herramientas, búsqueda, prueba de funciones ni descripciones.")),
        item("scrolling-smooth",
             CL("スクロールが滑らか", "Scrolling is smooth",
                "滚动流畅", "Desplazamiento suave"),
             CL("プリセット、個別設定、キー編集、ツール、機能テスト、ファイルブラウザを速くスクロールし、カクカクしないことを確認します。",
                "Scroll Presets, Individual Settings, Key Editor, Tools, Feature Tests and File Browser quickly and confirm they do not stutter.",
                "快速滚动预设、个别设置、键编辑、工具、功能测试和文件浏览器，确认不卡顿。",
                "Desplaza rápido Preajustes, Ajustes individuales, Editor de claves, Herramientas, Prueba de funciones y Explorador, y confirma que no se entrecorta.")),
        item("appearance-checkmark",
             CL("外観のチェックマークが移動する", "Appearance checkmark moves",
                "外观的勾选标记会移动", "La marca de Apariencia se mueve"),
             CL("外観でアクセントカラーを何度も切り替え、チェックマークが毎回選んだ色へ移動することを確認します。",
                "Switch accent colours repeatedly in Appearance and confirm the checkmark moves to the chosen colour every time.",
                "在外观中多次切换强调色，确认勾选标记每次都移到所选颜色。",
                "Cambia el color de acento varias veces en Apariencia y confirma que la marca se mueve siempre al color elegido.")),
        item("language-checkmark",
             CL("言語のチェックマークが移動する", "Language checkmark moves",
                "语言的勾选标记会移动", "La marca de idioma se mueve"),
             CL("言語を切り替えてチェックマークが移動し、画面を開き直しても選択が残ることを確認します。",
                "Switch languages, confirm the checkmark moves, and reopen the screen to confirm the choice remains.",
                "切换语言，确认勾选标记移动，重新打开画面后选择仍保留。",
                "Cambia de idioma, confirma que la marca se mueve y reabre la pantalla para ver que la elección permanece.")),
        item("particle-sphere",
             CL("青い粒が球になって動く", "Blue grains form a moving sphere",
                "蓝色粒子形成运动的球体", "Los granos azules forman una esfera en movimiento"),
             CL("プロファイルと設定コードで、細かい青い粒が球の形に集まってゆっくり回ることを確認します。",
                "Confirm fine blue grains gather into a slowly turning sphere in Profiles and Settings Code.",
                "确认在配置文件与设置代码中，细小蓝色粒子聚成缓慢旋转的球体。",
                "Confirma que los granos azules finos forman una esfera que gira despacio en Perfiles y código de ajustes.")),
        item("particle-uniform",
             CL("粒の大きさが均一", "Grains are uniform in size",
                "粒子大小均匀", "Los granos tienen tamaño uniforme"),
             CL("画面、保存した写真、保存した動画のどれでも、粒の大きさがそろっていることを確認します。",
                "Confirm grains are the same size on screen and in saved photos and videos.",
                "确认画面、保存的照片和视频中粒子大小一致。",
                "Confirma que los granos tienen el mismo tamaño en pantalla y en fotos y vídeos guardados.")),
        item("particle-photo",
             CL("設定コードの写真を読み戻せる", "Settings-code photos read back",
                "设置代码照片可读回", "Las fotos del código se pueden leer"),
             CL("設定コードの写真を保存して読み込み、同じ設定に戻ることを確認します。",
                "Save a settings-code photo, load it, and confirm the same settings return.",
                "保存设置代码照片并载入，确认恢复相同设置。",
                "Guarda una foto del código de ajustes, cárgala y confirma que vuelven los mismos ajustes.")),
        item("particle-video",
             CL("設定コードの動画を読み戻せる", "Settings-code videos read back",
                "设置代码视频可读回", "Los vídeos del código se pueden leer"),
             CL("設定コードの動画を保存して読み込み、同じ設定に戻ることを確認します。",
                "Save a settings-code video, load it, and confirm the same settings return.",
                "保存设置代码视频并载入，确认恢复相同设置。",
                "Guarda un vídeo del código de ajustes, cárgalo y confirma que vuelven los mismos ajustes.")),
        item("particle-old-photo",
             CL("古い設定コードの写真が読める", "Old settings-code photos still read",
                "旧设置代码照片仍可读取", "Las fotos antiguas del código aún se leen"),
             CL("以前の形式で保存した青い粒子の写真を読み込み、設定に戻ることを確認します。",
                "Load a blue-particle photo saved in an older format and confirm the settings return.",
                "载入旧格式保存的蓝色粒子照片，确认设置恢复。",
                "Carga una foto de partículas azules guardada en un formato anterior y confirma que los ajustes vuelven.")),
        item("particle-invisible-pixels",
             CL("画素のデータが見えない", "Pixel data is invisible",
                "像素数据不可见", "Los datos en píxeles son invisibles"),
             CL("画面と動画で背景のちらつきが見えず、細かい背景色の画素から設定コードを読み戻せることを確認します。",
                "Confirm no background flicker is visible on screen or in video, and the code reads back from the fine background-colour pixels.",
                "确认画面和视频中看不到背景闪烁，且可从细小背景色像素读回设置代码。",
                "Confirma que no se ve parpadeo de fondo en pantalla ni en vídeo y que el código se lee desde los píxeles finos de fondo.")),
        item("profile-code-unified",
             CL("プロファイルと設定コードが統一されている", "Profiles and codes are unified",
                "配置文件与设置代码已统一", "Perfiles y códigos están unificados"),
             CL("1つの写真、ファイル、文字列のどれからでも、プロファイルとプリセットの変更が一緒に戻ることを確認します。共有されるのは変更した値だけです。",
                "Confirm one photo, file or string restores both the profile and preset changes, and only changed values are shared.",
                "确认一张照片、一个文件或一串文字都能同时恢复配置文件和预设更改，且只分享更改过的值。",
                "Confirma que una foto, archivo o texto restaura el perfil y los cambios de preajustes, y que solo se comparten valores cambiados.")),
        item("code-import-detect",
             CL("読み込みの種類を自動判別する", "Import kind is detected automatically",
                "自动判别导入类型", "El tipo de importación se detecta automáticamente"),
             CL("写真、動画、ファイル、文字列、JSON のどれを読み込んでも、種類を自動で判別して復元できることを確認します。",
                "Confirm photos, videos, files, strings and JSON are detected automatically and restored.",
                "确认照片、视频、文件、文字和 JSON 都能自动判别并恢复。",
                "Confirma que fotos, vídeos, archivos, textos y JSON se detectan automáticamente y se restauran.")),
        item("offline-normal",
             CL("オフラインでも通常機能が使える", "Normal features work offline",
                "离线时常用功能可用", "Las funciones normales van sin conexión"),
             CL("機内モードで起動し、プリセット、ツール、バックアップなどの通常機能がそのまま使えることを確認します。",
                "Launch in Airplane Mode and confirm normal features such as Presets, Tools and Backups still work.",
                "在飞行模式下启动，确认预设、工具、备份等常用功能仍可用。",
                "Inicia en modo avión y confirma que funciones normales como Preajustes, Herramientas y Copias siguen funcionando.")),
        item("offline-feedback",
             CL("オフラインのフィードバック表示", "Offline feedback notice",
                "离线反馈提示", "Aviso de comentarios sin conexión"),
             CL("機内モードでフィードバック、言語のフィードバック、機能テストを開き、オフライン表示が出て、書いた内容をコピーできることを確認します。",
                "In Airplane Mode, open Feedback, Language Feedback and Feature Tests; confirm the offline notice appears and written contents can be copied.",
                "在飞行模式下打开反馈、语言反馈和功能测试，确认显示离线提示且可复制已写内容。",
                "En modo avión, abre Comentarios, Comentarios sobre el idioma y Prueba de funciones; confirma el aviso sin conexión y que puedes copiar lo escrito.")),
        item("offline-update-diagnostics",
             CL("オフラインの更新と診断", "Offline update and diagnostics",
                "离线更新与诊断", "Actualización y diagnóstico sin conexión"),
             CL("機内モードでソフトウェアアップデートとネットワーク診断を開き、待たされずにオフラインの旨が出ることを確認します。",
                "In Airplane Mode, open Software Update and Network Diagnostics and confirm the offline message appears without a long wait.",
                "在飞行模式下打开软件更新和网络诊断，确认无需久等即显示离线提示。",
                "En modo avión, abre Actualización de software y Diagnóstico de red y confirma que el aviso aparece sin esperar mucho.")),
        item("result-message-fit",
             CL("結果メッセージがはみ出さない", "Result messages do not overflow",
                "结果消息不溢出", "Los mensajes de resultado no se salen"),
             CL("長い結果メッセージが、ガラスの外へはみ出さずに表示されることを確認します。",
                "Confirm long result messages stay inside the glass surface.",
                "确认长结果消息不超出玻璃表面。",
                "Confirma que los mensajes largos de resultado quedan dentro de la superficie de cristal.")),
        item("settings-gear",
             CL("設定ボタンが被らない", "Settings button does not overlap",
                "设置按钮不重叠", "El botón de ajustes no se superpone"),
             CL("右上の丸い設定ボタンが、タブバーと同じ条件でだけ出て、他の表示に被らないことを確認します。",
                "Confirm the round settings button at the top right appears only with the tab bar and never overlaps other content.",
                "确认右上角圆形设置按钮仅与标签栏同时出现，且不遮挡其他内容。",
                "Confirma que el botón redondo de ajustes aparece solo con la barra de pestañas y nunca tapa otro contenido.")),
        item("info-values",
             CL("情報の値がすぐ出る", "Info values show immediately",
                "信息值立即显示", "Los valores de Información se muestran al instante"),
             CL("情報画面の値が最初から表示され、タップしても入力画面が出ないことを確認します。",
                "Confirm values on the Info screen show from the start and tapping them opens no input dialog.",
                "确认信息画面数值一开始就显示，点按不会打开输入对话框。",
                "Confirma que los valores de Información se ven desde el principio y tocarlos no abre ningún diálogo.")),
        item("tab-structure",
             CL("タブと項目の配置", "Tab and item layout",
                "标签页与项目布局", "Distribución de pestañas y elementos"),
             CL("ホーム、プリセット、ツール、バックアップ、情報の5タブで、パックは1階層下、キー編集はプリセットの下、個別設定はツール、壁紙はツール ＞ 作成の直下にあることを確認します。",
                "Confirm the five tabs Home, Presets, Tools, Backups and Info, with Packs one level down, Key Editor at the bottom of Presets, Individual Settings in Tools and Wallpaper directly under Tools > Create.",
                "确认主页、预设、工具、备份、信息五个标签页，包在下一层，键编辑在预设底部，个别设置在工具中，壁纸在“工具 > 创建”直下。",
                "Confirma las cinco pestañas Inicio, Preajustes, Herramientas, Copias e Información, con Paquetes un nivel abajo, Editor de claves al final de Preajustes, Ajustes individuales en Herramientas y Fondo directo en Herramientas > Crear.")),
        item("deleted-items-absent",
             CL("削除済み項目が出てこない", "Deleted items do not appear",
                "已删除项目不出现", "Los elementos eliminados no aparecen"),
             CL("AI、IPAのインストール、アイコンメーカー、PosterBoard、Live Activity、ウィジェットなどの削除済み項目が出てこないことを確認します。",
                "Confirm deleted items such as AI, IPA installation, icon maker, PosterBoard, Live Activity and widgets do not appear.",
                "确认 AI、IPA 安装、图标制作、PosterBoard、Live Activity、小组件等已删除项目不出现。",
                "Confirma que no aparecen elementos eliminados como IA, instalación de IPA, creador de iconos, PosterBoard, Live Activity ni widgets.")),
        item("feature-tests-catalogue",
             CL("機能テストの一覧が正しい", "Feature-test list is correct",
                "功能测试列表正确", "La lista de la prueba de funciones es correcta"),
             CL("機能テストに Watch文字盤とデーモン無効化がなく、言語のフィードバックがあることを確認します。",
                "Confirm Feature Tests has no Watch Faces or daemon disabling, and does have Language Feedback.",
                "确认功能测试中没有 Watch 表盘和守护进程禁用，且有语言反馈。",
                "Confirma que la prueba de funciones no tiene esferas de Watch ni desactivación de demonios, y sí Comentarios sobre el idioma.")),
        item("feature-test-send-review",
             CL("機能テストの送信確認", "Feature-test send review",
                "功能测试发送确认", "Revisión de envío de la prueba"),
             CL("機能テストの結果送信で、確認画面に進み具合、結果、メモの全文が出ることを確認します。",
                "Confirm sending feature-test results shows progress, results and memos in full on the review screen.",
                "确认发送功能测试结果时，确认画面完整显示进度、结果和备注。",
                "Confirma que al enviar resultados de la prueba, la revisión muestra progreso, resultados y notas completos.")),
        item("language-feedback-review",
             CL("言語のフィードバックの送信確認", "Language-feedback send review",
                "语言反馈发送确认", "Revisión de comentarios sobre el idioma"),
             CL("言語のフィードバックの確認画面に全文が出て、ログと解析結果や機能テストの結果が添えられないことを確認します。",
                "Confirm the Language Feedback review shows the full text and attaches no logs, analysis or feature-test results.",
                "确认语言反馈确认画面显示全文，且不附加日志、分析或功能测试结果。",
                "Confirma que la revisión de Comentarios sobre el idioma muestra todo el texto y no adjunta registros, análisis ni resultados de la prueba.")),
        item("icon-appearance",
             CL("アイコンの見た目", "Icon appearance",
                "图标外观", "Aspecto del icono"),
             CL("アイコンがライトとダークで透明背景になり、代替アイコンの紫と黄色が使え、色合いアイコンがないことを確認します。",
                "Confirm the icon has a transparent background in light and dark, purple and yellow alternates work, and there is no tinted icon.",
                "确认图标在浅色和深色下均为透明背景，紫色和黄色备用图标可用，且没有色调图标。",
                "Confirma que el icono tiene fondo transparente en claro y oscuro, que los alternativos morado y amarillo funcionan y que no hay icono tintado.")),
        item("reduce-motion-particles",
             CL("視差効果を減らすと粒が止まる", "Reduce Motion stops the grains",
                "减少动态效果时粒子停止", "Reducir movimiento detiene los granos"),
             CL("「視差効果を減らす」をオンにし、青い粒の球と背景の交互表示が止まることを確認します。",
                "Turn on Reduce Motion and confirm the blue-grain sphere and alternating background stop.",
                "开启“减少动态效果”，确认蓝色粒子球和背景交替显示停止。",
                "Activa Reducir movimiento y confirma que la esfera de granos azules y el fondo alternante se detienen.")),
    ] }

    static func load(_ raw: String) -> [String: FeatureTestRecord] {
        FeatureTestStore.load(raw)
    }
    static func result(of item: BetaCheckItem,
                       in records: [String: FeatureTestRecord])
        -> FeatureTestResult {
        FeatureTestResult(rawValue: records[item.id]?.result ?? "")
            ?? .untested
    }
    static func hasResults(rawRecords: String) -> Bool {
        guard BetaBuild.isBeta else { return false }
        let records = load(rawRecords)
        return items.contains {
            result(of: $0, in: records) != .untested
                || !(records[$0.id]?.memo ?? "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .isEmpty
        }
    }
    static func progress(rawRecords: String) -> String {
        let records = load(rawRecords)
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
        let records = load(rawRecords)
        var lines = [CL("全項目テスト結果", "Full Checklist Results",
                        "全项目测试结果",
                        "Resultados de la lista completa"),
                     progress(rawRecords: rawRecords), ""]
        for (index, item) in items.enumerated() {
            var line = "\(index + 1). "
                + "\(result(of: item, in: records).title): \(item.title)"
            if let memo = records[item.id]?.memo, !memo.isEmpty {
                line += " — \(memo)"
            }
            lines.append(line)
        }
        return lines.joined(separator: "\n")
    }
}

/// One item at a time. Marking an item records it and moves
/// to the next; the position is kept, so leaving and coming
/// back resumes where the check stopped. The full numbered
/// list is one tap away for jumping around.
struct BetaChecklistView: View {
    @AppStorage("poth0le.betaChecklist") private var rawRecords = "{}"
    @AppStorage("poth0le.betaChecklistIndex") private var index = 0
    @State private var showingList = false
    @State private var confirmingReset = false

    private var items: [BetaCheckItem] { BetaChecklist.items }
    private var records: [String: FeatureTestRecord] {
        BetaChecklist.load(rawRecords)
    }
    private var current: BetaCheckItem? {
        items.indices.contains(index) ? items[index] : nil
    }
    private func record(of item: BetaCheckItem) -> FeatureTestRecord {
        records[item.id] ?? FeatureTestRecord()
    }
    private func update(_ item: BetaCheckItem,
                        _ change: (inout FeatureTestRecord) -> Void) {
        var all = records
        var current = all[item.id] ?? FeatureTestRecord()
        change(&current)
        all[item.id] = current
        rawRecords = FeatureTestStore.save(all)
    }
    private func mark(_ result: FeatureTestResult) {
        guard let item = current else { return }
        update(item) { $0.result = result.rawValue }
        withAnimation { index = min(index + 1, items.count) }
    }
    private var passedCount: Int {
        items.filter {
            BetaChecklist.result(of: $0, in: records) == .passed
        }.count
    }
    private var failedItems: [BetaCheckItem] {
        items.filter {
            BetaChecklist.result(of: $0, in: records) == .failed
        }
    }
    private var checkedCount: Int {
        items.filter {
            BetaChecklist.result(of: $0, in: records) != .untested
        }.count
    }

    var body: some View {
        List {
            Section {
                LabeledContent(
                    CL("進み具合", "Progress", "进度", "Progreso"),
                    value: BetaChecklist.progress(rawRecords: rawRecords))
                ProgressView(value: Double(checkedCount),
                             total: Double(max(items.count, 1)))
                    .accessibilityLabel(
                        BetaChecklist.progress(rawRecords: rawRecords))
            } footer: {
                Text(CL("ベータ版だけの確認項目です。今まで報告された不具合を1つずつ確認します。結果とメモはこのアプリの中に保存され、フィードバックを送信すると一緒に送信されます。",
                        "Beta-only checks. Each previously reported problem is checked one at a time. Results and memos are saved in this app and sent along whenever you send feedback.",
                        "仅限测试版的确认项目。逐一确认以往报告过的问题。结果与备注保存在本应用内，发送反馈时会一并发送。",
                        "Comprobaciones solo para betas. Cada problema informado antes se comprueba uno a uno. Los resultados y notas se guardan en esta app y se envían junto con cualquier comentario."))
            }
            if let item = current {
                currentSection(item)
            } else {
                finishedSection
            }
            Section {
                SettingsActionRow(
                    title: CL("全項目の一覧", "All Items",
                              "全部项目列表", "Lista completa"),
                    detail: CL("番号付きで全て表示し、選んで移動できます",
                               "Show every item numbered and jump to one",
                               "以编号显示全部项目，可选择跳转",
                               "Muestra todo numerado y salta a un elemento"),
                    symbol: "list.number", color: .purple,
                    showChevron: true) { showingList = true }
                ShareLink(item: BetaChecklist.text(rawRecords: rawRecords)) {
                    RowLabel(
                        title: CL("結果を共有", "Share Results",
                                  "分享结果", "Compartir resultados"),
                        detail: CL("全ての結果とメモを書き出します",
                                   "Export every result and memo",
                                   "导出全部结果与备注",
                                   "Exportar todos los resultados y notas"),
                        symbol: "square.and.arrow.up.fill", color: .blue)
                }
                SettingsActionRow(
                    title: CL("結果をすべて消す", "Clear All Results",
                              "清除全部结果", "Borrar todos los resultados"),
                    symbol: "trash.fill", color: .red,
                    role: .destructive) { confirmingReset = true }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(CL("全項目テスト", "Full Checklist",
                            "全项目测试", "Lista completa"))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingList) {
            BetaChecklistListView(index: $index)
        }
        .confirmationDialog(
            CL("結果をすべて消しますか？", "Clear all results?",
               "要清除全部结果吗？", "¿Borrar todos los resultados?"),
            isPresented: $confirmingReset, titleVisibility: .visible) {
            Button(CL("すべて消す", "Clear All", "全部清除", "Borrar todo"),
                   role: .destructive) {
                rawRecords = "{}"
                index = 0
            }
            Button(L("キャンセル"), role: .cancel) {}
        }
    }

    @ViewBuilder
    private func currentSection(_ item: BetaCheckItem) -> some View {
        let itemResult = BetaChecklist.result(of: item, in: records)
        Section {
            VStack(alignment: .leading, spacing: DS.rowSpacing) {
                HStack(spacing: DS.rowSpacing) {
                    Text("\(index + 1) / \(items.count)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    Image(systemName: itemResult.symbol)
                        .foregroundStyle(itemResult.color)
                        .accessibilityLabel(itemResult.title)
                }
                Text(item.title)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                Text(item.detail)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            TextField(text: Binding(
                        get: { record(of: item).memo },
                        set: { value in
                            update(item) { $0.memo = value }
                        }),
                      axis: .vertical) {
                Text(CL("メモ", "Memo", "备注", "Nota"))
            }
                .lineLimit(1...4)
            HStack(spacing: DS.rowSpacing) {
                Button {
                    mark(.passed)
                } label: {
                    Label(FeatureTestResult.passed.title,
                          systemImage: "checkmark")
                        .lineLimit(1)
                }
                .applyBarPrimary()
                .frame(maxWidth: .infinity)
                Button {
                    mark(.failed)
                } label: {
                    Label(FeatureTestResult.failed.title,
                          systemImage: "exclamationmark")
                        .lineLimit(1)
                }
                .applyBarSecondary()
                .frame(maxWidth: .infinity)
            }
            HStack(spacing: DS.rowSpacing) {
                Button {
                    withAnimation { index = max(index - 1, 0) }
                } label: {
                    Label(CL("前へ", "Previous", "上一项", "Anterior"),
                          systemImage: "chevron.left")
                        .lineLimit(1)
                }
                .applyBarSecondary()
                .disabled(index == 0)
                Spacer(minLength: 0)
                Button {
                    withAnimation {
                        index = min(index + 1, items.count)
                    }
                } label: {
                    Label(CL("次へ", "Next", "下一项", "Siguiente"),
                          systemImage: "chevron.right")
                        .lineLimit(1)
                }
                .applyBarSecondary()
            }
        } header: {
            Text(CL("今の項目", "Current Item", "当前项目", "Elemento actual"))
        } footer: {
            Text(CL("確認できたら「問題なし」か「問題あり」を押してください。次の項目へ進みます。「次へ」では結果を付けずに進みます。",
                    "When you have checked it, tap Works or Problem to move to the next item. Next moves on without recording a result.",
                    "确认后点按“没有问题”或“有问题”进入下一项。“下一项”不记录结果直接前进。",
                    "Cuando lo hayas comprobado, toca Funciona o Con problemas para pasar al siguiente. Siguiente avanza sin anotar resultado."))
        }
    }

    @ViewBuilder
    private var finishedSection: some View {
        Section {
            Label(CL("最後まで確認しました", "You reached the end",
                     "已确认到最后", "Llegaste al final"),
                  systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
            LabeledContent(
                CL("問題なし", "Works", "没有问题", "Funciona"),
                value: "\(passedCount)")
            LabeledContent(
                CL("問題あり", "Problem", "有问题", "Con problemas"),
                value: "\(failedItems.count)")
            ForEach(failedItems) { item in
                SettingsActionRow(
                    title: item.title, detail: item.detail,
                    symbol: "exclamationmark.circle.fill",
                    color: .orange, showChevron: true) {
                    if let position = items.firstIndex(
                        where: { $0.id == item.id }) {
                        withAnimation { index = position }
                    }
                }
            }
            SettingsActionRow(
                title: CL("最初から確認する", "Check from the Start",
                          "从头确认", "Comprobar desde el principio"),
                symbol: "arrow.counterclockwise", color: .blue,
                showChevron: true) {
                withAnimation { index = 0 }
            }
        } header: {
            Text(CL("確認の終わり", "End of the Checklist",
                    "确认结束", "Fin de la lista"))
        } footer: {
            Text(CL("「問題あり」の項目をタップすると、その項目へ戻れます。結果はフィードバックを送信すると一緒に送信されます。",
                    "Tap a Problem item to return to it. Results are sent along whenever you send feedback.",
                    "点按“有问题”的项目可回到该项目。发送反馈时结果会一并发送。",
                    "Toca un elemento con problemas para volver a él. Los resultados se envían junto con cualquier comentario."))
        }
    }
}

/// The whole numbered list, for jumping to any item.
struct BetaChecklistListView: View {
    @Binding var index: Int
    @AppStorage("poth0le.betaChecklist") private var rawRecords = "{}"
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let records = BetaChecklist.load(rawRecords)
        NavigationStack {
            List {
                ForEach(Array(BetaChecklist.items.enumerated()),
                        id: \.element.id) { position, item in
                    let itemResult = BetaChecklist.result(
                        of: item, in: records)
                    Button {
                        index = position
                        dismiss()
                    } label: {
                        HStack(spacing: DS.rowSpacing) {
                            Text("\(position + 1)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 28, alignment: .trailing)
                            VStack(alignment: .leading,
                                   spacing: DS.textSpacing) {
                                Text(item.title)
                                    .foregroundStyle(.primary)
                                    .fixedSize(horizontal: false,
                                               vertical: true)
                                Text(item.detail)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false,
                                               vertical: true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            Image(systemName: itemResult.symbol)
                                .foregroundStyle(itemResult.color)
                                .accessibilityLabel(itemResult.title)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(item.detail)
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(CL("全項目テスト", "Full Checklist",
                                "全项目测试", "Lista completa"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("キャンセル")) { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
    }
}
