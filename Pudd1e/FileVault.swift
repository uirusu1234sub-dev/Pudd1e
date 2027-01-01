// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — encrypted file vault. Files are encrypted
// inside this app's own container with AES-256-GCM; the
// key comes from the password through PBKDF2 with a
// per-file random salt. The password itself is never
// stored, so a forgotten password cannot be recovered.
// File names and sizes stay visible in the list; only
// the contents are encrypted.
import CommonCrypto
import CryptoKit
import Foundation
import SwiftUI
import UniformTypeIdentifiers

enum FileVault {
    struct Entry: Codable, Identifiable {
        var id: UUID
        var name: String
        var size: Int64
        var date: Date
    }

    static let magic = Data("PUDD1EV1".utf8)
    static let saltLength = 16
    static let iterations: UInt32 = 210_000

    static var directory: URL {
        Store.supportDirectory.appendingPathComponent(
            "FileVault", isDirectory: true)
    }
    private static var indexURL: URL {
        directory.appendingPathComponent("index.json")
    }
    private static func blobURL(_ id: UUID) -> URL {
        directory.appendingPathComponent(id.uuidString + ".vault")
    }

    static func entries() -> [Entry] {
        guard let data = try? Data(contentsOf: indexURL),
              let list = try? JSONDecoder().decode(
                [Entry].self, from: data) else { return [] }
        return list.sorted { $0.date > $1.date }
    }

    private static func saveIndex(_ list: [Entry]) throws {
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(list)
        try data.write(to: indexURL, options: .atomic)
        guard try Data(contentsOf: indexURL) == data else {
            throw failure()
        }
    }

    private static func failure() -> NSError {
        MoreFiles.error(
            "金庫に保存できませんでした。空き容量を確認してください。",
            "Could not save to the vault. Check the available space.",
            "无法保存到金库。请检查可用空间。",
            "No se pudo guardar en la caja fuerte. Comprueba el espacio disponible.")
    }

    // MARK: - Encryption

    /// PBKDF2-HMAC-SHA256 key derivation. The iteration
    /// count is a parameter only so the automatic test
    /// can run a fast round trip; real files always use
    /// the full count above.
    static func deriveKey(password: String, salt: Data,
                          iterations: UInt32) -> SymmetricKey? {
        var derived = Data(count: 32)
        let passwordData = Data(password.utf8)
        let status = derived.withUnsafeMutableBytes { derivedBytes in
            salt.withUnsafeBytes { saltBytes in
                passwordData.withUnsafeBytes { passwordBytes in
                    CCKeyDerivationPBKDF(
                        CCPBKDFAlgorithm(kCCPBKDF2),
                        passwordBytes.baseAddress?
                            .assumingMemoryBound(to: Int8.self),
                        passwordData.count,
                        saltBytes.baseAddress?
                            .assumingMemoryBound(to: UInt8.self),
                        salt.count,
                        CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                        iterations,
                        derivedBytes.baseAddress?
                            .assumingMemoryBound(to: UInt8.self),
                        derived.count)
                }
            }
        }
        guard status == kCCSuccess else { return nil }
        return SymmetricKey(data: derived)
    }

    /// Layout: magic, then the salt, then the AES-GCM
    /// sealed box (nonce, ciphertext and tag together).
    static func encrypt(_ data: Data, password: String,
                        iterations: UInt32 = FileVault.iterations)
        throws -> Data {
        var salt = Data(count: saltLength)
        let status = salt.withUnsafeMutableBytes { bytes in
            SecRandomCopyBytes(kSecRandomDefault, saltLength,
                               bytes.baseAddress!)
        }
        guard status == errSecSuccess,
              let key = deriveKey(password: password, salt: salt,
                                  iterations: iterations),
              let sealed = try? AES.GCM.seal(data, using: key),
              let combined = sealed.combined else {
            throw failure()
        }
        return magic + salt + combined
    }

    /// Returns nil for a wrong password and for anything
    /// that is not a vault file, without telling which.
    static func decrypt(_ blob: Data, password: String,
                        iterations: UInt32 = FileVault.iterations)
        -> Data? {
        let header = magic.count + saltLength
        guard blob.count > header,
              blob.prefix(magic.count) == magic else { return nil }
        let salt = Data(blob.dropFirst(magic.count)
            .prefix(saltLength))
        let combined = Data(blob.dropFirst(header))
        guard let key = deriveKey(password: password, salt: salt,
                                  iterations: iterations),
              let box = try? AES.GCM.SealedBox(combined: combined),
              let opened = try? AES.GCM.open(box, using: key)
        else { return nil }
        return opened
    }

    // MARK: - Vault operations

    static func add(name: String, data: Data,
                    password: String) throws -> Entry {
        let blob = try encrypt(data, password: password)
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true)
        let entry = Entry(id: UUID(), name: name,
                          size: Int64(data.count), date: Date())
        let url = blobURL(entry.id)
        do {
            try blob.write(to: url, options: .atomic)
            guard try Data(contentsOf: url) == blob else {
                throw failure()
            }
            try saveIndex(entries() + [entry])
        } catch {
            try? FileManager.default.removeItem(at: url)
            throw (error as NSError).domain == "Pudd1e"
                ? error : failure()
        }
        return entry
    }

    /// Decrypts one entry into a temporary file with its
    /// original name, ready to share. Nil means the
    /// password did not open it.
    static func export(_ entry: Entry,
                       password: String) throws -> URL? {
        guard let blob = try? Data(contentsOf: blobURL(entry.id))
        else { throw failure() }
        guard let data = decrypt(blob, password: password)
        else { return nil }
        let safeName = entry.name
            .components(separatedBy:
                CharacterSet(charactersIn: "/:\\"))
            .joined(separator: "-")
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(
                "Pudd1eVault-" + entry.id.uuidString,
                isDirectory: true)
            .appendingPathComponent(
                safeName.isEmpty ? "file" : safeName)
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
        return url
    }

    static func delete(_ entry: Entry) throws {
        try saveIndex(entries().filter { $0.id != entry.id })
        try? FileManager.default.removeItem(at: blobURL(entry.id))
    }
}

// MARK: - Screen

struct FileVaultView: View {
    @State private var entries: [FileVault.Entry] = []
    @State private var importing = false
    @State private var pendingName = ""
    @State private var pendingData: Data?
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var exporting: FileVault.Entry?
    @State private var exportPassword = ""
    @State private var exportedURL: URL?
    @State private var deleting: FileVault.Entry?
    @State private var busy = false
    @State private var message: String?

    private var canAdd: Bool {
        pendingData != nil && !newPassword.isEmpty
            && newPassword == confirmPassword && !busy
    }

    var body: some View {
        List {
            Section {
                Label(CL("パスワードを忘れると、中身は二度と取り出せません。パスワードはどこにも保存されません。",
                         "If you forget the password, the contents can never be taken out again. The password is not stored anywhere.",
                         "如果忘记密码，内容将永远无法取出。密码不会保存在任何地方。",
                         "Si olvidas la contraseña, el contenido no se podrá sacar nunca más. La contraseña no se guarda en ningún sitio."),
                      systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Section {
                Button {
                    importing = true
                } label: {
                    Label(CL("ファイルを選ぶ", "Choose a File",
                             "选择文件", "Elegir un archivo"),
                          systemImage: "folder.fill")
                }
                .disabled(busy)
                if let pendingData {
                    LabeledContent(
                        CL("選んだファイル", "Chosen File",
                           "已选文件", "Archivo elegido")) {
                        Text("\(pendingName) · \(ByteCountFormatStyle().format(Int64(pendingData.count)))")
                            .lineLimit(1).truncationMode(.middle)
                    }
                    SecureField(CL("パスワード", "Password",
                                   "密码", "Contraseña"),
                                text: $newPassword)
                    SecureField(CL("パスワード（確認）",
                                   "Password (again)",
                                   "密码（确认）",
                                   "Contraseña (otra vez)"),
                                text: $confirmPassword)
                    if !confirmPassword.isEmpty
                        && newPassword != confirmPassword {
                        Text(CL("パスワードが一致しません。",
                                "The passwords do not match.",
                                "两次密码不一致。",
                                "Las contraseñas no coinciden."))
                            .font(.footnote).foregroundStyle(.red)
                    }
                    Button {
                        addPending()
                    } label: {
                        Label(CL("暗号化して金庫に入れる",
                                 "Encrypt and Put in the Vault",
                                 "加密并放入金库",
                                 "Cifrar y guardar en la caja fuerte"),
                              systemImage: "lock.fill")
                    }
                    .disabled(!canAdd)
                }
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
            } header: {
                Text(CL("金庫に入れる", "Put in the Vault",
                        "放入金库", "Guardar en la caja fuerte"))
            } footer: {
                Text(CL("ファイルごとにパスワードを決められます。ファイル名と大きさは一覧に見えますが、中身は暗号化されます。",
                        "Each file can have its own password. Names and sizes stay visible in the list; only the contents are encrypted.",
                        "每个文件可以有自己的密码。文件名和大小在列表中可见，只有内容被加密。",
                        "Cada archivo puede tener su propia contraseña. Los nombres y tamaños se ven en la lista; solo se cifra el contenido."))
            }

            Section {
                if entries.isEmpty {
                    ContentUnavailableView(
                        CL("金庫は空です", "The Vault Is Empty",
                           "金库为空", "La caja fuerte está vacía"),
                        systemImage: "lock.doc",
                        description: Text(CL("ファイルを選んで暗号化すると、ここに並びます。",
                                             "Choose a file and encrypt it, and it will appear here.",
                                             "选择文件并加密后，它会出现在这里。",
                                             "Elige un archivo y cífralo, y aparecerá aquí.")))
                        .listRowBackground(Color.clear)
                }
                ForEach(entries) { entry in
                    VStack(alignment: .leading,
                           spacing: DS.textSpacing) {
                        Text(entry.name).lineLimit(1)
                            .truncationMode(.middle)
                        Text("\(ByteCountFormatStyle().format(entry.size)) · \(entry.date.localizedFormatted(date: .abbreviated, time: .shortened))")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        HStack(spacing: DS.rowSpacing) {
                            Button {
                                exporting = entry
                                exportPassword = ""
                                exportedURL = nil
                            } label: {
                                Label(CL("取り出す", "Take Out",
                                         "取出", "Sacar"),
                                      systemImage: "lock.open.fill")
                            }
                            .secondaryAction()
                            Button(role: .destructive) {
                                deleting = entry
                            } label: {
                                Image(systemName: "trash")
                            }
                            .secondaryAction()
                            .accessibilityLabel(
                                CL("金庫から削除する",
                                   "Delete from the Vault",
                                   "从金库删除",
                                   "Eliminar de la caja fuerte"))
                        }
                    }
                    .padding(.vertical, 2)
                }
            } header: {
                Text(CL("金庫の中身", "In the Vault",
                        "金库内容", "En la caja fuerte"))
            }
        }
        .listStyle(.insetGrouped)
        .onAppear { entries = FileVault.entries() }
        .fileImporter(isPresented: $importing,
                      allowedContentTypes: [.item]) { result in
            guard case .success(let url) = result else { return }
            let scoped = url.startAccessingSecurityScopedResource()
            defer {
                if scoped { url.stopAccessingSecurityScopedResource() }
            }
            if let data = try? Data(contentsOf: url) {
                pendingName = url.lastPathComponent
                pendingData = data
                newPassword = ""
                confirmPassword = ""
                message = nil
            } else {
                message = CL("選んだファイルを読み取れませんでした。",
                             "The chosen file could not be read.",
                             "无法读取所选文件。",
                             "No se pudo leer el archivo elegido.")
            }
        }
        .sheet(item: $exporting) { entry in
            NavigationStack {
                List {
                    Section {
                        Text(entry.name).lineLimit(1)
                            .truncationMode(.middle)
                        SecureField(CL("パスワード", "Password",
                                       "密码", "Contraseña"),
                                    text: $exportPassword)
                        if let exportedURL {
                            ShareLink(item: exportedURL) {
                                Label(CL("復号したファイルを共有",
                                         "Share the Decrypted File",
                                         "共享已解密文件",
                                         "Compartir el archivo descifrado"),
                                      systemImage:
                                        "square.and.arrow.up")
                            }
                        } else {
                            Button {
                                export(entry)
                            } label: {
                                Label(CL("パスワードで開く",
                                         "Open with the Password",
                                         "用密码打开",
                                         "Abrir con la contraseña"),
                                      systemImage: "lock.open.fill")
                            }
                            .disabled(exportPassword.isEmpty || busy)
                        }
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
                                .fixedSize(horizontal: false,
                                           vertical: true)
                        }
                    } footer: {
                        Text(CL("パスワードが違うと開けません。金庫の中身はそのまま残ります。",
                                "A wrong password will not open it. The vault copy stays as it is.",
                                "密码错误将无法打开。金库中的副本保持不变。",
                                "Con una contraseña incorrecta no se abrirá. La copia de la caja fuerte queda como está."))
                    }
                }
                .listStyle(.insetGrouped)
                .navigationTitle(CL("取り出す", "Take Out",
                                    "取出", "Sacar"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(CL("閉じる", "Close",
                                  "关闭", "Cerrar")) {
                            exporting = nil
                            exportPassword = ""
                            exportedURL = nil
                        }
                    }
                }
            }
        }
        .confirmationDialog(
            CL("金庫から削除しますか？",
               "Delete from the Vault?",
               "要从金库删除吗？",
               "¿Eliminar de la caja fuerte?"),
            isPresented: Binding(get: { deleting != nil },
                                 set: { if !$0 { deleting = nil } }),
            titleVisibility: .visible) {
            Button(CL("削除", "Delete", "删除", "Eliminar"),
                   role: .destructive) {
                if let deleting {
                    do {
                        try FileVault.delete(deleting)
                        entries = FileVault.entries()
                        message = CL("削除しました。",
                                     "Deleted.",
                                     "已删除。",
                                     "Eliminado.")
                    } catch {
                        message = localizedFailureText(error)
                    }
                }
                deleting = nil
            }
            Button(CL("キャンセル", "Cancel", "取消", "Cancelar"),
                   role: .cancel) { deleting = nil }
        } message: {
            Text(CL("暗号化された中身ごと消えます。元に戻せません。",
                    "The encrypted contents are erased with it. This cannot be undone.",
                    "加密内容将一并删除，无法恢复。",
                    "El contenido cifrado se borra con él. No se puede deshacer."))
        }
    }

    private func addPending() {
        guard let data = pendingData, canAdd else { return }
        busy = true
        message = nil
        let name = pendingName
        let password = newPassword
        Task.detached(priority: .userInitiated) {
            do {
                _ = try FileVault.add(name: name, data: data,
                                      password: password)
                await MainActor.run {
                    entries = FileVault.entries()
                    pendingData = nil
                    pendingName = ""
                    newPassword = ""
                    confirmPassword = ""
                    busy = false
                    message = CL("暗号化して金庫に入れました。",
                                 "Encrypted and put in the vault.",
                                 "已加密并放入金库。",
                                 "Cifrado y guardado en la caja fuerte.")
                }
            } catch {
                await MainActor.run {
                    busy = false
                    message = localizedFailureText(error)
                }
            }
        }
    }

    private func export(_ entry: FileVault.Entry) {
        guard !busy else { return }
        busy = true
        message = nil
        let password = exportPassword
        Task.detached(priority: .userInitiated) {
            do {
                let url = try FileVault.export(entry,
                                               password: password)
                await MainActor.run {
                    busy = false
                    if let url {
                        exportedURL = url
                        message = CL("開けました。共有から保存できます。",
                                     "Opened. Save it from the share sheet.",
                                     "已打开。可通过共享保存。",
                                     "Abierto. Guárdalo desde la hoja de compartir.")
                    } else {
                        message = CL("パスワードが違うため、開けませんでした。",
                                     "The password was wrong, so it could not be opened.",
                                     "密码错误，无法打开。",
                                     "La contraseña era incorrecta, así que no se pudo abrir.")
                    }
                }
            } catch {
                await MainActor.run {
                    busy = false
                    message = localizedFailureText(error)
                }
            }
        }
    }
}
