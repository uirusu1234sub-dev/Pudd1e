// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — localization. Japanese is the source language; English,
// Simplified Chinese and Spanish are complete segment tables in
// L10nTables.swift (generated and mechanically verified: every
// Japanese UI segment has a translation, no untranslated segments).
// Mode: system / Japanese / English / Simplified Chinese / Spanish.
import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable {
    case system, ja, en, zh, es
    var label: String {
        switch self {
        case .system: return L("システム")
        case .ja: return "日本語"
        case .en: return "English"
        case .zh: return "简体中文"
        case .es: return "Español"
        }
    }
}

enum L10n {
    static var mode: AppLanguage {
        get {
            AppLanguage(rawValue: UserDefaults.standard.string(
                forKey: "poth0le.language") ?? "system") ?? .system
        }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: "poth0le.language") }
    }

    /// Resolved display language: ja / en / zh / es.
    /// System mode follows the device language; unsupported
    /// system languages fall back to English.
    ///
    /// Cached: every L() / CL() call asks for this, and list
    /// rows are built continuously while scrolling, so reading
    /// UserDefaults (and Locale.preferredLanguages in system
    /// mode) on every call made scrolling stutter. The cache
    /// is dropped whenever defaults change — the language
    /// picker writes the default, which posts the same
    /// notification — so a language change still takes
    /// effect immediately.
    private static var cachedResolved: String?
    private static let resolvedLock = NSLock()
    private static let defaultsObserver: NSObjectProtocol =
        NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification,
            object: nil, queue: nil) { _ in
            resolvedLock.lock()
            cachedResolved = nil
            resolvedLock.unlock()
        }

    /// Drops the resolved-language cache at once, instead
    /// of waiting for the defaults-change notification.
    /// The beta automatic tests switch language inside one
    /// synchronous check and must see each language now.
    static func invalidateResolvedCache() {
        resolvedLock.lock()
        cachedResolved = nil
        resolvedLock.unlock()
    }

    static var resolved: String {
        _ = defaultsObserver
        resolvedLock.lock()
        defer { resolvedLock.unlock() }
        if let cachedResolved { return cachedResolved }
        let value: String
        switch mode {
        case .ja: value = "ja"
        case .en: value = "en"
        case .zh: value = "zh"
        case .es: value = "es"
        case .system:
            let preferred = Locale.preferredLanguages.first ?? "en"
            if preferred.hasPrefix("ja") { value = "ja" }
            else if preferred.hasPrefix("zh") { value = "zh" }
            else if preferred.hasPrefix("es") { value = "es" }
            else { value = "en" }
        }
        cachedResolved = value
        return value
    }

    /// Locale matching the language chosen in the app, for
    /// system formatters. `Date.formatted(...)` and the
    /// system search empty view follow the bundle's
    /// localization instead, which stayed English, so dates
    /// read "Dec 31, 2026 at 15:25" and search read
    /// "No Results for ..." in a Japanese UI. Every
    /// user-visible date goes through
    /// `Date.localizedFormatted` and every search empty
    /// state through `SearchUnavailableView`, both driven
    /// by this locale / the resolved language.
    static var locale: Locale {
        switch resolved {
        case "en": return Locale(identifier: "en_US")
        case "zh": return Locale(identifier: "zh_Hans")
        case "es": return Locale(identifier: "es_ES")
        default: return Locale(identifier: "ja_JP")
        }
    }

    private static var cachedLanguage = ""
    private static var cachedPairs: [(String, String)] = []
    /// Translated results, kept per language. Without this every
    /// L() call scanned the whole segment table, and scrolling a
    /// list re-translated every row string on every pass, which
    /// made scrolling and tab switching stutter.
    private static var resultCache: [String: String] = [:]
    private static let cacheLock = NSLock()

    static func translate(_ text: String) -> String {
        let language = resolved
        if language == "ja" { return text }
        cacheLock.lock()
        defer { cacheLock.unlock() }
        if cachedLanguage != language {
            let table = L10nTables.table(language)
            cachedPairs = table.sorted { $0.key.count > $1.key.count }
            cachedLanguage = language
            resultCache = [:]
        }
        if let cached = resultCache[text] { return cached }
        // Single pass over the source text with longest-match wins.
        // Replacing segment by segment in the result would re-match
        // characters inside already-translated text (for example a
        // Chinese translation containing a character that is also a
        // Japanese segment key) and corrupt it.
        var result = ""
        var index = text.startIndex
        while index < text.endIndex {
            var matched = false
            for (source, translated) in cachedPairs
            where text[index...].hasPrefix(source) {
                result += translated
                index = text.index(index, offsetBy: source.count)
                matched = true
                break
            }
            if !matched {
                result.append(text[index])
                index = text.index(after: index)
            }
        }
        resultCache[text] = result
        return result
    }
}

/// Localizes a Japanese UI string to the selected language.
func L(_ text: String) -> String { L10n.translate(text) }

extension Date {
    /// Date/time in the language chosen in the app, not the
    /// bundle localization (which the system formatters use
    /// and which does not follow the in-app language).
    func localizedFormatted(date: Date.FormatStyle.DateStyle,
                            time: Date.FormatStyle.TimeStyle) -> String {
        formatted(Date.FormatStyle(date: date, time: time,
                                   locale: L10n.locale))
    }
}

/// Search empty state in the language chosen in the app.
/// `ContentUnavailableView.search(text:)` is localized by
/// the system from the bundle localization and does not
/// follow the in-app language, so it stayed English
/// ("No Results for ...") in a Japanese UI. Same stock
/// ContentUnavailableView, magnifying-glass symbol and
/// wording shape, with the text in all four languages.
struct SearchUnavailableView: View {
    let query: String
    var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: "magnifyingglass")
        } description: {
            Text(CL("スペルを確認するか、新しい検索を試してください。",
                    "Check the spelling or try a new search.",
                    "请检查拼写或尝试新的搜索。",
                    "Comprueba la ortografía o prueba una búsqueda nueva."))
        }
    }
    private var title: String {
        if query.isEmpty {
            return CL("結果はありません", "No Results",
                      "没有结果", "Sin resultados")
        }
        return CL("\u{201c}\(query)\u{201d}の検索結果はありません",
                  "No Results for \u{201c}\(query)\u{201d}",
                  "没有\u{201c}\(query)\u{201d}的搜索结果",
                  "Sin resultados para \u{201c}\(query)\u{201d}")
    }
}

/// User-facing text for an error. Pudd1e's own errors already carry
/// a sentence in the selected language. System errors arrive in
/// the device language, which may differ from the language chosen
/// in the app, so they are replaced with a plain sentence in the
/// selected language instead of being shown raw.
func localizedFailureText(_ error: Error) -> String {
    if (error as NSError).domain == "Pudd1e" {
        return error.localizedDescription
    }
    return CL("処理を完了できませんでした。もう一度試してください。",
              "The operation could not be completed. Please try again.",
              "无法完成该操作。请重试。",
              "No se pudo completar la operación. Inténtalo de nuevo.")
}

struct LanguagePickerSection: View {
    // Same shape as the accent-colour list in AppearanceView:
    // the checkmark follows local state, not @AppStorage, so it
    // cannot go stale while ContentView observes the same key
    // to rebuild the UI in the chosen language. Writing the
    // default still posts the change notification that drops
    // the resolved-language cache and updates ContentView.
    @State private var selectedRaw =
        UserDefaults.standard.string(forKey: "poth0le.language")
        ?? AppLanguage.system.rawValue
    var body: some View {
        Section {
            ForEach(AppLanguage.allCases, id: \.rawValue) { language in
                Button {
                    selectedRaw = language.rawValue
                    UserDefaults.standard.set(language.rawValue,
                                              forKey: "poth0le.language")
                } label: {
                    HStack(spacing: 12) {
                        Text(language.label).foregroundStyle(.primary)
                        Spacer()
                        if selectedRaw == language.rawValue {
                            Image(systemName: "checkmark")
                                .fontWeight(.semibold)
                                .foregroundStyle(Color.accentColor)
                                .accessibilityHidden(true)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .accessibilityAddTraits(
                    selectedRaw == language.rawValue ? .isSelected : [])
            }
        } header: {
            Text(L("言語"))
        } footer: {
            Text(L("アプリ内の表示言語です。システムを選ぶと端末の言語に合わせます。"))
        }
    }
}

// String-based conveniences: localized strings are plain String values,
// while several SwiftUI initializers only take LocalizedStringKey.
extension Button where Label == Text {
    init(_ title: String, role: ButtonRole? = nil, action: @escaping () -> Void) {
        self.init(role: role, action: action) { Text(title) }
    }
}
extension Toggle where Label == Text {
    init(_ title: String, isOn: Binding<Bool>) {
        self.init(isOn: isOn) { Text(title) }
    }
}
extension Picker where Label == Text {
    init(_ title: String, selection: Binding<SelectionValue>,
         @ViewBuilder content: () -> Content) {
        self.init(selection: selection, content: content) { Text(title) }
    }
}
extension Section where Parent == Text, Footer == EmptyView, Content: View {
    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.init(content: content) { Text(title) }
    }
}
extension TextField where Label == Text {
    init(_ title: String, text: Binding<String>) {
        self.init(text: text) { Text(title) }
    }
}
extension LabeledContent where Label == Text, Content == Text {
    init(_ title: String, value: String) {
        self.init { Text(value) } label: { Text(title) }
    }
}
extension LabeledContent where Label == Text, Content: View {
    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.init(content: content) { Text(title) }
    }
}
extension Label where Title == Text, Icon == Image {
    init(_ title: String, systemImage: String) {
        self.init { Text(title) } icon: {
            Image(systemName: systemImage).liquidGlassSymbolStyle()
        }
    }
}
extension ContentUnavailableView where Label == SwiftUI.Label<Text, Image>,
    Description == Text, Actions == EmptyView {
    init(_ title: String, systemImage: String, description: Text) {
        self.init(label: {
            SwiftUI.Label { Text(title) } icon: {
                Image(systemName: systemImage)
                    .liquidGlassSymbolStyle()
            }
        }, description: { description })
    }
}
extension Link where Label == Text {
    init(_ title: String, destination: URL) {
        self.init(destination: destination) { Text(title) }
    }
}
extension View {
    func alert<A: View, M: View>(_ title: String, isPresented: Binding<Bool>,
                                 @ViewBuilder actions: () -> A,
                                 @ViewBuilder message: () -> M) -> some View {
        alert(Text(title), isPresented: isPresented, actions: actions, message: message)
    }
    func searchable(text: Binding<String>, prompt: String) -> some View {
        searchable(text: text, prompt: Text(prompt))
    }
    func accessibilityLabel(_ label: String) -> some View {
        accessibilityLabel(Text(label))
    }
}
