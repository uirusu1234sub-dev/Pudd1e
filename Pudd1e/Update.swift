// SPDX-License-Identifier: GPL-3.0-only
// Software update, modeled on Settings > General > Software Update.
//
// Builds are published to a public release place (no auth, no
// embedded credentials). The app checks a small JSON manifest on
// launch (throttled) and on demand:
//
//   { "version": "27", "build": 16, "notes": "…",
//     "ipaURL": "https://…/Pudd1e-27.ipa",
//     "releasedAt": "2027-01-01",
//     "prerelease": { "version": "27.1 Beta 1", … } }
//
// The optional prerelease entry points at the newest GitHub
// pre-release. Beta builds consider it as an update candidate;
// release builds never offer a beta as an update.
//
// One IPA is published per version, for iOS 26 and later.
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
    /// True when this candidate is a beta / pre-release.
    /// Optional so caches written by older builds still decode.
    var prerelease: Bool?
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
    /// "27 Beta 3" is older than the "27" release, and
    /// "27.2.3 Beta 4" is older than "27.2.3". Compare the
    /// numeric part first, then release-beats-beta, then the
    /// beta number, so beta installs can see the release.
    /// "27 Release Beta 1" is a beta of the release, newer
    /// than the plain betas before it and older than "27".
    static func isNewer(_ candidate: String, than current: String) -> Bool {
        func numbers(_ v: String) -> [Int] {
            let head = v.split(separator: " ").first.map(String.init) ?? v
            return head.split(separator: ".").map { Int($0) ?? 0 }
        }
        func beta(_ v: String) -> Int? {
            let parts = v.split(separator: " ").map(String.init)
            guard let index = parts.firstIndex(where: {
                      $0.lowercased() == "beta"
                  }),
                  index + 1 < parts.count,
                  let number = Int(parts[index + 1]) else { return nil }
            // A release beta follows the plain betas of the
            // same version, so it ranks above them while
            // staying below the release itself.
            let isReleaseBeta = parts[..<index].contains {
                $0.lowercased() == "release"
            }
            return isReleaseBeta ? number + 1000 : number
        }
        let a = numbers(candidate)
        let b = numbers(current)
        for i in 0..<max(a.count, b.count) {
            let x = i < a.count ? a[i] : 0
            let y = i < b.count ? b[i] : 0
            if x != y { return x > y }
        }
        switch (beta(candidate), beta(current)) {
        case (nil, .some): return true
        case let (.some(x), .some(y)): return x > y
        default: return false
        }
    }

    /// Is `info` newer than the installed build? A same-version
    /// re-release counts when its build number is higher.
    func isNewerThanInstalled(_ info: UpdateInfo) -> Bool {
        // A release build is never offered a beta as an
        // update. Beta builds may move to a newer beta or
        // to the release.
        if !BetaBuild.isBeta(version: currentVersion),
           info.prerelease == true
            || BetaBuild.isBeta(version: info.version) {
            return false
        }
        return Self.isNewer(info.version, than: currentVersion)
            || (info.version == currentVersion && (info.build ?? 0) > currentBuild)
    }

    /// The best update candidate for the installed build:
    /// the newest entry that is actually newer, honouring
    /// the release/beta rule above.
    func bestCandidate(from candidates: [UpdateInfo]) -> UpdateInfo? {
        candidates
            .filter { isNewerThanInstalled($0) }
            .max { a, b in
                if a.version != b.version {
                    return Self.isNewer(b.version, than: a.version)
                }
                return (a.build ?? 0) < (b.build ?? 0)
            }
    }

    func checkOnLaunch() async {
        if available != nil { return }
        // A previously found update is surfaced from the
        // cache without any network access, so it is still
        // shown offline. Downloading it needs the internet.
        if let data = UserDefaults.standard.data(forKey: "poth0le.updateCached"),
           let cached = try? JSONDecoder().decode(UpdateInfo.self, from: data) {
            if isNewerThanInstalled(cached) {
                available = cached
                notifyIfNeeded(cached)
            } else {
                UserDefaults.standard.removeObject(forKey: "poth0le.updateCached")
            }
        }
        // Offline launch is silent: no request, no error, and
        // the throttle timestamp is left alone so the check
        // runs as soon as the device is back online.
        if NetworkStatus.shared.isOfflineNow { return }
        let last = UserDefaults.standard.double(forKey: "poth0le.updateLastCheck")
        if Date().timeIntervalSince1970 - last < 6 * 3600 {
            return
        }
        await check()
    }

    func check() async {
        guard !checking, let url = URL(string: source) else { return }
        if NetworkStatus.shared.isOfflineNow {
            checkError = NetworkStatus.offlineMessage
            return
        }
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
            let candidates = try Self.parseAll(data)
            lastChecked = Date()
            UserDefaults.standard.set(Date().timeIntervalSince1970,
                                      forKey: "poth0le.updateLastCheck")
            // No candidate means the manifest carries no IPA
            // yet: that is "no update here", not an error.
            if let info = bestCandidate(from: candidates) {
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

    /// Is this an IPA URL we can download?
    nonisolated static func isIPAURL(_ urlString: String) -> Bool {
        guard let url = URL(string: urlString),
              url.scheme == "https" || url.scheme == "http" else { return false }
        return url.lastPathComponent.hasSuffix(".ipa")
    }

    /// Accepts our manifest, or a GitHub Releases latest-API payload.
    /// Returns nil when the manifest carries no usable IPA yet:
    /// that is "no update here", not an error.
    static func parse(_ data: Data) throws -> UpdateInfo? {
        try parseAll(data).first { $0.prerelease != true }
    }

    /// Every update candidate in the payload: the release
    /// entry plus the optional pre-release entry, or a
    /// GitHub Releases list (newest first, pre-releases
    /// included) / latest payload.
    static func parseAll(_ data: Data) throws -> [UpdateInfo] {
        struct Entry: Decodable {
            var version: String
            var build: Int?
            var notes: String?
            var ipaURL: String?
            var releasedAt: String?
            func info(prerelease: Bool) -> UpdateInfo? {
                guard let ipaURL, UpdateChecker.isIPAURL(ipaURL) else {
                    return nil
                }
                return UpdateInfo(version: version,
                                  build: build,
                                  notes: notes ?? "",
                                  ipaURL: ipaURL,
                                  releasedAt: releasedAt,
                                  prerelease: prerelease)
            }
        }
        struct Manifest: Decodable {
            var version: String
            var build: Int?
            var notes: String?
            var ipaURL: String?
            var releasedAt: String?
            var prerelease: Entry?
        }
        if let manifest = try? JSONDecoder().decode(Manifest.self, from: data) {
            let stable = Entry(version: manifest.version,
                               build: manifest.build,
                               notes: manifest.notes,
                               ipaURL: manifest.ipaURL,
                               releasedAt: manifest.releasedAt)
                .info(prerelease: false)
            let beta = manifest.prerelease?.info(prerelease: true)
            return [stable, beta].compactMap { $0 }
        }
        struct Release: Decodable {
            struct Asset: Decodable { let name: String; let browser_download_url: String }
            let tag_name: String
            let body: String?
            let published_at: String?
            let prerelease: Bool?
            let assets: [Asset]
            var info: UpdateInfo? {
                // Tags look like v27 or v27.1-beta1; the
                // version shown is derived from the IPA
                // asset name when it carries one.
                let tag = tag_name.trimmingCharacters(
                    in: CharacterSet(charactersIn: "vV"))
                let asset = assets.first {
                    $0.name.hasSuffix(".ipa")
                }
                guard let ipa = asset,
                      UpdateChecker.isIPAURL(ipa.browser_download_url)
                else { return nil }
                var version = tag
                if let range = ipa.name.range(of: "Pudd1e-"),
                   ipa.name.hasSuffix(".ipa") {
                    version = String(ipa.name[range.upperBound...]
                        .dropLast(4))
                        .replacingOccurrences(of: "-Beta",
                                              with: " Beta ")
                        .replacingOccurrences(of: "-beta",
                                              with: " Beta ")
                        .replacingOccurrences(of: "  ",
                                              with: " ")
                }
                return UpdateInfo(
                    version: version, build: nil,
                    notes: body ?? "",
                    ipaURL: ipa.browser_download_url,
                    releasedAt: published_at,
                    prerelease: prerelease ?? false)
            }
        }
        if let list = try? JSONDecoder().decode([Release].self, from: data) {
            return list.compactMap(\.info)
        }
        let release = try JSONDecoder().decode(Release.self, from: data)
        return [release.info].compactMap { $0 }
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
        // Once per version and build, so a same-version
        // re-release with a higher build still notifies.
        let notifiedID = info.build.map { "\(info.version) (\($0))" } ?? info.version
        guard UserDefaults.standard.string(forKey: key) != notifiedID else { return }
        UserDefaults.standard.set(notifiedID, forKey: key)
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
              Self.isIPAURL(info.ipaURL),
              downloadProgress == nil else { return }
        if NetworkStatus.shared.isOfflineNow {
            checkError = NetworkStatus.offlineMessage
            return
        }
        downloadProgress = 0
        downloadedFile = nil
        do {
            // Download straight to a file: collecting the
            // IPA byte by byte in memory was slow and held
            // the whole file in RAM.
            let (tempURL, response) = try await URLSession.shared
                .download(from: url)
            // Never save an error page as an IPA: if the file
            // is not published yet, say so instead.
            guard let http = response as? HTTPURLResponse,
                  http.statusCode == 200 else {
                try? FileManager.default.removeItem(at: tempURL)
                throw URLError(.badServerResponse)
            }
            // A bounded size, checked both from the header
            // and from the downloaded file itself.
            let maxBytes: Int64 = 500_000_000
            let size = Int64((try? tempURL.resourceValues(
                forKeys: [.fileSizeKey]))?.fileSize ?? 0)
            guard size > 0, size <= maxBytes,
                  response.expectedContentLength <= maxBytes else {
                try? FileManager.default.removeItem(at: tempURL)
                throw URLError(.dataLengthExceedsMaximum)
            }
            // An IPA is a ZIP archive: check the "PK" head
            // so an HTML error page is never handed on as
            // an IPA.
            let handle = try FileHandle(forReadingFrom: tempURL)
            let head = try handle.read(upToCount: 2) ?? Data()
            try? handle.close()
            guard head == Data([0x50, 0x4B]) else {
                try? FileManager.default.removeItem(at: tempURL)
                throw URLError(.cannotDecodeContentData)
            }
            // A fixed file name built from the version, not
            // whatever name the server URL carries.
            let safeVersion = info.version.filter {
                $0.isASCII && ($0.isLetter || $0.isNumber
                               || $0 == "." || $0 == "-")
            }
            let name = "Pudd1e-\(safeVersion.isEmpty ? "update" : safeVersion).ipa"
            let dest = FileManager.default.urls(for: .documentDirectory,
                                                in: .userDomainMask)[0]
                .appendingPathComponent(name)
            try? FileManager.default.removeItem(at: dest)
            try FileManager.default.moveItem(at: tempURL, to: dest)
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
    @ObservedObject private var network = NetworkStatus.shared
    @State private var sourceText = ""
    @State private var editingSource = false

    var body: some View {
        List {
            if network.isOffline {
                Section { OfflineNotice() }
            }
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
                            if progress > 0 {
                                ProgressView(value: progress)
                                Text("\(Int(progress * 100))%")
                                    .font(.footnote).foregroundStyle(.secondary)
                            } else {
                                // The file downloads directly,
                                // without a byte count to show.
                                ProgressView()
                            }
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
                        .disabled(network.isOffline)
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
                .disabled(checker.checking || network.isOffline)
                Toggle(L("新バージョンを通知"), isOn: Binding(
                    get: { checker.notificationsEnabled },
                    set: { checker.notificationsEnabled = $0 }))
                LabeledContent(L("現在のバージョン"),
                               value: checker.currentVersion)
                LabeledContent(L("対応"), value: L("iOS 26以降"))
                if let last = checker.lastChecked {
                    LabeledContent(L("最後の確認"),
                                   value: last.localizedFormatted(date: .abbreviated, time: .shortened))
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
        // Opening this screen always checks, like Settings:
        // the six-hour throttle only applies to launch checks,
        // so a version published minutes ago is found here.
        .task { await checker.check() }
        .refreshable { await checker.check() }
    }
}
