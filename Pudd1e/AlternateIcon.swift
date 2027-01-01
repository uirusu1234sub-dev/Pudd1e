// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — the app's own alternate icons, chosen from the
// settings button. Three ripple icons (layered Icon
// Composer packages) and three legacy icons: the previous
// glass-puddle artwork itself, hue-shifted. No choice has
// a background: the artwork sits on transparency. Every
// choice has a Mono/tinted rendition in white and stepped
// grays, so the Home Screen tint keeps shape and tone.
import SwiftUI
import UIKit

struct AlternateIconChoice: Identifiable {
    let name: String
    let key: String
    let preview: String
    var id: String { name.isEmpty ? "standard" : name }

    var title: String {
        switch key {
        case "purple":
            return CL("波紋・紫色", "Ripple · Purple",
                      "波纹·紫色", "Ondas · morado")
        case "yellow":
            return CL("波紋・黄色", "Ripple · Yellow",
                      "波纹·黄色", "Ondas · amarillo")
        case "legacyBlue":
            return CL("水面・青色", "Surface · Blue",
                      "水面·蓝色", "Superficie · azul")
        case "legacyPurple":
            return CL("水面・紫色", "Surface · Purple",
                      "水面·紫色", "Superficie · morado")
        case "legacyYellow":
            return CL("水面・黄色", "Surface · Yellow",
                      "水面·黄色", "Superficie · amarillo")
        default:
            return CL("波紋・青色（標準）", "Ripple · Blue (Default)",
                      "波纹·蓝色（默认）",
                      "Ondas · azul (predeterminado)")
        }
    }
}

struct AlternateIconView: View {
    @EnvironmentObject var store: Store
    @State private var current = UIApplication.shared.alternateIconName ?? ""
    @State private var selected = AlternateIconView
        .normalized(UIApplication.shared.alternateIconName ?? "")
    @State private var confirming = false
    @State private var busy = false
    @State private var message: String?

    static var title: String {
        CL("Pudd1eのアイコン", "Pudd1e Icon",
           "Pudd1e 图标", "Icono de Pudd1e")
    }

    static let rippleChoices: [AlternateIconChoice] = [
        AlternateIconChoice(name: "", key: "standard",
                            preview: "IconPreview-Standard"),
        AlternateIconChoice(name: "AppIcon-Purple", key: "purple",
                            preview: "IconPreview-Purple"),
        AlternateIconChoice(name: "AppIcon-Yellow", key: "yellow",
                            preview: "IconPreview-Yellow"),
    ]

    static let legacyChoices: [AlternateIconChoice] = [
        AlternateIconChoice(name: "AppIcon-LegacyBlue",
                            key: "legacyBlue",
                            preview: "IconPreview-LegacyBlue"),
        AlternateIconChoice(name: "AppIcon-LegacyPurple",
                            key: "legacyPurple",
                            preview: "IconPreview-LegacyPurple"),
        AlternateIconChoice(name: "AppIcon-LegacyYellow",
                            key: "legacyYellow",
                            preview: "IconPreview-LegacyYellow"),
    ]

    static var choices: [AlternateIconChoice] {
        rippleChoices + legacyChoices
    }

    /// Alternate names registered in the bundle, in the order
    /// shown here. The beta automatic tests compare this list
    /// with the bundle metadata.
    static var registeredNames: [String] {
        choices.dropFirst().map(\.name)
    }

    /// Choice names in the current language, for the beta
    /// automatic tests.
    static var choiceTitles: [String] {
        choices.map(\.title)
    }

    /// Title of the icon currently in use, for the settings
    /// row. A stale name from an older version reads as the
    /// standard icon.
    static var currentTitle: String {
        let name = normalized(
            UIApplication.shared.alternateIconName ?? "")
        return choices.first { $0.name == name }?.title
            ?? choices[0].title
    }

    /// An alternate name from an older version (AppIcon-Blue /
    /// AppIcon-Pink) no longer exists in the bundle. Treat it
    /// as the standard icon for the staged choice, while
    /// `current` keeps the raw name so Apply stays available
    /// to clear the stale selection for good.
    private static func normalized(_ name: String) -> String {
        registeredNames.contains(name) ? name : ""
    }

    private var supported: Bool {
        UIApplication.shared.supportsAlternateIcons
    }

    private var selectedTitle: String {
        Self.choices.first { $0.name == selected }?.title ?? ""
    }

    var body: some View {
        List {
            Section {
                ForEach(Self.rippleChoices) { choice in
                    choiceRow(choice)
                }
            } header: {
                Text(CL("波紋", "Ripple", "波纹", "Ondas"))
            }
            Section {
                ForEach(Self.legacyChoices) { choice in
                    choiceRow(choice)
                }
            } header: {
                Text(CL("水面", "Surface",
                        "水面", "Superficie"))
            } footer: {
                VStack(alignment: .leading, spacing: DS.textSpacing) {
                    Text(CL("アイコンを選んで、下の「適用する」で確認してから変更します。背景はなく、ホーム画面の色合い表示でも形と階調が保たれるよう調整しています。切り替えると確認の案内が表示される場合があります。",
                            "Choose an icon, then confirm with Apply below before anything changes. Each icon has no background and is adjusted to keep its shape and tones in the Home Screen tinted appearance. A confirmation notice may appear when switching.",
                            "选择图标后，使用下方“应用”确认才会更改。每个图标都没有背景，并已调整，可在主屏幕色调外观中保持形状与层次。切换时可能出现确认提示。",
                            "Elige un icono y confirma con Aplicar abajo antes de que cambie nada. Cada icono no tiene fondo y está ajustado para conservar su forma y sus tonos en la apariencia tintada de la pantalla de inicio. Al cambiar puede aparecer un aviso de confirmación."))
                    if !supported {
                        Text(CL("この端末では代替アイコンを使えません。",
                                "Alternate icons are not available on this device.",
                                "此设备无法使用备用图标。",
                                "Los iconos alternativos no están disponibles en este dispositivo."))
                            .foregroundStyle(.red)
                    }
                }
            }
            if busy || message != nil {
                Section {
                    if busy {
                        HStack(spacing: DS.rowSpacing) {
                            ProgressView()
                            Text(CL("処理中…", "Working…",
                                    "处理中…", "Procesando…"))
                                .foregroundStyle(.secondary)
                        }
                    }
                    if let message {
                        Text(message)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false,
                                       vertical: true)
                            .textSelection(.enabled)
                    }
                } header: {
                    Text(CL("結果", "Result", "结果", "Resultado"))
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Self.title)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                visible: selected != current,
                status: selected == current
                    ? CL("現在のアイコンです", "This Is the Current Icon",
                         "这是当前图标", "Este es el icono actual")
                    : selectedTitle,
                primaryTitle: CL("適用する", "Apply",
                                 "应用", "Aplicar"),
                primarySymbol: "checkmark",
                disabled: selected == current || !supported,
                busy: busy,
                onPrimary: { confirming = true })
        }
        .confirmationDialog(
            CL("アイコンを変更しますか？", "Change the Icon?",
               "要更改图标吗？", "¿Cambiar el icono?"),
            isPresented: $confirming, titleVisibility: .visible) {
            Button(CL("変更する", "Change", "更改", "Cambiar")) {
                setIcon(selected)
            }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
        } message: {
            Text(CL("「\(selectedTitle)」に変更します。あとからこの画面でいつでも戻せます。",
                    "The icon becomes “\(selectedTitle)”. It can be changed back here at any time.",
                    "图标将改为“\(selectedTitle)”。之后可随时在此画面改回。",
                    "El icono pasa a «\(selectedTitle)». Se puede volver a cambiar aquí en cualquier momento."))
        }
        .onAppear {
            current = UIApplication.shared.alternateIconName ?? ""
            if !busy {
                selected = Self.normalized(current)
            }
        }
    }

    private func choiceRow(_ choice: AlternateIconChoice) -> some View {
        Button {
            // Tapping only stages the choice; the icon
            // changes after confirmation below.
            selected = choice.name
        } label: {
            HStack(spacing: DS.rowSpacing) {
                Image(choice.preview)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(
                        cornerRadius: 10, style: .continuous))
                    .overlay {
                        RoundedRectangle(
                            cornerRadius: 10, style: .continuous)
                            .strokeBorder(.quaternary, lineWidth: 0.5)
                    }
                    .accessibilityHidden(true)
                Text(choice.title)
                    .foregroundStyle(.primary)
                Spacer()
                if current == choice.name {
                    Text(CL("現在", "Current", "当前", "Actual"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                if selected == choice.name {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Color.accentColor)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(busy || !supported)
        .accessibilityAddTraits(
            selected == choice.name ? .isSelected : [])
    }

    private func setIcon(_ name: String) {
        guard supported, name != current, !busy else { return }
        busy = true
        message = nil
        Task { @MainActor in
            do {
                try await UIApplication.shared.setAlternateIconName(
                    name.isEmpty ? nil : name)
                current = UIApplication.shared.alternateIconName ?? ""
                selected = Self.normalized(current)
                let success = CL("アイコンを変更しました。",
                                 "Icon changed.",
                                 "图标已更改。", "Icono cambiado.")
                message = success
                store.appendLog(Self.title + "：" + success)
                store.recordHistory(title: Self.title,
                                    detail: success)
            } catch {
                message = localizedFailureText(error)
            }
            busy = false
        }
    }
}
