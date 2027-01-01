// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — original preset definitions. Public MobileGestalt key mappings
// cross-checked against MGKeys / Nugget / GestaltX (GPL-3.0).
import Foundation

struct Preset: Identifiable {
    let id: String
    let category: String
    let title: String
    let detail: String
    let symbol: String
    /// key -> value written when enabled (NSNumber / String / [Int])
    let values: [String: Any]
    var caution = false
    /// Mutually exclusive choice group (region code, subtype,
    /// flipbook count): rendered as a picker, not toggles.
    var choiceGroup: String? = nil
    /// Merge dictionary values into the existing dictionary instead of replacing it.
    var merge = false
}

extension Preset {
    var group: String? {
        switch id {
        case "regionUS", "regionJP", "regionHK", "regionCN",
             "regionTW", "regionUK", "regionCA":
            return L("地域コード")
        case "homeBar2436", "subtype2556", "subtype2736",
             "subtype2796", "subtype2976", "subtype2622",
             "subtype2868", "subtype2670":
            return L("サブタイプ")
        case "aodFlipbookCount1", "aodFlipbookCount3", "aodFlipbookCount5":
            return L("フリップブック件数")
        default: return choiceGroup
        }
    }
}

enum Presets {
    // Localized names must follow the selected language, so these are
    // rebuilt when the language changes instead of being fixed by the
    // language that happened to be active on first access.
    private static var cachedLanguage = ""
    private static var cachedCategories: [String] = []
    private static var cachedAll: [Preset] = []

    static var categories: [String] {
        refreshIfNeeded()
        return cachedCategories
    }

    static var all: [Preset] {
        refreshIfNeeded()
        return cachedAll
    }

    private static func refreshIfNeeded() {
        let language = L10n.resolved
        guard language != cachedLanguage else { return }
        cachedLanguage = language
        cachedCategories = [L("パック"), L("常時表示"), L("ディスプレイ"), L("デバイス"), L("インテリジェンス"), L("機種偽装"), L("上級者向け")]
        cachedAll = makeAll()
    }

    private static func makeAll() -> [Preset] { [
        // MARK: Packs (combinations of the presets below)
        Preset(id: "packPowerSave", category: L("パック"), title: L("省電力パック"),
               detail: L("常時表示＋Liquid Glass低電力＋視差効果停止をまとめて有効にします。"),
               symbol: "leaf.fill",
               values: ["2OOJf1VhaM7NxfRok3HbWQ": NSNumber(value: 1),
                        "j8/Omm6s1lsmTDFsXjsBfA": NSNumber(value: 1),
                        "aoJSd/MXk7M40NgXTM6x+g": NSNumber(value: 1),
                        "qqrspu7CpuPdZwSDxNY+Fg": NSNumber(value: 1),
                        "mmu76v66k1dAtghToInT8g": NSNumber(value: 0),
                        "SAGvsp6O6kAQ4fEfDJpC4Q": NSNumber(value: 1)],
               caution: true),
        Preset(id: "packProLike", category: L("パック"), title: L("Proモデル向けパック"),
               detail: L("Dynamic Island＋常時表示＋アクションボタン／カメラコントロール設定＋充電上限＋起動音をまとめて有効にします。物理ボタンおよびLTPOには対応しません。"),
               symbol: "wand.and.stars",
               values: ["YlEtTtHlNesRBMal1CqRaA": NSNumber(value: 1),
                        "2OOJf1VhaM7NxfRok3HbWQ": NSNumber(value: 1),
                        "j8/Omm6s1lsmTDFsXjsBfA": NSNumber(value: 1),
                        "cT44WE1EohiwRzhsZ8xEsw": NSNumber(value: 1),
                        "CwvKxM2cEogD3p+HYgaW0Q": NSNumber(value: 1),
                        "oOV1jhJbdV3AddkcCg0AEA": NSNumber(value: 1),
                        "37NVydb//GP/GrhuTN+exg": NSNumber(value: 1),
                        "QHxt+hGLaBPbQJbXiUJX3w": NSNumber(value: 1)],
               caution: true),
        Preset(id: "packAI", category: L("パック"), title: L("インテリジェンスパック"),
               detail: L("生成モデルシステム＋機能フラグ＋Siri AIモード＋地域コードLLをまとめて有効にします。モデルのダウンロードが始まることがあります。"),
               symbol: "sparkles",
               values: ["I3lidq+FVH2CeOi/ARa0tg": NSNumber(value: true),
                        "A62OafQ85EJAiiqKn4agtg": NSNumber(value: 1),
                        "a3n5T9sFtlyQ74NEp9ESxg": NSNumber(value: 2),
                        "h63QSdBCiT/z0WU6rdQv6Q": "LL"],
               caution: true),
        Preset(id: "packDisplayMax", category: L("パック"), title: L("高輝度ディスプレイパック"),
               detail: L("高輝度AOD＋AOD Vibrancy＋HDR写真＋PWMフラグをまとめて有効にします。電池消費が増えます。"),
               symbol: "sun.max.fill",
               values: ["7brdL5xrEUWnlF9C0kdg5A": NSNumber(value: 1),
                        "ykpu7qyhqFweVMKtxNylWA": NSNumber(value: 1),
                        "a1r7npIrhXsZ7SmKRKC1eA": NSNumber(value: 1),
                        "6IejgN+1Fmu5/QrZFOIeNw": NSNumber(value: 1)],
               caution: true),

        Preset(id: "packSELife", category: L("パック"), title: L("長持ちパック"),
               detail: L("常時表示＋充電上限＋タップウェイク＋起動音。電池を長持ちさせ、快適にお使いいただくための組み合わせです。"),
               symbol: "heart.fill",
               values: ["2OOJf1VhaM7NxfRok3HbWQ": NSNumber(value: 1),
                        "j8/Omm6s1lsmTDFsXjsBfA": NSNumber(value: 1),
                        "aoJSd/MXk7M40NgXTM6x+g": NSNumber(value: 1),
                        "qqrspu7CpuPdZwSDxNY+Fg": NSNumber(value: 1),
                        "mmu76v66k1dAtghToInT8g": NSNumber(value: 0),
                        "SAGvsp6O6kAQ4fEfDJpC4Q": NSNumber(value: 1),
                        "37NVydb//GP/GrhuTN+exg": NSNumber(value: 1),
                        "yZf3GTRMGTuwSV/lD7Cagw": NSNumber(value: 1),
                        "QHxt+hGLaBPbQJbXiUJX3w": NSNumber(value: 1)],
               caution: true),
        Preset(id: "packIslandHomeBar", category: L("パック"), title: L("Dynamic Islandとホームバー"),
               detail: L("Dynamic Island＋ホームバー（サブタイプ2436）をまとめて有効にします。表示に問題がある場合は、オフに戻してください。"),
               symbol: "capsule.fill",
               values: ["YlEtTtHlNesRBMal1CqRaA": NSNumber(value: 1),
                        "oPeik/9e8lQWMszEjbPzng": ["ArtworkDeviceSubType": NSNumber(value: 2436)]],
               caution: true, merge: true),
        Preset(id: "packCamera", category: L("パック"), title: L("カメラ機能パック"),
               detail: L("カメラコントロール設定＋HDR写真表示をまとめて有効にします。物理ボタンには対応しません。"),
               symbol: "camera.aperture",
               values: ["CwvKxM2cEogD3p+HYgaW0Q": NSNumber(value: 1),
                        "oOV1jhJbdV3AddkcCg0AEA": NSNumber(value: 1),
                        "a1r7npIrhXsZ7SmKRKC1eA": NSNumber(value: 1)]),
        Preset(id: "packExperiment", category: L("パック"), title: L("実験用パック"),
               detail: L("内部機能＋ステージマネージャ＋iPadアプリ互換＋衝突SOS。実験用の組み合わせです。動作が不安定な場合は、バックアップから復元してください。"),
               symbol: "flask.fill",
               values: ["EqrsVvjcYDdxHBiQmGhAWw": NSNumber(value: 1),
                        "qeaj75wk3HF4DwQ8qbIi7g": NSNumber(value: 1),
                        "9MZ5AdH43csAUajl/dU+IQ": [1, 2],
                        "HCzWusHQwZDea6nNhaKndw": NSNumber(value: 1)],
               caution: true),
        // MARK: AOD
        Preset(id: "aod", category: L("常時表示"), title: L("常時表示（AOD）"),
               detail: L("ロック画面を常時点灯します。液晶機種ではバックライトが点いたままになるため、電池の減りが早くなることがあります。"),
               symbol: "clock.fill",
               values: ["2OOJf1VhaM7NxfRok3HbWQ": NSNumber(value: 1),
                        "j8/Omm6s1lsmTDFsXjsBfA": NSNumber(value: 1)], caution: true),
        Preset(id: "aodFlipbook", category: L("常時表示"), title: L("AODフリップブック"),
               detail: L("ロック画面の常時表示ウィジェット（フリップブック）を有効にします。"),
               symbol: "rectangle.stack.fill",
               values: ["aoJSd/MXk7M40NgXTM6x+g": NSNumber(value: 1)]),
        Preset(id: "aodFlipbookCount3", category: L("常時表示"), title: L("フリップブック件数 3"),
               detail: L("フリップブックのエントリー数を3件にします。受け付けられる範囲はビルドにより異なります。"),
               symbol: "3.circle.fill",
               values: ["qqrspu7CpuPdZwSDxNY+Fg": NSNumber(value: 3)], caution: true),
        Preset(id: "aodVibrancy", category: L("常時表示"), title: "AOD Vibrancy",
               detail: L("常時表示の描画能力を調整します。電池消費が増えることがあります。"),
               symbol: "paintpalette.fill",
               values: ["ykpu7qyhqFweVMKtxNylWA": NSNumber(value: 1)]),
        Preset(id: "aodHighLuminance", category: L("常時表示"), title: L("高輝度AOD"),
               detail: L("常時表示をより明るくできるようにします。電池消費が増えます。"),
               symbol: "sun.max.trianglebadge.exclamationmark.fill",
               values: ["7brdL5xrEUWnlF9C0kdg5A": NSNumber(value: 1)]),
        // MARK: Display
        Preset(id: "dynamicIsland", category: L("ディスプレイ"), title: "Dynamic Island",
               detail: L("Dynamic Islandの機能を有効にします。形は機種のサブタイプ設定に依存します。"),
               symbol: "capsule.fill", values: ["YlEtTtHlNesRBMal1CqRaA": NSNumber(value: 1)]),
        Preset(id: "liquidGlass", category: L("ディスプレイ"), title: L("Liquid Glass 低電力"),
               detail: L("iOS 26以降の低性能レンダリング能力を使い、描画負荷を下げます。"),
               symbol: "drop.fill", values: ["SAGvsp6O6kAQ4fEfDJpC4Q": NSNumber(value: 1)]),
        Preset(id: "parallaxOff", category: L("ディスプレイ"), title: L("視差効果を止める"),
               detail: L("端末の動きに合わせて壁紙が動くのを止めます。"),
               symbol: "square.3.layers.3d.top.filled", values: ["mmu76v66k1dAtghToInT8g": NSNumber(value: 0)]),
        Preset(id: "hdrPhoto", category: L("ディスプレイ"), title: L("HDR写真表示"),
               detail: L("写真のHDR表示を有効にします。"),
               symbol: "photo.fill", values: ["a1r7npIrhXsZ7SmKRKC1eA": NSNumber(value: 1)]),
        Preset(id: "pwm", category: L("ディスプレイ"), title: L("PWM調光フラグ"),
               detail: L("PWM調光に対応しているものとして扱います。実際の調光は、パネルにより異なります。"),
               symbol: "waveform", values: ["6IejgN+1Fmu5/QrZFOIeNw": NSNumber(value: 1)], caution: true),

        Preset(id: "aodFlipbookCount1", category: L("常時表示"), title: L("フリップブック件数 1"),
               detail: L("フリップブックのエントリー数を最小の1件にします。ロック画面の描画更新が最も少なくなります。"),
               symbol: "1.circle.fill", values: ["qqrspu7CpuPdZwSDxNY+Fg": NSNumber(value: 1)], caution: true),
        Preset(id: "aodFlipbookCount5", category: L("常時表示"), title: L("フリップブック件数 5"),
               detail: L("フリップブックのエントリー数を5件にします。受け付けられる範囲はビルドにより異なります。"),
               symbol: "5.circle.fill", values: ["qqrspu7CpuPdZwSDxNY+Fg": NSNumber(value: 5)], caution: true),
        Preset(id: "homeBar2436", category: L("ディスプレイ"), title: CL("ホームバー 2436（iPhone Xと同じ）",
                         "Home Bar 2436 (same as iPhone X)",
                         "主屏幕条 2436（与 iPhone X 相同）",
                         "Barra de inicio 2436 (igual que iPhone X)"),
               detail: CL("ArtworkDeviceSubTypeを2436にします。機種によってはホームバーが表示されることがあります。表示に問題がある場合は、オフに戻してください。",
                          "Sets ArtworkDeviceSubType to 2436. On some models the home bar may appear. If there are display issues, turn it back off.",
                          "将 ArtworkDeviceSubType 设置为 2436。在某些机型上可能会显示主屏幕条。如显示出现问题，请将其关闭。",
                          "Establece ArtworkDeviceSubType en 2436. En algunos modelos puede aparecer la barra de inicio. Si hay problemas de visualización, vuelve a desactivarlo."),
               symbol: "minus.rectangle.fill",
               values: ["oPeik/9e8lQWMszEjbPzng": ["ArtworkDeviceSubType": NSNumber(value: 2436)]],
               caution: true, merge: true),
        Preset(id: "subtype2556", category: L("ディスプレイ"), title: CL("サブタイプ 2556（iPhone 14 Proと同じ）",
                         "Subtype 2556 (same as iPhone 14 Pro)",
                         "子类型 2556（与 iPhone 14 Pro 相同）",
                         "Subtipo 2556 (igual que iPhone 14 Pro)"),
               detail: CL("ArtworkDeviceSubTypeを2556にします。iPhone 14 Proと同じ値です。Dynamic Islandの配置が変わることがあります。表示に問題がある場合は、オフに戻してください。",
                          "Sets ArtworkDeviceSubType to 2556. This is the same value as iPhone 14 Pro. The placement of Dynamic Island may change. If there are display issues, turn it back off.",
                          "将 ArtworkDeviceSubType 设置为 2556。这与 iPhone 14 Pro 的值相同。Dynamic Island 的位置可能会改变。如显示出现问题，请将其关闭。",
                          "Establece ArtworkDeviceSubType en 2556. Es el mismo valor que iPhone 14 Pro. La posición de Dynamic Island puede cambiar. Si hay problemas de visualización, vuelve a desactivarlo."),
               symbol: "capsule.portrait.fill",
               values: ["oPeik/9e8lQWMszEjbPzng": ["ArtworkDeviceSubType": NSNumber(value: 2556)]],
               caution: true, merge: true),
        Preset(id: "subtype2736", category: L("ディスプレイ"), title: CL("サブタイプ 2736（iPhone Airと同じ）",
                         "Subtype 2736 (same as iPhone Air)",
                         "子类型 2736（与 iPhone Air 相同）",
                         "Subtipo 2736 (igual que iPhone Air)"),
               detail: CL("ArtworkDeviceSubTypeを2736にします。iPhone Airと同じ値です。Dynamic Islandの配置が変わることがあります。表示に問題がある場合は、オフに戻してください。",
                          "Sets ArtworkDeviceSubType to 2736. This is the same value as iPhone Air. The placement of Dynamic Island may change. If there are display issues, turn it back off.",
                          "将 ArtworkDeviceSubType 设置为 2736。这与 iPhone Air 的值相同。Dynamic Island 的位置可能会改变。如显示出现问题，请将其关闭。",
                          "Establece ArtworkDeviceSubType en 2736. Es el mismo valor que iPhone Air. La posición de Dynamic Island puede cambiar. Si hay problemas de visualización, vuelve a desactivarlo."),
               symbol: "rectangle.portrait.fill",
               values: ["oPeik/9e8lQWMszEjbPzng": ["ArtworkDeviceSubType": NSNumber(value: 2736)]],
               caution: true, merge: true),
        // MARK: Device
        Preset(id: "bootChime", category: L("デバイス"), title: L("起動・終了音"),
               detail: L("起動音と終了音の設定を表示します。"),
               symbol: "speaker.wave.2.fill", values: ["QHxt+hGLaBPbQJbXiUJX3w": NSNumber(value: 1)]),
        Preset(id: "chargeLimit", category: L("デバイス"), title: L("充電上限"),
               detail: L("充電上限の設定を表示します。実際の制御は、ハードウェアにより異なります。"),
               symbol: "battery.75percent", values: ["37NVydb//GP/GrhuTN+exg": NSNumber(value: 1)]),
        Preset(id: "tapToWake", category: L("デバイス"), title: L("タップでスリープ解除"),
               detail: L("対応していない機種でも、タップでスリープ解除の設定を表示します。"),
               symbol: "hand.tap.fill", values: ["yZf3GTRMGTuwSV/lD7Cagw": NSNumber(value: 1)]),
        Preset(id: "actionButton", category: L("デバイス"), title: L("アクションボタン設定"),
               detail: L("アクションボタンの設定を表示します。物理ボタンには対応しません。"),
               symbol: "button.programmable", values: ["cT44WE1EohiwRzhsZ8xEsw": NSNumber(value: 1)]),
        Preset(id: "cameraControl", category: L("デバイス"), title: L("カメラコントロール設定"),
               detail: L("カメラコントロールの設定を表示します。物理ボタンには対応しません。"),
               symbol: "camera.aperture",
               values: ["CwvKxM2cEogD3p+HYgaW0Q": NSNumber(value: 1),
                        "oOV1jhJbdV3AddkcCg0AEA": NSNumber(value: 1)]),
        Preset(id: "collisionSOS", category: L("デバイス"), title: L("衝突検出SOS"),
               detail: L("緊急SOSに衝突検出の設定を表示します。ご利用には、ハードウェアの対応が別途必要です。"),
               symbol: "car.fill", values: ["HCzWusHQwZDea6nNhaKndw": NSNumber(value: 1)]),
        Preset(id: "stageManager", category: L("デバイス"), title: L("ステージマネージャ"),
               detail: L("ステージマネージャに対応しているものとして扱います。レイアウトは機種により異なります。"),
               symbol: "rectangle.3.group.fill", values: ["qeaj75wk3HF4DwQ8qbIi7g": NSNumber(value: 1)], caution: true),
        Preset(id: "ipadApps", category: L("デバイス"), title: L("iPadアプリ互換"),
               detail: L("iPhoneでiPadアプリの互換タイプを許可します。"),
               symbol: "ipad", values: ["9MZ5AdH43csAUajl/dU+IQ": [1, 2]]),
        // MARK: Intelligence
        Preset(id: "ai", category: L("インテリジェンス"), title: L("AI機能フラグ"),
               detail: L("生成モデル機能のフラグを有効にします。ご利用いただけるかどうかは、ハードウェア、地域、およびAppleのサービスにより異なります。"),
               symbol: "sparkles", values: ["A62OafQ85EJAiiqKn4agtg": NSNumber(value: 1)]),
        Preset(id: "generative", category: L("インテリジェンス"), title: L("生成モデルシステム"),
               detail: L("生成モデルシステムのキーを有効にします。モデルのダウンロードが始まることがあります。"),
               symbol: "brain.head.profile", values: ["I3lidq+FVH2CeOi/ARa0tg": NSNumber(value: true)], caution: true),
        Preset(id: "siriAIMode", category: L("インテリジェンス"), title: L("Siri AIモード"),
               detail: L("ハードウェアを偽装せずSiriModeを2に設定します。実験的な機能です。必要なリソースがダウンロードされる保証はありません。"),
               symbol: "waveform.circle.fill", values: ["a3n5T9sFtlyQ74NEp9ESxg": NSNumber(value: 2)], caution: true),
        Preset(id: "regionUS", category: L("インテリジェンス"), title: L("地域コード 米国（LL）"),
               detail: L("地域コードをLLに変更します。販売地域のサフィックスはそのままです。"),
               symbol: "globe", values: ["h63QSdBCiT/z0WU6rdQv6Q": "LL"], caution: true),
        Preset(id: "regionJP", category: L("インテリジェンス"), title: L("地域コード 日本（J）"),
               detail: L("地域コードをJに戻します。"),
               symbol: "globe.asia.australia.fill", values: ["h63QSdBCiT/z0WU6rdQv6Q": "J"]),
        // MARK: Device spoofing
        Preset(id: "spoofDuo", category: L("機種偽装"), title: L("iPhone Duoとして扱う"),
               detail: L("ProductTypeをiPhone19,4に変更します。前面カメラでのロック解除など、対応機能が表示されることがあります。実際に使えるかどうかはハードウェアによります。"),
               symbol: "iphone.gen3",
               values: ["h9jDsbgj7xIVeIQ8S3/X3Q": "iPhone19,4"], caution: true),
        Preset(id: "salesSuffixLLA", category: L("機種偽装"), title: L("販売地域サフィックス LL/A"),
               detail: L("販売地域のサフィックスをLL/Aに変更します。地域制限の判定に影響することがあります。"),
               symbol: "globe.americas.fill",
               values: ["yK+xavymRGZ3xWc1tb8XDg": "LL/A"], caution: true),
        // MARK: Advanced
        Preset(id: "internal", category: L("上級者向け"), title: L("Apple内部機能"),
               detail: L("内部メニューを表示します。一部のシステムサービスの動作が変わることがあります。"),
               symbol: "wrench.and.screwdriver.fill", values: ["EqrsVvjcYDdxHBiQmGhAWw": NSNumber(value: 1)], caution: true),
        Preset(id: "internalBuild", category: L("上級者向け"), title: "InternalBuild",
               detail: L("システム全体のInternalBuildフラグを変更します。元に戻すときは記録された元の値が復元されます。"),
               symbol: "hammer.fill", values: ["LBJfwOEzExRxzlAnSuI7eg": NSNumber(value: 1)], caution: true),
        Preset(id: "srd", category: L("上級者向け"), title: L("SRDフラグ"),
               detail: L("SRD能力フラグを変更します。AppleのSRD端末として認められるものではありません。"),
               symbol: "shield.fill", values: ["XYlJKKkj2hztRP1NWWnhlw": NSNumber(value: 1)], caution: true),
        // MARK: Appended later (kept at the end so blue-particle
        // photos saved with the shorter list still line up)
        Preset(id: "displayPort", category: L("ディスプレイ"), title: L("DisplayPort出力"),
               detail: L("DisplayPort出力に対応しているものとして扱います。対応するハードウェアが別途必要です。"),
               symbol: "display", values: ["CoWnN4xo783YGn4wLrUatA": NSNumber(value: 1)], caution: true),
        Preset(id: "audioMix", category: L("デバイス"), title: L("オーディオミックス"),
               detail: L("対応するメディアのオーディオミックス機能を有効にします。"),
               symbol: "waveform.badge.magnifyingglass", values: ["aVL5GE3tx0LSCI/ErfrJGA": NSNumber(value: 1)]),
        Preset(id: "spatialFaceTimeAudio", category: L("デバイス"), title: L("FaceTimeの空間オーディオ"),
               detail: L("FaceTimeの空間オーディオ再生を有効にします。"),
               symbol: "person.wave.2.fill", values: ["/EVOCjM/Nmb2roP5ebtEFA": NSNumber(value: 1)]),
        Preset(id: "applePencil", category: L("デバイス"), title: "Apple Pencil",
               detail: L("Apple Pencilの設定を表示します。対応するハードウェアが別途必要です。"),
               symbol: "pencil.tip", values: ["yhHcB0iH0d1XzPO/CFd3ow": NSNumber(value: 1)]),
        Preset(id: "ipadOSUI", category: L("デバイス"), title: L("iPadOSの画面"),
               detail: L("iPadのマルチタスク機能（Medusa）を有効にし、画面をiPadOSに近づけます。動作が不安定になることがあります。問題があれば、バックアップから復元してください。"),
               symbol: "ipad.landscape",
               values: ["uKc7FPnEO++lVhHWHFlGbQ": NSNumber(value: 1),
                        "mG0AnH/Vy1veoqoLRAIgTA": NSNumber(value: 1),
                        "UCG5MkVahJxG1YULbbd5Bg": NSNumber(value: 1),
                        "ZYqko/XM5zD3XBfN5RmaXA": NSNumber(value: 1),
                        "nVh/gwNpy7Jv1NOk00CMrw": NSNumber(value: 1),
                        "qeaj75wk3HF4DwQ8qbIi7g": NSNumber(value: 1)],
               caution: true),
        Preset(id: "siriOnDevice", category: L("インテリジェンス"), title: L("オンデバイスSiri"),
               detail: L("端末上でSiriを理解する機能のフラグを変更します。Apple IntelligenceのSiri画面に影響することがあります。元の値は記録され、オフで戻ります。"),
               symbol: "waveform.badge.plus", values: ["K/R1GfGfCkXvEhaPS2Vrng": NSNumber(value: 1)], caution: true),
        Preset(id: "audioIntelligence", category: L("インテリジェンス"), title: L("オーディオインテリジェンス"),
               detail: L("オーディオインテリジェンスに対応しているものとして扱います。ご利用いただけるかどうかは、ハードウェア、地域、およびAppleのサービスにより異なります。"),
               symbol: "ear.badge.waveform", values: ["rb2tKZxlj0Gm2tBmUQSLqQ": NSNumber(value: 1)], caution: true),
        Preset(id: "personalTranslator", category: L("インテリジェンス"), title: L("パーソナル翻訳"),
               detail: L("パーソナル翻訳に対応しているものとして扱います。ご利用いただけるかどうかは、ハードウェア、地域、およびAppleのサービスにより異なります。"),
               symbol: "translate", values: ["M1n2sAqf33NAOgZRGxQYBA": NSNumber(value: 1)], caution: true),
        Preset(id: "photosCleanUp", category: L("インテリジェンス"), title: L("写真のクリーンアップ"),
               detail: L("写真のクリーンアップに対応しているものとして扱います。ご利用いただけるかどうかは、ハードウェア、地域、およびAppleのサービスにより異なります。"),
               symbol: "wand.and.stars.inverse", values: ["XNCjqOupLM/S8fNyxRNQTA": NSNumber(value: 1)], caution: true),
        Preset(id: "handwritingSynthesis", category: L("インテリジェンス"), title: L("手書き合成"),
               detail: L("手書き合成モデルに対応しているものとして扱います。ご利用いただけるかどうかは、ハードウェア、地域、およびAppleのサービスにより異なります。"),
               symbol: "pencil.and.scribble", values: ["YgYIIViDt1kgzyIsIV61vA": NSNumber(value: 1)], caution: true),
        Preset(id: "alwaysListeningSiri", category: L("インテリジェンス"), title: L("常時待ち受けのHey Siri"),
               detail: L("常時待ち受けのHey Siriに対応しているものとして扱います。ご利用いただけるかどうかは、ハードウェアにより異なります。"),
               symbol: "mic.badge.plus", values: ["TusANsf9Lfe3P/9fIXXSrQ": NSNumber(value: 1)], caution: true),
        Preset(id: "regionHK", category: L("インテリジェンス"), title: L("地域コード 香港（ZA）"),
               detail: L("地域コードをZAに変更します。販売地域のサフィックスはそのままです。"),
               symbol: "globe.asia.australia.fill", values: ["h63QSdBCiT/z0WU6rdQv6Q": "ZA"], caution: true),
        Preset(id: "regionCN", category: L("インテリジェンス"), title: L("地域コード 中国本土（CH）"),
               detail: L("地域コードをCHに変更します。販売地域のサフィックスはそのままです。"),
               symbol: "globe.asia.australia.fill", values: ["h63QSdBCiT/z0WU6rdQv6Q": "CH"], caution: true),
        Preset(id: "regionTW", category: L("インテリジェンス"), title: L("地域コード 台湾（TA）"),
               detail: L("地域コードをTAに変更します。販売地域のサフィックスはそのままです。"),
               symbol: "globe.asia.australia.fill", values: ["h63QSdBCiT/z0WU6rdQv6Q": "TA"], caution: true),
        Preset(id: "regionUK", category: L("インテリジェンス"), title: L("地域コード 英国（B）"),
               detail: L("地域コードをBに変更します。販売地域のサフィックスはそのままです。"),
               symbol: "globe.europe.africa.fill", values: ["h63QSdBCiT/z0WU6rdQv6Q": "B"], caution: true),
        Preset(id: "regionCA", category: L("インテリジェンス"), title: L("地域コード カナダ（C）"),
               detail: L("地域コードをCに変更します。販売地域のサフィックスはそのままです。"),
               symbol: "globe.americas.fill", values: ["h63QSdBCiT/z0WU6rdQv6Q": "C"], caution: true),
        Preset(id: "subtype2796", category: L("ディスプレイ"), title: CL("サブタイプ 2796（iPhone 14 Pro Maxと同じ）",
                         "Subtype 2796 (same as iPhone 14 Pro Max)",
                         "子类型 2796（与 iPhone 14 Pro Max 相同）",
                         "Subtipo 2796 (igual que iPhone 14 Pro Max)"),
               detail: CL("ArtworkDeviceSubTypeを2796にします。iPhone 14 Pro Maxと同じ値です。Dynamic Islandの配置が変わることがあります。表示に問題がある場合は、オフに戻してください。",
                          "Sets ArtworkDeviceSubType to 2796. This is the same value as iPhone 14 Pro Max. The placement of Dynamic Island may change. If there are display issues, turn it back off.",
                          "将 ArtworkDeviceSubType 设置为 2796。这与 iPhone 14 Pro Max 的值相同。Dynamic Island 的位置可能会改变。如显示出现问题，请将其关闭。",
                          "Establece ArtworkDeviceSubType en 2796. Es el mismo valor que iPhone 14 Pro Max. La posición de Dynamic Island puede cambiar. Si hay problemas de visualización, vuelve a desactivarlo."),
               symbol: "capsule.portrait.fill",
               values: ["oPeik/9e8lQWMszEjbPzng": ["ArtworkDeviceSubType": NSNumber(value: 2796)]],
               caution: true, merge: true),
        Preset(id: "subtype2976", category: L("ディスプレイ"), title: CL("サブタイプ 2976（iPhone 15 Pro Maxと同じ）",
                         "Subtype 2976 (same as iPhone 15 Pro Max)",
                         "子类型 2976（与 iPhone 15 Pro Max 相同）",
                         "Subtipo 2976 (igual que iPhone 15 Pro Max)"),
               detail: CL("ArtworkDeviceSubTypeを2976にします。iPhone 15 Pro Maxと同じ値です。Dynamic Islandの配置が変わることがあります。表示に問題がある場合は、オフに戻してください。",
                          "Sets ArtworkDeviceSubType to 2976. This is the same value as iPhone 15 Pro Max. The placement of Dynamic Island may change. If there are display issues, turn it back off.",
                          "将 ArtworkDeviceSubType 设置为 2976。这与 iPhone 15 Pro Max 的值相同。Dynamic Island 的位置可能会改变。如显示出现问题，请将其关闭。",
                          "Establece ArtworkDeviceSubType en 2976. Es el mismo valor que iPhone 15 Pro Max. La posición de Dynamic Island puede cambiar. Si hay problemas de visualización, vuelve a desactivarlo."),
               symbol: "capsule.portrait.fill",
               values: ["oPeik/9e8lQWMszEjbPzng": ["ArtworkDeviceSubType": NSNumber(value: 2976)]],
               caution: true, merge: true),
        Preset(id: "subtype2622", category: L("ディスプレイ"), title: CL("サブタイプ 2622（iPhone 16 Proと同じ）",
                         "Subtype 2622 (same as iPhone 16 Pro)",
                         "子类型 2622（与 iPhone 16 Pro 相同）",
                         "Subtipo 2622 (igual que iPhone 16 Pro)"),
               detail: CL("ArtworkDeviceSubTypeを2622にします。iPhone 16 Proと同じ値です。Dynamic Islandの配置が変わることがあります。表示に問題がある場合は、オフに戻してください。",
                          "Sets ArtworkDeviceSubType to 2622. This is the same value as iPhone 16 Pro. The placement of Dynamic Island may change. If there are display issues, turn it back off.",
                          "将 ArtworkDeviceSubType 设置为 2622。这与 iPhone 16 Pro 的值相同。Dynamic Island 的位置可能会改变。如显示出现问题，请将其关闭。",
                          "Establece ArtworkDeviceSubType en 2622. Es el mismo valor que iPhone 16 Pro. La posición de Dynamic Island puede cambiar. Si hay problemas de visualización, vuelve a desactivarlo."),
               symbol: "capsule.portrait.fill",
               values: ["oPeik/9e8lQWMszEjbPzng": ["ArtworkDeviceSubType": NSNumber(value: 2622)]],
               caution: true, merge: true),
        Preset(id: "subtype2868", category: L("ディスプレイ"), title: CL("サブタイプ 2868（iPhone 16 Pro Maxと同じ）",
                         "Subtype 2868 (same as iPhone 16 Pro Max)",
                         "子类型 2868（与 iPhone 16 Pro Max 相同）",
                         "Subtipo 2868 (igual que iPhone 16 Pro Max)"),
               detail: CL("ArtworkDeviceSubTypeを2868にします。iPhone 16 Pro Maxと同じ値です。Dynamic Islandの配置が変わることがあります。表示に問題がある場合は、オフに戻してください。",
                          "Sets ArtworkDeviceSubType to 2868. This is the same value as iPhone 16 Pro Max. The placement of Dynamic Island may change. If there are display issues, turn it back off.",
                          "将 ArtworkDeviceSubType 设置为 2868。这与 iPhone 16 Pro Max 的值相同。Dynamic Island 的位置可能会改变。如显示出现问题，请将其关闭。",
                          "Establece ArtworkDeviceSubType en 2868. Es el mismo valor que iPhone 16 Pro Max. La posición de Dynamic Island puede cambiar. Si hay problemas de visualización, vuelve a desactivarlo."),
               symbol: "capsule.portrait.fill",
               values: ["oPeik/9e8lQWMszEjbPzng": ["ArtworkDeviceSubType": NSNumber(value: 2868)]],
               caution: true, merge: true),
        Preset(id: "subtype2670", category: L("ディスプレイ"),
               title: CL("サブタイプ 2670（対応機種名は未確認）",
                         "Subtype 2670 (model not confirmed)",
                         "子类型 2670（机型未确认）",
                         "Subtipo 2670 (modelo sin confirmar)"),
               detail: CL("ArtworkDeviceSubTypeを2670にします。対応する機種名は確認できていません。Dynamic Islandの配置が変わることがあります。表示に問題がある場合は、オフに戻してください。",
                          "Sets ArtworkDeviceSubType to 2670. No corresponding model name has been confirmed. The placement of Dynamic Island may change. If there are display issues, turn it back off.",
                          "将 ArtworkDeviceSubType 设置为 2670。尚未确认对应的机型名称。Dynamic Island 的位置可能会改变。如显示出现问题，请将其关闭。",
                          "Establece ArtworkDeviceSubType en 2670. No se ha confirmado el nombre del modelo correspondiente. La posición de Dynamic Island puede cambiar. Si hay problemas de visualización, vuelve a desactivarlo."),
               symbol: "capsule.portrait.fill",
               values: ["oPeik/9e8lQWMszEjbPzng": ["ArtworkDeviceSubType": NSNumber(value: 2670)]],
               caution: true, merge: true),
        Preset(id: "internalSettings", category: L("上級者向け"), title: L("内部設定バンドル"),
               detail: L("Appleの内部設定バンドルを表示します。一部のシステムサービスの動作が変わることがあります。"),
               symbol: "gearshape.2.fill", values: ["Oji6HRoPi7rH7HPdWVakuw": NSNumber(value: 1)], caution: true),
        Preset(id: "storeDemoMode", category: L("上級者向け"), title: L("ストアデモモード"),
               detail: L("Apple Storeの展示機として扱います。ホーム画面が固定されたり、Webクリップが削除されたりすることがあります。"),
               symbol: "storefront.fill", values: ["aadL+4GFBDe6DdsUD2HGGw": NSNumber(value: 1)], caution: true),

        ]
    }
}

extension Preset {
    /// One-line subtitle shown in the row (Erosion PlainToggle style).
    /// The full explanation lives behind the info button.
    var subtitle: String {
        switch id {
        case "packPowerSave": return L("常時表示＋低電力描画")
        case "packProLike": return L("常時表示、充電上限など")
        case "packAI": return L("生成モデル＋Siri AI")
        case "packDisplayMax": return L("高輝度AOD＋HDR写真")
        case "packSELife": return L("常時表示＋充電上限")
        case "packIslandHomeBar": return L("Dynamic Islandとホームバーを表示")
        case "packCamera": return L("カメラ設定＋HDR写真")
        case "packExperiment": return L("内部機能などの実験用設定")
        case "aod": return L("ロック画面を常時点灯")
        case "aodFlipbook": return L("常時表示ウィジェットを有効化")
        case "aodFlipbookCount1": return L("更新が最も少なくなります")
        case "aodFlipbookCount3": return L("エントリー数 3")
        case "aodFlipbookCount5": return L("エントリー数 5")
        case "aodVibrancy": return L("常時表示の描画を調整")
        case "aodHighLuminance": return L("常時表示を明るく")
        case "dynamicIsland": return L("Dynamic Islandを有効化")
        case "liquidGlass": return L("描画の負荷を低減")
        case "parallaxOff": return L("壁紙の視差効果を無効化")
        case "hdrPhoto": return L("写真をHDRで表示")
        case "pwm": return L("PWM調光として扱う")
        case "homeBar2436":
            return CL("ホームバーを表示", "Show the home bar",
                      "显示主屏幕条", "Mostrar la barra de inicio")
        case "subtype2556":
            return CL("iPhone 14 Proと同じ値", "Same value as iPhone 14 Pro",
                      "与 iPhone 14 Pro 相同的值", "Mismo valor que iPhone 14 Pro")
        case "subtype2736":
            return CL("iPhone Airと同じ値", "Same value as iPhone Air",
                      "与 iPhone Air 相同的值", "Mismo valor que iPhone Air")
        case "bootChime": return L("起動・終了音の設定")
        case "chargeLimit": return L("充電上限の設定")
        case "tapToWake": return L("タップでスリープ解除の設定")
        case "actionButton": return L("設定を表示")
        case "cameraControl": return L("設定を表示")
        case "collisionSOS": return L("衝突検出の設定を表示")
        case "stageManager": return L("対応として扱う")
        case "ipadApps": return L("iPadアプリの互換性を許可")
        case "ai": return L("機能フラグを有効化")
        case "generative": return L("生成モデルを有効にします")
        case "siriAIMode": return L("SiriModeを2に設定")
        case "regionUS": return L("地域コード LL")
        case "regionJP": return L("地域コード J")
        case "spoofDuo": return L("ProductTypeを変更")
        case "salesSuffixLLA": return L("販売地域 LL/A")
        case "internal": return L("内部メニューを表示")
        case "internalBuild": return L("内部ビルドとして扱う")
        case "srd": return L("SRD能力フラグ")
        case "displayPort": return L("DisplayPort出力として扱う")
        case "audioMix": return L("オーディオミックスを有効化")
        case "spatialFaceTimeAudio": return L("空間オーディオを有効化")
        case "applePencil": return L("設定を表示")
        case "ipadOSUI": return L("iPadのマルチタスクを有効化")
        case "siriOnDevice": return L("オンデバイス理解のフラグ")
        case "audioIntelligence": return L("対応として扱う")
        case "personalTranslator": return L("対応として扱う")
        case "photosCleanUp": return L("対応として扱う")
        case "handwritingSynthesis": return L("対応として扱う")
        case "alwaysListeningSiri": return L("常時待ち受けとして扱う")
        case "regionHK": return L("地域コード ZA")
        case "regionCN": return L("地域コード CH")
        case "regionTW": return L("地域コード TA")
        case "regionUK": return L("地域コード B")
        case "regionCA": return L("地域コード C")
        case "subtype2796":
            return CL("iPhone 14 Pro Maxと同じ値", "Same value as iPhone 14 Pro Max",
                      "与 iPhone 14 Pro Max 相同的值", "Mismo valor que iPhone 14 Pro Max")
        case "subtype2976":
            return CL("iPhone 15 Pro Maxと同じ値", "Same value as iPhone 15 Pro Max",
                      "与 iPhone 15 Pro Max 相同的值", "Mismo valor que iPhone 15 Pro Max")
        case "subtype2622":
            return CL("iPhone 16 Proと同じ値", "Same value as iPhone 16 Pro",
                      "与 iPhone 16 Pro 相同的值", "Mismo valor que iPhone 16 Pro")
        case "subtype2868":
            return CL("iPhone 16 Pro Maxと同じ値", "Same value as iPhone 16 Pro Max",
                      "与 iPhone 16 Pro Max 相同的值", "Mismo valor que iPhone 16 Pro Max")
        case "subtype2670":
            return CL("対応機種名は未確認", "Model not confirmed",
                      "机型未确认", "Modelo sin confirmar")
        case "internalSettings": return L("内部設定を表示")
        case "storeDemoMode": return L("展示機として扱う")
        default: return ""
        }
    }
}
