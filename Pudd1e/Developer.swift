// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — the Developer item in Tools. It appears in
// beta builds, and in a release build only after the
// creator name in Info has been tapped five times in a
// row during this launch. Every developer item lives
// inside it: the tests, diagnostics and log that used to
// sit elsewhere, and the Quick Start sphere, effect
// playback and photo reading test that were removed
// from the ordinary screens. Relaunching a release
// build hides the whole item again.
import SwiftUI

struct DeveloperView: View {
    @ObservedObject private var betaFeatures = BetaFeatures.shared

    static var title: String {
        CL("デベロッパー", "Developer",
           "开发者", "Desarrollador")
    }

    static var detail: String {
        CL("テスト、診断、クイックスタートなど",
           "Tests, diagnostics, Quick Start and more",
           "测试、诊断、快速开始等",
           "Pruebas, diagnóstico, Inicio rápido y más")
    }

    /// Search words for the Tools catalogue, so searching
    /// for any item inside finds this one item instead of
    /// listing the developer items in Tools themselves.
    static var keywords: String {
        CL("デベロッパー 開発者 ベータ 自動テスト 機能テスト 診断 ログ デバイス情報 クイックスタート 青い粒子 青い粒の球 背景の細かい画素 カメラで読み取る エフェクト再生 読み取りテスト ",
           "developer beta automatic tests feature tests diagnostics log device information Quick Start blue particles blue-grain sphere fine background pixels Read with the Camera Effect Playback Reading Test ",
           "开发者 测试版 自动测试 功能测试 诊断 日志 设备信息 快速开始 蓝色粒子 蓝色粒子球 细小背景像素 用相机读取 效果播放 读取测试 ",
           "desarrollador beta pruebas automáticas prueba de funciones diagnóstico registro información del dispositivo Inicio rápido partículas azules esfera de granos azules píxeles finos de fondo Leer con la cámara Reproducción de efectos Prueba de lectura ")
            + BetaChecklistView.title + " " + BetaChecklistView.keywords
    }

    /// Titles and details inside, for the automatic tests
    /// to confirm the developer items live here and not
    /// in the ordinary Tools catalogue.
    static var catalogueTextForAutomaticTests: String {
        [
            title, detail,
            CL("クイックスタート", "Quick Start",
               "快速开始", "Inicio rápido"),
            CL("青い粒の球とカメラ読み取り",
               "Blue-grain sphere and camera reading",
               "蓝色粒子球与相机读取",
               "Esfera de granos azules y lectura con la cámara"),
            BetaEffectPlaybackView.title,
            BetaEffectPlaybackView.detail,
            BetaPhotoReadTestView.title,
            BetaPhotoReadTestView.detail,
            CL("自動テスト", "Automatic Tests",
               "自动测试", "Pruebas automáticas"),
            CL("機能テスト", "Feature Tests",
               "功能测试", "Prueba de funciones"),
            BetaChecklistView.title,
            BetaChecklistView.detail,
            L("診断と設定"),
            L("ログ"),
            L("デバイス情報"),
        ].joined(separator: "\n")
    }

    var body: some View {
        Group {
            if betaFeatures.isVisible {
                content
            }
        }
        .navigationTitle(betaFeatures.isVisible ? Self.title : "")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var content: some View {
        List {
            Section {
                NavigationLink {
                    ProfilesAndCodeView(showsQuickStart: true)
                } label: {
                    RowLabel(
                        title: CL("クイックスタート", "Quick Start",
                                  "快速开始", "Inicio rápido"),
                        detail: CL("青い粒の球とカメラ読み取り",
                                   "Blue-grain sphere and camera reading",
                                   "蓝色粒子球与相机读取",
                                   "Esfera de granos azules y lectura con la cámara"),
                        symbol: "camera.viewfinder", color: .blue)
                }
                NavigationLink {
                    BetaEffectPlaybackView()
                } label: {
                    RowLabel(
                        title: BetaEffectPlaybackView.title,
                        detail: BetaEffectPlaybackView.detail,
                        symbol: "sparkles", color: .purple)
                }
                NavigationLink {
                    BetaPhotoReadTestView()
                } label: {
                    RowLabel(
                        title: BetaPhotoReadTestView.title,
                        detail: BetaPhotoReadTestView.detail,
                        symbol: "photo.fill", color: .cyan)
                }
            } header: {
                Text(CL("クイックスタート", "Quick Start",
                        "快速开始", "Inicio rápido"))
            }

            Section {
                NavigationLink {
                    BetaAutoTestView()
                } label: {
                    RowLabel(
                        title: CL("自動テスト", "Automatic Tests",
                                  "自动测试", "Pruebas automáticas"),
                        detail: CL("アプリ自身が全項目を自動で確認します",
                                   "The app checks every item automatically",
                                   "应用自动确认全部项目",
                                   "La app comprueba cada elemento automáticamente"),
                        symbol: "checkmark.shield.fill", color: .green)
                }
                NavigationLink {
                    FeatureTestsView()
                } label: {
                    RowLabel(
                        title: CL("機能テスト", "Feature Tests",
                                  "功能测试", "Prueba de funciones"),
                        detail: CL("全ての機能を開いて結果を付け、送信できます",
                                   "Open every feature, record results and send them",
                                   "打开全部功能，记录并发送结果",
                                   "Abre cada función, anota resultados y envíalos"),
                        symbol: "checklist", color: .green)
                }
                // Beta builds only: the checklist of this
                // beta's changes and points to check never
                // appears in a release build.
                if BetaBuild.isBeta {
                    NavigationLink {
                        BetaChecklistView()
                    } label: {
                        RowLabel(
                            title: BetaChecklistView.title,
                            detail: BetaChecklistView.detail,
                            symbol: "list.clipboard.fill",
                            color: .orange)
                    }
                }
            } header: {
                Text(CL("テスト", "Tests", "测试", "Pruebas"))
            }

            Section {
                NavigationLink {
                    DiagnosticsView()
                } label: {
                    RowLabel(
                        title: L("診断と設定"),
                        detail: L("経路・接続診断"),
                        symbol: "stethoscope", color: .red)
                }
                NavigationLink {
                    LogView()
                } label: {
                    RowLabel(
                        title: L("ログ"),
                        detail: L("アクセス層の記録"),
                        symbol: "terminal.fill", color: .gray)
                }
                NavigationLink {
                    DeviceInfoView()
                } label: {
                    RowLabel(
                        title: L("デバイス情報"),
                        detail: L("機種、OS、容量"),
                        symbol: "iphone", color: .gray)
                }
            } header: {
                Text(CL("診断", "Diagnostics",
                        "诊断", "Diagnóstico"))
            }
        }
        .listStyle(.insetGrouped)
    }
}
