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
    static let categories = ["パック", "常時表示", "ディスプレイ", "デバイス", "インテリジェンス", "上級者向け"]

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
        Preset(id: "packProLike", category: "パック", title: "Proっぽくパック",
               detail: "Dynamic Island＋常時表示＋アクションボタン／カメラコントロール設定＋充電上限＋起動音をまとめて出します。物理ボタンやLTPOは増えません。",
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
        Preset(id: "packAI", category: "パック", title: "Apple Intelligenceパック",
               detail: "生成モデルシステム＋機能フラグ＋Siri AIモード＋地域コードLLをまとめて有効にします。モデルのダウンロードが始まることがあります。",
               symbol: "sparkles",
               values: ["I3lidq+FVH2CeOi/ARa0tg": NSNumber(value: true),
                        "A62OafQ85EJAiiqKn4agtg": NSNumber(value: 1),
                        "a3n5T9sFtlyQ74NEp9ESxg": NSNumber(value: 2),
                        "h63QSdBCiT/z0WU6rdQv6Q": "LL"],
               caution: true),
        Preset(id: "packDisplayMax", category: "パック", title: "ディスプレイ全開パック",
               detail: "高輝度AOD＋AOD Vibrancy＋HDR写真＋PWMフラグをまとめて有効にします。電池消費が増えます。",
               symbol: "sun.max.fill",
               values: ["7brdL5xrEUWnlF9C0kdg5A": NSNumber(value: 1),
                        "ykpu7qyhqFweVMKtxNylWA": NSNumber(value: 1),
                        "a1r7npIrhXsZ7SmKRKC1eA": NSNumber(value: 1),
                        "6IejgN+1Fmu5/QrZFOIeNw": NSNumber(value: 1)],
               caution: true),

        Preset(id: "packSELife", category: "パック", title: "SE延命パック",
               detail: "AOD低更新モード＋充電上限＋タップウェイク＋起動音。SEを長く快適に使うための組み合わせです。",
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
        Preset(id: "packIslandHomeBar", category: "パック", title: "島＋ホームバーパック",
               detail: "Dynamic Island＋ホームバー（サブタイプ2436）をまとめて出します。表示が崩れたらオフに戻してください。",
               symbol: "capsule.fill",
               values: ["YlEtTtHlNesRBMal1CqRaA": NSNumber(value: 1),
                        "oPeik/9e8lQWMszEjbPzng": ["ArtworkDeviceSubtype": NSNumber(value: 2436)]],
               caution: true, merge: true),
        Preset(id: "packCamera", category: "パック", title: "カメラ全開パック",
               detail: "カメラコントロール設定＋HDR写真表示をまとめて出します。物理ボタンは増えません。",
               symbol: "camera.aperture",
               values: ["CwvKxM2cEogD3p+HYgaW0Q": NSNumber(value: 1),
                        "oOV1jhJbdV3AddkcCg0AEA": NSNumber(value: 1),
                        "a1r7npIrhXsZ7SmKRKC1eA": NSNumber(value: 1)]),
        Preset(id: "packExperiment", category: "パック", title: "全部入り実験パック",
               detail: "内部機能＋ステージマネージャ＋iPadアプリ互換＋衝突SOS。実験用です。動作が不安定になったらバックアップから戻してください。",
               symbol: "flask.fill",
               values: ["EqrsVvjcYDdxHBiQmGhAWw": NSNumber(value: 1),
                        "qeaj75wk3HF4DwQ8qbIi7g": NSNumber(value: 1),
                        "9MZ5AdH43csAUajl/dU+IQ": [1, 2],
                        "HCzWusHQwZDea6nNhaKndw": NSNumber(value: 1)],
               caution: true),
        // MARK: AOD
        Preset(id: "aodLowUpdate", category: "常時表示",
               title: "AOD低更新モード（SE向け）",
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
               symbol: "sun.max.fill",
               values: ["2OOJf1VhaM7NxfRok3HbWQ": NSNumber(value: 1),
                        "j8/Omm6s1lsmTDFsXjsBfA": NSNumber(value: 1)], caution: true),
        Preset(id: "aodFlipbook", category: "常時表示", title: "AODフリップブック",
               detail: "ロック画面の常時表示ウィジェット（フリップブック）を有効にします。",
               symbol: "rectangle.stack.fill",
               values: ["aoJSd/MXk7M40NgXTM6x+g": NSNumber(value: 1)]),
        Preset(id: "aodFlipbookCount3", category: "常時表示", title: "フリップブック件数 3",
               detail: "フリップブックのエントリー数を3件にします。受け付けられる範囲はビルドにより異なります。",
               symbol: "number",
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
        Preset(id: "liquidGlass", category: "ディスプレイ", title: "Liquid Glass 低電力レンダリング",
               detail: "iOS 26以降の低性能レンダリング能力を使い、描画負荷を下げます。",
               symbol: "drop.fill", values: ["SAGvsp6O6kAQ4fEfDJpC4Q": NSNumber(value: 1)]),
        Preset(id: "parallaxOff", category: "ディスプレイ", title: "壁紙の視差効果を止める",
               detail: "端末の動きに合わせて壁紙が動くのを止めます。",
               symbol: "photo.fill", values: ["UIParallaxCapability": NSNumber(value: 0)]),
        Preset(id: "hdrPhoto", category: "ディスプレイ", title: "HDR写真表示",
               detail: "写真のHDR表示を有効にします。",
               symbol: "camera.fill", values: ["a1r7npIrhXsZ7SmKRKC1eA": NSNumber(value: 1)]),
        Preset(id: "pwm", category: "ディスプレイ", title: "PWM調光フラグ",
               detail: "PWMディスプレイ対応を名乗ります。実際の調光はパネル次第です。",
               symbol: "waveform", values: ["6IejgN+1Fmu5/QrZFOIeNw": NSNumber(value: 1)], caution: true),

        Preset(id: "aodFlipbookCount1", category: "常時表示", title: "フリップブック件数 1",
               detail: "フリップブックのエントリー数を最小の1件にします。ロック画面の描画更新が最も少なくなります。",
               symbol: "number", values: ["qqrspu7CpuPdZwSDxNY+Fg": NSNumber(value: 1)], caution: true),
        Preset(id: "aodFlipbookCount5", category: "常時表示", title: "フリップブック件数 5",
               detail: "フリップブックのエントリー数を5件にします。受け付けられる範囲はビルドにより異なります。",
               symbol: "number", values: ["qqrspu7CpuPdZwSDxNY+Fg": NSNumber(value: 5)], caution: true),
        Preset(id: "homeBar2436", category: "ディスプレイ", title: "ホームバー（サブタイプ2436）",
               detail: "ArtworkDeviceSubtypeを2436（iPhone X系）にします。SEでもホームバーが出ることがあります。表示が崩れたらオフに戻してください。",
               symbol: "minus.rectangle.fill",
               values: ["oPeik/9e8lQWMszEjbPzng": ["ArtworkDeviceSubtype": NSNumber(value: 2436)]],
               caution: true, merge: true),
        Preset(id: "subtype2556", category: "ディスプレイ", title: "サブタイプ2556（島系）",
               detail: "ArtworkDeviceSubtypeを2556にします。SE 3ではDynamic Islandが丸くならないことが確認されています。",
               symbol: "capsule.portrait.fill",
               values: ["oPeik/9e8lQWMszEjbPzng": ["ArtworkDeviceSubtype": NSNumber(value: 2556)]],
               caution: true, merge: true),
        Preset(id: "subtype2736", category: "ディスプレイ", title: "サブタイプ2736（Air系）",
               detail: "ArtworkDeviceSubtypeを2736にします。ホームバーと干渉することがあります。",
               symbol: "rectangle.portrait.fill",
               values: ["oPeik/9e8lQWMszEjbPzng": ["ArtworkDeviceSubtype": NSNumber(value: 2736)]],
               caution: true, merge: true),
        // MARK: Device
        Preset(id: "bootChime", category: "デバイス", title: "起動・終了音",
               detail: "起動音と終了音の設定を出します。",
               symbol: "speaker.wave.2.fill", values: ["QHxt+hGLaBPbQJbXiUJX3w": NSNumber(value: 1)]),
        Preset(id: "chargeLimit", category: "デバイス", title: "充電上限",
               detail: "充電上限の設定を出します。実際の制御はハードウェア次第です。",
               symbol: "battery.75percent", values: ["37NVydb//GP/GrhuTN+exg": NSNumber(value: 1)]),
        Preset(id: "tapToWake", category: "デバイス", title: "タップしてスリープ解除",
               detail: "隠れている機種でタップウェイクの設定を出します。",
               symbol: "hand.tap.fill", values: ["yZf3GTRMGTuwSV/lD7Cagw": NSNumber(value: 1)]),
        Preset(id: "actionButton", category: "デバイス", title: "アクションボタン設定",
               detail: "アクションボタンの設定ページを出します。物理ボタンは増えません。",
               symbol: "button.programmable", values: ["cT44WE1EohiwRzhsZ8xEsw": NSNumber(value: 1)]),
        Preset(id: "cameraControl", category: "デバイス", title: "カメラコントロール設定",
               detail: "カメラコントロールの設定を出します。物理ボタンは増えません。",
               symbol: "camera.aperture",
               values: ["CwvKxM2cEogD3p+HYgaW0Q": NSNumber(value: 1),
                        "oOV1jhJbdV3AddkcCg0AEA": NSNumber(value: 1)]),
        Preset(id: "collisionSOS", category: "デバイス", title: "衝突事故検出SOS",
               detail: "緊急SOSに衝突検出を出します。ハードウェア対応が別途必要です。",
               symbol: "car.fill", values: ["HCzWusHQwZDea6nNhaKndw": NSNumber(value: 1)]),
        Preset(id: "stageManager", category: "デバイス", title: "ステージマネージャ",
               detail: "ステージマネージャ対応を名乗ります。レイアウトは機種により異なります。",
               symbol: "rectangle.3.group.fill", values: ["qeaj75wk3HF4DwQ8qbIi7g": NSNumber(value: 1)], caution: true),
        Preset(id: "ipadApps", category: "デバイス", title: "iPadアプリ互換",
               detail: "iPhoneでiPadアプリの互換タイプを許可します。",
               symbol: "ipad", values: ["9MZ5AdH43csAUajl/dU+IQ": [1, 2]]),
        // MARK: Intelligence
        Preset(id: "ai", category: "インテリジェンス", title: "Apple Intelligence機能フラグ",
               detail: "生成モデル能力のフラグを立てます。使えるかどうかはハードウェア・地域・Appleのサービス次第です。",
               symbol: "sparkles", values: ["A62OafQ85EJAiiqKn4agtg": NSNumber(value: 1)]),
        Preset(id: "generative", category: "インテリジェンス", title: "生成モデルシステム",
               detail: "生成モデルシステムのキーを有効にします。モデルのダウンロードが始まることがあります。",
               symbol: "brain.head.profile", values: ["I3lidq+FVH2CeOi/ARa0tg": NSNumber(value: true)], caution: true),
        Preset(id: "siriAIMode", category: "インテリジェンス", title: "Siri AIモード",
               detail: "ハードウェアを偽装せずSiriModeを2にします。実験的で、リソースのダウンロードは保証されません。",
               symbol: "waveform.circle.fill", values: ["a3n5T9sFtlyQ74NEp9ESxg": NSNumber(value: 2)], caution: true),
        Preset(id: "regionUS", category: "インテリジェンス", title: "地域コードを米国（LL）に",
               detail: "地域コードをLLに変更します。販売地域のサフィックスはそのままです。",
               symbol: "globe", values: ["h63QSdBCiT/z0WU6rdQv6Q": "LL"], caution: true),
        Preset(id: "regionJP", category: "インテリジェンス", title: "地域コードを日本（J）に",
               detail: "地域コードをJに戻します。",
               symbol: "globe.asia.australia.fill", values: ["h63QSdBCiT/z0WU6rdQv6Q": "J"]),
        // MARK: Advanced
        Preset(id: "internal", category: "上級者向け", title: "Apple内部機能",
               detail: "内部メニューを出します。一部のシステムサービスの動作が変わることがあります。",
               symbol: "wrench.and.screwdriver.fill", values: ["EqrsVvjcYDdxHBiQmGhAWw": NSNumber(value: 1)], caution: true),
        Preset(id: "internalBuild", category: "上級者向け", title: "InternalBuild",
               detail: "システム全体のInternalBuildフラグを変更します。元に戻すときは記録された元の値が復元されます。",
               symbol: "hammer.fill", values: ["LBJfwOEzExRxzlAnSuI7eg": NSNumber(value: 1)], caution: true),
        Preset(id: "srd", category: "上級者向け", title: "Security Research Device",
               detail: "SRD能力フラグを変更します。AppleのSRD端末になるわけではありません。",
               symbol: "shield.fill", values: ["XYlJKKkj2hztRP1NWWnhlw": NSNumber(value: 1)], caution: true),
    ]
}

extension Preset {
    /// One-line subtitle shown in the row (Erosion PlainToggle style).
    /// The full explanation lives behind the info button.
    var subtitle: String {
        switch id {
        case "packPowerSave": return "AOD低更新＋低電力描画"
        case "packProLike": return "島・AOD・充電上限など"
        case "packAI": return "生成モデル＋Siri AI"
        case "packDisplayMax": return "高輝度AOD＋HDR写真"
        case "packSELife": return "AOD低更新＋充電上限"
        case "packIslandHomeBar": return "島とホームバーを表示"
        case "packCamera": return "カメラ設定＋HDR写真"
        case "packExperiment": return "内部機能などの実験用"
        case "aodLowUpdate": return "ロック画面の更新を最小に"
        case "aod": return "ロック画面を常時点灯"
        case "aodFlipbook": return "AODウィジェットを有効化"
        case "aodFlipbookCount1": return "更新は最も少ない"
        case "aodFlipbookCount3": return "エントリー数 3"
        case "aodFlipbookCount5": return "エントリー数 5"
        case "aodVibrancy": return "AODの描画を調整"
        case "aodHighLuminance": return "AODを明るく"
        case "dynamicIsland": return "島の機能を有効化"
        case "liquidGlass": return "描画負荷を下げる"
        case "parallaxOff": return "壁紙の動きを止める"
        case "hdrPhoto": return "写真をHDR表示"
        case "pwm": return "PWM対応を名乗る"
        case "homeBar2436": return "SEにホームバーを表示"
        case "subtype2556": return "島系サブタイプ"
        case "subtype2736": return "Air系サブタイプ"
        case "bootChime": return "起動・終了音の設定"
        case "chargeLimit": return "充電上限の設定"
        case "tapToWake": return "タップで解除の設定"
        case "actionButton": return "設定ページを表示"
        case "cameraControl": return "設定ページを表示"
        case "collisionSOS": return "衝突検出を表示"
        case "stageManager": return "対応を名乗る"
        case "ipadApps": return "iPadアプリを許可"
        case "ai": return "機能フラグを立てる"
        case "generative": return "生成モデルを有効化"
        case "siriAIMode": return "SiriModeを2に"
        case "regionUS": return "地域コード LL"
        case "regionJP": return "地域コード J"
        case "internal": return "内部メニューを表示"
        case "internalBuild": return "内部ビルド扱いに"
        case "srd": return "SRD能力フラグ"
        default: return ""
        }
    }
}
