// SPDX-License-Identifier: GPL-3.0-only
// Software update, modeled on Settings > General > Software Update.
//
// Weekly builds are published to a public release place (no auth, no
// embedded credentials). The app checks a small JSON manifest on
// launch (throttled) and on demand:
//
//   { "version": "2.13.0", "build": 15, "notes": "…",
//     "ipaURL": "https://…/Pudd1e-2.13.0.ipa",
//     "variants": {
//       "current": { "ipaURL": "https://…/Pudd1e-2.13.0.ipa",
//                    "minimumOS": "26.0" },
//       "legacy":  { "ipaURL": "https://…/Pudd1e-2.13.0-legacy.ipa",
//                    "minimumOS": "16.0" } },
//     "releasedAt": "2026-12-30" }
//
// Two IPAs are published per version. Each build only ever
// downloads its own variant: the legacy build never takes the
// top-level (current) ipaURL, and the current build never
// takes the legacy one. Manifests without "variants" predate
// the legacy build, so only the current build accepts them.
//
// A GitHub Releases "latest" API URL also works: tag_name / body /
// the .ipa asset's browser_download_url are read from it.
// The source URL is user-configurable in the update screen.
import SwiftUI
import UserNotifications

struct UpdateInfo: Codable, Equatable {
    var version: String
    var build: Int?
    var notes: String
    var ipaURL: String
    var releasedAt: String?
    /// Which IPA this is ("current" / "legacy"). Recorded when
    /// the manifest is parsed so a cached update from the other
    /// variant is never offered after an OS upgrade.
    var variant: String?
}

@MainActor
final class UpdateChecker: ObservableObject {
    static let shared = UpdateChecker()

    /// Public release manifest. No token needed; update.json and
    /// the IPA are published in this public repository.
    static let defaultSource =
        "https://raw.githubusercontent.com/uirusu1234sub-dev/Pudd1e-releases/main/update.json"

    @Published var available: UpdateInfo?
    @Published var checking = false
    @Published var lastChecked: Date?
    @Published var checkError: String?
    @Published var downloadProgress: Double?
    @Published var downloadedFile: URL?

    var source: String {
        get {
            let saved = UserDefaults.standard.string(forKey: "poth0le.updateSource") ?? ""
            return saved.isEmpty ? Self.defaultSource : saved
        }
        set { UserDefaults.standard.set(newValue, forKey: "poth0le.updateSource") }
    }

    var currentVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
    }
    var currentBuild: Int {
        Int(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "0") ?? 0
    }

    /// Numeric dotted-version compare: is `candidate` newer?
    static func isNewer(_ candidate: String, than current: String) -> Bool {
        let a = candidate.split(separator: ".").map { Int($0) ?? 0 }
        let b = current.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(a.count, b.count) {
            let x = i < a.count ? a[i] : 0
            let y = i < b.count ? b[i] : 0
            if x != y { return x > y }
        }
        return false
    }

    func checkOnLaunch() async {
        let last = UserDefaults.standard.double(forKey: "poth0le.updateLastCheck")
        if Date().timeIntervalSince1970 - last < 6 * 3600, available == nil {
            // Still surface a previously found update.
            if let data = UserDefaults.standard.data(forKey: "poth0le.updateCached"),
               let cached = try? JSONDecoder().decode(UpdateInfo.self, from: data),
               cached.variant == AppVariant.thisBuild.rawValue,
               Self.isNewer(cached.version, than: currentVersion) {
                available = cached
                notifyIfNeeded(cached)
            }
            return
        }
        await check()
    }

    func check() async {
        guard !checking, let url = URL(string: source) else { return }
        checking = true
        checkError = nil
        defer { checking = false }
        do {
            var request = URLRequest(url: url)
            request.cachePolicy = .reloadIgnoringLocalCacheData
            request.timeoutInterval = 20
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                throw URLError(.badServerResponse)
            }
            let info = try Self.parse(data)
            lastChecked = Date()
            UserDefaults.standard.set(Date().timeIntervalSince1970,
                                      forKey: "poth0le.updateLastCheck")
            if Self.isNewer(info.version, than: currentVersion)
                || (info.version == currentVersion && (info.build ?? 0) > currentBuild) {
                available = info
                notifyIfNeeded(info)
                if let encoded = try? JSONEncoder().encode(info) {
                    UserDefaults.standard.set(encoded, forKey: "poth0le.updateCached")
                }
            } else {
                available = nil
                UserDefaults.standard.removeObject(forKey: "poth0le.updateCached")
            }
        } catch {
            checkError = L("アップデートを確認できませんでした。公開先がまだ用意されていないか、通信できません。")
        }
    }

    /// Accepts our manifest, or a GitHub Releases latest-API payload.
    /// Only this build's variant is accepted; a manifest that
    /// only carries the other variant is treated as no update
    /// for this build rather than downloading the wrong IPA.
    static func parse(_ data: Data) throws -> UpdateInfo {
        struct VariantEntry: Decodable {
            var ipaURL: String
            var minimumOS: String?
        }
        struct Manifest: Decodable {
            var version: String
            var build: Int?
            var notes: String
            var ipaURL: String?
            var variants: [String: VariantEntry]?
            var releasedAt: String?
        }
        if let manifest = try? JSONDecoder().decode(Manifest.self, from: data) {
            let variant = AppVariant.thisBuild
            if let entry = manifest.variants?[variant.rawValue] {
                return UpdateInfo(version: manifest.version,
                                  build: manifest.build,
                                  notes: manifest.notes,
                                  ipaURL: entry.ipaURL,
                                  releasedAt: manifest.releasedAt,
                                  variant: variant.rawValue)
            }
            // Pre-legacy manifests only carry the current IPA.
            guard variant == .current, let ipaURL = manifest.ipaURL else {
                throw URLError(.cannotParseResponse)
            }
            return UpdateInfo(version: manifest.version,
                              build: manifest.build,
                              notes: manifest.notes,
                              ipaURL: ipaURL,
                              releasedAt: manifest.releasedAt,
                              variant: variant.rawValue)
        }
        struct Release: Decodable {
            struct Asset: Decodable { let name: String; let browser_download_url: String }
            let tag_name: String
            let body: String?
            let published_at: String?
            let assets: [Asset]
        }
        let release = try JSONDecoder().decode(Release.self, from: data)
        let version = release.tag_name.trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
        let variant = AppVariant.thisBuild
        let wanted = variant.ipaFileName(version: version)
        let asset = release.assets.first { $0.name == wanted }
            ?? release.assets.first {
                $0.name.hasSuffix(".ipa")
                    && ($0.name.contains("-legacy") == (variant == .legacy))
            }
        guard let ipa = asset else {
            throw URLError(.cannotParseResponse)
        }
        return UpdateInfo(version: version, build: nil,
                          notes: release.body ?? "",
                          ipaURL: ipa.browser_download_url,
                          releasedAt: release.published_at,
                          variant: variant.rawValue)
    }

    /// Detection-based reminder: the moment a newly published
    /// version is found (not on any fixed weekday), post a local
    /// notification once per version, if the user allows it.
    var notificationsEnabled: Bool {
        get { UserDefaults.standard.object(forKey: "poth0le.updateNotify") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "poth0le.updateNotify") }
    }

    private func notifyIfNeeded(_ info: UpdateInfo) {
        guard notificationsEnabled else { return }
        let key = "poth0le.updateNotifiedVersion"
        guard UserDefaults.standard.string(forKey: key) != info.version else { return }
        UserDefaults.standard.set(info.version, forKey: key)
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = L("Pudd1e \(info.version) が利用可能です")
            content.body = L("ソフトウェアアップデートからダウンロードできます。")
            content.sound = .default
            let request = UNNotificationRequest(
                identifier: "poth0le.update.\(info.version)",
                content: content, trigger: nil)
            center.add(request)
        }
    }

    /// Downloads the IPA into Documents so it can be handed to
    /// SideStore / LiveContainer through the share sheet. iOS does
    /// not let an app install an IPA by itself.
    func download() async {
        guard let info = available, let url = URL(string: info.ipaURL),
              downloadProgress == nil else { return }
        downloadProgress = 0
        downloadedFile = nil
        do {
            let (bytes, response) = try await URLSession.shared.bytes(from: url)
            let total = Double(response.expectedContentLength)
            var data = Data()
            data.reserveCapacity(total > 0 ? Int(total) : 8_000_000)
            var received = 0
            for try await byte in bytes {
                data.append(byte)
                received += 1
                if received % 262_144 == 0, total > 0 {
                    downloadProgress = min(1, Double(received) / total)
                }
            }
            let name = url.lastPathComponent.isEmpty
                ? AppVariant.thisBuild.ipaFileName(version: info.version)
                : url.lastPathComponent
            let dest = FileManager.default.urls(for: .documentDirectory,
                                                in: .userDomainMask)[0]
                .appendingPathComponent(name)
            try data.write(to: dest, options: .atomic)
            downloadedFile = dest
            downloadProgress = nil
        } catch {
            downloadProgress = nil
            checkError = L("ダウンロードできませんでした。通信を確認してください。")
        }
    }
}


/// Settings > General > Software Update, faithfully: gear emblem,
/// "Pudd1e X.Y.Z" headline, notes, one prominent download button,
/// and the up-to-date state when there is nothing new.
struct SoftwareUpdateView: View {
    @ObservedObject private var checker = UpdateChecker.shared
    @State private var sourceText = ""
    @State private var editingSource = false

    var body: some View {
        List {
            if let info = checker.available {
                Section {
                    VStack(spacing: 8) {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(Color.accentColor)
                            .frame(width: DS.emblem, height: DS.emblem)
                            .background(Color.accentColor.opacity(0.12), in: .circle)
                            .accessibilityHidden(true)
                        Text("Pudd1e \(info.version)")
                            .font(.title2.bold())
                        if let released = info.releasedAt, !released.isEmpty {
                            Text(released)
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                        Text(L("新しいバージョンが利用可能です。"))
                            .font(.subheadline).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 12, leading: 0, bottom: 4, trailing: 0))
                }

                if !info.notes.isEmpty {
                    Section(L("変更点")) {
                        Text(info.notes)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Section {
                    if let progress = checker.downloadProgress {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(L("ダウンロード中…"))
                            ProgressView(value: progress)
                            Text("\(Int(progress * 100))%")
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                    } else if let file = checker.downloadedFile {
                        ShareLink(item: file) {
                            Label(L("IPAを共有してインストール"), systemImage: "square.and.arrow.up")
                        }
                        Text(L("SideStore / LiveContainer などに渡して入れてください。"))
                            .font(.footnote).foregroundStyle(.secondary)
                    } else {
                        Button {
                            Task { await checker.download() }
                        } label: {
                            Text(L("ダウンロード")).bold()
                                .frame(maxWidth: .infinity)
                        }
                        .primaryAction()
                        .controlSize(.large)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                    }
                } footer: {
                    Text(L("新しいバージョンが公開されたらお知らせします。"))
                }
            } else {
                Section {
                    VStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(.green)
                            .accessibilityHidden(true)
                        Text("Pudd1e \(checker.currentVersion)")
                            .font(.title3.bold())
                        Text(checker.checking
                             ? L("アップデートを確認しています…")
                             : L("お使いのバージョンは最新です。"))
                            .font(.subheadline).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        if checker.checking { ProgressView() }
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 16, leading: 0, bottom: 8, trailing: 0))
                }
            }

            if let error = checker.checkError {
                Section {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Section {
                Button {
                    Task { await checker.check() }
                } label: {
                    if checker.checking {
                        HStack { ProgressView(); Text(L("確認中…")) }
                    } else {
                        Text(L("アップデートを確認"))
                    }
                }
                .disabled(checker.checking)
                Toggle(L("新バージョンを通知"), isOn: Binding(
                    get: { checker.notificationsEnabled },
                    set: { checker.notificationsEnabled = $0 }))
                LabeledContent(L("現在のバージョン"),
                               value: "\(checker.currentVersion) (\(checker.currentBuild))")
                LabeledContent(L("このIPA"), value: AppVariant.thisBuild.label)
                if let last = checker.lastChecked {
                    LabeledContent(L("最後の確認"),
                                   value: last.formatted(date: .abbreviated, time: .shortened))
                }
            }

            Section {
                if editingSource {
                    TextField(L("アップデート公開先URL"), text: $sourceText, axis: .vertical)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .font(.system(.footnote, design: .monospaced))
                    Button(L("保存して確認")) {
                        checker.source = sourceText.trimmingCharacters(in: .whitespacesAndNewlines)
                        editingSource = false
                        Task { await checker.check() }
                    }
                    Button(L("既定に戻す")) {
                        checker.source = ""
                        sourceText = UpdateChecker.defaultSource
                        editingSource = false
                        Task { await checker.check() }
                    }
                } else {
                    Button(L("公開先を変更")) {
                        sourceText = checker.source
                        editingSource = true
                    }
                }
            } header: {
                Text(L("アップデート公開先"))
            } footer: {
                Text(L("認証なしで読める公開URLです。update.json か GitHub Releases の latest API が使えます。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("ソフトウェアアップデート"))
        .navigationBarTitleDisplayMode(.inline)
        .task { await checker.checkOnLaunch() }
        .refreshable { await checker.check() }
    }
}
