// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — beta-only photo reading test. A chosen photo
// is read with the same readers the camera uses: the
// fine background pixels first, then the older
// blue-particle pattern. The result is shown for
// checking only; nothing is staged, restored or
// changed here. Every entry point is gated by the beta
// version name, so release builds never show this mode
// and the deleted photo load item stays deleted there.
import PhotosUI
import SwiftUI
import UIKit

struct BetaPhotoReadTestView: View {
    static var title: String {
        CL("読み取りテスト", "Reading Test",
           "读取测试", "Prueba de lectura")
    }
    static var detail: String {
        CL("ベータ版のみ。写真から背景の画素や青い粒子の模様を読み取ります",
           "Beta only. Read the background pixels or blue-particle pattern from a photo",
           "仅限测试版。从照片读取背景像素或蓝色粒子图案",
           "Solo beta. Lee los píxeles de fondo o el patrón de partículas azules desde una foto")
    }

    private enum Result {
        case none
        case reading
        case backgroundCode(code: String, score: Double,
                            seconds: Double)
        case particlePattern(presetCount: Int, onCount: Int,
                             seconds: Double)
        case failed(seconds: Double)
    }

    @State private var photoItem: PhotosPickerItem?
    @State private var photo: UIImage?
    @State private var result: Result = .none
    @State private var generation = 0
    @State private var copied = false

    var body: some View {
        Group {
            if BetaBuild.isBeta {
                content
            } else {
                ContentUnavailableView(
                    CL("ベータ版のみ", "Beta Only",
                       "仅限测试版", "Solo beta"),
                    systemImage: "camera.viewfinder",
                    description: Text(CL(
                        "読み取りテストは正式版では表示されません。",
                        "The reading test does not appear in release versions.",
                        "正式版不显示读取测试。",
                        "La prueba de lectura no aparece en versiones finales.")))
            }
        }
        .navigationTitle(Self.title)
        .navigationBarTitleDisplayMode(.inline)
        // The reading test is a reading screen, so it
        // stays in light appearance like the sending
        // screen and the live camera screen.
        .preferredColorScheme(.light)
        .onChange(of: photoItem) { _, newItem in
            guard let newItem else { return }
            load(newItem)
        }
    }

    private var content: some View {
        List {
            Section {
                PhotosPicker(selection: $photoItem,
                             matching: .images) {
                    HStack(spacing: DS.rowSpacing) {
                        RowLabel(
                            title: CL("写真を選ぶ",
                                      "Choose a Photo",
                                      "选择照片",
                                      "Elegir una foto"),
                            detail: photo == nil
                                ? CL("未選択", "Not selected",
                                     "未选择", "Sin seleccionar")
                                : CL("選択済み", "Selected",
                                     "已选择", "Seleccionada"),
                            symbol: "photo.fill", color: .cyan)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                            .accessibilityHidden(true)
                    }
                    .contentShape(Rectangle())
                }
                if let photo {
                    Image(uiImage: photo)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(
                            cornerRadius: DS.imageRadius,
                            style: .continuous))
                        .accessibilityLabel(CL(
                            "選んだ写真", "Chosen photo",
                            "所选照片", "Foto elegida"))
                    Text(CL("\(Int(photo.size.width * photo.scale)) × \(Int(photo.size.height * photo.scale)) ピクセル",
                            "\(Int(photo.size.width * photo.scale)) × \(Int(photo.size.height * photo.scale)) pixels",
                            "\(Int(photo.size.width * photo.scale)) × \(Int(photo.size.height * photo.scale)) 像素",
                            "\(Int(photo.size.width * photo.scale)) × \(Int(photo.size.height * photo.scale)) píxeles"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text(CL("写真", "Photo", "照片", "Foto"))
            } footer: {
                Text(CL("送る側の画面を撮影した写真を選んでください。読み取りだけを行い、設定は変更しません。",
                        "Choose a photo of the sending screen. This only reads it and does not change settings.",
                        "请选择拍摄发送画面的照片。这里只读取，不会更改设置。",
                        "Elige una foto de la pantalla de envío. Solo se lee y no se cambian los ajustes."))
            }

            Section {
                switch result {
                case .none:
                    Label(CL("写真を選ぶと読み取ります。",
                             "Choose a photo and it will be read.",
                             "选择照片后将进行读取。",
                             "Elige una foto y se leerá."),
                          systemImage: "camera.viewfinder")
                        .foregroundStyle(.secondary)
                case .reading:
                    HStack(spacing: DS.rowSpacing) {
                        ProgressView()
                        Text(CL("読み取っています…",
                                "Reading…",
                                "正在读取…",
                                "Leyendo…"))
                            .foregroundStyle(.secondary)
                    }
                case .backgroundCode(let code, let score,
                                     let seconds):
                    Label(CL("背景の画素を読み取りました。",
                             "Read the background pixels.",
                             "已读取背景像素。",
                             "Píxeles de fondo leídos."),
                          systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text(CL("位置合わせの一致度 \(score.formatted(.number.precision(.fractionLength(2)))) · \(seconds.formatted(.number.precision(.fractionLength(1))))秒",
                            "Alignment score \(score.formatted(.number.precision(.fractionLength(2)))) · \(seconds.formatted(.number.precision(.fractionLength(1)))) seconds",
                            "对齐一致度 \(score.formatted(.number.precision(.fractionLength(2)))) · \(seconds.formatted(.number.precision(.fractionLength(1)))) 秒",
                            "Puntuación de alineación \(score.formatted(.number.precision(.fractionLength(2)))) · \(seconds.formatted(.number.precision(.fractionLength(1)))) segundos"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Text(code)
                        .font(.system(.footnote,
                                      design: .monospaced))
                        .textSelection(.enabled)
                    Button {
                        UIPasteboard.general.string = code
                        copied = true
                    } label: {
                        Label(copied
                                ? CL("コピーしました。",
                                     "Copied.",
                                     "已复制。",
                                     "Copiado.")
                                : CL("設定コードをコピー",
                                     "Copy Settings Code",
                                     "复制设置代码",
                                     "Copiar código de ajustes"),
                              systemImage: "doc.on.doc.fill")
                    }
                case .particlePattern(let presetCount,
                                      let onCount, let seconds):
                    Label(CL("青い粒子の模様を読み取りました。",
                             "Read the blue-particle pattern.",
                             "已读取蓝色粒子图案。",
                             "Patrón de partículas azules leído."),
                          systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text(CL("プリセット \(presetCount) 件中 \(onCount) 件がオン · \(seconds.formatted(.number.precision(.fractionLength(1))))秒",
                            "\(onCount) of \(presetCount) presets on · \(seconds.formatted(.number.precision(.fractionLength(1)))) seconds",
                            "\(presetCount) 个预设中 \(onCount) 个开启 · \(seconds.formatted(.number.precision(.fractionLength(1)))) 秒",
                            "\(onCount) de \(presetCount) preajustes activados · \(seconds.formatted(.number.precision(.fractionLength(1)))) segundos"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                case .failed(let seconds):
                    Label(CL("読み取れませんでした。",
                             "Could not read it.",
                             "无法读取。",
                             "No se pudo leer."),
                          systemImage:
                            "exclamationmark.circle.fill")
                        .foregroundStyle(.orange)
                    Text(CL("青い円全体と、その周りの背景まで入った写真で試してください。\(seconds.formatted(.number.precision(.fractionLength(1))))秒",
                            "Try a photo that includes the whole blue circle and the background around it. \(seconds.formatted(.number.precision(.fractionLength(1)))) seconds",
                            "请尝试包含整个蓝色圆圈及其周围背景的照片。\(seconds.formatted(.number.precision(.fractionLength(1)))) 秒",
                            "Prueba con una foto que incluya todo el círculo azul y el fondo que lo rodea. \(seconds.formatted(.number.precision(.fractionLength(1)))) segundos"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false,
                                   vertical: true)
                }
            } header: {
                Text(CL("結果", "Result", "结果", "Resultado"))
            }
        }
        .listStyle(.insetGrouped)
    }

    private func load(_ item: PhotosPickerItem) {
        guard BetaBuild.isBeta else { return }
        generation += 1
        let current = generation
        copied = false
        result = .reading
        Task { @MainActor in
            guard let data = try? await item.loadTransferable(
                    type: Data.self),
                  let image = UIImage(data: data) else {
                if generation == current {
                    result = .failed(seconds: 0)
                }
                return
            }
            photo = image
            let startedAt = Date()
            let outcome = await Task.detached(
                priority: .userInitiated) { () -> Result in
                if let evidence =
                    TemporalPixelCode.decodePhotoEvidence(image),
                   let code = evidence.code {
                    return .backgroundCode(
                        code: code, score: evidence.score,
                        seconds: Date()
                            .timeIntervalSince(startedAt))
                }
                if let decoded = ParticleCode.decode(image) {
                    return .particlePattern(
                        presetCount: decoded.count,
                        onCount: decoded.indices.count,
                        seconds: Date()
                            .timeIntervalSince(startedAt))
                }
                return .failed(
                    seconds: Date().timeIntervalSince(startedAt))
            }.value
            if generation == current {
                result = outcome
            }
        }
    }
}
