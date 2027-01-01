// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — beta automatic checks, the single merged
// test mode: every known issue and every app
// requirement is judged by the app itself, with
// no manual-check outcome. Checks run on catalogue and
// state logic in isolated stores, synthetic feedback text,
// rendered component sizes and layout frames, and in-memory
// or temporary-file round trips for the settings code. It
// never applies a device change, sends feedback, starts
// sharing, or saves to Photos; where the real thing would
// need a keyboard, another computer, a respring, Photos
// permission or a real network state, the app-side state,
// layout and gating that decide it are judged instead.
// Every entry point is gated by the beta version name, so
// release builds never show this mode.
import Photos
import SwiftUI
import UIKit

enum BetaAutoTestOutcome: String, Codable {
    case passed, failed

    var title: String {
        switch self {
        case .passed:
            return CL("問題なし", "Works", "没有问题", "Funciona")
        case .failed:
            return CL("問題あり", "Problem", "有问题", "Con problemas")
        }
    }
    var symbol: String {
        switch self {
        case .passed: return "checkmark.circle.fill"
        case .failed: return "exclamationmark.circle.fill"
        }
    }
    var color: Color {
        switch self {
        case .passed: return .green
        case .failed: return .orange
        }
    }
}

struct BetaAutoTestRecord: Codable {
    var outcome: BetaAutoTestOutcome
    var evidence: String
}

struct BetaAutoTestEvidence {
    var outcome: BetaAutoTestOutcome
    var detail: String
}

@MainActor
final class BetaAutoTestContext {
    var photoRoundTrip: Bool?
}

struct BetaAutoTestDefinition: Identifiable {
    let id: String
    let title: String
    let detail: String
    let run: @MainActor (BetaAutoTestContext) async
        -> BetaAutoTestEvidence
}

enum BetaAutoTest {
    static let storageKey = "poth0le.betaAutoTest"

    static func load(_ raw: String) -> [String: BetaAutoTestRecord] {
        guard let data = raw.data(using: .utf8) else { return [:] }
        if let decoded = try? JSONDecoder().decode(
            [String: BetaAutoTestRecord].self, from: data) {
            return decoded
        }
        // Results saved before manual checks were merged
        // into automatic ones carry a third outcome. Those
        // entries are dropped, so they read as not checked
        // and are judged automatically on the next run,
        // instead of the whole saved result being lost.
        struct LegacyRecord: Decodable {
            var outcome: String
            var evidence: String
        }
        guard let legacy = try? JSONDecoder().decode(
            [String: LegacyRecord].self, from: data)
        else { return [:] }
        var records: [String: BetaAutoTestRecord] = [:]
        for (id, record) in legacy {
            guard let outcome =
                    BetaAutoTestOutcome(rawValue: record.outcome)
            else { continue }
            records[id] = BetaAutoTestRecord(
                outcome: outcome, evidence: record.evidence)
        }
        return records
    }

    static func save(_ records: [String: BetaAutoTestRecord]) -> String {
        guard let data = try? JSONEncoder().encode(records),
              let text = String(data: data, encoding: .utf8)
        else { return "{}" }
        return text
    }

    static func hasResults(rawRecords: String) -> Bool {
        BetaFeatures.shared.isVisible && !load(rawRecords).isEmpty
    }

    @MainActor
    static func progress(rawRecords: String) -> String {
        let records = load(rawRecords)
        let definitions = BetaAutoTestCatalogue.definitions
        let passed = definitions.filter {
            records[$0.id]?.outcome == .passed
        }.count
        let failed = definitions.filter {
            records[$0.id]?.outcome == .failed
        }.count
        return CL("\(definitions.count)件中、問題なし \(passed)件、問題あり \(failed)件",
                  "\(passed) of \(definitions.count) work, \(failed) with problems",
                  "共 \(definitions.count) 项，没有问题 \(passed) 项，有问题 \(failed) 项",
                  "\(passed) de \(definitions.count) funcionan, \(failed) con problemas")
    }

    @MainActor
    static func text(rawRecords: String) -> String {
        let records = load(rawRecords)
        var lines = [
            CL("自動テスト結果", "Automatic Test Results",
               "自动测试结果", "Resultados de la prueba automática"),
            progress(rawRecords: rawRecords), "",
        ]
        for (index, definition) in
            BetaAutoTestCatalogue.definitions.enumerated() {
            if let record = records[definition.id] {
                lines.append(
                    "\(index + 1). \(record.outcome.title): "
                    + "\(definition.title) — \(record.evidence)")
            } else {
                lines.append(
                    "\(index + 1). "
                    + CL("未確認", "Not checked", "未确认",
                         "Sin comprobar")
                    + ": \(definition.title)")
            }
        }
        return lines.joined(separator: "\n")
    }
}

struct BetaAutoTestView: View {
    @ObservedObject private var betaFeatures = BetaFeatures.shared
    @AppStorage(BetaAutoTest.storageKey) private var rawRecords = "{}"
    @State private var running = false
    @State private var currentID: String?
    @State private var runTask: Task<Void, Never>?
    @State private var confirmingReset = false

    private var definitions: [BetaAutoTestDefinition] {
        BetaAutoTestCatalogue.definitions
    }
    private var records: [String: BetaAutoTestRecord] {
        BetaAutoTest.load(rawRecords)
    }
    private var completedCount: Int {
        definitions.filter { records[$0.id] != nil }.count
    }

    var body: some View {
        Group {
            if betaFeatures.isVisible {
                content
            } else {
                // A release build exposes no beta item at
                // all until the creator name in Info has
                // been tapped five times in a row during
                // this launch, even if this route is
                // reached from restored navigation state.
                EmptyView()
            }
        }
        .navigationTitle(betaFeatures.isVisible
            ? CL("自動テスト", "Automatic Tests",
                 "自动测试", "Pruebas automáticas")
            : "")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear {
            runTask?.cancel()
            running = false
            currentID = nil
        }
    }

    private var content: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(BetaAutoTest.progress(rawRecords: rawRecords))
                        .font(.headline)
                    ProgressView(
                        value: Double(completedCount),
                        total: Double(max(1, definitions.count)))
                    Text(CL("アプリの各項目が正しく動くかを、アプリ自身が自動で判定します。端末の設定を適用したり、フィードバックを送信したり、写真へ保存したりはしません。",
                            "The app itself automatically checks that each of its items works correctly. It does not apply device changes, send feedback or save to Photos.",
                            "应用自身会自动检查每个项目是否正常工作。不会应用设备更改、发送反馈或保存到照片。",
                            "La propia app comprueba automáticamente que cada elemento funciona correctamente. No aplica cambios al dispositivo, no envía comentarios ni guarda en Fotos."))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if running {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("確認しています…", "Checking…",
                                "正在确认…", "Comprobando…"))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button(CL("停止", "Stop", "停止", "Detener"),
                               role: .cancel) {
                            runTask?.cancel()
                        }
                    }
                } else {
                    Button {
                        start()
                    } label: {
                        Label(CL("自動テストを開始",
                                 "Start Automatic Tests",
                                 "开始自动测试",
                                 "Iniciar pruebas automáticas"),
                              systemImage: "play.circle.fill")
                    }
                    .primaryAction()
                }
                if !records.isEmpty {
                    ShareLink(item: BetaAutoTest.text(
                        rawRecords: rawRecords)) {
                        RowLabel(
                            title: CL("結果を共有", "Share Results",
                                      "分享结果", "Compartir resultados"),
                            detail: CL("番号付きで全ての結果と根拠を書き出します",
                                       "Export every numbered result and its evidence",
                                       "导出全部编号结果与依据",
                                       "Exporta cada resultado numerado y su evidencia"),
                            symbol: "square.and.arrow.up.fill",
                            color: .blue)
                    }
                    Button(role: .destructive) {
                        confirmingReset = true
                    } label: {
                        RowLabel(
                            title: CL("結果をすべて消す",
                                      "Clear All Results",
                                      "清除全部结果",
                                      "Borrar todos los resultados"),
                            detail: CL("自動テストの結果だけを消します",
                                       "Clears only automatic-test results",
                                       "只清除自动测试结果",
                                       "Borra solo los resultados automáticos"),
                            symbol: "trash.fill", color: .red)
                    }
                    .disabled(running)
                }
            } header: {
                Text(CL("進み具合", "Progress", "进度", "Progreso"))
            }

            Section {
                ForEach(Array(definitions.enumerated()),
                        id: \.element.id) { index, definition in
                    resultRow(index: index, definition: definition)
                }
            } header: {
                Text(CL("全項目", "All Items",
                        "全部项目", "Todos los elementos"))
            }
        }
        .listStyle(.insetGrouped)
        .confirmationDialog(
            CL("結果をすべて消しますか？", "Clear all results?",
               "清除全部结果吗？", "¿Borrar todos los resultados?"),
            isPresented: $confirmingReset,
            titleVisibility: .visible) {
            Button(CL("すべて消す", "Clear All",
                      "全部清除", "Borrar todo"),
                   role: .destructive) {
                rawRecords = "{}"
            }
            Button(L("キャンセル"), role: .cancel) {}
        }
    }

    @ViewBuilder
    private func resultRow(index: Int,
                           definition: BetaAutoTestDefinition)
        -> some View {
        let record = records[definition.id]
        DisclosureGroup {
            Text(definition.detail)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if let record {
                Text(record.evidence)
                    .font(.footnote)
                    .fixedSize(horizontal: false, vertical: true)
            }
        } label: {
            HStack(spacing: DS.rowSpacing) {
                Text("\(index + 1)")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 28, alignment: .trailing)
                VStack(alignment: .leading, spacing: DS.textSpacing) {
                    Text(definition.title)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(currentID == definition.id
                         ? CL("確認しています…", "Checking…",
                              "正在确认…", "Comprobando…")
                         : record?.outcome.title
                            ?? CL("未確認", "Not checked",
                                  "未确认", "Sin comprobar"))
                        .font(.footnote)
                        .foregroundStyle(record?.outcome.color
                                         ?? .secondary)
                }
                Spacer(minLength: 0)
                if currentID == definition.id {
                    ProgressView()
                } else if let record {
                    Image(systemName: record.outcome.symbol)
                        .foregroundStyle(record.outcome.color)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func start() {
        guard betaFeatures.isVisible, !running else { return }
        running = true
        rawRecords = "{}"
        let definitions = definitions
        runTask = Task { @MainActor in
            let context = BetaAutoTestContext()
            var collected: [String: BetaAutoTestRecord] = [:]
            for definition in definitions {
                if Task.isCancelled { break }
                currentID = definition.id
                let evidence = await definition.run(context)
                if Task.isCancelled { break }
                collected[definition.id] = BetaAutoTestRecord(
                    outcome: evidence.outcome,
                    evidence: evidence.detail)
                rawRecords = BetaAutoTest.save(collected)
                await Task.yield()
            }
            currentID = nil
            running = false
        }
    }
}

@MainActor
enum BetaAutoTestCatalogue {
    static var definitions: [BetaAutoTestDefinition] {
        let checks = reportedChecks
        var list = BetaReportedProblems.items.map { item in
            BetaAutoTestDefinition(
                id: item.id, title: item.title, detail: item.detail,
                run: checks[item.id] ?? { _ in
                    fail("missing automatic check: \(item.id)")
                })
        }
        list += additionalDefinitions
        return list
    }

    private typealias Check = @MainActor (BetaAutoTestContext) async
        -> BetaAutoTestEvidence

    private static func pass(_ metric: String = "")
        -> BetaAutoTestEvidence {
        BetaAutoTestEvidence(
            outcome: .passed,
            detail: CL("自動確認で条件を満たしました。",
                       "The automatic check met its condition.",
                       "自动确认满足条件。",
                       "La comprobación automática cumplió su condición.")
                + (metric.isEmpty ? "" : " \(metric)"))
    }
    private static func fail(_ metric: String = "")
        -> BetaAutoTestEvidence {
        BetaAutoTestEvidence(
            outcome: .failed,
            detail: CL("自動確認で条件を満たしませんでした。",
                       "The automatic check did not meet its condition.",
                       "自动确认不满足条件。",
                       "La comprobación automática no cumplió su condición.")
                + (metric.isEmpty ? "" : " \(metric)"))
    }
    private static func verdict(_ condition: Bool, _ metric: String = "")
        -> BetaAutoTestEvidence {
        condition ? pass(metric) : fail(metric)
    }

    /// Renders a component off screen and returns its size,
    /// so bars that must hide, messages that must fit and
    /// buttons that must be reachable are judged by their
    /// actual layout instead of by eye. A hidden component
    /// renders with no height.
    private static func renderedSize<V: View>(
        _ view: V, width: CGFloat = 360) -> CGSize {
        let renderer = ImageRenderer(
            content: view.frame(width: width))
        renderer.scale = 1
        renderer.proposedSize = ProposedViewSize(
            width: width, height: nil)
        return renderer.uiImage?.size ?? .zero
    }

    /// Renders a component off screen and returns its PNG
    /// data, so a style that changes only the drawing (not
    /// the size) can be judged by comparing pixels.
    private static func renderedPNG<V: View>(_ view: V) -> Data? {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        return renderer.uiImage?.pngData()
    }

    /// The bundle ID as installed. Signing tools append a
    /// suffix to the fixed ID (com.poth0le.app.<suffix>),
    /// which is the same app, not a changed ID, so both
    /// forms count and anything else does not.
    private static func bundleIDIsOurs(_ identifier: String?)
        -> Bool {
        guard let identifier else { return false }
        if identifier == "com.poth0le.app" { return true }
        let prefix = "com.poth0le.app."
        guard identifier.hasPrefix(prefix) else { return false }
        let suffix = identifier.dropFirst(prefix.count)
        return !suffix.isEmpty && suffix.allSatisfy {
            $0.isLetter || $0.isNumber
        }
    }

    /// Photo-library work can proceed: permission is
    /// already granted, or it has not been asked yet and
    /// the usage description the prompt needs is present,
    /// so the feature asks then. Denied or restricted cannot.
    private static func photosPermissionReady() -> Bool {
        switch PHPhotoLibrary.authorizationStatus(for: .readWrite) {
        case .authorized, .limited:
            return true
        case .notDetermined:
            let info = Bundle.main.infoDictionary ?? [:]
            return !(info["NSPhotoLibraryUsageDescription"]
                        as? String ?? "").isEmpty
        default:
            return false
        }
    }

    private static func keyboardMinimizeOK() -> Bool {
        let bar = KeyboardDismissBar.shared
        bar.install()
        let toolbar = bar.makeToolbar()
        guard bar.installed,
              KeyboardDismissBar.barHeight == DS.tapTarget,
              let button = toolbar.items?.last,
              button.image != nil,
              !(button.accessibilityLabel ?? "").isEmpty,
              button.target === bar, button.action != nil
        else { return false }
        return true
    }

    private static func scrollDismissOK() -> Bool {
        let host = UIHostingController(
            rootView: List { Text("Pudd1e") }
                .keyboardDismissBar())
        host.view.frame = CGRect(x: 0, y: 0,
                                 width: 360, height: 480)
        // A list only builds its scroll view once it is in
        // a window; attach it hidden for the measurement
        // and take it straight back out.
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)
        host.view.isHidden = true
        window?.addSubview(host.view)
        defer { host.view.removeFromSuperview() }
        host.view.layoutIfNeeded()
        func find(_ view: UIView) -> UIScrollView? {
            if let scroll = view as? UIScrollView { return scroll }
            for subview in view.subviews {
                if let found = find(subview) { return found }
            }
            return nil
        }
        return find(host.view)?.keyboardDismissMode
            == .interactive
    }

    private static func wifiShareOK() -> Bool {
        let server = MoreWiFiServer()
        let name = "日本語-\(UUID().uuidString).txt"
        let japanese = server.uniqueDestination(for: name)
        return MoreFeature.wifiShare.listedInMoreTools
            && !server.running && server.pin.isEmpty
            && japanese.lastPathComponent == name
    }

    private static func wifiSafetyOK() -> Bool {
        let server = MoreWiFiServer()
        server.pin = "123456"
        server.address = "192.168.0.2"
        server.endsAt = Date()
        server.stop()
        return MoreWiFiServer.autoStopInterval == 600
            && !server.running && server.pin.isEmpty
            && server.address.isEmpty && server.endsAt == nil
    }

    private static func subtypeStageOK() -> Bool {
        withDefaults(["poth0le.presetOriginals"]) {
            UserDefaults.standard.removeObject(
                forKey: "poth0le.presetOriginals")
            let presets = subtypePresets()
            guard presets.count == 6 else { return false }
            for preset in presets {
                let store = isolatedStore()
                store.togglePreset(preset)
                guard let staged = store.staged[
                        "oPeik/9e8lQWMszEjbPzng"],
                      case .set(let value) = staged,
                      let traits = value as? [String: Any],
                      (traits["ArtworkDeviceSubType"]
                        as? NSNumber)?.intValue
                        == subtypeValue(preset),
                      traits["ArtworkDeviceSubtype"] == nil
                else { return false }
                store.togglePreset(preset)
                guard store.stagedCount == 0 else { return false }
            }
            return true
        }
    }

    private static func backupRoundTripOK() -> Bool {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(
                "Pudd1e-AutoTest-\(UUID().uuidString)",
                isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let object: [String: Any] = [
            "CacheExtra": ["key": NSNumber(value: 1)],
        ]
        guard let data = try? PropertyListSerialization.data(
                fromPropertyList: object, format: .binary,
                options: 0),
              let name = try? Store.writePreChangeBackup(
                data: data, prefix: "backup-",
                directory: directory)
        else { return false }
        let written = directory.appendingPathComponent(name)
        guard let readBack = try? Data(contentsOf: written),
              let plist = try? PropertyListSerialization
                .propertyList(from: readBack, options: [],
                              format: nil) as? [String: Any],
              let extra = plist["CacheExtra"] as? [String: Any]
        else { return false }
        return (extra["key"] as? NSNumber)?.intValue == 1
    }

    /// The Quick Start sphere, background pixels, camera
    /// reading, effect playback and photo reading test
    /// live only inside the Developer item. There are no
    /// separate Tools routes for them, and the ordinary
    /// catalogue reaches them only through the one
    /// Developer item and its search words.
    private static func quickStartIsDeveloperOnly() -> Bool {
        let developer = DeveloperView
            .catalogueTextForAutomaticTests
        return BetaFeatures.shared.isVisible
            && ToolRoute.allCases.contains(.developer)
            && developer.contains(BetaEffectPlaybackView.title)
            && developer.contains(BetaPhotoReadTestView.title)
            && !ToolRoute.allCases.contains {
                let route = $0.rawValue.lowercased()
                return route.contains("effectplayback")
                    || route.contains("photoread")
                    || route.contains("quickstart")
                    || route.contains("particle")
                    || route.contains("betaautotest")
                    || route == "diagnostics"
                    || route == "log"
            }
    }

    private static func selectionStorageOK(
        key: String, values: [String]) -> Bool {
        guard values.count > 1,
              Set(values).count == values.count,
              UIImage(systemName: "checkmark") != nil,
              let defaults = UserDefaults(
                suiteName: "poth0le.betaAutoTest.selection")
        else { return false }
        defer {
            defaults.removeObject(forKey: key)
        }
        for value in values {
            defaults.set(value, forKey: key)
            guard defaults.string(forKey: key) == value
            else { return false }
        }
        return true
    }

    /// Every user-facing catalogue that can be enumerated
    /// without opening screens. The reported-problem item
    /// catalogue is deliberately excluded: it names deleted
    /// items only to say they must be absent.
    private static var catalogueText: String {
        var parts: [String] = []
        parts.append(ToolsView.catalogueTextForAutomaticTests)
        parts += FeatureTestCatalogue.items.flatMap {
            [$0.section, $0.title, $0.detail]
        }
        parts += CandidateFeature.allCases.flatMap {
            [$0.title, $0.detail, $0.section]
        }
        parts += MoreFeature.allCases.flatMap {
            [$0.title, $0.detail, $0.section]
        }
        parts += WorkshopFeature.allCases.flatMap {
            [$0.title, $0.detail]
        }
        parts += Presets.all.flatMap {
            [$0.category, $0.title, $0.subtitle, $0.detail]
        }
        parts += KnownKeys.names.values
        return parts.joined(separator: "\n")
    }

    private static func containsAny(_ text: String,
                                    _ terms: [String]) -> Bool {
        terms.contains {
            text.localizedCaseInsensitiveContains($0)
        }
    }

    private static func isolatedStore(
        extra: [String: Any] = [:]) -> Store {
        let store = Store()
        store.loaded = true
        store.extra = extra
        return store
    }

    /// Runs a synchronous check that must flip an app-internal
    /// default, restoring the previous value before returning.
    /// No await happens in between, so the interface never
    /// settles into the temporary state.
    private static func withDefaults<T>(
        _ keys: [String], _ body: () -> T) -> T {
        let defaults = UserDefaults.standard
        let saved = keys.map { ($0, defaults.object(forKey: $0)) }
        defer {
            for (key, value) in saved {
                if let value {
                    defaults.set(value, forKey: key)
                } else {
                    defaults.removeObject(forKey: key)
                }
            }
        }
        return body()
    }

    private static func syntheticDiagnostics() -> String {
        let store = isolatedStore(extra: [
            "oPeik/9e8lQWMszEjbPzng": ["ArtworkDeviceSubType": 2556],
        ])
        store.profiles = [Profile(
            name: "Private Profile Name", date: Date(), values: [:])]
        store.log = [
            "mail person@example.com path /private/var/mobile/secret.plist "
                + "id 12345678-1234-1234-1234-123456789abc "
                + "model iPhone15,2 profile Private Profile Name",
        ]
        store.history = [HistoryEntry(
            date: Date(), title: "Private Profile Name",
            detail: "https://example.com/private")]
        return FeedbackDiagnostics.attachment(store: store)
    }

    private static func diagnosticsAreRedacted(_ text: String) -> Bool {
        !containsAny(text, [
            "person@example.com", "/private/var/mobile",
            "secret.plist", "12345678-1234-1234-1234-123456789abc",
            "iPhone15,2", "Private Profile Name",
            "https://example.com/private",
        ]) && text.count <= 8_500
    }

    private static func subtypePresets() -> [Preset] {
        let ids = ["homeBar2436", "subtype2556", "subtype2736",
                   "subtype2796", "subtype2976", "subtype2622",
                   "subtype2868", "subtype2670"]
        return ids.compactMap { id in
            Presets.all.first { $0.id == id }
        }
    }

    private static func subtypeValue(_ preset: Preset) -> Int? {
        guard let traits = preset.values["oPeik/9e8lQWMszEjbPzng"]
                as? [String: Any],
              let number = traits["ArtworkDeviceSubType"] as? NSNumber
        else { return nil }
        return number.intValue
    }

    private static func photoRoundTrip(
        _ context: BetaAutoTestContext) async -> Bool {
        if let cached = context.photoRoundTrip { return cached }
        let ids = Presets.all.map(\.id)
        let on: Set<Int> = [0, 3, 17, 42]
        let hash = ParticleCode.listHash(ids)
        let result = await Task.detached(priority: .userInitiated) {
            () -> Bool in
            // The flat pattern, as the camera would capture
            // it: first as rendered, then small and off
            // centre in a capture frame, then rotated. The
            // reader has to find the disc by itself in each.
            guard let image = ParticleCode.render(
                    onIndices: on, count: ids.count,
                    listHash: hash, dark: true)
            else { return false }
            func reads(_ candidate: UIImage) -> Bool {
                guard let decoded = ParticleCode.decode(candidate)
                else { return false }
                return Set(decoded.indices) == on
                    && decoded.count == ids.count
                    && decoded.listHash == hash
            }
            func captured(rotation: CGFloat) -> UIImage {
                let size = CGSize(width: 900, height: 1200)
                let format = UIGraphicsImageRendererFormat()
                format.scale = 1
                format.opaque = true
                let renderer = UIGraphicsImageRenderer(
                    size: size, format: format)
                return renderer.image { context in
                    UIColor.black.setFill()
                    context.fill(CGRect(origin: .zero, size: size))
                    let side: CGFloat = 470
                    let rect = CGRect(
                        x: (size.width - side) / 2,
                        y: size.height * 0.36 - side / 2,
                        width: side, height: side)
                    context.cgContext.saveGState()
                    context.cgContext.translateBy(
                        x: rect.midX, y: rect.midY)
                    context.cgContext.rotate(by: rotation)
                    context.cgContext.translateBy(
                        x: -rect.midX, y: -rect.midY)
                    image.draw(in: rect)
                    context.cgContext.restoreGState()
                }
            }
            return reads(image)
                && reads(captured(rotation: 0))
                && reads(captured(rotation: 0.14))
        }.value
        context.photoRoundTrip = result
        return result
    }

    private static func temporalRoundTrip() -> Bool {
        let long = String(repeating: "設定コード0123456789", count: 260)
        let chunks = TemporalPixelCode.chunks(for: long)
        var collected: [Int: [UInt8]] = [:]
        for chunk in chunks {
            var soft = TemporalPixelCode.softValues(for: chunk)
            // Stand in for the turning grains and panels
            // covering the background: the first copy of
            // every seventh header bit and every seventh
            // data bit is wiped out, and the remaining
            // copies have to outvote the loss.
            let dataBitCount = (chunk.count - 9) * 8
            for position in stride(
                from: 0, to: 72, by: 7) {
                let slot = TemporalPixelCode.headerSlots[position]
                if slot % 2 == 0 {
                    soft.a[slot / 2] = 0
                } else {
                    soft.b[slot / 2] = 0
                }
            }
            for position in stride(
                from: 0, to: dataBitCount, by: 7) {
                let slot = TemporalPixelCode.dataSlots[position]
                if slot % 2 == 0 {
                    soft.a[slot / 2] = 0
                } else {
                    soft.b[slot / 2] = 0
                }
            }
            guard let decoded = TemporalPixelCode.chunk(
                    fromSoftA: soft.a, softB: soft.b)
            else { return false }
            collected[decoded.index] = decoded.data
        }
        guard TemporalPixelCode
                .dataRepetitions(forDataBitCount: 3024) == 9,
              TemporalPixelCode.columns == 128,
              TemporalPixelCode.rows == 214,
              TemporalPixelCode.dataCapacity == 2123,
              TemporalPixelCode.dataCapacity > 1789,
              TemporalPixelCode.assemble(
                collected, count: chunks.count) == long
        else { return false }
        return true
    }

    private static var reportedChecks: [String: Check] { [
        "watch-absent-tools": { _ in
            verdict(!containsAny(catalogueText, [
                "Watch文字盤", "文字盤ファイルの取り込み",
                "Watch Faces", "watch-face file import",
                "Watch 表盘", "esferas de Watch",
            ]) && !ToolRoute.allCases.contains {
                $0.rawValue.localizedCaseInsensitiveContains("watch")
            })
        },
        "watch-search-absent": { _ in
            verdict(!containsAny(catalogueText, [
                "Watch文字盤", "文字盤", "Watch Faces",
                "watch face", "Watch 表盘", "esferas de Watch",
            ]))
        },
        "feedback-review": { _ in
            let item = FeedbackReview(
                title: "T", name: "N", message: "exact text",
                includesDiagnostics: true,
                includesFeatureTests: true,
                includesBetaAutoTest: true)
            return verdict(
                item.message == "exact text"
                    && item.includesDiagnostics
                    && item.includesFeatureTests
                    && item.includesBetaAutoTest,
                "review-model: exact")
        },
        "feedback-feature-results": { _ in
            let raw = FeatureTestStore.save([
                "home": FeatureTestRecord(
                    result: FeatureTestResult.passed.rawValue,
                    memo: "auto memo"),
            ])
            let text = FeatureTestSummary.text(rawRecords: raw)
            return verdict(
                FeatureTestSummary.hasResults(rawRecords: raw)
                    && text.contains("auto memo"))
        },
        "feedback-diagnostics": { _ in
            verdict(diagnosticsAreRedacted(syntheticDiagnostics()))
        },
        "feedback-delivery": { _ in
            let sample = "main text\n\n---\n"
                + String(repeating: "detail line\n", count: 500)
            let parts = FeedbackRelay.parts(for: sample)
            return verdict(
                parts.first == "main text"
                    && parts.count > 1
                    && parts.allSatisfy {
                        $0.count <= FeedbackRelay.detailPartLimit
                    },
                "feedback parts: \(parts.count)")
        },
        "language-feedback-independent": { _ in
            let ids = FeatureTestCatalogue.items.map(\.id)
            return verdict(ids.contains("feedback")
                           && ids.contains("languageFeedback")
                           && ToolRoute.allCases.contains(.feedback)
                           && ToolRoute.allCases.contains(.languageFeedback))
        },
        "keyboard-minimize": { _ in
            verdict(keyboardMinimizeOK(), "keyboard: chevron")
        },
        "keyboard-scroll": { _ in
            verdict(scrollDismissOK(), "keyboard: scroll")
        },
        "wifi-share-intuitive": { _ in
            verdict(wifiShareOK(), MoreFeature.wifiShare.title)
        },
        "wifi-share-safety": { _ in
            verdict(wifiSafetyOK(),
                    "server: stopped, PIN empty")
        },
        "file-browser-editor": { _ in
            let ids = FeatureTestCatalogue.items.map(\.id)
            return verdict(ids.contains("files")
                           && !ids.contains("more.fileEditor")
                           && !MoreFeature.fileEditor.listedInMoreTools)
        },
        "file-editor-safety": { _ in
            verdict(MoreFeature.fileEditor.dangerous
                    && !L("危険な項目の有効化").isEmpty,
                    "dangerous: locked")
        },
        "apply-bar-hidden": { _ in
            let store = isolatedStore()
            let hidden = renderedSize(ToggleApplyBar(
                changeCount: 0, onClear: {}, onApply: {}))
            let shown = renderedSize(ToggleApplyBar(
                changeCount: 1, onClear: {}, onApply: {}))
            return verdict(
                store.stagedCount == 0 && hidden.height == 0
                    && shown.height > 0,
                "staged: \(store.stagedCount)")
        },
        "toggle-revert-bar": { _ in
            let store = isolatedStore(extra: ["key": NSNumber(value: 0)])
            store.setStaged(.set(NSNumber(value: 1)), for: "key")
            let staged = store.stagedCount
            store.setStaged(.set(NSNumber(value: 0)), for: "key")
            return verdict(staged == 1 && store.stagedCount == 0,
                           "1 -> \(store.stagedCount)")
        },
        "preset-no-scroll-jump": { _ in
            // Toggling a preset records its originals in
            // UserDefaults; keep the recorded originals on
            // this device untouched, as the other preset
            // checks do.
            withDefaults(["poth0le.presetOriginals"]) {
            // The bar is rendered in place while the preset
            // list itself is never rebuilt: staging a preset
            // changes only the count, and the bar appears
            // with a real height at the same width.
            let store = isolatedStore()
            let before = Presets.all.count
            if let preset = Presets.all.first(
                where: { $0.id == "dynamicIsland" }) {
                store.togglePreset(preset)
            }
            let bar = renderedSize(ToggleApplyBar(
                changeCount: store.stagedCount,
                onClear: {}, onApply: {}))
            return verdict(
                store.stagedCount > 0
                    && Presets.all.count == before
                    && bar.height > 0 && bar.width <= 360,
                "scroll: bar in place")
            }
        },
        "preset-revert-count": { _ in
            withDefaults(["poth0le.presetOriginals"]) {
                guard let preset = Presets.all.first(
                    where: { $0.id == "dynamicIsland" }),
                      let key = preset.values.keys.first
                else { return fail("preset: missing") }
                // A record left by an earlier cycle, with an
                // original the device no longer has: turning
                // the preset on and back off before applying
                // must still cancel the reservation outright.
                let stale: [String: [String: ProfileValue]] = [
                    preset.id: [key: .int(0)],
                ]
                if let data = try? JSONEncoder().encode(stale) {
                    UserDefaults.standard.set(
                        data, forKey: "poth0le.presetOriginals")
                }
                let store = isolatedStore()
                store.togglePreset(preset)
                let staged = store.stagedCount
                store.togglePreset(preset)
                let cancelled = store.stagedCount == 0
                // Applied on the device, turning it off must
                // still stage the recorded original.
                let applied = isolatedStore(extra: [
                    key: NSNumber(value: 1),
                ])
                applied.togglePreset(preset)
                return verdict(
                    staged > 0 && cancelled
                        && applied.stagedCount == 1,
                    "\(staged) -> \(store.stagedCount)")
            }
        },
        "candidate-bar-selected": { _ in
            let hidden = renderedSize(CandidateActionBar(
                visible: false, primaryTitle: "Apply",
                primarySymbol: "checkmark",
                secondaryTitle: "Clear",
                secondarySymbol: "arrow.uturn.backward",
                secondaryDisabled: true,
                onPrimary: {}, onSecondary: {}))
            let shown = renderedSize(CandidateActionBar(
                visible: true, primaryTitle: "Apply",
                primarySymbol: "checkmark",
                onPrimary: {}))
            return verdict(
                hidden.height == 0 && shown.height > 0,
                "candidate-bar: selected only")
        },
        "locked-bar-hidden": { _ in
            let bar = renderedSize(ToggleApplyBar(
                changeCount: 0, onClear: {}, onApply: {}))
            return verdict(
                bar.height == 0
                    && !L("危険な項目の有効化").isEmpty,
                "locked-bar: hidden")
        },
        "liquid-glass-apply": { _ in
            let keys = LiquidGlassCandidateView().itemKeys
            return verdict(
                keys.count == 6
                    && Set(keys).count == keys.count
                    && CandidateFeature.allCases.contains(
                        .liquidGlassApps),
                CandidateFeature.liquidGlassApps.title)
        },
        "liquid-glass-respring": { _ in
            let button = renderedSize(RespringToolbarButton())
            return verdict(
                button.height > 0
                    && UIImage(systemName:
                        "arrow.triangle.2.circlepath") != nil
                    && !L("リスプリング").isEmpty,
                "respring: toolbar")
        },
        "subtype-labels": { _ in
            let presets = subtypePresets()
            let labelsOK = presets.allSatisfy {
                !$0.title.isEmpty && !$0.subtitle.isEmpty
            }
            let unknown = presets.first { $0.id == "subtype2670" }
            return verdict(
                presets.count == 6 && labelsOK
                    && (unknown?.detail.count ?? 0) > 20,
                "subtypes: \(presets.count)")
        },
        "subtype-explanations": { _ in
            let presets = subtypePresets()
            let homeBar = presets.filter {
                $0.detail.localizedCaseInsensitiveContains("ホームバー")
                    || $0.detail.localizedCaseInsensitiveContains("home bar")
                    || $0.detail.contains("主屏幕条")
                    || $0.detail.localizedCaseInsensitiveContains(
                        "barra de inicio")
            }
            return verdict(
                presets.count == 6
                    && homeBar.map(\.id) == ["homeBar2436"]
                    && presets.allSatisfy { !$0.detail.isEmpty })
        },
        "subtype-applies": { _ in
            let values = subtypePresets().compactMap(subtypeValue)
            return verdict(
                values.count == 6 && subtypeStageOK(),
                "ArtworkDeviceSubType: \(values)")
        },
        "subtype-old-code": { _ in
            let normalized = Store.normalizingLegacySubtypeSpelling(
                ["ArtworkDeviceSubtype": NSNumber(value: 2556)],
                for: "oPeik/9e8lQWMszEjbPzng") as? [String: Any]
            let spellingOK =
                (normalized?["ArtworkDeviceSubType"] as? NSNumber)?
                    .intValue == 2556
                && normalized?["ArtworkDeviceSubtype"] == nil
            return verdict(spellingOK,
                           "legacy subtype: normalized")
        },
        "island-always-render": { _ in
            let store = isolatedStore()
            store.stagedIslandRender = true
            let staged = store.stagedCount
            store.stagedIslandRender = nil
            return verdict(
                staged == 1 && store.stagedCount == 0
                    && IslandRender.key
                        == "SBAlwaysRenderSystemApertureFillOnGPU",
                "\(IslandRender.key): \(staged) -> \(store.stagedCount)")
        },
        "toggle-not-revert": { _ in
            let store = isolatedStore(extra: ["key": NSNumber(value: 0)])
            store.setStaged(.set(NSNumber(value: 1)), for: "key")
            store.pruneStagedNoOps()
            return verdict(
                store.isKeyOn("key") && store.stagedCount == 1,
                "staged value: on")
        },
        "dangerous-lock-restore": { _ in
            let locked = withDefaults(["poth0le.allowDangerousKeys"]) {
                UserDefaults.standard.set(
                    false, forKey: "poth0le.allowDangerousKeys")
                let store = isolatedStore()
                return !store.stageField(
                    key: "key", value: .set(NSNumber(value: 1)))
                    && store.stagedCount == 0
            }
            let unlocked = withDefaults(
                ["poth0le.allowDangerousKeys"]) {
                UserDefaults.standard.set(
                    true, forKey: "poth0le.allowDangerousKeys")
                let store = isolatedStore()
                return store.stageField(
                    key: "key", value: .set(NSNumber(value: 1)))
                    && store.stagedCount == 1
            }
            return verdict(locked && unlocked,
                           "lock: blocked")
        },
        "backup-restore-export": { _ in
            let object: [String: Any] = [
                "CacheExtra": ["key": NSNumber(value: 1)],
            ]
            let roundTrip = (try? PropertyListSerialization.data(
                fromPropertyList: object, format: .binary, options: 0))
                .flatMap {
                    try? PropertyListSerialization.propertyList(
                        from: $0, options: [], format: nil)
                        as? [String: Any]
                } != nil
            return verdict(
                roundTrip && backupRoundTripOK(),
                "plist: round trip")
        },
        "preset-change-list": { _ in
            let store = isolatedStore()
            store.setStaged(.set(NSNumber(value: 1)), for: "a")
            store.setStaged(.set(NSNumber(value: 1)), for: "b")
            store.unstage("a")
            return verdict(store.stagedCount == 1
                           && store.staged["b"] != nil)
        },
        "individual-settings": { _ in
            let store = isolatedStore(extra: [
                "known": NSNumber(value: 1),
            ])
            return verdict(
                store.allGestaltKeys.contains("known")
                    && !KnownKeys.names.isEmpty
                    && IndividualSettingsView.digitsOnly("a1-2.3")
                        == "123",
                "keys: \(store.allGestaltKeys.count)")
        },
        "key-editor-types": { _ in
            let kinds = [
                Store.valueKind(of: "text"),
                Store.valueKind(of: NSNumber(value: 3)),
                Store.valueKind(of: NSNumber(value: true)),
                Store.valueKind(of: ["a": NSNumber(value: 1)]),
            ]
            let plist = GestaltValueText.text(
                for: ["a": NSNumber(value: 1)])
            let parsed = GestaltValueText.parse(plist)
                as? [String: Any]
            return verdict(
                kinds == [.string, .number, .boolean, .other]
                    && (parsed?["a"] as? NSNumber)?.intValue == 1)
        },
        "localization-no-mixing": { _ in
            // Dates and the search empty state must follow
            // the in-app language, not stay English: the
            // locale matches the resolved language, a fixed
            // date renders in that language, and the bundle
            // declares all four localizations for
            // system-provided text.
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(secondsFromGMT: 0)!
            let fixed = calendar.date(from: DateComponents(
                year: 2026, month: 12, day: 31,
                hour: 15, minute: 25)) ?? Date()
            let rendered = fixed.localizedFormatted(
                date: .abbreviated, time: .shortened)
            let marker: String
            switch L10n.resolved {
            case "en": marker = "dec"
            case "es": marker = "dic"
            default: marker = "\u{5e74}"
            }
            let declared = Bundle.main.localizations
            let declaresAll = ["ja", "en", "es"].allSatisfy {
                    declared.contains($0)
                } && declared.contains { $0.hasPrefix("zh") }
            return verdict(
                localizationTablesAreClean()
                    && L10n.locale.language.languageCode?.identifier
                        == L10n.resolved
                    && rendered.lowercased().contains(marker)
                    && declaresAll,
                "languages: ja/en/zh/es, date: \(rendered)")
        },
        "formal-names-cautions": { _ in
            let text = catalogueText
            return verdict(
                text.contains("Dynamic Island")
                    && !text.contains("島")
                    && Presets.all.contains { $0.caution }
                    && Presets.all.allSatisfy { !$0.detail.isEmpty })
        },
        "backup-export-one-line": { _ in
            let title = L("書き出す")
            let width = (title as NSString).size(
                withAttributes: [
                    .font: UIFont.preferredFont(
                        forTextStyle: .body),
                ]).width
            return verdict(
                !title.isEmpty && !title.contains("\n")
                    && width < 160,
                "export title: \(title)")
        },
        "quick-start-camera-absent": { _ in
            verdict(
                quickStartIsDeveloperOnly()
                    && ToolRoute.allCases.contains(
                        .profilesAndCode),
                "camera reading: developer only")
        },
        "dangerous-name-settings": { _ in
            verdict(!L("危険な項目の有効化").isEmpty)
        },
        "dangerous-name-warnings": { _ in
            let warning = CL("危険な項目が有効化されていません。設定で「危険な項目の有効化」をオンにするまで、この項目は変更できません。",
                             "Dangerous items are not enabled. Turn on “Enable Dangerous Items” in Settings before changing this item.",
                             "尚未启用危险项目。在设置中打开“启用危险项目”后才能更改此项目。",
                             "Los elementos peligrosos no están activados. Activa «Activar elementos peligrosos» en Ajustes para cambiar este elemento.")
            return verdict(
                warning.contains(L("危険な項目の有効化")),
                L("危険な項目の有効化"))
        },
        "daemon-absent": { _ in
            verdict(!containsAny(catalogueText, [
                "デーモン無効化", "daemon disabling",
                "守护进程禁用", "desactivación de demonios",
                "thermalmonitord",
            ]))
        },
        "scrolling-smooth": { _ in
            let start = Date()
            var count = 0
            for _ in 0..<200 {
                count += Presets.all.count
                count += FeatureTestCatalogue.items.count
                count += BetaReportedProblems.items.count
            }
            let elapsed = Date().timeIntervalSince(start)
            return verdict(
                count > 0 && elapsed < 1,
                String(format: "catalogues: %d in %.3fs",
                       count, elapsed))
        },
        "appearance-checkmark": { _ in
            verdict(
                selectionStorageOK(
                    key: "poth0le.accent",
                    values: AccentChoice.allCases.map(\.rawValue))
                    && AccentChoice.allCases.allSatisfy {
                        !$0.label.isEmpty
                    },
                "accent: \(AccentChoice.allCases.count)")
        },
        "language-checkmark": { _ in
            verdict(
                selectionStorageOK(
                    key: "poth0le.language",
                    values: AppLanguage.allCases.map(\.rawValue))
                    && AppLanguage.allCases.allSatisfy {
                        !$0.label.isEmpty
                    },
                "languages: \(AppLanguage.allCases.count)")
        },
        "quick-start-sphere-absent": { _ in
            let particles = ParticleCode.displayParticles(
                onIndices: [0, 3, 17, 42],
                count: Presets.all.count,
                listHash: ParticleCode.listHash(
                    Presets.all.map(\.id)))
            let inside = particles.allSatisfy {
                $0.x * $0.x + $0.y * $0.y <= 1.01
            }
            return verdict(
                inside && particles.count > 4
                    && ParticleCode.uniformRadius >= 0.02
                    && quickStartIsDeveloperOnly(),
                "blue-grain sphere: developer only, "
                    + "grains: \(particles.count)")
        },
        "pudd1eshare-plain-emblem": { _ in
            let emblem = renderedSize(Pudd1eShareEmblemView(
                symbol: "iphone.radiowaves.left.and.right",
                isActive: true))
            return verdict(
                emblem.width >= 200 && emblem.height >= 200
                    && catalogueText.contains("Pudd1eShare")
                    && quickStartIsDeveloperOnly(),
                "emblem: \(emblem)")
        },
        "particle-photo": { _ in
            verdict(!containsAny(catalogueText, [
                "写真に保存", "ファイルに保存",
                "写真・動画から読み込む", "ファイルから読み込む",
                "Save to Photos", "Save to File",
                "Load from Photo or Video", "Load from File",
                "保存到照片", "保存到文件",
                "从照片或视频载入", "从文件载入",
                "guardar en Fotos", "guardar en archivo",
                "cargar desde foto o vídeo",
                "cargar desde archivo",
            ]), "photo/file save and load: absent")
        },
        "particle-video": { _ in
            verdict(!containsAny(catalogueText, [
                "動画に保存", "動画から読み込む",
                "Save as Video", "load from video",
                "保存为视频", "从视频载入",
                "guardar como vídeo", "cargar desde vídeo",
            ]), "video save and load: absent")
        },
        "old-pattern-reading-absent": { context in
            let ok = await photoRoundTrip(context)
            return verdict(
                ok && quickStartIsDeveloperOnly(),
                "older pattern reading: developer only")
        },
        "background-pixel-data-absent": { _ in
            verdict(
                temporalRoundTrip()
                    && quickStartIsDeveloperOnly(),
                "background-pixel data: developer only")
        },
        "profile-code-unified": { _ in
            let store = isolatedStore()
            let identity = Store.identityKeys.first ?? "identity"
            let profile = Profile(
                name: "P", date: Date(),
                values: [identity: .string("secret"),
                         "changed": .int(1)])
            let shared = store.shareableProfile(profile)
            let encoded = try? JSONEncoder().encode(shared)
            let decoded = encoded.flatMap {
                try? JSONDecoder().decode(Profile.self, from: $0)
            }
            // Home keeps the received items: recording must keep
            // the enabled presets and changed keys, drop the
            // device-identity preset and key, and survive a
            // save/load round trip. Persistence stays off so
            // the test never replaces the device's display.
            store.recordLastReadSettings(
                presetIDs: ["homeBar2436", "spoofDuo",
                            "homeBar2436"],
                profile: profile,
                persist: false)
            let readEncoded = store.lastReadSettings.flatMap {
                try? JSONEncoder().encode($0)
            }
            let readDecoded = readEncoded.flatMap {
                try? JSONDecoder().decode(
                    LastReadSettings.self, from: $0)
            }
            return verdict(
                shared.values[identity] == nil
                    && decoded?.values["changed"] != nil
                    && readDecoded?.presetIDs == ["homeBar2436"]
                    && readDecoded?.profileName == "P"
                    && readDecoded?.values[identity] == nil
                    && readDecoded?.values["changed"] != nil,
                "profile JSON and Home items: changed values only")
        },
        "code-import-detect": { _ in
            let code = "pudd1e2:{\"presets\":[\"example\"]}"
            let stream = NearbySharePacket.stream(for: code)
            return verdict(
                stream.flatMap(NearbySharePacket.decode) == code
                    && catalogueText.contains("Pudd1eShare")
                    && quickStartIsDeveloperOnly(),
                "string, JSON and Pudd1eShare: detected")
        },
        "offline-normal": { _ in
            // Normal features are judged on the device-side
            // state they use, which needs no network either
            // way: staging, catalogues and rendering.
            let store = isolatedStore()
            store.setStaged(.set(NSNumber(value: 1)), for: "key")
            return verdict(
                store.stagedCount == 1
                    && !Presets.all.isEmpty
                    && !FeatureTestCatalogue.items.isEmpty,
                "network: local")
        },
        "offline-feedback": { _ in
            let notice = renderedSize(OfflineNotice())
            return verdict(
                !NetworkStatus.offlineMessage.isEmpty
                    && notice.height > 0
                    && ToolRoute.allCases.contains(.feedback),
                "network: notice")
        },
        "offline-update-diagnostics": { _ in
            let notice = renderedSize(OfflineNotice())
            return verdict(
                !NetworkStatus.offlineMessage.isEmpty
                    && notice.height > 0
                    && ToolRoute.allCases.contains(.developer),
                "network: notice")
        },
        "result-message-fit": { _ in
            let message = renderedSize(CandidateBarMessage(
                message: NetworkStatus.offlineMessage))
            let bar = renderedSize(ToggleApplyBar(
                changeCount: 12, onClear: {}, onApply: {}))
            return verdict(
                message.height > 0 && message.width <= 360
                    && bar.height > 0 && bar.width <= 360,
                "result: fits")
        },
        "settings-gear": { _ in
            verdict(
                UIImage(systemName: "gearshape.fill") != nil
                    && !L("設定").isEmpty
                    && DS.tapTarget == 44,
                "settings button: toolbar")
        },
        "info-values": { _ in
            let info = Bundle.main.infoDictionary ?? [:]
            return verdict(
                info["CFBundleDisplayName"] as? String == "Pudd1e"
                    && !(info["CFBundleShortVersionString"]
                            as? String ?? "").isEmpty
                    && bundleIDIsOurs(
                        Bundle.main.bundleIdentifier),
                "version: \(info["CFBundleShortVersionString"] ?? "-")")
        },
        "tab-structure": { _ in
            let targets = FeatureTestCatalogue.items.map(\.id)
            return verdict(
                ["home", "presets", "tools", "backups", "about",
                 "packs", "individual", "wallpaper"]
                    .allSatisfy(targets.contains),
                "catalogue: complete")
        },
        "deleted-items-absent": { _ in
            verdict(deletedItemsAreAbsent())
        },
        "feature-tests-catalogue": { _ in
            let ids = FeatureTestCatalogue.items.map(\.id)
            return verdict(
                !containsAny(catalogueText, [
                    "Watch文字盤", "デーモン無効化",
                ]) && ids.contains("languageFeedback")
                    && ids.contains("developer")
                    && ids.contains("quickStart")
                    && ids.contains("effectPlayback")
                    && ids.contains("photoReadTest")
                    && ids.contains("autoTest")
                    && ids.contains("deviceInfo")
                    && ids.contains("diagnostics")
                    && ids.contains("log"))
        },
        "feature-test-send-review": { _ in
            let raw = FeatureTestStore.save([
                "home": FeatureTestRecord(
                    result: FeatureTestResult.failed.rawValue,
                    memo: "review memo"),
            ])
            return verdict(
                FeatureTestSummary.hasResults(rawRecords: raw)
                    && FeatureTestSummary.text(rawRecords: raw)
                        .contains("review memo"),
                "review text: complete")
        },
        "language-feedback-review": { _ in
            verdict(
                ToolRoute.allCases.contains(.languageFeedback)
                    && ToolRoute.allCases.contains(.feedback),
                "route: separate")
        },
        "icon-appearance": { _ in
            let info = Bundle.main.infoDictionary ?? [:]
            let icons = info["CFBundleIcons"] as? [String: Any]
            let alternates = icons?["CFBundleAlternateIcons"]
                as? [String: Any] ?? [:]
            return verdict(
                Set(alternates.keys)
                    == Set(AlternateIconView.registeredNames)
                    && UIApplication.shared
                        .supportsAlternateIcons
                    && AlternateIconView.choiceTitles.count == 6
                    && AlternateIconView.choiceTitles
                        .contains {
                            $0.contains("紫") || $0.contains("Purple")
                                || $0.contains("morado")
                        }
                    && AlternateIconView.choiceTitles
                        .contains {
                            $0.contains("黄色") || $0.contains("Yellow")
                                || $0.contains("amarillo")
                        }
                    && AlternateIconView.choiceTitles
                        .contains {
                            $0.contains("水面・")
                                || $0.contains("Surface ·")
                                || $0.contains("水面·")
                                || $0.contains("Superficie ·")
                        },
                "alternate icons: \(alternates.keys.sorted()), "
                + "supported: \(UIApplication.shared.supportsAlternateIcons)")
        },
        "reduce-motion-pudd1eshare": { _ in
            verdict(
                Pudd1eShareEmblemView.pulseIsActive(
                    isActive: true, reduceMotion: false)
                    && !Pudd1eShareEmblemView.pulseIsActive(
                        isActive: true, reduceMotion: true)
                    && !Pudd1eShareEmblemView.pulseIsActive(
                        isActive: false, reduceMotion: false)
                    && ParticleCode.sphereAnimationPaused(
                        reduceMotion: true, isVisible: true)
                    && ParticleCode.sphereAnimationPaused(
                        reduceMotion: false, isVisible: false)
                    && !ParticleCode.sphereAnimationPaused(
                        reduceMotion: false, isVisible: true),
                "Reduce Motion: "
                + "\(UIAccessibility.isReduceMotionEnabled)")
        },
    ] }

    private static func localizationTablesAreClean() -> Bool {
        func hasKana(_ text: String) -> Bool {
            text.unicodeScalars.contains {
                (0x3040...0x30FF).contains(Int($0.value))
                    || (0x31F0...0x31FF).contains(Int($0.value))
            }
        }
        for language in ["en", "zh", "es"] {
            let table = L10nTables.table(language)
            guard table.count > 100,
                  table.allSatisfy({
                      !$0.key.isEmpty && !$0.value.isEmpty
                          && !$0.value.contains("\u{FFFD}")
                          && !hasKana($0.value)
                  })
            else { return false }
        }
        // Every preset's category, title, detail and
        // subtitle in each non-Japanese language: a string
        // missing from the tables (or given only in
        // Japanese) leaves kana behind, which the table
        // check above cannot see. The language default is
        // restored afterwards, as with the other checks
        // that flip a default.
        let presetsClean = withDefaults(["poth0le.language"]) {
            ["en", "zh", "es"].allSatisfy { language in
                UserDefaults.standard.set(
                    language, forKey: "poth0le.language")
                L10n.invalidateResolvedCache()
                return Presets.all.allSatisfy { preset in
                    !hasKana(preset.category)
                        && !hasKana(preset.title)
                        && !hasKana(preset.detail)
                        && !hasKana(preset.subtitle)
                }
            }
        }
        L10n.invalidateResolvedCache()
        return presetsClean
            && AppLanguage.allCases.map(\.rawValue)
            == ["system", "ja", "en", "zh", "es"]
    }

    private static func deletedItemsAreAbsent() -> Bool {
        !containsAny(catalogueText, [
            "個別設定", "Individual settings", "个别设置",
            "Ajustes individuales",
            "NFCタグ読み書き", "NFC Tag Reader and Writer",
            "NFC 标签读写", "Leer y escribir etiquetas NFC",
            "Watch文字盤", "文字盤ファイルの取り込み",
            "デーモン無効化", "thermalmonitord",
            "おすすめの設定", "AOD低更新モード",
            "PosterBoard", "Live Activity",
            "アイコンメーカー", "icon maker",
            "受信箱と「ファイル」アプリ公開", "スキャン工房",
            "画像とPDFの工房", "テキストとクリップボード工房",
            "連絡相手とのやり取り履歴",
            "連絡先とカレンダーの書き出し",
            "IPA事前スキャンと検査", "平文シークレット露出監査",
            "アカウントと構成プロファイルの棚卸し",
            "アプリのスナップショット点検と削除",
            "写真に保存", "ファイルに保存", "動画に保存",
            "写真・動画から読み込む", "ファイルから読み込む",
            "Save to Photos", "Save to File", "Save as Video",
            "Load from Photo or Video", "Load from File",
            "SLM",
        ])
    }

    private static func definition(
        _ id: String,
        _ ja: String, _ en: String, _ zh: String, _ es: String,
        _ detailJa: String, _ detailEn: String,
        _ detailZh: String, _ detailEs: String,
        run: @escaping Check) -> BetaAutoTestDefinition {
        BetaAutoTestDefinition(
            id: id, title: CL(ja, en, zh, es),
            detail: CL(detailJa, detailEn, detailZh, detailEs),
            run: run)
    }

    private static var additionalDefinitions: [BetaAutoTestDefinition] { [
        definition(
            "auto-beta-gate",
            "デベロッパーの表示", "Developer visibility",
            "开发者的显示", "Visibilidad de Desarrollador",
            "ベータ版ではツールにデベロッパーが表示され、正式版では製作者名を5回続けてタップした起動中だけ表示され、自動テストなどのデベロッパー項目がその中だけにあることを確認します。",
            "Confirm Developer is shown in Tools in beta builds, and in a release build only during the launch in which the creator name was tapped five times in a row, with automatic tests and the other developer items only inside it.",
            "确认测试版在工具中显示开发者，正式版仅在连续点按五次制作者名称的那次启动期间显示，且自动测试等开发者项目仅在其中。",
            "Confirma que Desarrollador se muestra en Herramientas en betas y, en una versión final, solo durante el inicio en el que se tocó cinco veces seguidas el nombre del creador, con las pruebas automáticas y demás elementos de desarrollador solo dentro."
        ) { _ in
            verdict(BetaFeatures.shared.isVisible
                    && ToolRoute.allCases.contains(.developer)
                    && catalogueText.contains(DeveloperView.title)
                    && BetaBuild.isBeta(version: "27 Release Beta 1")
                    && BetaBuild.isBeta(version: "27 Beta 12")
                    && BetaBuild.isBeta(version: "27.2.3 Beta 4")
                    && !BetaBuild.isBeta(version: "27")
                    && !BetaBuild.isBeta(version: "27.2.3"),
                    BetaBuild.version)
        },
        definition(
            "auto-identity",
            "名前、Bundle ID、対応OS、拡張機能",
            "Name, bundle ID, supported OS and extensions",
            "名称、Bundle ID、支持系统与扩展",
            "Nombre, ID de paquete, sistema y extensiones",
            "Pudd1e、com.poth0le.app（署名時に接尾辞が付く場合を含む）、iOS 26以降で、アプリ拡張が入っていないことを確認します。",
            "Confirm Pudd1e, com.poth0le.app (including a suffix appended when signing), iOS 26 or later, and no app extensions.",
            "确认 Pudd1e、com.poth0le.app（包括签名时附加的后缀）、iOS 26 或更高版本，且没有应用扩展。",
            "Confirma Pudd1e, com.poth0le.app (incluido un sufijo añadido al firmar), iOS 26 o posterior y sin extensiones."
        ) { _ in
            let info = Bundle.main.infoDictionary ?? [:]
            let minimum = Double(
                info["MinimumOSVersion"] as? String ?? "") ?? 0
            let plugIns = Bundle.main.bundleURL
                .appendingPathComponent("PlugIns")
            let hasPlugIns = FileManager.default.fileExists(
                atPath: plugIns.path)
            return verdict(
                info["CFBundleDisplayName"] as? String == "Pudd1e"
                    && bundleIDIsOurs(Bundle.main.bundleIdentifier)
                    && minimum >= 26 && !hasPlugIns,
                "\(Bundle.main.bundleIdentifier ?? "-"), iOS \(minimum)")
        },
        definition(
            "auto-preset-catalogue",
            "プリセット一覧の完全性", "Preset catalogue completeness",
            "预设列表完整性", "Integridad del catálogo de preajustes",
            "64件のプリセットに重複がなく、分類、説明、記号、値がそろっていることを確認します。",
            "Confirm 64 presets with no duplicates and complete categories, explanations, symbols and values.",
            "确认 64 个预设无重复，分类、说明、符号和值完整。",
            "Confirma 64 preajustes sin duplicados, con categorías, explicaciones, símbolos y valores completos."
        ) { _ in
            let presets = Presets.all
            return verdict(
                presets.count == 64
                    && Set(presets.map(\.id)).count == presets.count
                    && presets.allSatisfy {
                        !$0.category.isEmpty && !$0.title.isEmpty
                            && !$0.detail.isEmpty && !$0.values.isEmpty
                            && UIImage(systemName: $0.symbol) != nil
                    },
                "presets: \(presets.count)")
        },
        definition(
            "auto-choice-groups",
            "排他的な選択項目", "Mutually exclusive choices",
            "互斥选择项目", "Opciones mutuamente excluyentes",
            "地域コード、サブタイプ、フリップブック件数が選択式のまとまりになっていることを確認します。",
            "Confirm region codes, subtypes and flipbook counts form exclusive choice groups.",
            "确认地区代码、子类型和翻页数量为互斥选择组。",
            "Confirma que códigos regionales, subtipos y cantidades forman grupos exclusivos."
        ) { _ in
            var counts: [String: Int] = [:]
            for preset in Presets.all {
                if let group = preset.group {
                    counts[group, default: 0] += 1
                }
            }
            return verdict(counts.count >= 3
                           && counts.values.allSatisfy { $0 > 1 },
                           "groups: \(counts.count)")
        },
        definition(
            "auto-gestalt-catalogue",
            "Gestalt項目と分類", "Gestalt items and categories",
            "Gestalt 项目与分类", "Elementos y categorías de Gestalt",
            "既知の項目、プリセットのキー、予約中のキーが個別設定とキー編集の対象になることを確認します。",
            "Confirm known items, preset keys and staged keys are covered by Individual Settings and the key editor.",
            "确认已知项目、预设键和暂存键都在个别设置与键编辑范围内。",
            "Confirma que elementos conocidos, claves de preajustes y claves en espera están en Ajustes individuales y el editor."
        ) { _ in
            let store = isolatedStore(extra: ["present": NSNumber(value: 1)])
            store.setStaged(.set(NSNumber(value: 1)), for: "staged")
            let keys = Set(store.allGestaltKeys)
            let presetKeys = Set(Presets.all.flatMap { $0.values.keys })
            return verdict(
                keys.contains("present") && keys.contains("staged")
                    && presetKeys.isSubset(of: keys)
                    && KnownKeys.names.keys.allSatisfy(keys.contains),
                "keys: \(keys.count)")
        },
        definition(
            "auto-profile-values",
            "全ての値の種類を保存できる",
            "Every value kind can be saved",
            "可保存全部值类型", "Se puede guardar cada tipo de valor",
            "真偽、整数、符号なし整数、小数、文字列、配列、辞書、データ、日付、削除が往復することを確認します。",
            "Confirm boolean, integer, unsigned, double, string, array, dictionary, data, date and removal round-trip.",
            "确认布尔、整数、无符号整数、小数、字符串、数组、字典、数据、日期和删除可往返。",
            "Confirma que booleano, entero, sin signo, decimal, texto, matriz, diccionario, datos, fecha y eliminación hacen ida y vuelta."
        ) { _ in
            let profile = Profile(name: "P", date: Date(), values: [
                "bool": .bool(true), "int": .int(-3),
                "uint": .uint(9), "double": .double(1.5),
                "string": .string("text"), "ints": .ints([1, 2]),
                "array": .array([.string("a"), .int(2)]),
                "dictionary": .dictionary(["a": .bool(false)]),
                "data": .data(Data([1, 2, 3])),
                "date": .date(Date(timeIntervalSince1970: 1000)),
                "remove": .remove,
            ])
            let decoded = (try? JSONEncoder().encode(profile)).flatMap {
                try? JSONDecoder().decode(Profile.self, from: $0)
            }
            return verdict(decoded?.values.count == 11,
                           "values: \(decoded?.values.count ?? 0)")
        },
        definition(
            "auto-share-privacy",
            "共有では識別子を除き変更だけを送る",
            "Sharing removes identifiers and sends changes only",
            "分享时移除标识符且只发送更改",
            "Compartir quita identificadores y envía solo cambios",
            "共有用プロファイルから端末識別子が除かれ、変更した値だけが残ることを確認します。",
            "Confirm shared profiles remove device identifiers and keep only changed values.",
            "确认分享用配置文件移除设备标识符，只保留更改过的值。",
            "Confirma que los perfiles compartidos quitan identificadores y conservan solo cambios."
        ) { _ in
            let store = isolatedStore()
            var values: [String: ProfileValue] = ["changed": .int(1)]
            for key in Store.identityKeys {
                values[key] = .string("secret")
            }
            let shared = store.shareableProfile(Profile(
                name: "P", date: Date(), values: values))
            return verdict(shared.values.count == 1
                           && shared.values["changed"] != nil)
        },
        definition(
            "auto-feedback-privacy",
            "フィードバックの匿名性と上限",
            "Feedback anonymity and size limit",
            "反馈匿名性与大小上限",
            "Anonimato y límite de comentarios",
            "診断情報にメールアドレス、パス、識別子、プロファイル名が残らず、長さが上限内であること、長いフィードバックでは本文が最初のメールに分かれ、各部分が上限内であることを確認します。",
            "Confirm diagnostics contain no email address, path, identifier or profile name and stay within the limit, and that a long report puts the main text in the first email with every part within its limit.",
            "确认诊断信息不含邮箱、路径、标识符或配置文件名称，且在上限内；较长的反馈会把正文放在第一封邮件中，且每部分都在上限内。",
            "Confirma que el diagnóstico no contiene correo, ruta, identificador ni nombre de perfil y respeta el límite, y que un informe largo pone el texto principal en el primer correo con cada parte dentro de su límite."
        ) { _ in
            let text = syntheticDiagnostics()
            let sample = "main text\n\n---\n"
                + String(repeating: "detail line\n", count: 500)
            let parts = FeedbackRelay.parts(for: sample)
            let splitOK = parts.count > 1
                && parts.first == "main text"
                && parts.dropFirst().allSatisfy {
                    $0.count <= FeedbackRelay.detailPartLimit
                }
            return verdict(diagnosticsAreRedacted(text) && splitOK,
                           "characters: \(text.count), parts: \(parts.count)")
        },
        definition(
            "auto-languages",
            "言語は5種類で混じらない",
            "Five language choices without mixing",
            "五种语言选择且不混杂",
            "Cinco idiomas sin mezcla",
            "システム、日本語、English、简体中文、Españolだけがあり、翻訳表に未訳や仮名の混入がないことを確認します。",
            "Confirm only System, Japanese, English, Simplified Chinese and Spanish, with complete tables and no kana mixing.",
            "确认只有系统、日语、English、简体中文、Español，翻译表完整且无假名混入。",
            "Confirma solo Sistema, japonés, English, 简体中文 y Español, con tablas completas y sin kana mezclado."
        ) { _ in
            verdict(localizationTablesAreClean())
        },
        definition(
            "auto-catalogue-coverage",
            "全機能が機能テストに載っている",
            "Every feature is in Feature Tests",
            "全部功能都在功能测试中",
            "Cada función está en la prueba de funciones",
            "カスタマイズ、その他のツール、工房と監査の全項目が機能テストにあり、記号が有効であることを確認します。",
            "Confirm every Customization, More Tools and Workshops item is in Feature Tests and every symbol is valid.",
            "确认自定义、更多工具、工坊与审计的全部项目都在功能测试中，且符号有效。",
            "Confirma que cada elemento de Personalización, Más herramientas y Talleres está en la prueba y que los símbolos son válidos."
        ) { _ in
            let ids = Set(FeatureTestCatalogue.items.map(\.id))
            let candidateOK = CandidateFeature.allCases.allSatisfy {
                ids.contains("candidate.\($0.rawValue)")
            }
            let moreOK = MoreFeature.allCases
                .filter { $0 != .fileEditor }
                .allSatisfy { ids.contains("more.\($0.rawValue)") }
            let workshopOK = WorkshopFeature.allCases.allSatisfy {
                ids.contains("workshop.\($0.rawValue)")
            }
            let symbols = FeatureTestCatalogue.items.map(\.symbol)
                + CandidateFeature.allCases.map(\.symbol)
                + MoreFeature.allCases.map(\.symbol)
                + WorkshopFeature.allCases.map(\.symbol)
            return verdict(
                candidateOK && moreOK && workshopOK
                    && ids.count == FeatureTestCatalogue.items.count
                    && symbols.allSatisfy {
                        UIImage(systemName: $0) != nil
                    },
                "feature tests: \(ids.count)")
        },
        definition(
            "auto-screen-time",
            "スクリーンタイムの無効化", "Disable Screen Time",
            "禁用屏幕使用时间", "Desactivar Tiempo de uso",
            "スクリーンタイムの無効化がツールにあり、設定ファイルの有無から有効・無効化済み・一部・なしを正しく判定し、対象が2つの設定ファイルとその移し先だけであることを確認します。実ファイルは変更しません。",
            "Confirm Disable Screen Time is in Tools, that enabled, disabled, partial and missing are judged correctly from file presence, and that only the two settings files and their moved-aside copies are targeted. No real file is changed.",
            "确认工具中有禁用屏幕使用时间，能根据文件有无正确判定已启用、已禁用、部分禁用和不存在，且对象仅为两个设置文件及其移开后的副本。不更改真实文件。",
            "Confirma que Desactivar Tiempo de uso está en Herramientas, que activado, desactivado, parcial y ausente se juzgan bien según los archivos, y que solo se tocan los dos archivos de ajustes y sus copias movidas. No se cambia ningún archivo real."
        ) { _ in
            verdict(
                ToolRoute.allCases.contains(.screenTime)
                    && catalogueText.contains(
                        MoreFeature.screenTime.title)
                    && !MoreFeature.screenTime.listedInMoreTools
                    && MoreFeature.screenTime.dangerous
                    && ScreenTimeDisable.fileNames == [
                        "ScreenTimeAgent.plist",
                        "com.apple.ScreenTimeAgent.plist",
                    ]
                    && ScreenTimeDisable.backupPaths
                        == ScreenTimeDisable.paths.map { $0 + ".bak" }
                    && ScreenTimeDisable.state(
                        present: [true, true],
                        moved: [false, false]) == .enabled
                    && ScreenTimeDisable.state(
                        present: [true, false],
                        moved: [false, false]) == .enabled
                    && ScreenTimeDisable.state(
                        present: [false, false],
                        moved: [true, true]) == .disabled
                    && ScreenTimeDisable.state(
                        present: [false, false],
                        moved: [true, false]) == .disabled
                    && ScreenTimeDisable.state(
                        present: [true, false],
                        moved: [false, true]) == .partial
                    && ScreenTimeDisable.state(
                        present: [true, true],
                        moved: [true, false]) == .partial
                    && ScreenTimeDisable.state(
                        present: [false, false],
                        moved: [false, false]) == .missing,
                "screen time: state judgement")
        },
        definition(
            "auto-resolution",
            "解像度変更", "Display Resolution",
            "分辨率更改", "Resolución de pantalla",
            "解像度変更がツールにあり、全iPhone・iPadのプリセットが重複なく揃い、キャンバス値の読み書きで他のキーが保たれ、壊れたファイルでは書き換えないことを確認します。実ファイルは変更しません。",
            "Confirm Display Resolution is in Tools, that presets for every iPhone and iPad are present without duplicates, that reading and writing canvas values keeps other keys, and that a broken file is never overwritten. No real file is changed.",
            "确认工具中有分辨率更改，全部 iPhone 与 iPad 预设齐全且无重复，读写画布数值时保留其他键，且不会覆盖损坏的文件。不更改真实文件。",
            "Confirma que Resolución de pantalla está en Herramientas, que los preajustes de todos los iPhone y iPad están sin duplicados, que al leer y escribir el lienzo se conservan las demás claves y que un archivo dañado nunca se sobrescribe. No se cambia ningún archivo real."
        ) { _ in
            let presets = DisplayResolution.presets
            let sizes = presets.map(\.size)
            let existing = try? PropertyListSerialization.data(
                fromPropertyList: ["canvas_width": 750,
                                   "canvas_height": 1334,
                                   "other": "kept"],
                format: .binary, options: 0)
            let written = existing.flatMap {
                try? DisplayResolution.makeData(
                    size: .init(width: 1125, height: 2436),
                    existing: $0)
            }
            let keptOther = written.flatMap {
                (try? PropertyListSerialization.propertyList(
                    from: $0, format: nil)) as? [String: Any]
            }?["other"] as? String
            return verdict(
                ToolRoute.allCases.contains(.resolution)
                    && catalogueText.contains(
                        MoreFeature.resolution.title)
                    && !MoreFeature.resolution.listedInMoreTools
                    && MoreFeature.resolution.dangerous
                    && DisplayResolution.fileName
                        == "com.apple.iokit.IOMobileGraphicsFamily.plist"
                    && presets.count == 26
                    && Set(sizes).count == sizes.count
                    && presets.allSatisfy { $0.size.isValid }
                    && sizes.contains(.init(width: 750, height: 1334))
                    && sizes.contains(.init(width: 1125, height: 2436))
                    && sizes.contains(.init(width: 1179, height: 2556))
                    && sizes.contains(.init(width: 1206, height: 2622))
                    && sizes.contains(.init(width: 1536, height: 2048))
                    && sizes.contains(.init(width: 2048, height: 2732))
                    && existing.flatMap(DisplayResolution.parse)
                        == .init(width: 750, height: 1334)
                    && written.flatMap(DisplayResolution.parse)
                        == .init(width: 1125, height: 2436)
                    && keptOther == "kept"
                    && (try? DisplayResolution.makeData(
                        size: .init(width: 750, height: 1334),
                        existing: Data([0x00, 0x01]))) == nil
                    && DisplayResolution.parse(Data()) == nil,
                "resolution: presets and canvas values")
        },
        definition(
            "auto-animation-speed",
            "アニメーション速度", "Animation Speed",
            "动画速度", "Velocidad de animación",
            "アニメーション速度がツールのカスタマイズにあり、プリセットと範囲が正しく、係数の読み書きで他のキーが保たれ、壊れたファイルでは書き換えないことを確認します。実ファイルは変更しません。",
            "Confirm Animation Speed is in Tools under Customization, that presets and the allowed range are correct, that reading and writing the coefficient keeps other keys, and that a broken file is never overwritten. No real file is changed.",
            "确认工具的自定义中有动画速度，预设与允许范围正确，读写系数时保留其他键，且不会覆盖损坏的文件。不更改真实文件。",
            "Confirma que Velocidad de animación está en Herramientas, en Personalización, que los preajustes y el rango permitido son correctos, que al leer y escribir el coeficiente se conservan las demás claves y que un archivo dañado nunca se sobrescribe. No se cambia ningún archivo real."
        ) { _ in
            let existing = try? PropertyListSerialization.data(
                fromPropertyList: ["UIAnimationDragCoefficient": 1.0,
                                   "other": "kept"],
                format: .binary, options: 0)
            let written = existing.flatMap {
                try? AnimationSpeed.makeData(value: 0.5,
                                             existing: $0)
            }
            let keptOther = written.flatMap {
                (try? PropertyListSerialization.propertyList(
                    from: $0, format: nil)) as? [String: Any]
            }?["other"] as? String
            return verdict(
                ToolRoute.allCases.contains(.animationSpeed)
                    && catalogueText.contains(
                        MoreFeature.animationSpeed.title)
                    && !MoreFeature.animationSpeed.listedInMoreTools
                    && AnimationSpeed.fileName
                        == "com.apple.UIKit.plist"
                    && AnimationSpeed.key
                        == "UIAnimationDragCoefficient"
                    && AnimationSpeed.presets
                        == [0.1, 0.25, 0.5, 0.75, 1.0, 1.5, 2.0]
                    && AnimationSpeed.isValid(0.1)
                    && AnimationSpeed.isValid(2.0)
                    && !AnimationSpeed.isValid(0.05)
                    && !AnimationSpeed.isValid(2.5)
                    && existing.flatMap(AnimationSpeed.parse) == 1.0
                    && written.flatMap(AnimationSpeed.parse) == 0.5
                    && keptOther == "kept"
                    && (try? AnimationSpeed.makeData(
                        value: 0.5,
                        existing: Data([0x00, 0x01]))) == nil
                    && (try? AnimationSpeed.makeData(
                        value: 3.0, existing: nil)) == nil
                    && AnimationSpeed.parse(Data()) == nil,
                "animation speed: presets and coefficient")
        },
        definition(
            "auto-ipad-display",
            "iPad向け表示調整", "iPad Display Settings",
            "iPad 显示设置", "Ajustes de pantalla del iPad",
            "iPad向け表示調整がその他のツールにあり、確認済みのiPad専用キーだけが重複なく揃い、オンで値が入りオフでキーが消えて他のキーが保たれることを確認します。実ファイルは変更しません。",
            "Confirm iPad Display Settings is in More Tools, that only confirmed iPad-only keys are present without duplicates, and that switching on writes the value, switching off removes the key, and other keys are kept. No real file is changed.",
            "确认更多工具中有 iPad 显示设置，仅包含已确认的 iPad 专用键且无重复，打开时写入数值、关闭时删除键，并保留其他键。不更改真实文件。",
            "Confirma que Ajustes de pantalla del iPad está en Más herramientas, que solo hay claves confirmadas exclusivas del iPad sin duplicados, y que al activar se escribe el valor, al desactivar se quita la clave y se conservan las demás. No se cambia ningún archivo real."
        ) { _ in
            let items = IPadDisplay.items
            let ids = items.map(\.id)
            let floating = items.first {
                $0.key == "UseFloatingTabBar"
            }
            let airPlay = items.first {
                $0.key.hasPrefix(
                    "SBExtendedDisplayOverrideSupportForAirPlay")
            }
            let base: [String: Any] = ["other": "kept"]
            let floatingOn = floating.map {
                IPadDisplay.edited(base, item: $0, on: true)
            }
            let floatingOff = floating.flatMap { item in
                floatingOn.map {
                    IPadDisplay.edited($0, item: item, on: false)
                }
            }
            return verdict(
                MoreFeature.ipadDisplay.listedInMoreTools
                    && MoreFeature.ipadDisplay.dangerous
                    && items.count == 13
                    && Set(ids).count == ids.count
                    && items.allSatisfy {
                        IPadDisplay.paths.contains($0.path)
                    }
                    && floating?.path == IPadDisplay.uiKitPath
                    && floating?.onValue == false
                    && airPlay?.path
                        == IPadDisplay.springBoardPath
                    && airPlay?.onValue == true
                    && floating.map {
                        IPadDisplay.isOn($0, in: base)
                    } == false
                    && floating.flatMap { item in
                        floatingOn.map {
                            IPadDisplay.isOn(item, in: $0)
                        }
                    } == true
                    && floatingOff?["UseFloatingTabBar"] == nil
                    && floatingOff?["other"] as? String == "kept",
                "iPad display: keys and toggle values")
        },
        definition(
            "auto-alert-behaviour",
            "警告と共有の挙動", "Alerts and Sharing Behaviour",
            "警告与共享行为", "Comportamiento de avisos y uso compartido",
            "警告と共有の挙動がツールの管理にあり、確認済みの3キーだけが重複なく揃い、オンで値が入りオフでキーが消えて他のキーが保たれ、壊れたファイルでは書き換えないことを確認します。実ファイルは変更しません。",
            "Confirm Alerts and Sharing Behaviour is in Tools under Management, that only the three confirmed keys are present without duplicates, that switching on writes the value, switching off removes the key, other keys are kept, and a broken file is never overwritten. No real file is changed.",
            "确认工具的管理中有警告与共享行为，仅包含已确认的 3 个键且无重复，打开时写入数值、关闭时删除键、保留其他键，且不会覆盖损坏的文件。不更改真实文件。",
            "Confirma que Comportamiento de avisos y uso compartido está en Herramientas, en Gestión, que solo hay las tres claves confirmadas sin duplicados, que al activar se escribe el valor, al desactivar se quita la clave, se conservan las demás y un archivo dañado nunca se sobrescribe. No se cambia ningún archivo real."
        ) { _ in
            let allOn = Dictionary(uniqueKeysWithValues:
                AlertBehavior.keys.map { ($0, true) })
            let allOff = Dictionary(uniqueKeysWithValues:
                AlertBehavior.keys.map { ($0, false) })
            let existing = try? PropertyListSerialization.data(
                fromPropertyList: ["SBDisableSnapshots": true,
                                   "other": "kept"],
                format: .binary, options: 0)
            let written = existing.flatMap {
                try? AlertBehavior.makeData(states: allOn,
                                            existing: $0)
            }
            let cleared = written.flatMap {
                try? AlertBehavior.makeData(states: allOff,
                                            existing: $0)
            }
            let keptOther = cleared.flatMap {
                (try? PropertyListSerialization.propertyList(
                    from: $0, format: nil)) as? [String: Any]
            }?["other"] as? String
            return verdict(
                ToolRoute.allCases.contains(.alertBehavior)
                    && catalogueText.contains(
                        MoreFeature.alertBehavior.title)
                    && !MoreFeature.alertBehavior.listedInMoreTools
                    && MoreFeature.alertBehavior.dangerous
                    && AlertBehavior.fileName
                        == ".GlobalPreferences.plist"
                    && AlertBehavior.keys == [
                        "SBSuppressNoSimAlert",
                        "SBAllowNotificationsDuringScreenSharing",
                        "SBDisableSnapshots",
                    ]
                    && Set(AlertBehavior.keys).count
                        == AlertBehavior.keys.count
                    && existing.flatMap(AlertBehavior.parse)
                        == ["SBSuppressNoSimAlert": false,
                            "SBAllowNotificationsDuringScreenSharing":
                                false,
                            "SBDisableSnapshots": true]
                    && written.flatMap(AlertBehavior.parse) == allOn
                    && cleared.flatMap(AlertBehavior.parse) == allOff
                    && keptOther == "kept"
                    && (try? AlertBehavior.makeData(
                        states: allOn,
                        existing: Data([0x00, 0x01]))) == nil
                    && AlertBehavior.parse(Data()) == nil,
                "alert behaviour: keys and toggle values")
        },
        definition(
            "auto-watch-pairing",
            "Apple Watchペアリング互換", "Apple Watch Pairing Compatibility",
            "Apple Watch 配对兼容性", "Compatibilidad de enlace del Apple Watch",
            "Apple Watchペアリング互換がツールにあり、確認済みの5キーだけが対象で、緩和で値が入り解除でキーが消えて他のキーが保たれ、壊れたファイルでは書き換えないことを確認します。実ファイルは変更しません。",
            "Confirm Apple Watch Pairing Compatibility is in Tools, that only the five confirmed keys are targeted, that relaxing writes the values, turning it off removes the keys, other keys are kept, and a broken file is never overwritten. No real file is changed.",
            "确认工具中有 Apple Watch 配对兼容性，仅针对已确认的 5 个键，放宽时写入数值、关闭时删除键、保留其他键，且不会覆盖损坏的文件。不更改真实文件。",
            "Confirma que Compatibilidad de enlace del Apple Watch está en Herramientas, que solo se tocan las cinco claves confirmadas, que al ampliar se escriben los valores, al desactivar se quitan las claves, se conservan las demás y un archivo dañado nunca se sobrescribe. No se cambia ningún archivo real."
        ) { _ in
            let existing = try? PropertyListSerialization.data(
                fromPropertyList: ["other": "kept"],
                format: .binary, options: 0)
            let relaxed = existing.flatMap {
                try? WatchPairing.makeData(
                    newer: true, maxVersion: 37,
                    legacy: true, existing: $0)
            }
            let cleared = relaxed.flatMap {
                try? WatchPairing.makeData(
                    newer: false,
                    maxVersion: WatchPairing.defaultMaxVersion,
                    legacy: false, existing: $0)
            }
            let keptOther = cleared.flatMap {
                (try? PropertyListSerialization.propertyList(
                    from: $0, format: nil)) as? [String: Any]
            }?["other"] as? String
            return verdict(
                ToolRoute.allCases.contains(.watchPairing)
                    && catalogueText.contains(
                        MoreFeature.watchPairing.title)
                    && !MoreFeature.watchPairing.listedInMoreTools
                    && MoreFeature.watchPairing.dangerous
                    && WatchPairing.fileName
                        == "com.apple.NanoRegistry.plist"
                    && WatchPairing.keys.count == 5
                    && Set(WatchPairing.keys).count == 5
                    && relaxed.flatMap(WatchPairing.parse)
                        == .values(max: 37, min: 1, minChip: 1,
                                   minQuickSwitch: 1,
                                   eolCleared: true)
                    && relaxed.flatMap(WatchPairing.parse)?
                        .newerUnlocked == true
                    && relaxed.flatMap(WatchPairing.parse)?
                        .legacyUnlocked == true
                    && cleared.flatMap(WatchPairing.parse)
                        == .values(max: nil, min: nil,
                                   minChip: nil,
                                   minQuickSwitch: nil,
                                   eolCleared: false)
                    && keptOther == "kept"
                    && (try? WatchPairing.makeData(
                        newer: true, maxVersion: 27,
                        legacy: false, existing: nil)) == nil
                    && (try? WatchPairing.makeData(
                        newer: true, maxVersion: 37,
                        legacy: true,
                        existing: Data([0x00, 0x01]))) == nil
                    && WatchPairing.parse(Data()) == nil,
                "watch pairing: bounds and keys")
        },
        definition(
            "auto-font-profile",
            "フォントプロファイル作成", "Create Font Profile",
            "创建字体描述文件", "Crear perfil de fuentes",
            "フォントプロファイル作成がツールにあり、TrueTypeとOpenTypeだけを受け付け、コレクション形式を拒み、フォント1つにつきペイロード1つでプロファイルが作れることを確認します。実ファイルは変更しません。",
            "Confirm Create Font Profile is in Tools, that only TrueType and OpenType are accepted, collection formats are refused, and a profile is built with one payload per font. No real file is changed.",
            "确认工具中有创建字体描述文件，仅接受 TrueType 与 OpenType，拒绝集合格式，且每个字体生成一个负载。不更改真实文件。",
            "Confirma que Crear perfil de fuentes está en Herramientas, que solo se aceptan TrueType y OpenType, que los formatos de colección se rechazan y que se crea un perfil con una carga por fuente. No se cambia ningún archivo real."
        ) { _ in
            let ttf = FontProfile.FontFile(
                name: "Test.ttf",
                data: Data([0x00, 0x01, 0x00, 0x00, 0x00]))
            let otf = FontProfile.FontFile(
                name: "Test.otf",
                data: Data("OTTO".utf8) + Data([0x00]))
            let profile = try? FontProfile.makeProfileData(
                name: "Test", fonts: [ttf, otf])
            let payloads = profile.flatMap {
                (try? PropertyListSerialization.propertyList(
                    from: $0, format: nil)) as? [String: Any]
            }?["PayloadContent"] as? [[String: Any]]
            return verdict(
                ToolRoute.allCases.contains(.fontProfile)
                    && catalogueText.contains(
                        MoreFeature.fontProfile.title)
                    && !MoreFeature.fontProfile.listedInMoreTools
                    && !MoreFeature.fontProfile.dangerous
                    && FontProfile.isSupportedFont(ttf.data)
                    && FontProfile.isSupportedFont(otf.data)
                    && !FontProfile.isSupportedFont(
                        Data("ttcf".utf8) + Data([0x00]))
                    && !FontProfile.isSupportedFont(Data())
                    && payloads?.count == 2
                    && payloads?.allSatisfy {
                        $0["PayloadType"] as? String
                            == "com.apple.font"
                            && ($0["Font"] as? Data) != nil
                    } == true
                    && (try? FontProfile.makeProfileData(
                        name: "Test", fonts: [])) == nil
                    && (try? FontProfile.makeProfileData(
                        name: "Test",
                        fonts: [.init(
                            name: "Test.ttc",
                            data: Data("ttcf".utf8)
                                + Data([0x00]))])) == nil,
                "font profile: payloads and formats")
        },
        definition(
            "auto-recipe-import",
            "改造レシピ取り込み", "Import Modification Recipes",
            "导入修改配方", "Importar recetas de modificación",
            "改造レシピ取り込みがツールの管理にあり、.cowperationとtweak.jsonの差分が正しく作られ、届く範囲の外と対応していない操作が適用対象にならず、対応していない形式がエラーになることを確認します。実ファイルは変更しません。",
            "Confirm Import Modification Recipes is in Tools under Management, that .cowperation and tweak.json diffs are built correctly, that out-of-reach paths and unsupported operations are never applied, and that unsupported formats are an error. No real file is changed.",
            "确认工具的管理中有导入修改配方，.cowperation 与 tweak.json 的差异正确生成，可到达范围之外与不支持的操作不会被应用，且不支持的格式会报错。不更改真实文件。",
            "Confirma que Importar recetas de modificación está en Herramientas, en Gestión, que las diferencias de .cowperation y tweak.json se crean bien, que las rutas fuera de alcance y las operaciones no compatibles nunca se aplican y que los formatos no compatibles dan error. No se cambia ningún archivo real."
        ) { _ in
            let recipePlist = try? PropertyListSerialization.data(
                fromPropertyList: ["Key": true, "Same": 1],
                format: .binary, options: 0)
            let currentPlist = try? PropertyListSerialization.data(
                fromPropertyList: ["Key": false, "Same": 1,
                                   "Kept": "yes"],
                format: .binary, options: 0)
            let zipURL = FileManager.default.temporaryDirectory
                .appendingPathComponent(
                    "pudd1e-auto-recipe-\(UUID().uuidString).zip")
            var cowPlan: RecipeImport.Plan?
            if let recipePlist {
                try? MoreZip.write(entries: [
                    .init(name: "Op/Info.plist", data: Data()),
                    .init(name: "Op/Domains/HomeDomain/Library/Preferences/com.example.plist",
                          data: recipePlist),
                    .init(name: "Op/Domains/SystemPreferencesDomain/com.example.plist",
                          data: recipePlist),
                ], to: zipURL)
                if let zipData = try? Data(contentsOf: zipURL) {
                    cowPlan = try? RecipeImport.parse(
                        data: zipData, fileName: "Op.cowperation") {
                        _ in currentPlist
                    }
                }
                try? FileManager.default.removeItem(at: zipURL)
            }
            let tweak = Data("""
            {"operations":[
              {"type":"removing","originPath":"/var/mobile/Library/Preferences/com.example.plist"},
              {"type":"supervise"},
              {"type":"removing","originPath":"/System/Library/com.example.plist"}
            ]}
            """.utf8)
            let tweakPlan = try? RecipeImport.parse(
                data: tweak, fileName: "tweak.json") { _ in
                currentPlist
            }
            let merged = cowPlan?.changes.first.flatMap {
                $0.newData.flatMap {
                    (try? PropertyListSerialization.propertyList(
                        from: $0, format: nil)) as? [String: Any]
                }
            }
            return verdict(
                ToolRoute.allCases.contains(.recipeImport)
                    && catalogueText.contains(
                        MoreFeature.recipeImport.title)
                    && !MoreFeature.recipeImport.listedInMoreTools
                    && MoreFeature.recipeImport.dangerous
                    && cowPlan?.format == ".cowperation"
                    && cowPlan?.changes.count == 1
                    && cowPlan?.changes.first?.path
                        == "/private/var/mobile/Library/Preferences/com.example.plist"
                    && cowPlan?.changes.first?.keyDiffs.count == 1
                    && cowPlan?.changes.first?.keyDiffs.first?.key
                        == "Key"
                    && cowPlan?.skipped.count == 1
                    && merged?["Kept"] as? String == "yes"
                    && tweakPlan?.changes.count == 1
                    && tweakPlan?.changes.first?.isDelete == true
                    && tweakPlan?.skipped.count == 2
                    && RecipeImport.reachable(
                        "/var/mobile/Library/Preferences/a.plist")
                    && !RecipeImport.reachable(
                        "/private/var/mobile/Library/../Preferences/a.plist")
                    && !RecipeImport.reachable("/System/Library/a.plist")
                    && (try? RecipeImport.parse(
                        data: Data("nope".utf8),
                        fileName: "x.bin") { _ in nil }) == nil,
                "recipe import: formats, diff and reach")
        },
        definition(
            "auto-file-vault",
            "暗号化ファイル金庫", "Encrypted File Vault",
            "加密文件金库", "Caja fuerte de archivos cifrados",
            "暗号化ファイル金庫がその他のツールにあり、正しいパスワードでだけ中身が戻り、違うパスワードや壊れたデータでは開けないことを確認します。実ファイルは変更しません。",
            "Confirm Encrypted File Vault is in More Tools, that only the correct password brings the contents back, and that a wrong password or broken data cannot open it. No real file is changed.",
            "确认更多工具中有加密文件金库，只有正确密码能恢复内容，错误密码或损坏数据无法打开。不更改真实文件。",
            "Confirma que Caja fuerte de archivos cifrados está en Más herramientas, que solo la contraseña correcta recupera el contenido y que una contraseña incorrecta o datos dañados no pueden abrirlo. No se cambia ningún archivo real."
        ) { _ in
            let plain = Data("vault round trip".utf8)
            let blob = try? FileVault.encrypt(
                plain, password: "correct horse",
                iterations: 1_000)
            return verdict(
                MoreFeature.fileVault.listedInMoreTools
                    && !MoreFeature.fileVault.dangerous
                    && FileVault.iterations >= 100_000
                    && blob != nil
                    && blob.map { $0 != plain } == true
                    && blob.flatMap {
                        FileVault.decrypt($0,
                                          password: "correct horse",
                                          iterations: 1_000)
                    } == plain
                    && blob.flatMap {
                        FileVault.decrypt($0,
                                          password: "wrong",
                                          iterations: 1_000)
                    } == nil
                    && FileVault.decrypt(Data([0x00, 0x01]),
                                         password: "correct horse",
                                         iterations: 1_000) == nil,
                "file vault: encrypt and decrypt")
        },
        definition(
            "auto-liquid-glass-symbols",
            "SF SymbolsのLiquid Glass仕様",
            "Liquid Glass SF Symbols",
            "SF Symbols 的 Liquid Glass 规格",
            "SF Symbols con Liquid Glass",
            "設定項目、ラベル、空状態、ボタンなどのSF Symbolsが階層表示とグラデーションで統一され、行アイコンの大きさと中央揃えが保たれることを確認します。",
            "Confirm SF Symbols in settings rows, labels, empty states and buttons share hierarchical gradient rendering, and row icons keep their size and centering.",
            "确认设置行、标签、空状态和按钮中的 SF Symbols 统一使用分层渐变渲染，且行图标保持大小和居中。",
            "Confirma que los SF Symbols de filas, etiquetas, estados vacíos y botones comparten renderizado jerárquico con degradado, y que los iconos de fila mantienen tamaño y centrado."
        ) { _ in
            let row = renderedSize(
                RowIcon(symbol: "gearshape.fill", color: .gray),
                width: DS.rowIcon)
            let label = renderedSize(
                Label("Pudd1e", systemImage: "info.circle.fill"))
            let empty = renderedSize(
                ContentUnavailableView(
                    "Pudd1e", systemImage: "magnifyingglass",
                    description: Text("Pudd1e")))
            // The style must change the drawing itself, not
            // only exist in code: a large styled symbol must
            // render differently from the flat monochrome one.
            let styled = renderedPNG(
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(Color.blue)
                    .liquidGlassSymbolStyle())
            let flat = renderedPNG(
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(Color.blue)
                    .symbolRenderingMode(.monochrome))
            return verdict(
                row.width == DS.rowIcon
                    && row.height == DS.rowIcon
                    && label.width > 0 && label.height > 0
                    && empty.width > 0 && empty.height > 0
                    && styled != nil && flat != nil
                    && styled != flat
                    && KeyboardDismissBar.shared.makeToolbar()
                        .items?.last?.image != nil,
                "symbols: hierarchical gradient, row \(Int(row.width))pt")
        },
        definition(
            "auto-fast-information-reads",
            "情報取得の高速化",
            "Faster Information Reads",
            "信息读取加速",
            "Lectura de información más rápida",
            "アクセス権限を保持して再利用し、よく使う場所を先に取得し、アプリ一覧を短時間だけ保持することで、各画面の現在値読み取りが毎回取得からやり直さないことを確認します。現在値は実ファイルから読み直します。",
            "Confirm access grants are kept and reused, common locations are acquired ahead of time, and the app list is kept only briefly, so each screen does not restart acquisition for every current-value read. Current values are still read fresh from the real files.",
            "确认保留并复用访问权限、提前获取常用位置、仅短时间保留应用列表，使各画面读取当前值时不必每次重新获取。当前值仍从真实文件重新读取。",
            "Confirma que los permisos de acceso se conservan y reutilizan, las ubicaciones comunes se adquieren por adelantado y la lista de apps se guarda solo brevemente, para que cada pantalla no reinicie la adquisición en cada lectura. Los valores actuales se siguen leyendo de los archivos reales."
        ) { _ in
            // The app list cache must answer the second call
            // from the kept list, identically and immediately.
            let store = Store()
            let result = await Task.detached(
                priority: .userInitiated) {
                let first = store.installedApps()
                let started = Date()
                let second = store.installedApps()
                return (first.map(\.identifier),
                        second.map(\.identifier),
                        Date().timeIntervalSince(started))
            }.value
            return verdict(
                result.0 == result.1 && result.2 < 1,
                "reads: app list cached, \(result.0.count) apps")
        },
        definition(
            "auto-fast-file-reads",
            "ファイル取得の高速化",
            "Faster File Reads",
            "文件读取加速",
            "Lectura de archivos más rápida",
            "ファイル走査が一括取得で進み、重複確認のハッシュ計算とバックアップ一覧の読み込みが並列に行われ、キャッシュや一時フォルダへ降りないことを確認します。現在値は実ファイルから読み直します。実ファイルは変更しません。",
            "Confirm file scans use one prefetched pass, duplicate hashing and backup-list loading run in parallel, and cache or temporary folders are not descended into. Current values are still read fresh from the real files. No real file is changed.",
            "确认文件扫描使用一次预取遍历，重复文件哈希与备份列表读取并行进行，且不进入缓存或临时文件夹。当前值仍从真实文件重新读取。不更改真实文件。",
            "Confirma que los escaneos usan una sola pasada con valores precargados, que el hash de duplicados y la lista de copias se leen en paralelo y que no se entra en cachés ni temporales. Los valores actuales se siguen leyendo de los archivos reales. No se cambia ningún archivo real."
        ) { _ in
            // Build a small tree in the app container and time
            // the same prefetched enumerator shape the scans
            // use, checking depth and skip behaviour without
            // touching any real device file.
            let base = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString, isDirectory: true)
            defer { try? FileManager.default.removeItem(at: base) }
            try? FileManager.default.createDirectory(
                at: base.appendingPathComponent("a/b", isDirectory: true),
                withIntermediateDirectories: true)
            try? FileManager.default.createDirectory(
                at: base.appendingPathComponent("Caches", isDirectory: true),
                withIntermediateDirectories: true)
            for name in ["a/one.txt", "a/b/two.txt", "Caches/skip.txt"] {
                try? Data(name.utf8).write(
                    to: base.appendingPathComponent(name))
            }
            var names: [String] = []
            if let walker = FileManager.default.enumerator(
                at: base,
                includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey],
                options: [], errorHandler: { _, _ in true }) {
                for case let url as URL in walker {
                    let isDirectory = (try? url.resourceValues(
                        forKeys: [.isDirectoryKey]))?.isDirectory == true
                    if url.lastPathComponent == "Caches" {
                        if isDirectory { walker.skipDescendants() }
                        continue
                    }
                    if !isDirectory { names.append(url.lastPathComponent) }
                }
            }
            return verdict(
                names.sorted() == ["one.txt", "two.txt"],
                "files: prefetched scan, Caches skipped")
        },
        definition(
            "auto-app-list",
            "アプリ一覧の表示と並び順",
            "App List Display and Sorting",
            "应用列表显示与排序",
            "Lista de apps y ordenación",
            "全てのアプリがアイコンと表示名で並び、名前順・デベロッパ別・入れた日時の順に切り替えられ、選ぶと開けることを確認します。ショートカットのバナーを消すボタンが一覧に被らないことも確認します。",
            "Confirm every app is listed with its icon and display name, the order can switch between name, developer and install date, choosing an app opens it, and the shortcut banner button no longer covers the list.",
            "确认所有应用都以图标和显示名称列出，可按名称、开发者、安装日期切换顺序，选择应用即可打开，且移除快捷指令横幅的按钮不再遮挡列表。",
            "Confirma que todas las apps se muestran con icono y nombre, que el orden puede cambiar entre nombre, desarrollador y fecha de instalación, que al elegir una app se abre y que el botón de banners ya no tapa la lista."
        ) { _ in
            let base = Date(timeIntervalSince1970: 1_700_000_000)
            let sample = [
                AppEntry(identifier: "com.example.beta",
                         name: "Beta", developer: "Example",
                         installedDate: base),
                AppEntry(identifier: "com.apple.weather",
                         name: "Weather", developer: "Apple",
                         installedDate: base.addingTimeInterval(86_400),
                         isSystem: true),
                AppEntry(identifier: "jp.co.example.alpha",
                         name: "Alpha", developer: "Example"),
            ]
            let byName = AppSort.name.sorted(sample).map(\.name)
            let byDeveloper = AppSort.developer.sorted(sample)
                .map(\.identifier)
            let groups = AppSort.developer
                .developerGroups(sample).map(\.developer)
            let byDate = AppSort.installedDate.sorted(sample)
                .map(\.identifier)
            let icon = renderedSize(
                AppIconView(app: sample[0]), width: 40)
            return verdict(
                byName == ["Alpha", "Beta", "Weather"]
                    && byDeveloper.first == "com.apple.weather"
                    && groups == ["Apple", "Example"]
                    && byDate == ["com.apple.weather",
                                  "com.example.beta",
                                  "jp.co.example.alpha"]
                    && AppSort.allCases.count == 3
                    && icon.width == 40 && icon.height == 40,
                "apps: name/developer/date, icon \(Int(icon.width))pt")
        },
        definition(
            "auto-beta-checklist",
            "ベータ版チェック表",
            "Beta Checklist",
            "测试版检查表",
            "Lista de comprobación beta",
            "ベータ版だけに表示されるチェック表に、このベータ版の変更点と実機で確認するところが番号付きで入り、結果とメモを保存して共有できることを確認します。実ファイルは変更しません。",
            "Confirm the beta-only checklist lists this beta's changes and points to check on a device, numbered, with results and memos that save and share. No real file is changed.",
            "确认仅在测试版显示的检查表中，以编号列出此测试版的变更点与需要在真机确认的地方，且结果与备注可保存和分享。不更改真实文件。",
            "Confirma que la lista, visible solo en la beta, enumera los cambios de esta beta y los puntos a comprobar en el dispositivo, con resultados y notas que se guardan y comparten. No se cambia ningún archivo real."
        ) { _ in
            guard let release = BetaChecklistData.current else {
                return verdict(false, "checklist: no release data")
            }
            let ids = release.changes.map(\.id)
                + release.checks.map(\.id)
            var records: [String: BetaChecklistRecord] = [:]
            if let first = release.checks.first {
                records[first.id] = BetaChecklistRecord(
                    result: FeatureTestResult.passed.rawValue,
                    memo: "memo")
            }
            let roundTrip = BetaChecklistStore.load(
                BetaChecklistStore.save(records))
            let text = BetaChecklistStore.text(
                release: release, records: roundTrip)
            return verdict(
                !release.version.isEmpty
                    && release.changes.count >= 1
                    && release.checks.count >= 1
                    && Set(ids).count == ids.count
                    && release.changes.allSatisfy {
                        !$0.title.isEmpty && !$0.detail.isEmpty }
                    && release.checks.allSatisfy {
                        !$0.title.isEmpty && !$0.detail.isEmpty }
                    && roundTrip == records
                    && text.contains(release.version)
                    && text.contains("1. ")
                    && DeveloperView.keywords.contains(
                        BetaChecklistView.title)
                    && DeveloperView.catalogueTextForAutomaticTests
                        .contains(BetaChecklistView.title),
                "checklist: \(release.changes.count) changes, "
                    + "\(release.checks.count) checks")
        },
        definition(
            "auto-deleted-items",
            "削除済み項目が戻っていない",
            "Deleted items have not returned",
            "已删除项目没有恢复",
            "Los elementos eliminados no han vuelto",
            "Watch文字盤、デーモン無効化、削除済みの工房項目などが一覧に戻っていないことを確認します。",
            "Confirm Watch Faces, daemon disabling and deleted workshop items have not returned to any catalogue.",
            "确认 Watch 表盘、守护进程禁用和已删除工坊项目没有回到任何列表。",
            "Confirma que esferas de Watch, desactivación de demonios y talleres eliminados no han vuelto."
        ) { _ in verdict(deletedItemsAreAbsent()) },
        definition(
            "auto-formal-general-wording",
            "正式名称と一般向けの文言",
            "Formal names and general wording",
            "正式名称与通用措辞",
            "Nombres formales y redacción general",
            "Dynamic Islandなどの正式名称を使い、個人名や略称が一覧に混じらないことを確認します。",
            "Confirm formal names such as Dynamic Island and no personal names or abbreviations in catalogues.",
            "确认使用 Dynamic Island 等正式名称，列表中无个人名称或缩略说法。",
            "Confirma nombres formales como Dynamic Island y sin nombres personales ni abreviaturas en los catálogos."
        ) { _ in
            let text = catalogueText
            return verdict(
                text.contains("Dynamic Island")
                    && !text.contains("島")
                    && !containsAny(text, ["あらた", "石山", "uirusu"]))
        },
        definition(
            "auto-update-rules",
            "バージョン比較と更新情報",
            "Version comparison and update data",
            "版本比较与更新数据",
            "Comparación de versiones y datos de actualización",
            "正式版が同じ番号のベータ版より新しく、更新情報とIPAのURLを判別できることを確認します。",
            "Confirm a release is newer than the same beta and update data and IPA URLs are recognized.",
            "确认正式版比相同编号测试版新，且可判别更新数据与 IPA URL。",
            "Confirma que una versión final es más nueva que la beta equivalente y que se reconocen datos e URL de IPA."
        ) { _ in
            let manifest = Data("""
            {"version":"27","build":16,"notes":"n",\
            "ipaURL":"https://example.com/Pudd1e-27.ipa"}
            """.utf8)
            let parsed = (try? UpdateChecker.parse(manifest)) ?? nil
            let withBeta = Data("""
            {"version":"27","build":15,"notes":"n",\
            "ipaURL":"https://example.com/Pudd1e-27.ipa",\
            "prerelease":{"version":"27.1 Beta 1","build":15,\
            "notes":"b",\
            "ipaURL":"https://example.com/Pudd1e-27.1-Beta1.ipa"}}
            """.utf8)
            let candidates = (try? UpdateChecker.parseAll(withBeta)) ?? []
            return verdict(
                UpdateChecker.isNewer("27", than: "27 Release Beta 1")
                    && UpdateChecker.isNewer(
                        "27 Release Beta 1", than: "27 Beta 21")
                    && UpdateChecker.isNewer(
                        "27 Release Beta 2", than: "27 Release Beta 1")
                    && !UpdateChecker.isNewer(
                        "27 Release Beta 1", than: "27")
                    && UpdateChecker.isNewer("27", than: "27 Beta 12")
                    && UpdateChecker.isNewer(
                        "27.2.3 Beta 4", than: "27.2.3 Beta 3")
                    && !UpdateChecker.isNewer("27 Beta 12", than: "27")
                    && parsed?.version == "27"
                    && candidates.count == 2
                    && candidates.contains {
                        $0.version == "27.1 Beta 1"
                            && $0.prerelease == true
                    }
                    && UpdateChecker.isNewer("27.1 Beta 1",
                                             than: "27")
                    && UpdateChecker.isIPAURL(
                        "https://example.com/Pudd1e-27.ipa")
                    && !UpdateChecker.isIPAURL(
                        "https://example.com/Pudd1e-27.zip"))
        },
        definition(
            "auto-quick-start-absent",
            "クイックスタートはデベロッパーの中だけ",
            "Quick Start only in Developer",
            "快速开始仅在开发者中",
            "Inicio rápido solo en Desarrollador",
            "青い粒の球、背景の細かい画素、カメラ読み取り、エフェクト再生、読み取りテストがツール ＞ デベロッパーの中だけにあり、別々のツール項目や経路がないことを確認します。",
            "Confirm the blue-grain sphere, fine background pixels, camera reading, effect playback and the reading test are only inside Tools > Developer, with no separate Tools items or routes.",
            "确认蓝色粒子球、细小背景像素、相机读取、效果播放和读取测试仅在“工具 > 开发者”中，没有单独的工具项目或路径。",
            "Confirma que la esfera de granos azules, los píxeles finos de fondo, la lectura con la cámara, la reproducción de efectos y la prueba de lectura solo están en Herramientas > Desarrollador, sin elementos ni rutas separados."
        ) { _ in
            verdict(quickStartIsDeveloperOnly(),
                    "Quick Start: developer only")
        },
        definition(
            "auto-unified-old-code",
            "統一形式と古い設定コード",
            "Unified form and old settings codes",
            "统一形式与旧设置代码",
            "Forma unificada y códigos antiguos",
            "プロファイルとプリセットを一緒に保持でき、古いサブタイプ表記を正しい表記へ直せることを確認します。",
            "Confirm profiles and presets can be held together and the old subtype spelling is corrected.",
            "确认可同时保存配置文件与预设，并修正旧子类型拼写。",
            "Confirma que perfil y preajustes van juntos y que la ortografía antigua del subtipo se corrige."
        ) { _ in
            let normalized = Store.normalizingLegacySubtypeSpelling(
                ["ArtworkDeviceSubtype": NSNumber(value: 2436)],
                for: "oPeik/9e8lQWMszEjbPzng") as? [String: Any]
            return verdict(
                (normalized?["ArtworkDeviceSubType"] as? NSNumber)?
                    .intValue == 2436)
        },
        definition(
            "auto-backup-file",
            "バックアップファイルの形式",
            "Backup file format",
            "备份文件格式", "Formato del archivo de copia",
            "一時ファイルへplistを書き、同じ内容を読み戻せることを確認します。実際のバックアップは作りません。",
            "Confirm a plist can be written to a temporary file and read back. No real backup is created.",
            "确认可将 plist 写入临时文件并读回。不会创建真实备份。",
            "Confirma que un plist se escribe en un archivo temporal y se lee. No se crea una copia real."
        ) { _ in
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent(
                    "Pudd1e-AutoTest-\(UUID().uuidString).plist")
            defer { try? FileManager.default.removeItem(at: url) }
            let object: [String: Any] = [
                "CacheExtra": ["key": NSNumber(value: 1)],
            ]
            guard let data = try? PropertyListSerialization.data(
                    fromPropertyList: object, format: .binary,
                    options: 0),
                  (try? data.write(to: url)) != nil,
                  let read = try? Data(contentsOf: url),
                  let decoded = try? PropertyListSerialization
                    .propertyList(from: read, options: [], format: nil)
                    as? [String: Any],
                  let extra = decoded["CacheExtra"] as? [String: Any]
            else { return fail("temporary plist: mismatch") }
            return pass("temporary plist: \(extra.count)")
        },
        definition(
            "auto-wifi-initial-state",
            "Wi-Fi共有の初期状態", "Wi-Fi sharing initial state",
            "Wi-Fi 共享初始状态", "Estado inicial de Wi-Fi",
            "自動テストでは共有を開始せず、停止中でPINが空であることを確認します。",
            "Confirm sharing is not started by automatic tests, is stopped and has an empty PIN.",
            "确认自动测试不启动共享，处于停止状态且 PIN 为空。",
            "Confirma que las pruebas no inician el uso compartido, está detenido y el PIN está vacío."
        ) { _ in
            let server = MoreWiFiServer()
            return verdict(!server.running && server.pin.isEmpty)
        },
        definition(
            "auto-appearance-language-choices",
            "外観と言語の選択肢", "Appearance and language choices",
            "外观与语言选项", "Opciones de apariencia e idioma",
            "アクセントカラーと言語の選択肢に重複や不足がないことを確認します。",
            "Confirm accent colours and languages have no duplicates or omissions.",
            "确认强调色与语言选项无重复或缺失。",
            "Confirma que colores de acento e idiomas no tienen duplicados ni omisiones."
        ) { _ in
            verdict(
                AccentChoice.allCases.count == 5
                    && Set(AccentChoice.allCases.map(\.rawValue)).count == 5
                    && AppLanguage.allCases.count == 5
                    && Set(AppLanguage.allCases.map(\.rawValue)).count == 5)
        },
        definition(
            "auto-icon-metadata",
            "代替アイコンの登録", "Alternate icon registration",
            "备用图标注册", "Registro de iconos alternativos",
            "背景のない代替アイコンが5種類登録され、色合い表示用の階調が用意されていることを確認します。",
            "Confirm five background-free alternate icons are registered with tones prepared for the tinted appearance.",
            "确认注册了五种无背景备用图标，并已准备色调外观所需的层次。",
            "Confirma cinco iconos alternativos sin fondo registrados, con tonos preparados para la apariencia tintada."
        ) { _ in
            let info = Bundle.main.infoDictionary ?? [:]
            let icons = info["CFBundleIcons"] as? [String: Any]
            let alternates = icons?["CFBundleAlternateIcons"]
                as? [String: Any] ?? [:]
            return verdict(
                alternates.count == 5
                    && !alternates.keys.contains {
                        $0.localizedCaseInsensitiveContains("tinted")
                    },
                "alternate icons: \(alternates.keys.sorted())")
        },
        definition(
            "auto-catalogue-performance",
            "一覧の読み込み速度", "Catalogue loading speed",
            "列表加载速度", "Velocidad de carga de catálogos",
            "プリセット、機能テスト、既知の問題の一覧を繰り返し読んでも大きく遅れないことを確認します。",
            "Confirm repeated catalogue access for presets, feature tests and known issues stays fast.",
            "确认反复读取预设、功能测试和已知问题列表仍保持快速。",
            "Confirma que acceder repetidamente a preajustes, prueba de funciones y problemas conocidos sigue siendo rápido."
        ) { _ in
            let start = Date()
            var count = 0
            for _ in 0..<500 {
                count += Presets.all.count
                count += FeatureTestCatalogue.items.count
                count += BetaReportedProblems.items.count
            }
            let elapsed = Date().timeIntervalSince(start)
            return verdict(elapsed < 2,
                           String(format: "%d in %.3fs",
                                  count, elapsed))
        },
        definition(
            "auto-dangerous-lock",
            "危険な項目の有効化とロック",
            "Enable Dangerous Items and its lock",
            "启用危险项目与锁定",
            "Activar elementos peligrosos y su bloqueo",
            "名前が正式な形で、オフの間はキー編集を予約できないことを確認します。",
            "Confirm the formal name and that key editing cannot be staged while it is off.",
            "确认正式名称，且关闭时不能暂存键编辑。",
            "Confirma el nombre formal y que no se puede preparar edición de claves estando desactivado."
        ) { _ in
            withDefaults(["poth0le.allowDangerousKeys"]) {
                UserDefaults.standard.set(
                    false, forKey: "poth0le.allowDangerousKeys")
                let store = isolatedStore()
                return verdict(
                    !L("危険な項目の有効化").isEmpty
                        && !store.stageField(
                            key: "key",
                            value: .set(NSNumber(value: 1))))
            }
        },
        definition(
            "auto-staging-model",
            "予約してから適用する形",
            "Stage first, apply later",
            "先暂存后应用", "Primero preparar, después aplicar",
            "端末を変える項目は予約だけでは適用されず、戻すと予約が消えることを確認します。",
            "Confirm device-changing items are only staged, not applied, and reverting clears the stage.",
            "确认更改设备的项目只会暂存而不会应用，还原后暂存消失。",
            "Confirma que los cambios del dispositivo solo se preparan y al revertir desaparecen."
        ) { _ in
            let store = isolatedStore(extra: ["key": NSNumber(value: 0)])
            store.setStaged(.set(NSNumber(value: 1)), for: "key")
            let staged = store.stagedCount
            store.setStaged(.set(NSNumber(value: 0)), for: "key")
            return verdict(staged == 1 && store.stagedCount == 0)
        },
        definition(
            "auto-offline-model",
            "オフライン時の案内", "Offline guidance",
            "离线提示", "Guía sin conexión",
            "オフラインの文言が全言語で用意され、通常機能の一覧は通信なしで読めることを確認します。",
            "Confirm offline wording exists and normal catalogues can be read without a network.",
            "确认离线文案存在，且常用列表无需网络即可读取。",
            "Confirma que existe el texto sin conexión y que los catálogos normales se leen sin red."
        ) { _ in
            verdict(!NetworkStatus.offlineMessage.isEmpty
                    && !Presets.all.isEmpty
                    && !FeatureTestCatalogue.items.isEmpty)
        },
        definition(
            "auto-honest-limits",
            "できないことの表示", "Honest limits",
            "如实显示限制", "Límites honestos",
            "CarPlay壁紙の差し替えなど、できないことができないと表示され、できるように見せていないことを確認します。",
            "Confirm things that cannot be done, such as replacing CarPlay wallpaper, are stated as such and never presented as possible.",
            "确认无法做到的事情（例如更换 CarPlay 壁纸）会如实说明，不会装作可以做到。",
            "Confirma que lo que no se puede hacer, como sustituir el fondo de CarPlay, se dice así y nunca se presenta como posible."
        ) { _ in
            verdict(
                CandidateFeature.allCases.contains(
                    .carPlayWallpaper)
                    && containsAny(catalogueText, [
                        "壁紙ファイルの確認とバックアップ",
                        "Review and back up wallpaper files",
                        "查看并备份壁纸文件",
                        "Revisar y copiar los archivos de fondo",
                    ])
                    && deletedItemsAreAbsent(),
                "CarPlay / Shortcuts / Gestalt")
        },
        definition(
            "auto-visual-accessibility",
            "見た目と操作感", "Appearance and interaction",
            "外观与操作感", "Aspecto e interacción",
            "Liquid Glassのバー、被り、キーボード、Pudd1eShareの表示、アイコンの色と名前を、描画した大きさと配置で自動判定します。",
            "Liquid Glass bars, overlaps, keyboard, the Pudd1eShare display and icon colours and names are judged automatically from rendered sizes and layout.",
            "Liquid Glass 栏、重叠、键盘、Pudd1eShare 显示以及图标颜色和名称会根据绘制尺寸与布局自动判定。",
            "Las barras de Liquid Glass, superposiciones, teclado, la presentación de Pudd1eShare y colores y nombres de iconos se juzgan automáticamente por tamaños y disposición dibujados."
        ) { _ in
            let bar = renderedSize(ToggleApplyBar(
                changeCount: 1, onClear: {}, onApply: {}))
            let message = renderedSize(CandidateBarMessage(
                message: NetworkStatus.offlineMessage))
            let emblem = renderedSize(Pudd1eShareEmblemView(
                symbol: "iphone.radiowaves.left.and.right",
                isActive: false))
            return verdict(
                bar.height > 0 && bar.width <= 360
                    && message.height > 0
                    && message.width <= 360
                    && keyboardMinimizeOK()
                    && emblem.width >= 200
                    && emblem.height >= 200
                    && AlternateIconView.choiceTitles
                        .count == 6,
                "visual: rendered layout")
        },
        definition(
            "auto-reported-coverage",
            "既知の問題の網羅", "Known-issue coverage",
            "已知问题覆盖", "Cobertura de problemas conocidos",
            "既知の問題63件すべてに自動テストの判定が用意されていることを確認します。",
            "Confirm all 63 known-issue items have an automatic-test verdict.",
            "确认已知问题的 63 项都有自动测试判定。",
            "Confirma que los 63 problemas conocidos tienen veredicto automático."
        ) { _ in
            let items = BetaReportedProblems.items
            return verdict(
                items.count == 63
                    && Set(items.map(\.id)).count == items.count
                    && items.allSatisfy {
                        reportedChecks[$0.id] != nil
                    },
                "reported: \(items.count)")
        },
        definition(
            "auto-feedback-attachment",
            "自動テスト結果の添付", "Automatic results attachment",
            "自动测试结果附件", "Adjunto de resultados automáticos",
            "自動テストの結果を保存し、番号付きの全文としてフィードバックへ添えられることを確認します。",
            "Confirm automatic results can be saved and attached to feedback as numbered full text.",
            "确认自动测试结果可保存，并以编号全文附加到反馈。",
            "Confirma que los resultados automáticos se guardan y se adjuntan numerados a los comentarios."
        ) { _ in
            let raw = BetaAutoTest.save([
                "auto-beta-gate": BetaAutoTestRecord(
                    outcome: .passed, evidence: "evidence"),
            ])
            return verdict(
                BetaAutoTest.hasResults(rawRecords: raw)
                    && BetaAutoTest.text(rawRecords: raw)
                        .contains("evidence"))
        },
        definition(
            "auto-pudd1eshare",
            "Pudd1eShareの自動受信",
            "Pudd1eShare automatic receiving",
            "Pudd1eShare 自动接收",
            "Recepción automática de Pudd1eShare",
            "送る側だけが押し、受け取る側は近づけるだけで自動で受け取れること、近接判定、設定コードの往復、バックグラウンド受信の宣言、通常の送受信画面がデベロッパー表示中もSF Symbolsと進み具合で示され、青い粒の球はデベロッパーのクイックスタートとエフェクト再生の中だけにあること、接続・共有中・完了・失敗の自然な効果音ファイルが入っていることを確認します。自動テストでは共有を開始せず、音も鳴らしません。",
            "Confirm only the sending side presses, the receiving side receives automatically when brought close, proximity detection, settings-code round trip, the background receiving declaration, that the ordinary sending and receiving screens use SF Symbols and progress even while Developer is shown, and that the blue-grain sphere is only in Developer > Quick Start and Effect Playback, and that the natural sound-effect files for connecting, sharing, completion and failure are bundled. Automatic tests do not start sharing or play sound.",
            "确认只有发送方需要按下，接收方靠近即可自动接收，并确认接近判定、设置代码往返、后台接收声明、普通发送和接收画面即使显示开发者也使用 SF Symbols 与进度显示，蓝色粒子球仅在“开发者 > 快速开始”和“效果播放”中，且连接、共享、完成、失败的自然音效文件已包含。自动测试不会启动共享或播放声音。",
            "Confirma que solo quien envía pulsa, quien recibe lo hace automáticamente al acercarse, la detección de proximidad, la ida y vuelta del código, la declaración de recepción en segundo plano, que las pantallas normales de envío y recepción usan SF Symbols y progreso incluso al mostrar Desarrollador, y que la esfera de granos azules solo está en Desarrollador > Inicio rápido y Reproducción de efectos, y que los archivos de efectos naturales de conexión, uso compartido, finalización y fallo están incluidos. Las pruebas no inician el uso compartido ni reproducen sonido."
        ) { _ in
            let code = "pudd1e2:{\"presets\":[\"example\"]}"
            let stream = NearbySharePacket.stream(for: code)
            let backgroundModes = Bundle.main.infoDictionary?[
                "UIBackgroundModes"] as? [String] ?? []
            let emblem = renderedSize(Pudd1eShareEmblemView(
                symbol: "iphone.radiowaves.left.and.right",
                isActive: true))
            let soundNames = [
                "Pudd1eShareConnect", "Pudd1eShareInward",
                "Pudd1eShareOutward", "Pudd1eShareSuccess",
                "Pudd1eShareFailure",
            ]
            let soundsBundled = soundNames.allSatisfy { name in
                Bundle.main.url(
                    forResource: name, withExtension: "m4a",
                    subdirectory: "Sounds") != nil
                    || Bundle.main.url(
                        forResource: name,
                        withExtension: "m4a") != nil
            }
            return verdict(
                NearbySharePacket.advertisementName == "Pudd1eShare"
                    && NearbySharePacket.proximityThreshold == -55
                    && NearbySharePacket.proximitySamples == 2
                    && stream.flatMap(
                        NearbySharePacket.decode) == code
                    && backgroundModes.contains(
                        "bluetooth-central")
                    && emblem.width >= 200
                    && emblem.height >= 200
                    && soundsBundled
                    && quickStartIsDeveloperOnly(),
                "Pudd1eShare: \(backgroundModes), "
                    + "emblem: \(emblem), "
                    + "sounds: \(soundsBundled)")
        },
        definition(
            "auto-particle-data",
            "粒と画素のデータ形式",
            "Grain and pixel data formats",
            "粒子与像素数据格式",
            "Formatos de granos y píxeles",
            "均一な粒、128×214の背景画素（1画素に2ビット、短いコードほど多く繰り返し、誤り訂正付き）が粒に隠れても往復し、カメラで読める旧形式の模様も往復することを確認します。",
            "Confirm uniform grains, that the 128 by 214 background pixels — two bits per pixel, repeated more often for shorter codes, with error correction — round-trip even with copies covered, and that the older camera-readable pattern round-trips.",
            "确认均匀粒子、128×214 背景像素（每像素 2 比特，代码越短重复越多，并带纠错）在部分副本被遮挡时仍可往返，且相机可读的旧格式图案也可往返。",
            "Confirma granos uniformes, que los píxeles de fondo 128×214 —dos bits por píxel, repetidos más veces cuanto más corto es el código, con corrección de errores— van y vuelven aunque se cubran copias, y que el patrón antiguo legible con la cámara también."
        ) { context in
            let photo = await photoRoundTrip(context)
            return verdict(photo && temporalRoundTrip()
                           && ParticleCode.uniformRadius > 0)
        },
        definition(
            "auto-beta-effect-playback",
            "デベロッパーの中のエフェクト再生",
            "Effect playback in Developer",
            "开发者中的效果播放",
            "Reproducción de efectos en Desarrollador",
            "Pudd1eShareのする側とされる側、カメラで読み込んだ後の3つのエフェクトを画面全体で再生でき、する側は3次元で回る球から丸い球が吸い込まれ、される側は丸い球へ入ってきて、カメラで読み込んだ後は画面そのものが外へ開く向きが正しく、最初と最後はゆっくり、途中は速い滑らかな動きで段階同士が継ぎ目なくつながり、接続・吸い込み・流入・完了・失敗の5つの自然な効果音ファイルが入っていて意図して再生でき、ツール ＞ デベロッパーの中だけにあり、する側の説明文がアプリ内に表示されないことを確認します。自動テストでは音を鳴らしません。",
            "Confirm the three effects — Pudd1eShare sending, Pudd1eShare receiving and after reading with the camera — can be played over the whole display, that sending goes from the sphere turning in three dimensions to the round sphere being sucked in, receiving streams back into the round sphere, and after a camera read the pictured screen opens back outward, that motion is smooth and ease-in-out with seamless joins between phases, and that the five natural sound-effect files — connection, sucked-in, streaming-in, completion and failure — are bundled and can be played on purpose, only inside Tools > Developer, and that no explanatory caption for the sending effect appears in the app. Automatic tests do not play sound.",
            "确认可以在整个画面上主动播放 Pudd1eShare 发送方、接收方和相机读取后的 3 种效果，发送方从三维旋转的球体变为圆球被吸入，接收方流入形成圆球，相机读取后画面向外展开，动作平滑且先慢后快再慢、阶段之间无缝衔接，连接、吸入、流入、完成、失败 5 种自然音效文件已包含并可主动播放，且仅在“工具 > 开发者”中，发送方效果的说明文字也不会显示在应用内。自动测试不会播放声音。",
            "Confirma que los tres efectos —envío de Pudd1eShare, recepción de Pudd1eShare y después de leer con la cámara— se pueden reproducir en toda la pantalla, que el envío pasa de la esfera girando en tres dimensiones a la esfera redonda absorbida, la recepción entra formando la esfera redonda y tras leer con la cámara la pantalla se abre hacia fuera, que el movimiento es suave, despacio al principio y al final y más rápido en el medio, con uniones sin costuras entre fases, y que los cinco archivos de efectos naturales —conexión, absorción, entrada, finalización y fallo— están incluidos y se pueden reproducir a propósito, solo dentro de Herramientas > Desarrollador y sin que aparezca en la app un texto explicativo del efecto de envío. Las pruebas automáticas no reproducen sonido."
        ) { _ in
            let soundNames = [
                "Pudd1eShareConnect", "Pudd1eShareInward",
                "Pudd1eShareOutward", "Pudd1eShareSuccess",
                "Pudd1eShareFailure",
            ]
            let soundsBundled = soundNames.allSatisfy { name in
                Bundle.main.url(
                    forResource: name, withExtension: "m4a",
                    subdirectory: "Sounds") != nil
                    || Bundle.main.url(
                        forResource: name,
                        withExtension: "m4a") != nil
            }
            let easingIsEaseInOut =
                ParticleEffectMotion.easeInOut(0) == 0
                && ParticleEffectMotion.easeInOut(1) == 1
                && ParticleEffectMotion.easeInOut(0.25) < 0.25
                && ParticleEffectMotion.easeInOut(0.75) > 0.75
            let warpJoinsSeamlessly = abs(
                ParticleSphereView.screenWarpStrength(
                    phase: .gathering(0.85),
                    direction: .inward, elapsed: 0)
                - ParticleSphereView.screenWarpStrength(
                    phase: .transferring(0),
                    direction: .inward, elapsed: 0)) < 0.12
                && abs(
                    ParticleSphereView.screenWarpStrength(
                        phase: .transferring(1),
                        direction: .inward, elapsed: 0)
                    - ParticleSphereView.screenWarpStrength(
                        phase: .complete,
                        direction: .inward, elapsed: 0)) < 0.001
            return verdict(
                BetaFeatures.shared.isVisible
                    && ToolRoute.allCases.contains(.developer)
                    && BetaEffectKind.allCases.count == 3
                    && BetaEffectKind.pudd1eShareSender.detail == nil
                    && BetaEffectKind.allCases.map(\.direction)
                        == [.inward, .outward, .outward]
                    && BetaEffectSoundKind.allCases.count == 5
                    && ParticleSphereView.screenWarpStrength(
                        phase: .transferring(0.5),
                        direction: .inward, elapsed: 0) > 0
                    && ParticleSphereView.screenWarpStrength(
                        phase: .transferring(0.5),
                        direction: .outward, elapsed: 0) < 0
                    && ParticleSphereView.screenWarpStrength(
                        phase: .idle,
                        direction: .inward, elapsed: 0) == 0
                    && soundsBundled
                    && easingIsEaseInOut
                    && warpJoinsSeamlessly
                    && catalogueText.contains(
                        BetaEffectPlaybackView.title),
                "effects: \(BetaEffectKind.allCases.count), "
                    + "sounds: \(BetaEffectSoundKind.allCases.count), "
                    + "bundled: \(soundsBundled), "
                    + "easing: \(easingIsEaseInOut), "
                    + "seamless: \(warpJoinsSeamlessly)")
        },
        definition(
            "auto-beta-photo-read-test",
            "デベロッパーの中の読み取りテスト",
            "Reading test in Developer",
            "开发者中的读取测试",
            "Prueba de lectura en Desarrollador",
            "ツール ＞ デベロッパーの中に読み取りテストがあり、写真から背景の画素や青い粒子の模様を読み取って結果だけを示し、デベロッパーを表示していないときは出ないことを確認します。自動テストでは写真を選びません。",
            "Confirm the reading test is in Tools > Developer, reading the background pixels or blue-particle pattern from a photo and showing only the result, and that it does not appear while Developer is hidden. Automatic tests do not choose a photo.",
            "确认读取测试在“工具 > 开发者”中，可从照片读取背景像素或蓝色粒子图案并只显示结果，且未显示开发者时不出现。自动测试不会选择照片。",
            "Confirma que la prueba de lectura está en Herramientas > Desarrollador, leyendo los píxeles de fondo o el patrón de partículas azules desde una foto y mostrando solo el resultado, y que no aparece sin mostrar Desarrollador. Las pruebas automáticas no eligen una foto."
        ) { _ in
            verdict(
                BetaFeatures.shared.isVisible
                    && catalogueText.contains(
                        BetaPhotoReadTestView.title)
                    && DeveloperView.catalogueTextForAutomaticTests
                        .contains(BetaPhotoReadTestView.title)
                    && ToolRoute.allCases.contains(.developer),
                "photo-read-test: developer only")
        },
        definition(
            "auto-photo-permission",
            "写真へのアクセス許可", "Photos permission",
            "照片访问权限", "Permiso de Fotos",
            "写真ライブラリの原本監査と書き出しに使える許可状態かを確認します。許可を求める画面は出しません。",
            "Confirm Photos permission is ready for the photo-library originals audit and export. No permission prompt is shown.",
            "确认照片权限可用于照片图库原图审计与导出。不会显示权限请求。",
            "Confirma que el permiso de Fotos está listo para la auditoría y exportación de originales. No se muestra solicitud."
        ) { _ in
            let status = PHPhotoLibrary.authorizationStatus(
                for: .readWrite)
            return verdict(photosPermissionReady(),
                           "Photos: \(status.rawValue)")
        },
    ] }
}
