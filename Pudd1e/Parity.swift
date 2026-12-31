// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — parity tools researched against GestaltX, Erosion,
// WorkTweaks, Facet, ForceDuo, GoldenNugget Mobile, SideStore,
// AltLoad, Feather and LiveContainer (all referenced projects keep
// their own licenses; this file is original code).
//
// Honest scope: Pudd1e itself does not sign IPAs with an Apple ID,
// pair with the device, call installation_proxy, disable daemons,
// or run guest apps in a container.
// Those need a native signing/pairing stack (AltLoad/SideStore),
// a minimuxer-style transport (GoldenNugget Mobile), or a guest
// runtime (LiveContainer). What is implemented here is everything
// that can be done on-device without that stack: IPA/source
// library and inspection, hand-off to installers, App ID tracking,
// profile/pairing inspection, daemon selection export, device
// spoofing presets, and re-sign reminders.
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import UserNotifications

// MARK: - Provisioning profile inspection

struct ProfileInfo {
    var name = ""
    var team = ""
    var appID = ""
    var expiration: Date?
    var creation: Date?
    var devices = 0
    var entitlements: [String] = []
}

enum ProfileParser {
    static func parse(_ data: Data) -> ProfileInfo? {
        // A .mobileprovision is a CMS blob wrapping an XML plist.
        guard let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8)) else { return nil }
        let plistData = data[start.lowerBound..<end.upperBound]
        guard let object = try? PropertyListSerialization.propertyList(
                from: plistData, options: [], format: nil),
              let dict = object as? [String: Any] else { return nil }
        var info = ProfileInfo()
        info.name = dict["Name"] as? String ?? ""
        info.team = (dict["TeamName"] as? String)
            ?? (dict["TeamIdentifier"] as? [String])?.first ?? ""
        info.expiration = dict["ExpirationDate"] as? Date
        info.creation = dict["CreationDate"] as? Date
        info.devices = (dict["ProvisionedDevices"] as? [Any])?.count ?? 0
        if let entitlements = dict["Entitlements"] as? [String: Any] {
            info.appID = entitlements["application-identifier"] as? String ?? ""
            info.entitlements = entitlements.keys.sorted()
        }
        return info
    }

    static func ownProfile() -> ProfileInfo? {
        guard let url = Bundle.main.url(forResource: "embedded",
                                        withExtension: "mobileprovision"),
              let data = try? Data(contentsOf: url) else { return nil }
        return parse(data)
    }
}

// MARK: - Daemon selection export

struct DaemonPlanView: View {
    // One combined screen: catalog explanations + selection export.
    // Toggling a daemon immediately reveals the next step in a
    // floating apply bar pinned above the tab bar (the same shape
    // as the preset ApplyBar), so applying never means scrolling
    // to the bottom of the list or hunting for an export button.
    // Pudd1e cannot disable daemons directly, so "apply" exports
    // the selection and opens the share sheet in one flow, handing
    // the plist to a pairing tool such as GoldenNugget Mobile.
    private let daemons: [(String, String, String, Bool)] = [
        ("com.apple.otad", "OTAd", L("iOSアップデートの確認・ダウンロード。止めるとアップデート通知が来なくなります。"), true),
        ("com.apple.tipsd", "Tipsd", L("「ヒント」アプリの通知。止めても実害はほぼありません。"), true),
        ("com.apple.gamecenter", "Game Center", L("Game Centerの常駐処理。使わない人には不要です。"), true),
        ("com.apple.ScreenTimeAgent", L("スクリーンタイム"), L("スクリーンタイムの集計・制限。"), true),
        ("com.apple.spotlight", "Spotlight", L("検索インデックス作成。止めると検索が古くなります。"), true),
        ("com.apple.UsageTrackingAgent", "UsageTrackingAgent", L("利用状況の追跡。"), true),
        ("com.apple.crashreport", L("クラッシュレポート"), L("ログ・ダンプ・クラッシュレポートの収集。"), true),
        ("com.apple.healthd", "HealthKit", L("ヘルスケアデータの常駐処理。"), true),
        ("com.apple.airprint", "AirPrint", L("AirPrint関連。"), true),
        ("com.apple.passbook", "PassBook / Wallet", L("Wallet関連。止めるとApple Payに影響することがあります。"), true),
        ("com.apple.atwakeup", "ATWAKEUP", L("定期的な起動処理。"), true),
        ("com.apple.vpn", "VPN", L("VPN関連の常駐処理。"), true),
    ]
    @State private var selected: Set<String> = [] {
        didSet { exportURL = nil }
    }
    @State private var exportURL: URL?
    @State private var previousExportURL: URL?
    @State private var query = ""
    @State private var confirmingApply = false
    @State private var confirmingClear = false
    @State private var showingSelection = false
    @State private var sharingExport = false
    @State private var exportFailed = false

    var body: some View {
        List {
            Section {
                ForEach(daemons.filter {
                    query.isEmpty || $0.1.localizedCaseInsensitiveContains(query)
                    || $0.2.localizedCaseInsensitiveContains(query)
                }, id: \.0) { daemon in
                    HStack(spacing: DS.rowSpacing) {
                        VStack(alignment: .leading, spacing: DS.textSpacing) {
                            Text(daemon.1).lineLimit(1)
                            Text(daemon.2)
                                .font(.footnote).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .layoutPriority(1)
                        Toggle(daemon.1, isOn: Binding(
                            get: { selected.contains(daemon.0) },
                            set: { on in
                                if on { selected.insert(daemon.0) }
                                else { selected.remove(daemon.0) }
                            }))
                            .labelsHidden().fixedSize()
                            .accessibilityLabel(daemon.1)
                    }
                }
            } header: {
                Text(L("無効化したいデーモン"))
            } footer: {
                Text(CL("無効化したいデーモンをオンにして、下の「適用する」を押してください。Pudd1eではデーモンを直接無効化できないため、選択をplistとして書き出し、GoldenNugget Mobileなどの対応ツールへ渡します。",
                        "Turn on the daemons you want to disable, then tap Apply below. Pudd1e cannot disable daemons directly, so your selection is exported as a plist and handed to a compatible tool such as GoldenNugget Mobile.",
                        "打开要停用的守护进程，然后点按下方的“应用”。Pudd1e 无法直接停用守护进程，因此会将选择导出为 plist，并交给 GoldenNugget Mobile 等兼容工具。",
                        "Activa los demonios que quieras desactivar y toca Aplicar abajo. Pudd1e no puede desactivarlos directamente, así que tu selección se exporta como plist y se entrega a una herramienta compatible como GoldenNugget Mobile."))
            }
            if exportURL != nil || previousExportURL != nil {
                Section {
                    if let exportURL = exportURL {
                        Label(CL("書き出しました。対応ツールで開くと適用されます。",
                                 "Exported. Open it in a compatible tool to apply.",
                                 "已导出。在兼容工具中打开即可应用。",
                                 "Exportado. Ábrelo en una herramienta compatible para aplicarlo."),
                              systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        ShareLink(item: exportURL) {
                            Label(CL("もう一度共有する", "Share Again",
                                     "再次分享", "Compartir de nuevo"),
                                  systemImage: "square.and.arrow.up")
                        }
                    }
                    if previousExportURL != nil {
                        Button {
                            restorePreviousSelection()
                        } label: {
                            Label(CL("前の選択に戻す", "Restore Previous Selection",
                                     "恢复之前的选择", "Restaurar la selección anterior"),
                                  systemImage: "arrow.uturn.backward")
                        }
                    }
                    Link(L("GoldenNugget Mobile（公式）"),
                         destination: URL(string: "https://github.com/GoldensHQ/GoldenNugget-mobile")!)
                } header: {
                    Text(CL("次の手順", "Next Step", "下一步", "Siguiente paso"))
                } footer: {
                    Text(CL("元に戻すときは、対応ツール側で無効化を解除してください。ここで選択をオフにして適用し直すこともできます。",
                            "To undo, turn the disabling off in the compatible tool. You can also turn selections off here and apply again.",
                            "如需撤销，请在兼容工具中取消停用。也可以在此关闭选择并重新应用。",
                            "Para deshacerlo, desactiva la opción en la herramienta compatible. También puedes desactivar la selección aquí y aplicar de nuevo."))
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("デーモン無効化"))
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: L("デーモンを検索"))
        .safeAreaInset(edge: .bottom) { applyBar }
        .animation(.snappy, value: selected.count)
        .sensoryFeedback(.selection, trigger: selected.count)
        .sheet(isPresented: $showingSelection) { selectionSheet }
        .sheet(isPresented: $sharingExport) {
            if let exportURL = exportURL {
                DaemonExportShareSheet(url: exportURL)
            }
        }
        .confirmationDialog(
            CL("選択したデーモンを適用しますか？",
               "Apply the Selected Daemons?",
               "应用所选守护进程吗？",
               "¿Aplicar los demonios seleccionados?"),
            isPresented: $confirmingApply, titleVisibility: .visible
        ) {
            Button(CL("\(selected.count) 件を書き出して共有",
                      "Export and Share \(selected.count)",
                      "导出并分享 \(selected.count) 项",
                      "Exportar y compartir \(selected.count)")) {
                if export() {
                    // Let the confirmation finish dismissing before
                    // presenting the share sheet over the list.
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        sharingExport = true
                    }
                }
            }
            Button(L("キャンセル"), role: .cancel) {}
        } message: {
            Text(CL("選択をplistとして書き出し、共有シートを開きます。GoldenNugget Mobileなどの対応ツールで開くと無効化が適用されます。止めるデーモンによっては、通知やApple Payなどに影響することがあります。",
                    "Your selection is exported as a plist and the share sheet opens. Opening it in a compatible tool such as GoldenNugget Mobile applies the disabling. Depending on the daemon, notifications, Apple Pay, or other features may be affected.",
                    "选择将导出为 plist 并打开分享面板。在 GoldenNugget Mobile 等兼容工具中打开即可应用停用。根据守护进程的不同，通知、Apple Pay 等功能可能会受到影响。",
                    "Tu selección se exporta como plist y se abre la hoja para compartir. Al abrirla en una herramienta compatible como GoldenNugget Mobile se aplica la desactivación. Según el demonio, las notificaciones, Apple Pay u otras funciones pueden verse afectadas."))
        }
        .confirmationDialog(
            CL("選択をすべて取り消しますか？",
               "Clear the Whole Selection?",
               "清除全部选择吗？",
               "¿Borrar toda la selección?"),
            isPresented: $confirmingClear, titleVisibility: .visible
        ) {
            Button(CL("すべて取り消す", "Clear All", "全部清除", "Borrar todo"),
                   role: .destructive) { selected.removeAll() }
            Button(L("キャンセル"), role: .cancel) {}
        } message: {
            Text(CL("トグルがすべてオフに戻ります。すでに書き出したplistは変わりません。",
                    "Every toggle turns back off. A plist you already exported does not change.",
                    "所有开关都会关闭。已导出的 plist 不会改变。",
                    "Todos los interruptores se desactivan. Un plist ya exportado no cambia."))
        }
        .alert(CL("書き出せませんでした", "Could Not Export",
                  "无法导出", "No se pudo exportar"),
               isPresented: $exportFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(CL("選択はそのまま残っています。もう一度「適用する」を押してください。",
                    "Your selection is unchanged. Tap Apply again.",
                    "选择保持不变。请再次点按“应用”。",
                    "Tu selección no cambió. Toca Aplicar de nuevo."))
        }
    }

    /// Floating apply bar, always visible above the tab bar so the
    /// next step is obvious the moment a toggle turns on: review
    /// the count, clear it, or apply. Real system Liquid Glass.
    private var applyBar: some View {
        HStack(spacing: DS.rowSpacing) {
            Button { showingSelection = true } label: {
                HStack(spacing: 4) {
                    Text(selected.isEmpty
                         ? CL("デーモンを選んでください", "Choose Daemons",
                              "请选择守护进程", "Elige demonios")
                         : CL("\(selected.count) 件選択中",
                              "\(selected.count) Selected",
                              "已选择 \(selected.count) 项",
                              "\(selected.count) seleccionados"))
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    if !selected.isEmpty {
                        Image(systemName: "chevron.up")
                            .font(.caption2.weight(.semibold))
                    }
                }
            }
            .buttonStyle(.plain)
            .fixedSize()
            .disabled(selected.isEmpty)
            .accessibilityLabel(CL("選択したデーモンを見る",
                                   "View Selected Daemons",
                                   "查看所选守护进程",
                                   "Ver demonios seleccionados"))
            Spacer(minLength: 0)
            if !selected.isEmpty {
                Button { confirmingClear = true } label: {
                    Image(systemName: "arrow.uturn.backward")
                }
                .applyBarSecondary()
                .accessibilityLabel(L("取り消す"))
            }
            Button { confirmingApply = true } label: {
                Text(L("適用する")).bold()
            }
            .applyBarPrimary()
            .disabled(selected.isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .glassEffect(.regular, in: .capsule)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    /// Review sheet from the count in the apply bar: every selected
    /// daemon, removable one by one before applying.
    private var selectionSheet: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(daemons.filter { selected.contains($0.0) },
                            id: \.0) { daemon in
                        HStack(spacing: DS.rowSpacing) {
                            VStack(alignment: .leading,
                                   spacing: DS.textSpacing) {
                                Text(daemon.1).lineLimit(1)
                                Text(daemon.0)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            Button(role: .destructive) {
                                selected.remove(daemon.0)
                                if selected.isEmpty {
                                    showingSelection = false
                                }
                            } label: {
                                Image(systemName: "minus.circle.fill")
                            }
                            .accessibilityLabel(
                                CL("\(daemon.1)を外す",
                                   "Remove \(daemon.1)",
                                   "移除 \(daemon.1)",
                                   "Quitar \(daemon.1)"))
                        }
                    }
                } footer: {
                    Text(CL("下の「適用する」を押すと、選択を書き出して共有シートが開きます。",
                            "Tap Apply below to export the selection and open the share sheet.",
                            "点按下方“应用”即可导出选择并打开分享面板。",
                            "Toca Aplicar abajo para exportar la selección y abrir la hoja para compartir."))
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(CL("選択したデーモン", "Selected Daemons",
                                "所选守护进程", "Demonios seleccionados"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("閉じる")) { showingSelection = false }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    showingSelection = false
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        confirmingApply = true
                    }
                } label: {
                    Text(CL("\(selected.count) 件を適用する",
                            "Apply \(selected.count)",
                            "应用 \(selected.count) 项",
                            "Aplicar \(selected.count)"))
                        .bold()
                        .frame(maxWidth: .infinity)
                }
                .primaryAction()
                .controlSize(.large)
                .disabled(selected.isEmpty)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
            }
        }
        .presentationDetents([.medium, .large])
    }

    /// Writes the selection plist. The previous export is kept
    /// first, so the earlier selection can be restored from this
    /// screen; nothing on the device itself is modified here.
    @discardableResult
    private func export() -> Bool {
        var dict: [String: Bool] = [:]
        for key in selected { dict[key] = true }
        guard let data = try? PropertyListSerialization.data(
            fromPropertyList: dict, format: .xml, options: 0) else {
            exportFailed = true
            return false
        }
        let directory = FileManager.default.temporaryDirectory
        let url = directory.appendingPathComponent("disabled-daemons.plist")
        let previous = directory
            .appendingPathComponent("disabled-daemons-previous.plist")
        if let existing = try? Data(contentsOf: url), existing != data {
            try? existing.write(to: previous, options: .atomic)
            previousExportURL = previous
        }
        do {
            try data.write(to: url, options: .atomic)
        } catch {
            exportFailed = true
            return false
        }
        exportURL = url
        return true
    }

    private func restorePreviousSelection() {
        guard let previousExportURL = previousExportURL,
              let data = try? Data(contentsOf: previousExportURL),
              let dict = try? PropertyListSerialization.propertyList(
                from: data, options: [], format: nil) as? [String: Bool]
        else { return }
        let known = Set(daemons.map { $0.0 })
        selected = Set(dict.filter { $0.value }.keys).intersection(known)
    }
}

/// System share sheet for the exported selection, opened directly
/// from the apply confirmation so applying is one continuous flow.
private struct DaemonExportShareSheet: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url],
                                 applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController,
                                context: Context) {}
}

// MARK: - Device spoofing

struct SpoofView: View {
    @EnvironmentObject var store: Store
    @State private var productType = ""
    @State private var modelName = ""
    @State private var subtype = 0
    @State private var message: String?

    private var locked: Bool { !store.dangerousEditingEnabled }

    private let subtypes: [(Int, String)] = [
        (0, L("変更しない")),
        (2436, L("2436（iPhone Xと同じ・ホームバー）")),
        (2556, L("2556（iPhone 14 Proと同じ）")),
        (2736, L("2736（iPhone Airと同じ）")),
        (2796, L("2796（iPhone 14 Pro Maxと同じ）")),
        (2976, L("2976（iPhone 15 Pro Maxと同じ）")),
        (2622, L("2622（iPhone 16 Proと同じ）")),
        (2868, L("2868（iPhone 16 Pro Maxと同じ）")),
        (2670, L("2670（Dynamic Island系）")),
    ]

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            Section {
                TextField(L("ProductType（例：iPhone17,1）"), text: $productType)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .disabled(locked)
                TextField(L("機種名（例：iPhone 17 Pro）"), text: $modelName)
                    .autocorrectionDisabled()
                    .disabled(locked)
                Picker(L("サブタイプ"), selection: $subtype) {
                    ForEach(subtypes, id: \.0) { entry in
                        Text(entry.1).tag(entry.0)
                    }
                }
                .disabled(locked)
                Button(L("変更を予約する")) { stage() }
                    .disabled(locked)
            } header: {
                Text(L("機種偽装"))
            } footer: {
                Text(L("予約した変更は「キー編集」の適用で書き込まれます。機種を偽装するとFace IDやカメラなどに影響することがあります。適用前に必ずバックアップを確認し、問題があれば復元してください。"))
            }
            Section(L("デバイス情報")) {
                NavigationLink(destination: DeviceInfoView()) {
                    RowLabel(title: L("デバイス情報"), detail: L("機種、OS、容量"),
                             symbol: "iphone", color: .gray)
                }
            }
            Section(L("プリセット")) {
                Text(L("よく使う組み合わせは「プリセット」タブの機種偽装プリセットからも予約できます。"))
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L("機種偽装"))
        .navigationBarTitleDisplayMode(.inline)
        .alert(L("機種偽装"), isPresented: Binding(
            get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK") { message = nil }
        } message: { Text(message ?? "") }
    }

    private func stage() {
        guard !locked else { return }
        var entered = false
        var targetKeys: Set<String> = []
        let product = productType.trimmingCharacters(in: .whitespaces)
        if !product.isEmpty {
            store.stage(key: "h9jDsbgj7xIVeIQ8S3/X3Q", value: .set(product))
            entered = true
            targetKeys.insert("h9jDsbgj7xIVeIQ8S3/X3Q")
        }
        let name = modelName.trimmingCharacters(in: .whitespaces)
        if !name.isEmpty {
            store.stage(key: "Z/dqyWS6OZTRy10UcmUAhw", value: .set(name))
            store.stage(key: "bbtR9jQx50Fv5Af/affNtA", value: .set(name))
            var traits = (store.effectiveValue(
                for: "oPeik/9e8lQWMszEjbPzng") as? [String: Any]) ?? [:]
            traits["ArtworkDeviceProductDescription"] = name
            if subtype != 0 {
                traits["ArtworkDeviceSubtype"] = NSNumber(value: subtype)
            }
            store.stage(key: "oPeik/9e8lQWMszEjbPzng", value: .set(traits))
            entered = true
            targetKeys.formUnion(["Z/dqyWS6OZTRy10UcmUAhw",
                                  "bbtR9jQx50Fv5Af/affNtA",
                                  "oPeik/9e8lQWMszEjbPzng"])
        }
        if subtype != 0 {
            // Merge into the current ArtworkTraits instead of
            // replacing the whole dictionary, so its other
            // subkeys are not silently dropped.
            var traits = (store.effectiveValue(
                for: "oPeik/9e8lQWMszEjbPzng") as? [String: Any]) ?? [:]
            traits["ArtworkDeviceSubtype"] = NSNumber(value: subtype)
            if !name.isEmpty {
                traits["ArtworkDeviceProductDescription"] = name
            }
            store.stage(key: "oPeik/9e8lQWMszEjbPzng", value: .set(traits))
            entered = true
            targetKeys.insert("oPeik/9e8lQWMszEjbPzng")
        }
        // Reservations that put a key back exactly as it
        // already is are dropped, so count what is actually
        // waiting for the apply bar.
        let staged = targetKeys.filter { store.staged[$0] != nil }.count
        if staged > 0 {
            message = L("\(staged)件の変更を予約しました。下の適用ボタンから適用してください。")
        } else if entered {
            message = CL("現在の値と同じため、予約する変更はありません。",
                         "These are already the current values, so there is nothing to queue.",
                         "这些已经是当前值，没有需要暂存的更改。",
                         "Ya son los valores actuales, así que no hay nada que poner en espera.")
        } else {
            message = L("変更する項目を入力してください。")
        }
    }
}
