// SPDX-License-Identifier: GPL-3.0-only
// Small settings-row components adapted from ErabiKit
// (https://github.com/rryam/ErabiKit, MIT License, rryam):
// SettingsRow / SettingsActionRow / AppVersionRow patterns —
// icon, title, optional detail, trailing value or chevron.
// Adapted to Pudd1e's Japanese UI, Dynamic Type and VoiceOver.
import SwiftUI
import UIKit

/// One design system for every screen, so lengths, text positions
/// and corner radii match everywhere like Apple's own apps:
/// 29pt row icons (Settings), 12pt icon-to-text, 2pt title-to-detail,
/// 44pt tap targets, 16pt image corners, capsule buttons.
enum DS {
    static let rowIcon: CGFloat = 29
    static let rowIconRadiusRatio: CGFloat = 0.24
    static let rowSpacing: CGFloat = 12
    static let textSpacing: CGFloat = 2
    static let tapTarget: CGFloat = 44
    /// Info-button tap width: the full 44pt tap target.
    static let infoWidth: CGFloat = 44
    static let imageRadius: CGFloat = 16
    static let emblem: CGFloat = 64
}

/// The minimize bar above the keyboard. A SwiftUI keyboard
/// toolbar attached at the root does not reach text fields in
/// pushed screens, search fields or sheets, so the bar is a
/// plain UIKit toolbar that follows the keyboard frame in the
/// key window instead: it appears above every keyboard in the
/// app, wherever the field lives, and goes away with it.
final class KeyboardDismissBar {
    static let shared = KeyboardDismissBar()
    static let barHeight: CGFloat = 44
    private(set) var installed = false
    private var toolbar: UIToolbar?

    func install() {
        guard !installed else { return }
        installed = true
        let center = NotificationCenter.default
        center.addObserver(
            self, selector: #selector(keyboardFrameChanged(_:)),
            name: UIResponder.keyboardWillShowNotification,
            object: nil)
        center.addObserver(
            self, selector: #selector(keyboardFrameChanged(_:)),
            name: UIResponder.keyboardWillChangeFrameNotification,
            object: nil)
        center.addObserver(
            self, selector: #selector(keyboardHidden(_:)),
            name: UIResponder.keyboardWillHideNotification,
            object: nil)
    }

    @objc private func keyboardFrameChanged(_ note: Notification) {
        guard let window = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .flatMap(\.windows)
                .first(where: \.isKeyWindow),
              let value = note.userInfo?[
                UIResponder.keyboardFrameEndUserInfoKey]
                as? NSValue else { return }
        let keyboard = window.convert(value.cgRectValue, from: nil)
        // A hardware keyboard reports a frame with no height
        // on screen; there is nothing to minimize then.
        guard keyboard.height > 0,
              keyboard.minY < window.bounds.height else {
            toolbar?.removeFromSuperview()
            toolbar = nil
            return
        }
        let bar = toolbar ?? makeToolbar()
        if bar.superview !== window { window.addSubview(bar) }
        let height = Self.barHeight
        bar.frame = CGRect(x: 0, y: keyboard.minY - height,
                           width: window.bounds.width,
                           height: height)
        window.bringSubviewToFront(bar)
    }

    @objc private func keyboardHidden(_ note: Notification) {
        toolbar?.removeFromSuperview()
        toolbar = nil
    }

    /// Internal so the beta automatic tests can build the
    /// bar and judge its button without a keyboard on screen.
    func makeToolbar() -> UIToolbar {
        let bar = UIToolbar()
        bar.barStyle = .default
        // The one UIKit symbol in the app uses the same
        // SF Symbols gradient rendering as SwiftUI below;
        // the toolbar tint still follows light/dark mode.
        let symbolConfiguration = UIImage.SymbolConfiguration(
            colorRenderingMode: .gradient)
        let button = UIBarButtonItem(
            image: UIImage(systemName: "chevron.down",
                           withConfiguration: symbolConfiguration),
            style: .plain, target: self,
            action: #selector(dismissKeyboard))
        button.accessibilityLabel = CL(
            "キーボードを閉じる", "Hide Keyboard",
            "隐藏键盘", "Ocultar teclado")
        bar.items = [.flexibleSpace(), button]
        toolbar = bar
        return bar
    }

    @objc private func dismissKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil, from: nil, for: nil)
    }
}

extension View {
    /// The app-wide SF Symbols appearance for the Liquid
    /// Glass design language. Hierarchical rendering gives
    /// a symbol's layers depth from its one system colour,
    /// and gradient colour rendering (SF Symbols 7 and
    /// later) adds the smooth light-to-shade fill across
    /// every rendering mode. Applied once at the root, the
    /// environment carries it to row icons, labels, buttons,
    /// empty states and other symbol images in the hierarchy.
    /// The glass material itself stays where Apple puts it:
    /// the tab bar, toolbars, sheets and floating controls
    /// adopt it from the system, and custom floating controls
    /// use .glassEffect() / the glass button styles. List
    /// content does not get a glass disc behind every symbol.
    func liquidGlassSymbolStyle() -> some View {
        symbolRenderingMode(.hierarchical)
            .symbolColorRenderingMode(.gradient)
    }
}

extension Image {
    /// Image-returning form, for places whose icon type is
    /// fixed to Image (Label and ContentUnavailableView):
    /// the View form above returns an opaque modified view,
    /// which does not fit those slots.
    func liquidGlassSymbolStyle() -> Image {
        symbolRenderingMode(.hierarchical)
            .symbolColorRenderingMode(.gradient)
    }
}

extension View {
    /// A minimize button (down chevron) in the bar above the
    /// keyboard, like Apple's own apps, plus swipe-to-dismiss
    /// on scroll. Applied once at the root; the bar itself
    /// follows the keyboard, so pushed screens, search fields
    /// and sheets all get it.
    func keyboardDismissBar() -> some View {
        scrollDismissesKeyboard(.interactively)
            .onAppear { KeyboardDismissBar.shared.install() }
    }
    /// The one primary-action look: prominent capsule. Standalone
    /// calls add .controlSize(.large); in-row calls stay regular,
    /// matching Apple's button sizes in each context. Capsule
    /// labels stay on one line, as in Apple's own apps; a row
    /// that is too narrow wraps the whole button to the next
    /// line (ViewThatFits) instead of wrapping its text.
    func primaryAction() -> some View {
        buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .lineLimit(1)
    }
    /// The one secondary-action look: bordered capsule, regular.
    func secondaryAction() -> some View {
        buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .controlSize(.regular)
            .lineLimit(1)
    }
}

/// ErabiKit-style settings row: colored icon, title, detail,
/// trailing value text. Used for version / license / status rows.
struct SettingsValueRow: View {
    let title: String
    var detail: String? = nil
    var symbol: String? = nil
    var color: IconColor = .cyan
    let value: String
    /// Optional tap handler for the value text itself,
    /// used by the creator row in Info.
    var valueTapAction: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 12) {
            if let symbol { RowIcon(symbol: symbol, color: color) }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).lineLimit(1).truncationMode(.tail)
                if let detail {
                    Text(detail).font(.footnote).foregroundStyle(.secondary)
                        .lineLimit(1).truncationMode(.tail)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(value).foregroundStyle(.secondary)
                .lineLimit(1).truncationMode(.tail)
                .multilineTextAlignment(.trailing)
                .fixedSize(horizontal: true, vertical: false)
                .layoutPriority(1)
                .frame(minHeight: valueTapAction == nil ? 0 : 36)
                .contentShape(Rectangle())
                .onTapGesture { valueTapAction?() }
        }
        .accessibilityElement(children: .combine)
    }
}

/// ErabiKit-style action row: whole row is the button, with an
/// optional disclosure chevron, like Settings action rows.
struct SettingsActionRow: View {
    let title: String
    var detail: String? = nil
    var symbol: String? = nil
    var color: IconColor = .cyan
    var role: ButtonRole? = nil
    var showChevron = false
    let action: () -> Void

    var body: some View {
        Button(role: role, action: action) {
            HStack(spacing: 12) {
                if let symbol { RowIcon(symbol: symbol, color: color) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .foregroundStyle(role == .destructive ? Color.red : Color.primary)
                        .lineLimit(1).truncationMode(.tail)
                    if let detail {
                        Text(detail).font(.footnote).foregroundStyle(.secondary)
                            .lineLimit(1).truncationMode(.tail)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .layoutPriority(1)
                if showChevron {
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

extension View {
    /// Row-icon plate: a coloured rounded square with the
    /// system gradient of its colour, the same size and
    /// corner radius for every row, like the Settings app.
    /// Liquid Glass itself belongs to the floating bars and
    /// controls; a glass surface on every scrolling row made
    /// scrolling and tab switching stutter and ghost on device,
    /// so the plate keeps the dimension without the material.
    func rowIconPlate(color: Color, cornerRadius: CGFloat) -> some View {
        background(color.gradient,
                   in: RoundedRectangle(cornerRadius: cornerRadius,
                                        style: .continuous))
    }

    /// Accent-colour disc, with the same colour gradient.
    func accentDisc(color: Color) -> some View {
        background(color.gradient, in: .circle)
    }

    /// Apply-bar buttons: glass styles, one-line labels.
    func applyBarSecondary() -> some View {
        buttonStyle(.glass).lineLimit(1)
    }
    func applyBarPrimary() -> some View {
        buttonStyle(.glassProminent).lineLimit(1)
    }
}

/// Floating apply bar for toggle screens, in the same shape as
/// the preset apply bar: switches only stage a
/// selection, and nothing is written until Apply is tapped, so
/// a switch can never change the device (or silently return)
/// on its own. Like the Gestalt apply bar it only appears
/// once something is staged, and it goes away again when the
/// selection returns to the applied state. Real system
/// Liquid Glass.
struct ToggleApplyBar: View {
    let changeCount: Int
    var busy = false
    let onClear: () -> Void
    let onApply: () -> Void
    @State private var confirming = false

    var body: some View {
        Group {
            if changeCount > 0 {
                HStack(spacing: DS.rowSpacing) {
                    Text(CL("\(changeCount) 件の変更",
                            "\(changeCount) Changes",
                            "\(changeCount) 项更改",
                            "\(changeCount) cambios"))
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .fixedSize()
                    Spacer(minLength: 0)
                    Button { onClear() } label: {
                        Image(systemName: "arrow.uturn.backward")
                    }
                    .applyBarSecondary()
                    .disabled(busy)
                    .accessibilityLabel(L("取り消す"))
                    Button { confirming = true } label: {
                        if busy { ProgressView() }
                        else { Text(L("適用する")).bold() }
                    }
                    .applyBarPrimary()
                    .disabled(busy)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .glassEffect(.regular, in: .capsule)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
                .transition(.move(edge: .bottom)
                    .combined(with: .opacity))
                .confirmationDialog(
                    L("変更を適用しますか？"),
                    isPresented: $confirming,
                    titleVisibility: .visible) {
                    Button(CL("\(changeCount) 件を適用する",
                              "Apply \(changeCount)",
                              "应用 \(changeCount) 项",
                              "Aplicar \(changeCount)")) { onApply() }
                    Button(L("キャンセル"), role: .cancel) {}
                } message: {
                    Text(CL("適用する前に、変更前の状態が自動でバックアップされます。",
                            "The previous state is backed up automatically before applying.",
                            "应用前会自动备份更改前的状态。",
                            "El estado anterior se copia automáticamente antes de aplicar."))
                }
            }
        }
        .animation(.snappy, value: changeCount)
        .sensoryFeedback(.selection, trigger: changeCount)
    }
}
