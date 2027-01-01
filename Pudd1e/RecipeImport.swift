// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — modification recipe import. Recipes made for
// other tools are read, previewed as an exact diff, and
// only then applied through the same backup-first write
// path as every other tool. Supported formats, as
// documented by their own projects:
//
// - ".cowperation" (Cowabunga Lite custom operations): a
//   ZIP holding Info.plist metadata and a Domains folder
//   whose file tree mirrors the device. Only HomeDomain
//   and CameraRollDomain files under Library, Containers
//   or Media are within reach here; every other domain
//   or path is listed as out of reach and never applied.
// - ".purekfd" packages and a bare "tweak.json" (PureKFD):
//   info.json metadata plus tweak.json operations. Only
//   the "replacing" and "removing" operations are
//   applied; the other documented operations
//   (springboardColor, resset, accentOperation,
//   supervise, changeregion, whitelist, clearsms,
//   dynamicIsland, fixdynamicIsland) and anything unknown
//   are listed as unsupported and never applied.
//
// A plist recipe file is merged key by key into the
// current file instead of replacing it wholesale, so the
// preview can show every key going from its current
// value to the recipe value, and keys the recipe does
// not mention are kept. A current plist that cannot be
// read is never overwritten.
import Foundation
import SwiftUI
import UniformTypeIdentifiers

enum RecipeImport {
    /// One file the recipe would change, with the exact
    /// new contents (nil deletes the file).
    struct Change: Identifiable {
        var path: String
        var newData: Data?
        /// Per-key diff for plist merges: key, current
        /// value description (nil when absent), recipe
        /// value description.
        var keyDiffs: [(key: String, from: String?, to: String)] = []
        /// Byte counts for whole-file replacement.
        var fromBytes: Int?
        var toBytes: Int?
        var id: String { path }
        var isDelete: Bool { newData == nil }
    }

    struct Skipped: Identifiable {
        var label: String
        var reason: String
        var id: String { label + "|" + reason }
    }

    struct Plan {
        var name: String
        var author: String?
        var version: String?
        var format: String
        var changes: [Change] = []
        var skipped: [Skipped] = []
        var unchangedCount = 0
    }

    static let maxEntries = 200
    static let maxTotalBytes = 50 * 1024 * 1024
    static let maxChanges = 100

    private static func error(_ ja: String, _ en: String,
                              _ zh: String, _ es: String) -> NSError {
        MoreFiles.error(ja, en, zh, es)
    }

    static var unsupportedFormatError: NSError {
        error("対応していないレシピ形式です。対応しているのは、Cowabunga Liteの「.cowperation」と、PureKFDの「.purekfd」パッケージまたは「tweak.json」です。",
              "This recipe format is not supported. Supported formats are Cowabunga Lite “.cowperation” files and PureKFD “.purekfd” packages or “tweak.json”.",
              "不支持此配方格式。支持的是 Cowabunga Lite 的“.cowperation”，以及 PureKFD 的“.purekfd”包或“tweak.json”。",
              "Este formato de receta no es compatible. Los formatos compatibles son «.cowperation» de Cowabunga Lite y paquetes «.purekfd» o «tweak.json» de PureKFD.")
    }

    /// Only Library, Containers and Media under
    /// /private/var/mobile are within reach. Anything else
    /// is reported, never applied.
    static func reachable(_ path: String) -> Bool {
        let normalized = normalize(path)
        guard !normalized.split(separator: "/")
            .contains("..") else { return false }
        return normalized.hasPrefix("/private/var/mobile/Library/")
            || normalized.hasPrefix("/private/var/mobile/Containers/")
            || normalized.hasPrefix("/private/var/mobile/Media/")
    }

    static func normalize(_ path: String) -> String {
        var result = path
        if result.hasPrefix("/var/") {
            result = "/private" + result
        }
        while result.contains("//") {
            result = result.replacingOccurrences(of: "//", with: "/")
        }
        return result
    }

    static func describe(_ value: Any) -> String {
        switch value {
        case let bool as Bool where CFGetTypeID(bool as CFTypeRef)
            == CFBooleanGetTypeID():
            return bool ? "true" : "false"
        case let number as NSNumber:
            return number.stringValue
        case let string as String:
            return string.isEmpty ? "\"\"" : string
        case let data as Data:
            return CL("データ（\(data.count)バイト）",
                      "Data (\(data.count) bytes)",
                      "数据（\(data.count) 字节）",
                      "Datos (\(data.count) bytes)")
        case let date as Date:
            return ISO8601DateFormatter().string(from: date)
        case let array as [Any]:
            return CL("配列（\(array.count)項目）",
                      "Array (\(array.count) items)",
                      "数组（\(array.count) 项）",
                      "Lista (\(array.count) elementos)")
        case let dict as [String: Any]:
            return CL("辞書（\(dict.count)項目）",
                      "Dictionary (\(dict.count) items)",
                      "字典（\(dict.count) 项）",
                      "Diccionario (\(dict.count) elementos)")
        default:
            return String(describing: value)
        }
    }

    private static func valuesEqual(_ a: Any, _ b: Any) -> Bool {
        (a as? NSObject)?.isEqual(b) ?? false
    }

    /// Builds the change for one recipe file against the
    /// current contents, or nil when nothing would change.
    /// Throws only for a current plist that cannot be read,
    /// which must never be overwritten blind.
    static func change(path: String, recipeData: Data?,
                       current: Data?) throws -> Change? {
        guard let recipeData else {
            // Deleting a file that is not there changes
            // nothing.
            guard let current else { return nil }
            return Change(path: path, newData: nil,
                          fromBytes: current.count, toBytes: nil)
        }
        if path.hasSuffix(".plist"),
           let recipeObject = try? PropertyListSerialization
               .propertyList(from: recipeData, format: nil),
           let recipeDict = recipeObject as? [String: Any] {
            var merged: [String: Any] = [:]
            if let current {
                guard let currentObject = try? PropertyListSerialization
                        .propertyList(from: current, format: nil),
                      let currentDict = currentObject as? [String: Any]
                else {
                    throw error("今の設定ファイルが読み取れないため、このファイルは変更しません。",
                                "The current settings file cannot be read, so this file will not be changed.",
                                "无法读取当前设置文件，因此不会更改此文件。",
                                "No se puede leer el archivo de ajustes actual, así que no se cambiará.")
                }
                merged = currentDict
            }
            var diffs: [(key: String, from: String?, to: String)] = []
            for key in recipeDict.keys.sorted() {
                let newValue = recipeDict[key]!
                if let oldValue = merged[key],
                   valuesEqual(oldValue, newValue) { continue }
                diffs.append((key: key,
                              from: merged[key].map(describe),
                              to: describe(newValue)))
                merged[key] = newValue
            }
            guard !diffs.isEmpty else { return nil }
            guard PropertyListSerialization.propertyList(
                    merged, isValidFor: .binary),
                  let data = try? PropertyListSerialization.data(
                    fromPropertyList: merged, format: .binary,
                    options: 0) else {
                throw error("レシピの内容を正しいplistにできなかったため、このファイルは変更しません。",
                            "The recipe content could not be made into a valid plist, so this file will not be changed.",
                            "无法将配方内容做成有效的 plist，因此不会更改此文件。",
                            "El contenido de la receta no pudo convertirse en un plist válido, así que no se cambiará.")
            }
            return Change(path: path, newData: data, keyDiffs: diffs)
        }
        if current == recipeData { return nil }
        return Change(path: path, newData: recipeData,
                      fromBytes: current?.count,
                      toBytes: recipeData.count)
    }

    private static func addChange(to plan: inout Plan, path: String,
                                  recipeData: Data?,
                                  current: (String) throws -> Data?) {
        let normalized = normalize(path)
        guard reachable(normalized) else {
            plan.skipped.append(Skipped(
                label: normalized,
                reason: CL("届く範囲（Library、Containers、Media）の外のため適用しません",
                           "Outside the reachable area (Library, Containers, Media), so it will not be applied",
                           "在可到达范围（Library、Containers、Media）之外，因此不会应用",
                           "Fuera del área alcanzable (Library, Containers, Media), así que no se aplicará")))
            return
        }
        if plan.changes.contains(where: { $0.path == normalized }) {
            plan.skipped.append(Skipped(
                label: normalized,
                reason: CL("同じファイルがレシピに複数あるため、最初のものだけを適用します",
                           "The recipe lists this file more than once, so only the first one is applied",
                           "配方中此文件出现多次，因此只应用第一个",
                           "La receta incluye este archivo varias veces, así que solo se aplica el primero")))
            return
        }
        do {
            let currentData = try current(normalized)
            if let change = try change(path: normalized,
                                       recipeData: recipeData,
                                       current: currentData) {
                plan.changes.append(change)
            } else {
                plan.unchangedCount += 1
            }
        } catch {
            plan.skipped.append(Skipped(
                label: normalized,
                reason: (error as NSError).localizedDescription))
        }
    }

    private static func finish(_ plan: Plan) throws -> Plan {
        guard plan.changes.count <= maxChanges else {
            throw error("変更するファイルが多すぎるため、このレシピは適用できません。",
                        "This recipe changes too many files, so it cannot be applied.",
                        "此配方更改的文件过多，因此无法应用。",
                        "Esta receta cambia demasiados archivos, así que no se puede aplicar.")
        }
        return plan
    }

    /// Parses a recipe file into a preview plan.
    /// `current` supplies the current contents of a device
    /// path (nil when absent) so parsing stays testable
    /// without touching real files.
    static func parse(data: Data, fileName: String,
                      current: (String) throws -> Data?) throws -> Plan {
        guard data.count <= maxTotalBytes else {
            throw error("レシピファイルが大きすぎるため、読み込めません。",
                        "The recipe file is too large to load.",
                        "配方文件过大，无法载入。",
                        "El archivo de receta es demasiado grande para cargarlo.")
        }
        if data.starts(with: [0x50, 0x4B]) {
            let entries = try zipEntries(data)
            guard entries.count <= maxEntries,
                  entries.reduce(0, { $0 + $1.data.count })
                    <= maxTotalBytes else {
                throw error("レシピの中身が多すぎるため、読み込めません。",
                            "The recipe contains too much to load.",
                            "配方内容过多，无法载入。",
                            "La receta contiene demasiado para cargarla.")
            }
            if entries.contains(where: {
                $0.name.contains("Domains/")
            }) {
                return try finish(parseCowperation(
                    entries: entries, fileName: fileName,
                    current: current))
            }
            if let tweak = entries.first(where: {
                ($0.name as NSString).lastPathComponent == "tweak.json"
            }) {
                let info = entries.first(where: {
                    ($0.name as NSString).lastPathComponent == "info.json"
                })
                return try finish(parsePureKFD(
                    tweakData: tweak.data, infoData: info?.data,
                    entries: entries, fileName: fileName,
                    current: current))
            }
            throw unsupportedFormatError
        }
        if let object = try? JSONSerialization.jsonObject(with: data),
           let dict = object as? [String: Any],
           dict["operations"] is [Any] {
            return try finish(parsePureKFD(
                tweakData: data, infoData: nil, entries: [],
                fileName: fileName, current: current))
        }
        throw unsupportedFormatError
    }

    private static func zipEntries(_ data: Data)
        throws -> [MoreZip.Entry] {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(
                "pudd1e-recipe-\(UUID().uuidString).zip")
        try data.write(to: url, options: .atomic)
        defer { try? FileManager.default.removeItem(at: url) }
        do {
            return try MoreZip.read(url: url)
        } catch {
            throw unsupportedFormatError
        }
    }

    private static func parseCowperation(
        entries: [MoreZip.Entry], fileName: String,
        current: (String) throws -> Data?) -> Plan {
        var plan = Plan(
            name: (fileName as NSString).deletingPathExtension,
            format: ".cowperation")
        if let info = entries.first(where: {
            ($0.name as NSString).lastPathComponent == "Info.plist"
                && !$0.name.contains("Domains/")
        }), let object = try? PropertyListSerialization.propertyList(
            from: info.data, format: nil),
           let dict = object as? [String: Any] {
            plan.name = (dict["Name"] as? String)
                ?? (dict["name"] as? String) ?? plan.name
            plan.author = (dict["Author"] as? String)
                ?? (dict["author"] as? String)
            plan.version = (dict["Version"] as? String)
                ?? (dict["version"] as? String)
        }
        for entry in entries {
            guard let range = entry.name.range(of: "Domains/")
            else { continue }
            let rest = String(entry.name[range.upperBound...])
            let parts = rest.split(separator: "/",
                                   maxSplits: 1).map(String.init)
            guard parts.count == 2 else { continue }
            let domain = parts[0]
            let relative = parts[1]
            let base: String?
            switch domain {
            case "HomeDomain":
                base = "/private/var/mobile/"
            case "CameraRollDomain":
                base = "/private/var/mobile/Media/"
            default:
                base = nil
            }
            guard let base else {
                plan.skipped.append(Skipped(
                    label: domain + "/" + relative,
                    reason: CL("届く範囲（Library、Containers、Media）の外のため適用しません",
                               "Outside the reachable area (Library, Containers, Media), so it will not be applied",
                               "在可到达范围（Library、Containers、Media）之外，因此不会应用",
                               "Fuera del área alcanzable (Library, Containers, Media), así que no se aplicará")))
                continue
            }
            addChange(to: &plan, path: base + relative,
                      recipeData: entry.data, current: current)
        }
        return plan
    }

    private static func parsePureKFD(
        tweakData: Data, infoData: Data?,
        entries: [MoreZip.Entry], fileName: String,
        current: (String) throws -> Data?) throws -> Plan {
        var plan = Plan(
            name: (fileName as NSString).deletingPathExtension,
            format: entries.isEmpty ? "tweak.json" : ".purekfd")
        if let infoData,
           let object = try? JSONSerialization.jsonObject(
               with: infoData),
           let dict = object as? [String: Any] {
            plan.name = (dict["name"] as? String) ?? plan.name
            plan.author = dict["author"] as? String
            plan.version = dict["version"] as? String
        }
        guard let object = try? JSONSerialization.jsonObject(
                with: tweakData),
              let dict = object as? [String: Any],
              let operations = dict["operations"] as? [Any] else {
            throw unsupportedFormatError
        }
        for raw in operations {
            guard let operation = raw as? [String: Any] else {
                plan.skipped.append(Skipped(
                    label: String(describing: raw),
                    reason: unsupportedOperationReason))
                continue
            }
            // Both documented shapes are accepted: a "type"
            // field, or the operation name as the only key.
            var type = operation["type"] as? String
            var fields = operation
            if type == nil, operation.count == 1,
               let key = operation.keys.first,
               let inner = operation[key] as? [String: Any] {
                type = key
                fields = inner
            }
            switch type {
            case "replacing":
                guard let origin = fields["originPath"] as? String,
                      let replacement =
                        fields["replacementFileName"] as? String
                else {
                    plan.skipped.append(Skipped(
                        label: "replacing",
                        reason: unsupportedOperationReason))
                    continue
                }
                let bundled = fields["replacementFileBundled"]
                    as? Bool ?? false
                guard bundled,
                      let entry = entries.first(where: {
                          $0.name == replacement
                              || $0.name.hasSuffix("/" + replacement)
                              || ($0.name as NSString)
                                  .lastPathComponent
                                  == (replacement as NSString)
                                      .lastPathComponent
                      }) else {
                    plan.skipped.append(Skipped(
                        label: origin,
                        reason: CL("差し替え元のファイルがレシピに含まれていないため適用しません",
                                   "The replacement file is not included in the recipe, so it will not be applied",
                                   "配方中未包含替换文件，因此不会应用",
                                   "El archivo de reemplazo no está en la receta, así que no se aplicará")))
                    continue
                }
                addChange(to: &plan, path: origin,
                          recipeData: entry.data, current: current)
            case "removing":
                guard let origin = fields["originPath"] as? String
                else {
                    plan.skipped.append(Skipped(
                        label: "removing",
                        reason: unsupportedOperationReason))
                    continue
                }
                addChange(to: &plan, path: origin,
                          recipeData: nil, current: current)
            default:
                plan.skipped.append(Skipped(
                    label: type ?? String(describing: operation),
                    reason: unsupportedOperationReason))
            }
        }
        return plan
    }

    private static var unsupportedOperationReason: String {
        CL("対応していない操作のため適用しません",
           "This operation is not supported, so it will not be applied",
           "不支持此操作，因此不会应用",
           "Esta operación no es compatible, así que no se aplicará")
    }

    /// Applies a previewed plan through the backup-first
    /// write path: every target file is backed up first,
    /// each write is read back and verified, and a failure
    /// rolls the whole recipe back.
    static func apply(store: Store, plan: Plan) throws {
        guard !plan.changes.isEmpty else {
            throw error("適用できる変更がありません。",
                        "There is nothing to apply.",
                        "没有可应用的更改。",
                        "No hay nada que aplicar.")
        }
        try MoreFiles.writeMany(
            store: store, feature: MoreFeature.recipeImport.rawValue,
            files: plan.changes.map { ($0.path, $0.newData) })
    }
}

// MARK: - Screen

struct RecipeImportView: View {
    @EnvironmentObject var store: Store
    @StateObject private var runner = MoreRunner()
    @State private var importing = false
    @State private var plan: RecipeImport.Plan?
    @State private var loadError: String?
    @State private var loading = false
    @State private var confirmingApply = false
    @State private var applied = false

    private var locked: Bool { !store.dangerousEditingEnabled }

    var body: some View {
        List {
            if locked { Section { CandidateLockBanner() } }
            Section {
                Button {
                    importing = true
                } label: {
                    Label(CL("レシピファイルを選ぶ", "Choose a Recipe File",
                             "选择配方文件", "Elegir un archivo de receta"),
                          systemImage: "doc.badge.plus")
                }
                .disabled(locked || loading || runner.busy)
                if loading {
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("読み込んでいます…", "Loading…",
                                "正在载入…", "Cargando…"))
                            .foregroundStyle(.secondary)
                    }
                }
                if let loadError {
                    Text(loadError)
                        .font(.footnote).foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } header: {
                Text(CL("取り込み", "Import", "导入", "Importar"))
            } footer: {
                Text(CL("対応しているのは、Cowabunga Liteの「.cowperation」と、PureKFDの「.purekfd」パッケージまたは「tweak.json」です。適用する前に、どのファイルのどのキーを何から何へ変えるか必ず表示します。届く範囲（Library、Containers、Media）の外や対応していない操作は適用しません。",
                        "Supported formats are Cowabunga Lite “.cowperation” files and PureKFD “.purekfd” packages or “tweak.json”. Before applying, every file and key change is shown from its current value to the new one. Anything outside the reachable area (Library, Containers, Media) or unsupported is not applied.",
                        "支持的是 Cowabunga Lite 的“.cowperation”，以及 PureKFD 的“.purekfd”包或“tweak.json”。应用前会显示每个文件和键从当前值到新值的变化。可到达范围（Library、Containers、Media）之外或不支持的内容不会应用。",
                        "Los formatos compatibles son «.cowperation» de Cowabunga Lite y paquetes «.purekfd» o «tweak.json» de PureKFD. Antes de aplicar se muestra cada archivo y clave, del valor actual al nuevo. Lo que esté fuera del área alcanzable (Library, Containers, Media) o no sea compatible no se aplicará."))
            }
            if let plan {
                Section {
                    LabeledContent(
                        CL("名前", "Name", "名称", "Nombre"),
                        value: plan.name)
                    if let author = plan.author {
                        LabeledContent(
                            CL("作者", "Author", "作者", "Autor"),
                            value: author)
                    }
                    if let version = plan.version {
                        LabeledContent(
                            CL("バージョン", "Version", "版本", "Versión"),
                            value: version)
                    }
                    LabeledContent(
                        CL("形式", "Format", "格式", "Formato"),
                        value: plan.format)
                    if plan.unchangedCount > 0 {
                        LabeledContent(
                            CL("変わらないファイル", "Unchanged Files",
                               "无变化的文件", "Archivos sin cambios"),
                            value: "\(plan.unchangedCount)")
                    }
                } header: {
                    Text(CL("レシピ", "Recipe", "配方", "Receta"))
                }
                Section {
                    if plan.changes.isEmpty {
                        Text(CL("適用できる変更がありません。",
                                "There is nothing to apply.",
                                "没有可应用的更改。",
                                "No hay nada que aplicar."))
                            .foregroundStyle(.secondary)
                    }
                    ForEach(plan.changes) { change in
                        VStack(alignment: .leading,
                               spacing: DS.textSpacing) {
                            Text(change.path)
                                .font(.system(.footnote,
                                              design: .monospaced))
                                .fixedSize(horizontal: false,
                                           vertical: true)
                            if change.isDelete {
                                Text(CL("このファイルを削除します",
                                        "This file will be deleted",
                                        "将删除此文件",
                                        "Este archivo se eliminará"))
                                    .font(.footnote)
                                    .foregroundStyle(.red)
                            } else if !change.keyDiffs.isEmpty {
                                ForEach(Array(change.keyDiffs.enumerated()),
                                        id: \.offset) { _, diff in
                                    Text("\(diff.key): "
                                         + (diff.from ?? CL(
                                            "（なし）", "(none)",
                                            "（无）", "(ninguno)"))
                                         + " → " + diff.to)
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                        .fixedSize(horizontal: false,
                                                   vertical: true)
                                }
                            } else {
                                Text(CL("ファイル全体を差し替えます（\(change.fromBytes.map(String.init) ?? "0")バイト → \(change.toBytes ?? 0)バイト）",
                                        "The whole file will be replaced (\(change.fromBytes.map(String.init) ?? "0") bytes → \(change.toBytes ?? 0) bytes)",
                                        "将替换整个文件（\(change.fromBytes.map(String.init) ?? "0") 字节 → \(change.toBytes ?? 0) 字节）",
                                        "Se reemplazará todo el archivo (\(change.fromBytes.map(String.init) ?? "0") bytes → \(change.toBytes ?? 0) bytes)"))
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                } header: {
                    Text(CL("変更内容", "Changes", "更改内容", "Cambios"))
                } footer: {
                    Text(CL("適用する前に、対象の全ファイルをアプリ内に控えます。書き込み後に読み戻して確認し、失敗した場合は全部元に戻します。",
                            "Every target file is kept inside the app before applying. Writes are read back and verified, and a failure restores everything.",
                            "应用前会将全部目标文件保存在应用内。写入后会读回确认，失败时全部恢复。",
                            "Todos los archivos de destino se guardan en la app antes de aplicar. Las escrituras se verifican leyéndolas de nuevo y un fallo lo restaura todo."))
                }
                if !plan.skipped.isEmpty {
                    Section {
                        ForEach(plan.skipped) { skipped in
                            VStack(alignment: .leading,
                                   spacing: DS.textSpacing) {
                                Text(skipped.label)
                                    .font(.system(.footnote,
                                                  design: .monospaced))
                                    .fixedSize(horizontal: false,
                                               vertical: true)
                                Text(skipped.reason)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false,
                                               vertical: true)
                            }
                        }
                    } header: {
                        Text(CL("適用しないもの", "Not Applied",
                                "不会应用", "No se aplicará"))
                    }
                }
            }
            MoreRestoreSection(runner: runner, feature: .recipeImport,
                               disabled: locked)
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                visible: plan != nil,
                status: plan.map {
                    CL("変更 \($0.changes.count)件",
                       "\($0.changes.count) changes",
                       "更改 \($0.changes.count) 项",
                       "\($0.changes.count) cambios")
                } ?? "",
                primaryTitle: CL("適用する", "Apply", "应用", "Aplicar"),
                primarySymbol: "checkmark.circle.fill",
                destructive: true,
                disabled: locked || applied
                    || (plan?.changes.isEmpty ?? true),
                busy: runner.busy,
                onPrimary: { confirmingApply = true })
        }
        .fileImporter(isPresented: $importing,
                      allowedContentTypes: [.data]) { result in
            switch result {
            case .success(let url):
                load(url)
            case .failure:
                loadError = CL("ファイルを選べませんでした。",
                               "The file could not be chosen.",
                               "无法选择文件。",
                               "No se pudo elegir el archivo.")
            }
        }
        .confirmationDialog(
            CL("このレシピを適用しますか？",
               "Apply this recipe?",
               "要应用此配方吗？",
               "¿Aplicar esta receta?"),
            isPresented: $confirmingApply,
            titleVisibility: .visible) {
            Button(CL("適用する", "Apply", "应用", "Aplicar"),
                   role: .destructive) {
                guard let plan else { return }
                runner.run(
                    store: store, feature: .recipeImport,
                    success: CL("適用しました。反映にはリスプリングや再起動が必要な場合があります。",
                                "Applied. A respring or restart may be needed for it to take effect.",
                                "已应用。可能需要注销或重启才能生效。",
                                "Aplicado. Puede hacer falta un respring o reinicio para que surta efecto.")) { store in
                    try RecipeImport.apply(store: store, plan: plan)
                    return nil
                }
                applied = true
            }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
        } message: {
            Text(CL("表示されている変更だけを適用します。対象の全ファイルは適用前にアプリ内に控え、下の「変更前の状態に戻す」で戻せます。",
                    "Only the changes shown will be applied. Every target file is kept inside the app first and can be restored below.",
                    "只会应用显示的更改。全部目标文件会先保存在应用内，可在下方恢复。",
                    "Solo se aplicarán los cambios mostrados. Todos los archivos de destino se guardan primero en la app y pueden restaurarse abajo."))
        }
        .onChange(of: runner.busy) { busy in
            if !busy, !runner.lastSucceeded { applied = false }
        }
    }

    private func load(_ url: URL) {
        loading = true
        loadError = nil
        plan = nil
        applied = false
        let store = self.store
        Task.detached(priority: .userInitiated) {
            let scoped = url.startAccessingSecurityScopedResource()
            defer {
                if scoped { url.stopAccessingSecurityScopedResource() }
            }
            do {
                let data = try Data(contentsOf: url)
                let parsed = try RecipeImport.parse(
                    data: data, fileName: url.lastPathComponent) {
                    path in
                    try MoreFiles.read(store: store, path: path)
                }
                await MainActor.run {
                    plan = parsed
                    loading = false
                }
            } catch {
                await MainActor.run {
                    loadError = (error as NSError)
                        .localizedDescription
                    loading = false
                }
            }
        }
    }
}
