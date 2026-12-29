// SPDX-License-Identifier: GPL-3.0-only
// poth0le — original preset definitions. Public MobileGestalt key mappings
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
    /// Merge dictionary values into the existing dictionary instead of replacing it.
    var merge = false
}

enum Presets {
    static let categories = ["パック", "常時表示", "ディスプレイ", "デバイス", "インテリジェンス", "機種偽装", "上級者向け"]

    static let all: [Preset] = [
        // MARK: Packs (combinations of the presets below)
        Preset(id: "packPowerSave", category: "パック", title: "省電力パック",
               detail: "AOD低更新モード＋Liquid Glass低電力＋視差効果停止をまとめて有効にします。",
               symbol: "leaf.fill",
               values: ["2OOJf1VhaM7NxfRok3HbWQ": NSNumber(value: 1),
                        "j8/Omm6s1lsmTDFsXjsBfA": NSNumber(value: 1),
                        "aoJSd/MXk7M40NgXTM6x+g": NSNumber(value: 1),
                        "qqrspu7CpuPdZwSDxNY+Fg": NSNumber(value: 1),
                        "UIParallaxCapability": NSNumber(value: 0),
                        "SAGvsp6O6kAQ4fEfDJpC4Q": NSNumber(value: 1)],
               caution: true),
        Preset(id: "packProLike", category: "パック", title: "Proモデル向けパック",
               detail: "Dynamic Island＋常時表示＋アクションボタン／カメラコントロール設定＋充電上限＋起動音をまとめて有効にします。物理ボタンおよびLTPOには対応しません。",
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
        Preset(id: "packAI", category: "パック", title: "インテリジェンスパック",
               detail: "生成モデルシステム＋機能フラグ＋Siri AIモード＋地域コードLLをまとめて有効にします。モデルのダウンロードが始まることがあります。",
               symbol: "sparkles",
               values: ["I3lidq+FVH2CeOi/ARa0tg": NSNumber(value: true),
                        "A62OafQ85EJAiiqKn4agtg": NSNumber(value: 1),
                        "a3n5T9sFtlyQ74NEp9ESxg": NSNumber(value: 2),
                        "h63QSdBCiT/z0WU6rdQv6Q": "LL"],
               caution: true),
        Preset(id: "packDisplayMax", category: "パック", title: "高輝度ディスプレイパック",
               detail: "高輝度AOD＋AOD Vibrancy＋HDR写真＋PWMフラグをまとめて有効にします。電池消費が増えます。",
               symbol: "sun.max.fill",
               values: ["7brdL5xrEUWnlF9C0kdg5A": NSNumber(value: 1),
                        "ykpu7qyhqFweVMKtxNylWA": NSNumber(value: 1),
                        "a1r7npIrhXsZ7SmKRKC1eA": NSNumber(value: 1),
                        "6IejgN+1Fmu5/QrZFOIeNw": NSNumber(value: 1)],
               caution: true),

        Preset(id: "packSELife", category: "パック", title: "iPhone SE向けパック",
               detail: "AOD低更新モード＋充電上限＋タップウェイク＋起動音。iPhone SEをより長く快適にお使いいただくための組み合わせです。",
               symbol: "heart.fill",
               values: ["2OOJf1VhaM7NxfRok3HbWQ": NSNumber(value: 1),
                        "j8/Omm6s1lsmTDFsXjsBfA": NSNumber(value: 1),
                        "aoJSd/MXk7M40NgXTM6x+g": NSNumber(value: 1),
                        "qqrspu7CpuPdZwSDxNY+Fg": NSNumber(value: 1),
                        "UIParallaxCapability": NSNumber(value: 0),
                        "SAGvsp6O6kAQ4fEfDJpC4Q": NSNumber(value: 1),
                        "37NVydb//GP/GrhuTN+exg": NSNumber(value: 1),
                        "yZf3GTRMGTuwSV/lD7Cagw": NSNumber(value: 1),
                        "QHxt+hGLaBPbQJbXiUJX3w": NSNumber(value: 1)],
               caution: true),
        Preset(id: "packIslandHomeBar", category: "パック", title: "Dynamic Islandとホームバー",
               detail: "Dynamic Island＋ホームバー（サブタイプ2436）をまとめて有効にします。表示に問題がある場合は、オフに戻してください。",
               symbol: "capsule.fill",
               values: ["YlEtTtHlNesRBMal1CqRaA": NSNumber(value: 1),
                        "oPeik/9e8lQWMszEjbPzng": ["ArtworkDeviceSubtype": NSNumber(value: 2436)]],
               caution: true, merge: true),
        Preset(id: "packCamera", category: "パック", title: "カメラ機能パック",
               detail: "カメラコントロール設定＋HDR写真表示をまとめて有効にします。物理ボタンには対応しません。",
               symbol: "camera.aperture",
               values: ["CwvKxM2cEogD3p+HYgaW0Q": NSNumber(value: 1),
                        "oOV1jhJbdV3AddkcCg0AEA": NSNumber(value: 1),
                        "a1r7npIrhXsZ7SmKRKC1eA": NSNumber(value: 1)]),
        Preset(id: "packExperiment", category: "パック", title: "実験用パック",
               detail: "内部機能＋ステージマネージャ＋iPadアプリ互換＋衝突SOS。実験用の組み合わせです。動作が不安定な場合は、バックアップから復元してください。",
               symbol: "flask.fill",
               values: ["EqrsVvjcYDdxHBiQmGhAWw": NSNumber(value: 1),
                        "qeaj75wk3HF4DwQ8qbIi7g": NSNumber(value: 1),
                        "9MZ5AdH43csAUajl/dU+IQ": [1, 2],
                        "HCzWusHQwZDea6nNhaKndw": NSNumber(value: 1)],
               caution: true),
        // MARK: AOD
        Preset(id: "aodLowUpdate", category: "常時表示",
               title: "AOD低更新モード",
               detail: "常時表示を有効にし、フリップブックを最小限（1件）にしてロック画面の描画更新を減らします。壁紙の視差効果を止め、Liquid Glassの低電力レンダリングも使います。",
               symbol: "moon.zzz.fill",
               values: ["2OOJf1VhaM7NxfRok3HbWQ": NSNumber(value: 1),
                        "j8/Omm6s1lsmTDFsXjsBfA": NSNumber(value: 1),
                        "aoJSd/MXk7M40NgXTM6x+g": NSNumber(value: 1),
                        "qqrspu7CpuPdZwSDxNY+Fg": NSNumber(value: 1),
                        "UIParallaxCapability": NSNumber(value: 0),
                        "SAGvsp6O6kAQ4fEfDJpC4Q": NSNumber(value: 1)],
               caution: true),
        Preset(id: "aod", category: "常時表示", title: "常時表示（AOD）",
               detail: "ロック画面を常時点灯します。液晶機種ではバックライトが点いたままになるため、電池の減りが早くなることがあります。",
               symbol: "clock.fill",
               values: ["2OOJf1VhaM7NxfRok3HbWQ": NSNumber(value: 1),
                        "j8/Omm6s1lsmTDFsXjsBfA": NSNumber(value: 1)], caution: true),
        Preset(id: "aodFlipbook", category: "常時表示", title: "AODフリップブック",
               detail: "ロック画面の常時表示ウィジェット（フリップブック）を有効にします。",
               symbol: "rectangle.stack.fill",
               values: ["aoJSd/MXk7M40NgXTM6x+g": NSNumber(value: 1)]),
        Preset(id: "aodFlipbookCount3", category: "常時表示", title: "フリップブック件数 3",
               detail: "フリップブックのエントリー数を3件にします。受け付けられる範囲はビルドにより異なります。",
               symbol: "3.circle.fill",
               values: ["qqrspu7CpuPdZwSDxNY+Fg": NSNumber(value: 3)], caution: true),
        Preset(id: "aodVibrancy", category: "常時表示", title: "AOD Vibrancy",
               detail: "常時表示の描画能力を調整します。電池消費が増えることがあります。",
               symbol: "paintpalette.fill",
               values: ["ykpu7qyhqFweVMKtxNylWA": NSNumber(value: 1)]),
        Preset(id: "aodHighLuminance", category: "常時表示", title: "高輝度AOD",
               detail: "常時表示をより明るくできるようにします。電池消費が増えます。",
               symbol: "sun.max.trianglebadge.exclamationmark.fill",
               values: ["7brdL5xrEUWnlF9C0kdg5A": NSNumber(value: 1)]),
        // MARK: Display
        Preset(id: "dynamicIsland", category: "ディスプレイ", title: "Dynamic Island",
               detail: "Dynamic Islandの機能を有効にします。形は機種のサブタイプ設定に依存します。",
               symbol: "capsule.fill", values: ["YlEtTtHlNesRBMal1CqRaA": NSNumber(value: 1)]),
        Preset(id: "liquidGlass", category: "ディスプレイ", title: "Liquid Glass 低電力",
               detail: "iOS 26以降の低性能レンダリング能力を使い、描画負荷を下げます。",
               symbol: "drop.fill", values: ["SAGvsp6O6kAQ4fEfDJpC4Q": NSNumber(value: 1)]),
        Preset(id: "parallaxOff", category: "ディスプレイ", title: "視差効果を止める",
               detail: "端末の動きに合わせて壁紙が動くのを止めます。",
               symbol: "square.3.layers.3d.fill", values: ["UIParallaxCapability": NSNumber(value: 0)]),
        Preset(id: "hdrPhoto", category: "ディスプレイ", title: "HDR写真表示",
               detail: "写真のHDR表示を有効にします。",
               symbol: "photo.fill", values: ["a1r7npIrhXsZ7SmKRKC1eA": NSNumber(value: 1)]),
        Preset(id: "pwm", category: "ディスプレイ", title: "PWM調光フラグ",
               detail: "PWM調光に対応しているものとして扱います。実際の調光は、パネルにより異なります。",
               symbol: "waveform", values: ["6IejgN+1Fmu5/QrZFOIeNw": NSNumber(value: 1)], caution: true),

        Preset(id: "aodFlipbookCount1", category: "常時表示", title: "フリップブック件数 1",
               detail: "フリップブックのエントリー数を最小の1件にします。ロック画面の描画更新が最も少なくなります。",
               symbol: "1.circle.fill", values: ["qqrspu7CpuPdZwSDxNY+Fg": NSNumber(value: 1)], caution: true),
        Preset(id: "aodFlipbookCount5", category: "常時表示", title: "フリップブック件数 5",
               detail: "フリップブックのエントリー数を5件にします。受け付けられる範囲はビルドにより異なります。",
               symbol: "5.circle.fill", values: ["qqrspu7CpuPdZwSDxNY+Fg": NSNumber(value: 5)], caution: true),
        Preset(id: "homeBar2436", category: "ディスプレイ", title: "ホームバー 2436",
               detail: "ArtworkDeviceSubtypeを2436（iPhone X系）にします。SEでもホームバーが出ることがあります。表示に問題がある場合は、オフに戻してください。",
               symbol: "minus.rectangle.fill",
               values: ["oPeik/9e8lQWMszEjbPzng": ["ArtworkDeviceSubtype": NSNumber(value: 2436)]],
               caution: true, merge: true),
        Preset(id: "subtype2556", category: "ディスプレイ", title: "サブタイプ 2556",
               detail: "ArtworkDeviceSubtypeを2556にします。SE 3ではDynamic Islandが丸くならないことが確認されています。",
               symbol: "capsule.portrait.fill",
               values: ["oPeik/9e8lQWMszEjbPzng": ["ArtworkDeviceSubtype": NSNumber(value: 2556)]],
               caution: true, merge: true),
        Preset(id: "subtype2736", category: "ディスプレイ", title: "サブタイプ 2736",
               detail: "ArtworkDeviceSubtypeを2736にします。ホームバーと干渉することがあります。",
               symbol: "rectangle.portrait.fill",
               values: ["oPeik/9e8lQWMszEjbPzng": ["ArtworkDeviceSubtype": NSNumber(value: 2736)]],
               caution: true, merge: true),
        // MARK: Device
        Preset(id: "bootChime", category: "デバイス", title: "起動・終了音",
               detail: "起動音と終了音の設定を表示します。",
               symbol: "speaker.wave.2.fill", values: ["QHxt+hGLaBPbQJbXiUJX3w": NSNumber(value: 1)]),
        Preset(id: "chargeLimit", category: "デバイス", title: "充電上限",
               detail: "充電上限の設定を表示します。実際の制御は、ハードウェアにより異なります。",
               symbol: "battery.75percent", values: ["37NVydb//GP/GrhuTN+exg": NSNumber(value: 1)]),
        Preset(id: "tapToWake", category: "デバイス", title: "タップでスリープ解除",
               detail: "対応していない機種でも、タップでスリープ解除の設定を表示します。",
               symbol: "hand.tap.fill", values: ["yZf3GTRMGTuwSV/lD7Cagw": NSNumber(value: 1)]),
        Preset(id: "actionButton", category: "デバイス", title: "アクションボタン設定",
               detail: "アクションボタンの設定を表示します。物理ボタンには対応しません。",
               symbol: "button.programmable", values: ["cT44WE1EohiwRzhsZ8xEsw": NSNumber(value: 1)]),
        Preset(id: "cameraControl", category: "デバイス", title: "カメラコントロール設定",
               detail: "カメラコントロールの設定を表示します。物理ボタンには対応しません。",
               symbol: "camera.aperture",
               values: ["CwvKxM2cEogD3p+HYgaW0Q": NSNumber(value: 1),
                        "oOV1jhJbdV3AddkcCg0AEA": NSNumber(value: 1)]),
        Preset(id: "collisionSOS", category: "デバイス", title: "衝突検出SOS",
               detail: "緊急SOSに衝突検出の設定を表示します。ご利用には、ハードウェアの対応が別途必要です。",
               symbol: "car.fill", values: ["HCzWusHQwZDea6nNhaKndw": NSNumber(value: 1)]),
        Preset(id: "stageManager", category: "デバイス", title: "ステージマネージャ",
               detail: "ステージマネージャに対応しているものとして扱います。レイアウトは機種により異なります。",
               symbol: "rectangle.3.group.fill", values: ["qeaj75wk3HF4DwQ8qbIi7g": NSNumber(value: 1)], caution: true),
        Preset(id: "ipadApps", category: "デバイス", title: "iPadアプリ互換",
               detail: "iPhoneでiPadアプリの互換タイプを許可します。",
               symbol: "ipad", values: ["9MZ5AdH43csAUajl/dU+IQ": [1, 2]]),
        // MARK: Intelligence
        Preset(id: "ai", category: "インテリジェンス", title: "AI機能フラグ",
               detail: "生成モデル機能のフラグを有効にします。ご利用いただけるかどうかは、ハードウェア、地域、およびAppleのサービスにより異なります。",
               symbol: "sparkles", values: ["A62OafQ85EJAiiqKn4agtg": NSNumber(value: 1)]),
        Preset(id: "generative", category: "インテリジェンス", title: "生成モデルシステム",
               detail: "生成モデルシステムのキーを有効にします。モデルのダウンロードが始まることがあります。",
               symbol: "brain.head.profile", values: ["I3lidq+FVH2CeOi/ARa0tg": NSNumber(value: true)], caution: true),
        Preset(id: "siriAIMode", category: "インテリジェンス", title: "Siri AIモード",
               detail: "ハードウェアを偽装せずSiriModeを2に設定します。実験的な機能です。必要なリソースがダウンロードされる保証はありません。",
               symbol: "waveform.circle.fill", values: ["a3n5T9sFtlyQ74NEp9ESxg": NSNumber(value: 2)], caution: true),
        Preset(id: "regionUS", category: "インテリジェンス", title: "地域コード 米国（LL）",
               detail: "地域コードをLLに変更します。販売地域のサフィックスはそのままです。",
               symbol: "globe", values: ["h63QSdBCiT/z0WU6rdQv6Q": "LL"], caution: true),
        Preset(id: "regionJP", category: "インテリジェンス", title: "地域コード 日本（J）",
               detail: "地域コードをJに戻します。",
               symbol: "globe.asia.australia.fill", values: ["h63QSdBCiT/z0WU6rdQv6Q": "J"]),
        // MARK: Device spoofing
        Preset(id: "spoofDuo", category: "機種偽装", title: "iPhone Duoとして扱う",
               detail: "ProductTypeをiPhone19,4に変更します。前面カメラでのロック解除など、対応機能が表示されることがあります。実際に使えるかどうかはハードウェアによります。",
               symbol: "iphone.gen3",
               values: ["h9jDsbgj7xIVeIQ8S3/X3Q": "iPhone19,4"], caution: true),
        Preset(id: "salesSuffixLLA", category: "機種偽装", title: "販売地域サフィックス LL/A",
               detail: "販売地域のサフィックスをLL/Aに変更します。地域制限の判定に影響することがあります。",
               symbol: "globe.americas.fill",
               values: ["yK+xavymRGZ3xWc1tb8XDg": "LL/A"], caution: true),
        // MARK: Advanced
        Preset(id: "internal", category: "上級者向け", title: "Apple内部機能",
               detail: "内部メニューを表示します。一部のシステムサービスの動作が変わることがあります。",
               symbol: "wrench.and.screwdriver.fill", values: ["EqrsVvjcYDdxHBiQmGhAWw": NSNumber(value: 1)], caution: true),
        Preset(id: "internalBuild", category: "上級者向け", title: "InternalBuild",
               detail: "システム全体のInternalBuildフラグを変更します。元に戻すときは記録された元の値が復元されます。",
               symbol: "hammer.fill", values: ["LBJfwOEzExRxzlAnSuI7eg": NSNumber(value: 1)], caution: true),
        Preset(id: "srd", category: "上級者向け", title: "SRDフラグ",
               detail: "SRD能力フラグを変更します。AppleのSRD端末として認められるものではありません。",
               symbol: "shield.fill", values: ["XYlJKKkj2hztRP1NWWnhlw": NSNumber(value: 1)], caution: true),
    ]
}

extension Preset {
    /// One-line subtitle shown in the row (Erosion PlainToggle style).
    /// The full explanation lives behind the info button.
    var subtitle: String {
        switch id {
        case "packPowerSave": return "AOD低更新＋低電力描画"
        case "packProLike": return "常時表示、充電上限など"
        case "packAI": return "生成モデル＋Siri AI"
        case "packDisplayMax": return "高輝度AOD＋HDR写真"
        case "packSELife": return "AOD低更新＋充電上限"
        case "packIslandHomeBar": return "Dynamic Islandとホームバーを表示"
        case "packCamera": return "カメラ設定＋HDR写真"
        case "packExperiment": return "内部機能などの実験用設定"
        case "aodLowUpdate": return "iPhone SE向け・更新を最小限に"
        case "aod": return "ロック画面を常時点灯"
        case "aodFlipbook": return "常時表示ウィジェットを有効化"
        case "aodFlipbookCount1": return "更新が最も少なくなります"
        case "aodFlipbookCount3": return "エントリー数 3"
        case "aodFlipbookCount5": return "エントリー数 5"
        case "aodVibrancy": return "常時表示の描画を調整"
        case "aodHighLuminance": return "常時表示を明るく"
        case "dynamicIsland": return "Dynamic Islandを有効化"
        case "liquidGlass": return "描画の負荷を低減"
        case "parallaxOff": return "壁紙の視差効果を無効化"
        case "hdrPhoto": return "写真をHDRで表示"
        case "pwm": return "PWM調光として扱う"
        case "homeBar2436": return "ホームバーを表示"
        case "subtype2556": return "Dynamic Island向けサブタイプ"
        case "subtype2736": return "iPhone Air向けサブタイプ"
        case "bootChime": return "起動・終了音の設定"
        case "chargeLimit": return "充電上限の設定"
        case "tapToWake": return "タップでスリープ解除の設定"
        case "actionButton": return "設定を表示"
        case "cameraControl": return "設定を表示"
        case "collisionSOS": return "衝突検出の設定を表示"
        case "stageManager": return "対応として扱う"
        case "ipadApps": return "iPadアプリの互換性を許可"
        case "ai": return "機能フラグを有効化"
        case "generative": return "生成モデルを有効にします"
        case "siriAIMode": return "SiriModeを2に設定"
        case "regionUS": return "地域コード LL"
        case "regionJP": return "地域コード J"
        case "spoofDuo": return "ProductTypeを変更"
        case "salesSuffixLLA": return "販売地域 LL/A"
        case "internal": return "内部メニューを表示"
        case "internalBuild": return "内部ビルドとして扱う"
        case "srd": return "SRD能力フラグ"
        default: return ""
        }
    }
}
