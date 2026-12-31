// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — parity tools researched against GestaltX, Erosion,
// WorkTweaks, Facet, ForceDuo, GoldenNugget Mobile, SideStore,
// AltLoad, Feather and LiveContainer (all referenced projects keep
// their own licenses; this file is original code).
//
// Honest scope: Pudd1e itself does not sign IPAs with an Apple ID,
// pair with the device, call installation_proxy, or run guest
// apps in a container. Those need a native signing/pairing stack
// (AltLoad/SideStore) or a guest runtime (LiveContainer). What is
// implemented here is everything that can be done on-device
// without that stack: IPA/source library and inspection, hand-off
// to installers, App ID tracking, profile/pairing inspection,
// device spoofing presets, and re-sign reminders.
import SwiftUI
import UIKit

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
        (2670, CL("2670（対応機種名は未確認）",
                      "2670 (model not confirmed)",
                      "2670（机型未确认）",
                      "2670 (modelo sin confirmar)")),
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
            // Drop the misspelled subtype subkey earlier
            // versions wrote; iOS only reads the capital-T
            // spelling set below.
            traits.removeValue(forKey: "ArtworkDeviceSubtype")
            traits["ArtworkDeviceProductDescription"] = name
            if subtype != 0 {
                traits["ArtworkDeviceSubType"] = NSNumber(value: subtype)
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
            traits.removeValue(forKey: "ArtworkDeviceSubtype")
            traits["ArtworkDeviceSubType"] = NSNumber(value: subtype)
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
