// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — font configuration profile creation: chosen
// TrueType (.ttf) and OpenType (.otf) font files are put
// into com.apple.font payloads of an unsigned
// .mobileconfig, in the same shape as the configuration
// profile workshop, ready to share and install from
// Settings. This adds fonts that apps can use; it does
// not replace the system font. Collection formats
// (.ttc / .otc) are not supported by the payload and are
// refused before anything is created.
import Foundation
import SwiftUI
import UniformTypeIdentifiers

enum FontProfile {
    /// One font file chosen for the profile.
    struct FontFile: Identifiable, Equatable {
        var name: String
        var data: Data
        var id: String { name + "-\(data.count)" }
        var sizeText: String {
            ByteCountFormatter.string(
                fromByteCount: Int64(data.count),
                countStyle: .file)
        }
    }

    static let maxFonts = 20
    static let maxTotalBytes = 30 * 1024 * 1024

    private static func error(_ ja: String, _ en: String,
                              _ zh: String, _ es: String) -> NSError {
        MoreFiles.error(ja, en, zh, es)
    }

    /// Whether the data starts like a TrueType or OpenType
    /// font. Collection formats and anything else are
    /// refused, because the payload cannot install them.
    /// Pure, for the automatic tests.
    static func isSupportedFont(_ data: Data) -> Bool {
        guard data.count >= 4 else { return false }
        let magic = [UInt8](data.prefix(4))
        return magic == [0x00, 0x01, 0x00, 0x00] // TrueType
            || magic == Array("true".utf8)
            || magic == Array("typ1".utf8)
            || magic == Array("OTTO".utf8) // OpenType (CFF)
    }

    /// The unsigned profile data holding every chosen font,
    /// one com.apple.font payload per file. Pure apart from
    /// the generated identifiers, for the automatic tests.
    static func makeProfileData(name: String,
                                fonts: [FontFile]) throws -> Data {
        guard !fonts.isEmpty else {
            throw error(
                "フォントファイルを1つ以上選んでください。",
                "Choose at least one font file.",
                "请至少选择一个字体文件。",
                "Elige al menos un archivo de fuente.")
        }
        guard fonts.count <= maxFonts,
              fonts.reduce(0, { $0 + $1.data.count })
                <= maxTotalBytes else {
            throw error(
                "フォントが多すぎるか大きすぎます。20個まで、合計30MBまでで選んでください。",
                "Too many or too large fonts. Choose up to 20 fonts, 30 MB in total.",
                "字体过多或过大。请选择最多 20 个、总计 30 MB 以内。",
                "Demasiadas fuentes o demasiado grandes. Elige hasta 20 fuentes, 30 MB en total.")
        }
        for font in fonts where !isSupportedFont(font.data) {
            throw error(
                "対応していないフォント形式です。TrueType（.ttf）かOpenType（.otf）のファイルを選んでください。コレクション形式（.ttc、.otc）は使えません。",
                "Unsupported font format. Choose a TrueType (.ttf) or OpenType (.otf) file. Collection formats (.ttc, .otc) cannot be used.",
                "不支持的字体格式。请选择 TrueType（.ttf）或 OpenType（.otf）文件。不能使用集合格式（.ttc、.otc）。",
                "Formato de fuente no compatible. Elige un archivo TrueType (.ttf) u OpenType (.otf). Los formatos de colección (.ttc, .otc) no se pueden usar.")
        }
        let displayName = name.isEmpty
            ? CL("Pudd1eフォント", "Pudd1e Fonts",
                 "Pudd1e 字体", "Fuentes de Pudd1e")
            : name
        let payloads: [[String: Any]] = fonts.map { font in
            [
                "Font": font.data,
                "Name": font.name,
                "PayloadDisplayName": font.name,
                "PayloadIdentifier": "com.poth0le.app.font."
                    + UUID().uuidString.lowercased(),
                "PayloadType": "com.apple.font",
                "PayloadUUID": UUID().uuidString,
                "PayloadVersion": 1,
            ]
        }
        let root: [String: Any] = [
            "PayloadContent": payloads,
            "PayloadDisplayName": displayName,
            "PayloadIdentifier": "com.poth0le.app.fontprofile."
                + UUID().uuidString.lowercased(),
            "PayloadRemovalDisallowed": false,
            "PayloadType": "Configuration",
            "PayloadUUID": UUID().uuidString,
            "PayloadVersion": 1,
            "PayloadOrganization": "Pudd1e",
        ]
        return try PropertyListSerialization.data(
            fromPropertyList: root, format: .xml, options: 0)
    }

    /// Creates the profile file in the export location and
    /// returns it for sharing. The created data is read
    /// back and checked before it is offered.
    static func create(name: String,
                       fonts: [FontFile]) throws -> URL {
        let data = try makeProfileData(name: name, fonts: fonts)
        guard let object = try? PropertyListSerialization
            .propertyList(from: data, format: nil),
              let root = object as? [String: Any],
              let payloads = root["PayloadContent"]
                as? [[String: Any]],
              payloads.count == fonts.count,
              payloads.allSatisfy({
                  $0["PayloadType"] as? String == "com.apple.font"
                      && ($0["Font"] as? Data) != nil
              }) else {
            throw error(
                "フォントプロファイルを確認できなかったため、作成していません。",
                "The font profile could not be verified, so it was not created.",
                "无法验证字体描述文件，因此未创建。",
                "No se pudo verificar el perfil de fuentes, así que no se creó.")
        }
        return try WorkshopFiles.writeExport(
            name: "pudd1e-fonts.mobileconfig", data: data)
    }
}

struct FontProfileView: View {
    @EnvironmentObject var store: Store
    @State private var name = ""
    @State private var fonts: [FontProfile.FontFile] = []
    @State private var importing = false
    @State private var busy = false
    @State private var message: String?
    @State private var exportURL: URL?

    private var totalBytes: Int {
        fonts.reduce(0) { $0 + $1.data.count }
    }

    private var statusText: String {
        if fonts.isEmpty {
            return CL("フォントを選んでください",
                      "Choose Fonts", "请选择字体",
                      "Elige fuentes")
        }
        return CL("\(fonts.count)個のフォント",
                  "\(fonts.count) Fonts",
                  "\(fonts.count) 个字体",
                  "\(fonts.count) fuentes")
    }

    var body: some View {
        List {
            Section {
                TextField(CL("プロファイル名", "Profile Name",
                             "描述文件名称", "Nombre del perfil"),
                          text: $name)
                Button {
                    importing = true
                } label: {
                    Label(CL("フォントファイルを選ぶ",
                             "Choose Font Files",
                             "选择字体文件",
                             "Elegir archivos de fuente"),
                          systemImage: "textformat")
                }
                ForEach(fonts) { font in
                    HStack(spacing: DS.rowSpacing) {
                        VStack(alignment: .leading,
                               spacing: DS.textSpacing) {
                            Text(font.name).lineLimit(1)
                            Text(font.sizeText)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button(role: .destructive) {
                            fonts.removeAll { $0.id == font.id }
                            exportURL = nil
                        } label: {
                            Image(systemName: "minus.circle.fill")
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(
                            CL("取り除く", "Remove",
                               "移除", "Quitar"))
                    }
                }
                if !fonts.isEmpty {
                    LabeledContent(
                        CL("合計", "Total", "总计", "Total"),
                        value: ByteCountFormatter.string(
                            fromByteCount: Int64(totalBytes),
                            countStyle: .file))
                }
            } header: {
                Text(CL("フォント", "Fonts", "字体", "Fuentes"))
            } footer: {
                Text(CL("TrueType（.ttf）とOpenType（.otf）に対応しています。コレクション形式（.ttc、.otc）は使えません。20個まで、合計30MBまでです。インストールすると対応アプリで使えるフォントが増えます。システム全体のフォントが置き換わるわけではありません。",
                        "TrueType (.ttf) and OpenType (.otf) are supported. Collection formats (.ttc, .otc) cannot be used. Up to 20 fonts, 30 MB in total. Installing adds fonts that apps can use; it does not replace the system font.",
                        "支持 TrueType（.ttf）与 OpenType（.otf）。不能使用集合格式（.ttc、.otc）。最多 20 个、总计 30 MB。安装后会增加应用可用的字体，并不会替换系统字体。",
                        "Se admiten TrueType (.ttf) y OpenType (.otf). Los formatos de colección (.ttc, .otc) no se pueden usar. Hasta 20 fuentes, 30 MB en total. Al instalarlo se añaden fuentes que las apps pueden usar; no sustituye la fuente del sistema."))
            }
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
                    Text(message).font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let exportURL {
                    ShareLink(item: exportURL) {
                        Label(CL("書き出したファイルを共有",
                                 "Share the Exported File",
                                 "共享导出的文件",
                                 "Compartir el archivo exportado"),
                              systemImage: "square.and.arrow.up")
                    }
                }
            } header: {
                Text(CL("結果", "Result", "结果", "Resultado"))
            } footer: {
                Text(CL("未署名の警告と、設定アプリでのパスコード入力は避けられません。作成したファイルは「ファイル」アプリで見える書き出し先に残ります。インストール後はファイルを削除してください。入れたフォントは設定アプリでプロファイルを削除すると消えます。",
                        "The unsigned warning and passcode entry in Settings cannot be avoided. The created file remains in the export location visible in the Files app. Delete the file after installing. Installed fonts are removed by deleting the profile in Settings.",
                        "无法避免未签名警告和在设置中输入密码。创建的文件会保留在“文件”应用可见的导出位置。安装后请删除该文件。在设置中删除描述文件即可移除已安装字体。",
                        "No se puede evitar el aviso sin firmar ni el código en Ajustes. El archivo creado queda en la ubicación de exportación visible en la app Archivos. Borra el archivo después de instalar. Las fuentes instaladas se quitan borrando el perfil en Ajustes."))
            }
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            MoreActionBar(
                status: statusText,
                primaryTitle: CL("作成する", "Create",
                                 "创建", "Crear"),
                primarySymbol: "doc.badge.plus",
                disabled: fonts.isEmpty,
                busy: busy,
                onPrimary: create)
        }
        .fileImporter(isPresented: $importing,
                      allowedContentTypes: fontContentTypes,
                      allowsMultipleSelection: true) { result in
            importFonts(result)
        }
    }

    private var fontContentTypes: [UTType] {
        var types: [UTType] = [.font]
        for ext in ["ttf", "otf"] {
            if let type = UTType(filenameExtension: ext) {
                types.append(type)
            }
        }
        return types
    }

    private func importFonts(
        _ result: Result<[URL], Error>) {
        guard case .success(let urls) = result else { return }
        busy = true
        message = nil
        Task.detached(priority: .userInitiated) {
            var added: [FontProfile.FontFile] = []
            var refused = 0
            for url in urls {
                let scoped = url
                    .startAccessingSecurityScopedResource()
                defer {
                    if scoped {
                        url.stopAccessingSecurityScopedResource()
                    }
                }
                guard let data = try? Data(contentsOf: url),
                      FontProfile.isSupportedFont(data) else {
                    refused += 1
                    continue
                }
                added.append(.init(
                    name: url.lastPathComponent, data: data))
            }
            await MainActor.run {
                busy = false
                for font in added
                where !fonts.contains(where: {
                    $0.name == font.name
                        && $0.data.count == font.data.count
                }) {
                    fonts.append(font)
                }
                exportURL = nil
                if refused > 0 {
                    message = CL(
                        "対応していない形式のファイルが\(refused)個あり、取り込んでいません。TrueType（.ttf）かOpenType（.otf）を選んでください。",
                        "\(refused) file(s) had an unsupported format and were not imported. Choose TrueType (.ttf) or OpenType (.otf).",
                        "有 \(refused) 个文件格式不受支持，未导入。请选择 TrueType（.ttf）或 OpenType（.otf）。",
                        "\(refused) archivo(s) tenían un formato no compatible y no se importaron. Elige TrueType (.ttf) u OpenType (.otf).")
                }
            }
        }
    }

    private func create() {
        guard !busy else { return }
        busy = true
        message = nil
        exportURL = nil
        let name = self.name
        let fonts = self.fonts
        let store = self.store
        Task.detached(priority: .userInitiated) {
            do {
                let url = try FontProfile.create(
                    name: name, fonts: fonts)
                await MainActor.run {
                    busy = false
                    exportURL = url
                    message = CL(
                        "作成しました。共有して設定アプリで入れてください。",
                        "Created. Share it and install it in Settings.",
                        "已创建。共享后在设置中安装。",
                        "Creado. Compártelo e instálalo en Ajustes.")
                    store.appendLog(
                        MoreFeature.fontProfile.title + "："
                        + CL("作成しました。共有して設定アプリで入れてください。",
                             "Created. Share it and install it in Settings.",
                             "已创建。共享后在设置中安装。",
                             "Creado. Compártelo e instálalo en Ajustes."))
                    store.recordHistory(
                        title: MoreFeature.fontProfile.title,
                        detail: CL(
                            "作成しました。共有して設定アプリで入れてください。",
                            "Created. Share it and install it in Settings.",
                            "已创建。共享后在设置中安装。",
                            "Creado. Compártelo e instálalo en Ajustes."))
                }
            } catch {
                await MainActor.run {
                    busy = false
                    message = localizedFailureText(error)
                    store.appendLog(
                        MoreFeature.fontProfile.title + "："
                        + error.localizedDescription)
                }
            }
        }
    }
}
