// SPDX-License-Identifier: GPL-3.0-only
// poth0le — built-in small language model (SLM) for the AI guide.
//
// Runtime: llama.cpp (MIT) via the LlamaSwift package, which
// re-exports the official llama.cpp XCFramework.
// Model: Qwen2.5-1.5B-Instruct, Q4_K_M GGUF (Apache-2.0, Qwen team).
// The model file (~1.1 GB) is downloaded on request from the
// official Qwen Hugging Face repository and verified by SHA-256;
// it is not bundled in the IPA. Inference is fully on-device and
// free: no account, no API key, no personal account is contacted.
// The guide speaks as poth0le's own dedicated assistant.
import Foundation
import CryptoKit
import LlamaSwift

enum SLMModel {
    static let displayName = "Qwen2.5-1.5B-Instruct (Q4_K_M)"
    static let fileName = "qwen2.5-1.5b-instruct-q4_k_m.gguf"
    static let downloadURL = URL(string:
        "https://huggingface.co/Qwen/Qwen2.5-1.5B-Instruct-GGUF/resolve/main/qwen2.5-1.5b-instruct-q4_k_m.gguf")!
    static let expectedBytes: Int64 = 1_117_320_736
    static let expectedSHA256 =
        "6a1a2eb6d15622bf3c96857206351ba97e1af16c30d7a74ee38970e434e9407e"

    static var fileURL: URL {
        let base = FileManager.default.urls(
            for: .applicationSupportDirectory, in: .userDomainMask).first!
        return base.appendingPathComponent(fileName)
    }
    static var isDownloaded: Bool {
        let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path)
        return (attrs?[.size] as? NSNumber)?.int64Value == expectedBytes
    }
    static func delete() {
        SLMEngine.shared.unload()
        try? FileManager.default.removeItem(at: fileURL)
    }
}

/// Downloads the model with progress and verifies its SHA-256.
@MainActor
final class SLMDownloader: NSObject, ObservableObject {
    static let shared = SLMDownloader()
    @Published var progress: Double = 0
    @Published var downloading = false
    @Published var errorText = ""
    private var task: URLSessionDownloadTask?

    func start() {
        guard !downloading, !SLMModel.isDownloaded else { return }
        downloading = true
        errorText = ""
        progress = 0
        let session = URLSession(configuration: .default,
                                 delegate: self, delegateQueue: nil)
        task = session.downloadTask(with: SLMModel.downloadURL)
        task?.resume()
    }

    func cancel() {
        task?.cancel()
        downloading = false
    }

    fileprivate func finish(location: URL?, error: Error?) {
        downloading = false
        guard let location, error == nil else {
            if (error as NSError?)?.code != NSURLErrorCancelled {
                errorText = L("ダウンロードに失敗しました。通信環境をご確認の上、もう一度お試しください。")
            }
            return
        }
        do {
            let digest = try Self.sha256(of: location)
            guard digest == SLMModel.expectedSHA256 else {
                errorText = L("ダウンロードしたファイルの確認に失敗しました。もう一度お試しください。")
                return
            }
            let dest = SLMModel.fileURL
            try FileManager.default.createDirectory(
                at: dest.deletingLastPathComponent(),
                withIntermediateDirectories: true)
            try? FileManager.default.removeItem(at: dest)
            try FileManager.default.moveItem(at: location, to: dest)
            progress = 1
        } catch {
            errorText = L("ダウンロードに失敗しました。通信環境をご確認の上、もう一度お試しください。")
        }
    }

    private static func sha256(of url: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var hasher = SHA256()
        while let chunk = try handle.read(upToCount: 1 << 20), !chunk.isEmpty {
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}

extension SLMDownloader: URLSessionDownloadDelegate {
    nonisolated func urlSession(_ session: URLSession,
                                downloadTask: URLSessionDownloadTask,
                                didWriteData bytesWritten: Int64,
                                totalBytesWritten: Int64,
                                totalBytesExpectedToWrite: Int64) {
        let total = totalBytesExpectedToWrite > 0
            ? totalBytesExpectedToWrite : SLMModel.expectedBytes
        let value = Double(totalBytesWritten) / Double(total)
        Task { @MainActor in self.progress = min(value, 1) }
    }

    nonisolated func urlSession(_ session: URLSession,
                                downloadTask: URLSessionDownloadTask,
                                didFinishDownloadingTo location: URL) {
        // The temporary file is removed when this returns, so move
        // it aside first, then verify on the main actor.
        let staging = FileManager.default.temporaryDirectory
            .appendingPathComponent("poth0le-slm-download.gguf")
        try? FileManager.default.removeItem(at: staging)
        do {
            try FileManager.default.moveItem(at: location, to: staging)
            Task { @MainActor in self.finish(location: staging, error: nil) }
        } catch {
            Task { @MainActor in self.finish(location: nil, error: error) }
        }
    }

    nonisolated func urlSession(_ session: URLSession,
                                task: URLSessionTask,
                                didCompleteWithError error: Error?) {
        guard let error else { return }
        Task { @MainActor in self.finish(location: nil, error: error) }
    }
}

/// llama.cpp inference, isolated in an actor so generation never
/// blocks the UI. One model is kept loaded at a time.
actor SLMEngine {
    static let shared = SLMEngine()
    private var handle: Handle?
    private let contextLength: Int32 = 4096

    private final class Handle: @unchecked Sendable {
        let model: OpaquePointer
        let ctx: OpaquePointer
        let vocab: OpaquePointer
        let template: String?
        init(model: OpaquePointer, ctx: OpaquePointer) {
            self.model = model
            self.ctx = ctx
            vocab = llama_model_get_vocab(model)
            template = llama_model_chat_template(model, nil)
                .map { String(cString: $0) }
        }
        deinit {
            llama_free(ctx)
            llama_model_free(model)
        }
    }

    nonisolated func unload() {
        Task { await self.release() }
    }
    private func release() { handle = nil }

    private func load() throws -> Handle {
        if let handle { return handle }
        llama_backend_init()
        var mp = llama_model_default_params()
        mp.n_gpu_layers = 99
        guard let model = llama_model_load_from_file(SLMModel.fileURL.path, mp)
        else { throw URLError(.cannotOpenFile) }
        var cp = llama_context_default_params()
        cp.n_ctx = UInt32(contextLength)
        cp.n_batch = cp.n_ctx
        cp.n_ubatch = 512
        let threads = Int32(max(2, ProcessInfo.processInfo.activeProcessorCount - 2))
        cp.n_threads = threads
        cp.n_threads_batch = threads
        guard let ctx = llama_init_from_model(model, cp) else {
            llama_model_free(model)
            throw URLError(.cannotOpenFile)
        }
        let loaded = Handle(model: model, ctx: ctx)
        handle = loaded
        return loaded
    }

    func generate(system: String, user: String, maxTokens: Int = 256) throws -> String {
        let handle = try load()
        let ctx = handle.ctx
        let vocab = handle.vocab
        llama_memory_clear(llama_get_memory(ctx), true)

        let prompt = applyTemplate(handle: handle,
                                   messages: [("system", system), ("user", user)])
        var tokens = tokenize(handle: handle, text: prompt)
        guard !tokens.isEmpty,
              tokens.count <= Int(contextLength) - maxTokens
        else { throw URLError(.dataLengthExceedsMaximum) }

        guard let sampler = llama_sampler_chain_init(
            llama_sampler_chain_default_params())
        else { throw URLError(.cannotDecodeRawData) }
        defer { llama_sampler_free(sampler) }
        llama_sampler_chain_add(sampler, llama_sampler_init_greedy())

        let ok = tokens.withUnsafeMutableBufferPointer {
            llama_decode(ctx, llama_batch_get_one($0.baseAddress,
                                                  Int32($0.count))) == 0
        }
        guard ok else { throw URLError(.cannotDecodeRawData) }

        var bytes: [UInt8] = []
        for _ in 0..<maxTokens {
            var token = llama_sampler_sample(sampler, ctx, -1)
            if llama_vocab_is_eog(vocab, token) { break }
            bytes += piece(handle: handle, token: token)
            let next = withUnsafeMutablePointer(to: &token) {
                llama_decode(ctx, llama_batch_get_one($0, 1))
            }
            if next != 0 { break }
        }
        return String(decoding: bytes, as: UTF8.self)
    }

    private func applyTemplate(handle: Handle,
                               messages: [(String, String)]) -> String {
        let roles = messages.map { strdup($0.0)! }
        let contents = messages.map { strdup($0.1)! }
        defer { (roles + contents).forEach { free($0) } }
        var chat = zip(roles, contents).map {
            llama_chat_message(role: $0, content: $1)
        }
        var buf = [CChar](repeating: 0, count: 65_536)
        var n = llama_chat_apply_template(handle.template, &chat,
                                          chat.count, true, &buf,
                                          Int32(buf.count))
        if n > buf.count {
            buf = [CChar](repeating: 0, count: Int(n) + 1)
            n = llama_chat_apply_template(handle.template, &chat,
                                          chat.count, true, &buf,
                                          Int32(buf.count))
        }
        if n > 0 {
            return String(decoding: buf.prefix(Int(n))
                .map { UInt8(bitPattern: $0) }, as: UTF8.self)
        }
        return messages.map {
            "<|im_start|>\($0.0)\n\($0.1)<|im_end|>\n"
        }.joined() + "<|im_start|>assistant\n"
    }

    private func tokenize(handle: Handle, text: String) -> [llama_token] {
        let len = Int32(text.utf8.count)
        let needed = -llama_tokenize(handle.vocab, text, len, nil, 0, false, true)
        guard needed > 0 else { return [] }
        var tokens = [llama_token](repeating: 0, count: Int(needed))
        let n = llama_tokenize(handle.vocab, text, len, &tokens, needed, false, true)
        return n > 0 ? Array(tokens.prefix(Int(n))) : []
    }

    private func piece(handle: Handle, token: llama_token) -> [UInt8] {
        var buf = [CChar](repeating: 0, count: 64)
        var n = llama_token_to_piece(handle.vocab, token, &buf,
                                     Int32(buf.count), 0, false)
        if n < 0 {
            buf = [CChar](repeating: 0, count: Int(-n))
            n = llama_token_to_piece(handle.vocab, token, &buf,
                                     Int32(buf.count), 0, false)
        }
        return n > 0 ? buf.prefix(Int(n)).map { UInt8(bitPattern: $0) } : []
    }
}
