// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — NFC tag reading and writing with CoreNFC.
// Reads NDEF messages and writes a single text or URL
// record, after an explicit overwrite confirmation.
// Devices without NFC (every iPad) show that plainly
// instead of offering buttons that cannot work.
import CoreNFC
import Foundation
import SwiftUI

enum NFCTag {
    /// One record shown on screen, already in plain words.
    struct RecordText: Identifiable {
        let id = UUID()
        let kind: String
        let value: String
    }

    static var isAvailable: Bool {
        NFCNDEFReaderSession.readingAvailable
    }

    /// Builds the single record a write puts on the tag.
    /// Returns nil for empty input or a URL that is not a
    /// URL, so nothing half-formed is ever written.
    static func makePayload(text: String, isURL: Bool)
        -> NFCNDEFPayload? {
        let trimmed = text.trimmingCharacters(
            in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if isURL {
            guard let url = URL(string: trimmed),
                  url.scheme != nil else { return nil }
            return NFCNDEFPayload.wellKnownTypeURIPayload(url: url)
        }
        return NFCNDEFPayload.wellKnownTypeTextPayload(
            string: trimmed, locale: .current)
    }

    /// URI prefix codes from the NFC Forum URI record type
    /// definition, used to show the full URL that was read.
    static let uriPrefixes: [UInt8: String] = [
        0x00: "", 0x01: "http://www.", 0x02: "https://www.",
        0x03: "http://", 0x04: "https://", 0x05: "tel:",
        0x06: "mailto:", 0x07: "ftp://anonymous:anonymous@",
        0x08: "ftp://ftp.", 0x09: "ftps://", 0x0A: "sftp://",
        0x0B: "smb://", 0x0C: "nfs://", 0x0D: "ftp://",
        0x0E: "dav://", 0x0F: "news:", 0x10: "telnet://",
        0x11: "imap:", 0x12: "rtsp://", 0x13: "urn:",
        0x14: "pop:", 0x15: "sip:", 0x16: "sips:",
        0x17: "tftp:", 0x18: "btspp://", 0x19: "btl2cap://",
        0x1A: "btgoep://", 0x1B: "tcpobex://",
        0x1C: "irdaobex://", 0x1D: "file://",
        0x1E: "urn:epc:id:", 0x1F: "urn:epc:tag:",
        0x20: "urn:epc:pat:", 0x21: "urn:epc:raw:",
        0x22: "urn:epc:", 0x23: "urn:nfc:",
    ]

    /// Turns one read record into plain words. Text and
    /// URL records show their contents; anything else is
    /// named by its type so it is never shown as garbage.
    static func describe(_ payload: NFCNDEFPayload) -> RecordText {
        let type = String(data: payload.type, encoding: .utf8) ?? ""
        if payload.typeNameFormat == .nfcWellKnown, type == "T" {
            return RecordText(
                kind: CL("テキスト", "Text", "文本", "Texto"),
                value: decodeText(payload.payload)
                    ?? CL("読み取れませんでした", "Could not be read",
                          "无法读取", "No se pudo leer"))
        }
        if payload.typeNameFormat == .nfcWellKnown, type == "U" {
            return RecordText(
                kind: "URL",
                value: decodeURI(payload.payload)
                    ?? CL("読み取れませんでした", "Could not be read",
                          "无法读取", "No se pudo leer"))
        }
        let kind = type.isEmpty
            ? CL("その他の記録", "Other record", "其他记录",
                 "Otro registro")
            : type
        let value = String(data: payload.payload, encoding: .utf8)
            ?? CL("\(payload.payload.count) バイトのデータ",
                  "\(payload.payload.count) bytes of data",
                  "\(payload.payload.count) 字节的数据",
                  "\(payload.payload.count) bytes de datos")
        return RecordText(kind: kind, value: value)
    }

    static func decodeText(_ data: Data) -> String? {
        guard let status = data.first else { return nil }
        let languageLength = Int(status & 0x3F)
        let isUTF16 = (status & 0x80) != 0
        guard data.count > 1 + languageLength else { return nil }
        let body = data.dropFirst(1 + languageLength)
        return String(data: Data(body),
                      encoding: isUTF16 ? .utf16 : .utf8)
    }

    static func decodeURI(_ data: Data) -> String? {
        guard let code = data.first,
              let prefix = uriPrefixes[code] else { return nil }
        guard let rest = String(data: Data(data.dropFirst()),
                                encoding: .utf8) else { return nil }
        return prefix + rest
    }
}

// MARK: - Session

@MainActor
final class NFCTagSession: NSObject, ObservableObject,
    NFCNDEFReaderSessionDelegate {
    @Published var busy = false
    @Published var records: [NFCTag.RecordText] = []
    @Published var message: String?

    private var session: NFCNDEFReaderSession?
    private var writePayload: NFCNDEFPayload?

    func read() {
        guard NFCTag.isAvailable, !busy else { return }
        writePayload = nil
        begin(alert: CL("NFCタグをiPhoneの上部に近づけてください。",
                        "Hold the NFC tag near the top of your iPhone.",
                        "将 NFC 标签靠近 iPhone 顶部。",
                        "Acerca la etiqueta NFC a la parte superior del iPhone."))
    }

    func write(text: String, isURL: Bool) {
        guard NFCTag.isAvailable, !busy,
              let payload = NFCTag.makePayload(text: text,
                                               isURL: isURL)
        else { return }
        writePayload = payload
        begin(alert: CL("書き込むNFCタグをiPhoneの上部に近づけてください。",
                        "Hold the NFC tag to write near the top of your iPhone.",
                        "将要写入的 NFC 标签靠近 iPhone 顶部。",
                        "Acerca la etiqueta NFC que quieres escribir a la parte superior del iPhone."))
    }

    private func begin(alert: String) {
        busy = true
        message = nil
        let session = NFCNDEFReaderSession(
            delegate: self, queue: nil,
            invalidateAfterFirstRead: writePayload == nil)
        session.alertMessage = alert
        self.session = session
        session.begin()
    }

    private func finish(_ text: String?) {
        busy = false
        session = nil
        writePayload = nil
        if let text { message = text }
    }

    // MARK: NFCNDEFReaderSessionDelegate

    nonisolated func readerSession(
        _ session: NFCNDEFReaderSession,
        didInvalidateWithError error: Error) {
        let code = (error as? NFCReaderError)?.code
        Task { @MainActor in
            // The reader sheet closing after a finished
            // read or write is normal, not a failure.
            if code == .readerSessionInvalidationErrorFirstNDEFTagRead
                || code == .readerSessionInvalidationErrorUserCanceled {
                if self.busy { self.finish(nil) }
                return
            }
            self.finish(CL("NFCタグを読み取れませんでした。タグを近づけ直して、もう一度試してください。",
                           "The NFC tag could not be read. Hold it close again and try once more.",
                           "无法读取 NFC 标签。请重新靠近标签再试一次。",
                           "No se pudo leer la etiqueta NFC. Acércala de nuevo e inténtalo otra vez."))
        }
    }

    nonisolated func readerSession(
        _ session: NFCNDEFReaderSession,
        didDetectNDEFs messages: [NFCNDEFMessage]) {
        let found = messages.flatMap(\.records)
            .map { NFCTag.describe($0) }
        Task { @MainActor in
            self.records = found
            self.finish(found.isEmpty
                ? CL("タグに記録はありませんでした。",
                     "The tag held no records.",
                     "标签中没有记录。",
                     "La etiqueta no contenía registros.")
                : CL("\(found.count) 件の記録を読み取りました。",
                     "Read \(found.count) record(s).",
                     "已读取 \(found.count) 条记录。",
                     "Se leyeron \(found.count) registro(s)."))
        }
    }

    nonisolated func readerSession(
        _ session: NFCNDEFReaderSession,
        didDetect tags: [NFCNDEFTag]) {
        guard let tag = tags.first else { return }
        Task { @MainActor in
            guard let payload = self.writePayload else {
                session.invalidate()
                self.finish(nil)
                return
            }
            session.connect(to: tag) { error in
                guard error == nil else {
                    session.invalidate(errorMessage:
                        CL("NFCタグに接続できませんでした。",
                           "Could not connect to the NFC tag.",
                           "无法连接到 NFC 标签。",
                           "No se pudo conectar con la etiqueta NFC."))
                    Task { @MainActor in
                        self.finish(CL("NFCタグに接続できませんでした。タグを近づけ直して、もう一度試してください。",
                                       "Could not connect to the NFC tag. Hold it close again and try once more.",
                                       "无法连接到 NFC 标签。请重新靠近标签再试一次。",
                                       "No se pudo conectar con la etiqueta NFC. Acércala de nuevo e inténtalo otra vez."))
                    }
                    return
                }
                tag.queryNDEFStatus { status, capacity, _ in
                    let message = NFCNDEFMessage(records: [payload])
                    switch status {
                    case .readWrite where message.length <= capacity:
                        tag.writeNDEF(message) { error in
                            if error == nil {
                                session.alertMessage =
                                    CL("書き込みました。",
                                       "Written.",
                                       "已写入。",
                                       "Escrito.")
                                session.invalidate()
                                Task { @MainActor in
                                    self.records =
                                        [NFCTag.describe(payload)]
                                    self.finish(
                                        CL("NFCタグに書き込みました。",
                                           "Written to the NFC tag.",
                                           "已写入 NFC 标签。",
                                           "Escrito en la etiqueta NFC."))
                                }
                            } else {
                                session.invalidate(errorMessage:
                                    CL("書き込めませんでした。",
                                       "Could not write.",
                                       "无法写入。",
                                       "No se pudo escribir."))
                                Task { @MainActor in
                                    self.finish(
                                        CL("NFCタグに書き込めませんでした。タグが書き込み可能か確認してください。",
                                           "Could not write to the NFC tag. Check that the tag is writable.",
                                           "无法写入 NFC 标签。请确认标签可写入。",
                                           "No se pudo escribir en la etiqueta NFC. Comprueba que se pueda escribir en ella."))
                                }
                            }
                        }
                    case .readWrite:
                        session.invalidate(errorMessage:
                            CL("タグの容量が足りません。",
                               "The tag does not have enough space.",
                               "标签容量不足。",
                               "La etiqueta no tiene espacio suficiente."))
                        Task { @MainActor in
                            self.finish(
                                CL("内容が長すぎて、このタグには入りません。短くしてください。",
                                   "The content is too long for this tag. Make it shorter.",
                                   "内容太长，无法写入此标签。请缩短内容。",
                                   "El contenido es demasiado largo para esta etiqueta. Acórtalo."))
                        }
                    case .readOnly:
                        session.invalidate(errorMessage:
                            CL("読み取り専用のタグです。",
                               "This tag is read-only.",
                               "此标签为只读。",
                               "Esta etiqueta es de solo lectura."))
                        Task { @MainActor in
                            self.finish(
                                CL("このタグは読み取り専用のため、書き込めません。",
                                   "This tag is read-only, so it cannot be written.",
                                   "此标签为只读，无法写入。",
                                   "Esta etiqueta es de solo lectura, así que no se puede escribir en ella."))
                        }
                    default:
                        session.invalidate(errorMessage:
                            CL("書き込めないタグです。",
                               "This tag cannot be written.",
                               "此标签无法写入。",
                               "No se puede escribir en esta etiqueta."))
                        Task { @MainActor in
                            self.finish(
                                CL("このタグには書き込めませんでした。",
                                   "This tag could not be written.",
                                   "无法写入此标签。",
                                   "No se pudo escribir en esta etiqueta."))
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Screen

struct NFCTagView: View {
    @StateObject private var session = NFCTagSession()
    @State private var writeText = ""
    @State private var writeIsURL = false
    @State private var confirmingWrite = false

    private var canWrite: Bool {
        NFCTag.makePayload(text: writeText, isURL: writeIsURL) != nil
    }

    var body: some View {
        List {
            if !NFCTag.isAvailable {
                Section {
                    Label(CL("この端末ではNFCタグを読み書きできません。NFCを搭載したiPhoneで使ってください。",
                             "This device cannot read or write NFC tags. Use an iPhone with NFC.",
                             "此设备无法读写 NFC 标签。请使用支持 NFC 的 iPhone。",
                             "Este dispositivo no puede leer ni escribir etiquetas NFC. Usa un iPhone con NFC."),
                          systemImage: "sensor.tag.radiowaves.forward")
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                Section {
                    Button {
                        session.read()
                    } label: {
                        Label(CL("タグを読み取る", "Read a Tag",
                                 "读取标签", "Leer una etiqueta"),
                              systemImage: "sensor.tag.radiowaves.forward.fill")
                    }
                    .disabled(session.busy)
                    if session.busy {
                        HStack(spacing: DS.rowSpacing) {
                            ProgressView()
                            Text(CL("タグを近づけてください…",
                                    "Hold a tag close…",
                                    "请靠近标签…",
                                    "Acerca una etiqueta…"))
                                .foregroundStyle(.secondary)
                        }
                    }
                    if let message = session.message {
                        Text(message).font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } header: {
                    Text(CL("読み取り", "Reading", "读取", "Lectura"))
                }

                if !session.records.isEmpty {
                    Section {
                        ForEach(session.records) { record in
                            VStack(alignment: .leading,
                                   spacing: DS.textSpacing) {
                                Text(record.kind)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                Text(record.value)
                                    .textSelection(.enabled)
                                    .fixedSize(horizontal: false,
                                               vertical: true)
                            }
                            .padding(.vertical, 2)
                        }
                    } header: {
                        Text(CL("読み取った記録", "Records Read",
                                "已读取的记录", "Registros leídos"))
                    }
                }

                Section {
                    Picker(CL("書き込む種類", "Kind to Write",
                              "写入类型", "Tipo para escribir"),
                           selection: $writeIsURL) {
                        Text(CL("テキスト", "Text", "文本", "Texto"))
                            .tag(false)
                        Text("URL").tag(true)
                    }
                    .pickerStyle(.segmented)
                    TextField(writeIsURL ? "https://example.com"
                                : CL("書き込むテキスト", "Text to write",
                                     "要写入的文本", "Texto para escribir"),
                              text: $writeText)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button {
                        confirmingWrite = true
                    } label: {
                        Label(CL("タグに書き込む", "Write to a Tag",
                                 "写入标签", "Escribir en una etiqueta"),
                              systemImage: "square.and.pencil")
                    }
                    .disabled(session.busy || !canWrite)
                    if !writeText.isEmpty && !canWrite {
                        Text(CL("URLの形式を確認してください。",
                                "Check the URL format.",
                                "请检查 URL 格式。",
                                "Comprueba el formato de la URL."))
                            .font(.footnote).foregroundStyle(.red)
                    }
                } header: {
                    Text(CL("書き込み", "Writing", "写入", "Escritura"))
                } footer: {
                    Text(CL("書き込むと、タグに入っていた記録はすべて消えて、この1件だけになります。",
                            "Writing replaces every record on the tag with this one.",
                            "写入后，标签中原有的记录将被全部替换为这一条。",
                            "Al escribir, todos los registros de la etiqueta se sustituyen por este."))
                }
            }
        }
        .listStyle(.insetGrouped)
        .confirmationDialog(
            CL("タグの記録を上書きしますか？",
               "Overwrite the Records on the Tag?",
               "要覆盖标签中的记录吗？",
               "¿Sobrescribir los registros de la etiqueta?"),
            isPresented: $confirmingWrite,
            titleVisibility: .visible) {
            Button(CL("上書きして書き込む", "Overwrite and Write",
                      "覆盖并写入", "Sobrescribir y escribir"),
                   role: .destructive) {
                session.write(text: writeText, isURL: writeIsURL)
            }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) {}
        } message: {
            Text(CL("タグに入っていた記録はすべて消えます。元に戻せません。",
                    "Every record on the tag will be erased. This cannot be undone.",
                    "标签中原有的记录将被全部删除，无法恢复。",
                    "Se borrarán todos los registros de la etiqueta. No se puede deshacer."))
        }
    }
}
