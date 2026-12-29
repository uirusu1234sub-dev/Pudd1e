// SPDX-License-Identifier: GPL-3.0-only
// poth0le — localization. Japanese is the source language; English,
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
    static var resolved: String {
        switch mode {
        case .ja: return "ja"
        case .en: return "en"
        case .zh: return "zh"
        case .es: return "es"
        case .system:
            let preferred = Locale.preferredLanguages.first ?? "en"
            if preferred.hasPrefix("ja") { return "ja" }
            if preferred.hasPrefix("zh") { return "zh" }
            if preferred.hasPrefix("es") { return "es" }
            return "en"
        }
    }

    private static var cachedLanguage = ""
    private static var cachedPairs: [(String, String)] = []

    static func translate(_ text: String) -> String {
        let language = resolved
        if language == "ja" { return text }
        if cachedLanguage != language {
            let table: [String: String]
            switch language {
            case "zh": table = L10nTables.zh
            case "es": table = L10nTables.es
            default: table = L10nTables.en
            }
            cachedPairs = table.sorted { $0.key.count > $1.key.count }
            cachedLanguage = language
        }
        var result = text
        for (source, translated) in cachedPairs where result.contains(source) {
            result = result.replacingOccurrences(of: source, with: translated)
        }
        return result
    }
}

/// Localizes a Japanese UI string to the selected language.
func L(_ text: String) -> String { L10n.translate(text) }

struct LanguagePickerSection: View {
    @AppStorage("poth0le.language") private var languageRaw = AppLanguage.system.rawValue
    var body: some View {
        Section {
            ForEach(AppLanguage.allCases, id: \.rawValue) { language in
                Button { languageRaw = language.rawValue } label: {
                    HStack(spacing: 12) {
                        Text(language.label).foregroundStyle(.primary)
                        Spacer()
                        if languageRaw == language.rawValue {
                            Image(systemName: "checkmark")
                                .fontWeight(.semibold)
                                .foregroundStyle(Color.accentColor)
                        }
                    }
                }
            }
        } header: {
            Text(L("言語"))
        } footer: {
            Text(L("アプリ内の表示言語です。システムを選ぶと端末の言語に合わせます。"))
        }
    }
}
