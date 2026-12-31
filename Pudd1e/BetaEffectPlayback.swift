// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — beta-only effect playback. With only one iPhone
// at hand, the Pudd1eShare sending and receiving effects
// and the camera-read effect cannot be seen in their real
// moments, so beta builds can play each of them on purpose,
// over the whole display and with the same blue grains,
// round sphere, ease-in-out motion and natural sampled
// sounds as the real screens. The individual sounds can
// also be played on their own. Nothing is shared, read or
// changed here. Every entry point is gated by the beta
// version name, so release builds never show this mode.
import SwiftUI
import UIKit

enum BetaEffectKind: String, CaseIterable, Identifiable {
    case pudd1eShareSender
    case pudd1eShareReceiver
    case cameraRead

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pudd1eShareSender:
            return CL("Pudd1eShare（する側）",
                      "Pudd1eShare (Sending)",
                      "Pudd1eShare（发送方）",
                      "Pudd1eShare (envío)")
        case .pudd1eShareReceiver:
            return CL("Pudd1eShare（される側）",
                      "Pudd1eShare (Receiving)",
                      "Pudd1eShare（接收方）",
                      "Pudd1eShare (recepción)")
        case .cameraRead:
            return CL("カメラで読み込んだ後",
                      "After Reading with the Camera",
                      "相机读取后",
                      "Después de leer con la cámara")
        }
    }

    var detail: String? {
        switch self {
        case .pudd1eShareSender:
            // No explanatory caption in the app itself. The
            // wording that described this effect belongs to
            // the preview video only, so neither the list row
            // nor its accessibility hint carries it.
            return nil
        case .pudd1eShareReceiver:
            return CL("青い粒が入ってきて丸い球になります",
                      "Blue grains stream in and form the round sphere",
                      "蓝色粒子流入并形成圆球",
                      "Los granos azules entran y forman la esfera redonda")
        case .cameraRead:
            return CL("画面全体が外へ開きながら青い粒が入ってきて完了します",
                      "The whole display opens outward as blue grains stream in and finish",
                      "整个画面向外展开，蓝色粒子流入并完成",
                      "Toda la pantalla se abre hacia fuera mientras entran los granos azules y termina")
        }
    }

    var symbol: String {
        switch self {
        case .pudd1eShareSender:
            return "arrow.down.to.line"
        case .pudd1eShareReceiver:
            return "arrow.up.from.line"
        case .cameraRead:
            return "camera.fill"
        }
    }

    var color: IconColor {
        switch self {
        case .pudd1eShareSender: return .blue
        case .pudd1eShareReceiver: return .cyan
        case .cameraRead: return .purple
        }
    }

    /// The sending side's grains are sucked into the
    /// centre; the receiving side and the camera read
    /// stream in from the centre, exactly as on the real
    /// screens.
    var direction: ParticleTransferDirection {
        switch self {
        case .pudd1eShareSender: return .inward
        case .pudd1eShareReceiver, .cameraRead: return .outward
        }
    }

    var soundDirection: Pudd1eShareSoundPlayer.Direction {
        switch direction {
        case .inward: return .inward
        case .outward: return .outward
        }
    }

    func statusText(for phase: ParticleTransferPhase) -> String {
        switch (self, phase) {
        case (.pudd1eShareSender, .gathering):
            return CL("接続しています…", "Connecting…",
                      "正在连接…", "Conectando…")
        case (.pudd1eShareSender, .transferring):
            return CL("共有しています…", "Sharing…",
                      "正在共享…", "Compartiendo…")
        case (.pudd1eShareSender, .complete):
            return CL("共有しました。", "Shared.",
                      "已共享。", "Compartido.")
        case (.pudd1eShareReceiver, .gathering):
            return CL("近くのiPhoneと接続しています…",
                      "Connecting to the nearby iPhone…",
                      "正在连接附近的 iPhone…",
                      "Conectando con el iPhone cercano…")
        case (.pudd1eShareReceiver, .transferring):
            return CL("設定を受け取っています…",
                      "Receiving settings…",
                      "正在接收设置…",
                      "Recibiendo ajustes…")
        case (.pudd1eShareReceiver, .complete):
            return CL("設定を受け取りました。",
                      "Settings received.",
                      "已收到设置。",
                      "Ajustes recibidos.")
        case (.cameraRead, .gathering),
             (.cameraRead, .transferring):
            return CL("読み取っています…",
                      "Reading the pattern…",
                      "正在读取图案…",
                      "Leyendo el patrón…")
        case (.cameraRead, .complete):
            return CL("読み取りました。", "Pattern read.",
                      "已读取图案。", "Patrón leído.")
        case (_, .idle):
            return CL("再生するエフェクトを選んでください。",
                      "Choose an effect to play.",
                      "请选择要播放的效果。",
                      "Elige un efecto para reproducir.")
        }
    }
}

enum BetaEffectSoundKind: String, CaseIterable, Identifiable {
    case connect
    case inward
    case outward
    case success
    case failure

    var id: String { rawValue }

    var title: String {
        switch self {
        case .connect:
            return CL("接続音", "Connection Sound",
                      "连接音", "Sonido de conexión")
        case .inward:
            return CL("吸い込まれる音", "Sucked-In Sound",
                      "吸入音", "Sonido de absorción")
        case .outward:
            return CL("入ってくる音", "Streaming-In Sound",
                      "流入音", "Sonido de entrada")
        case .success:
            return CL("完了音", "Completion Sound",
                      "完成音", "Sonido de finalización")
        case .failure:
            return CL("失敗音", "Failure Sound",
                      "失败音", "Sonido de fallo")
        }
    }

    var detail: String {
        switch self {
        case .connect:
            return CL("ガラスの風鈴のような短い音",
                      "A short sound like glass wind chimes",
                      "如玻璃风铃般的短音",
                      "Un sonido corto como campanillas de cristal")
        case .inward:
            return CL("風が中心へ吸い込まれるような音が繰り返されます",
                      "Air being drawn into the centre repeats",
                      "如空气被吸入中心的声音会重复播放",
                      "Se repite un sonido de aire absorbido hacia el centro")
        case .outward:
            return CL("風とガラスが外へ広がるような音が繰り返されます",
                      "Air and glass opening outward repeats",
                      "如风与玻璃向外展开的声音会重复播放",
                      "Se repite un sonido de aire y cristal abriéndose hacia fuera")
        case .success:
            return CL("シャンパングラスと風鈴の澄んだ音",
                      "A clear champagne flute and wind chimes",
                      "香槟杯与风铃的清澈声音",
                      "Una copa de champán y campanillas cristalinas")
        case .failure:
            return CL("低く柔らかい衝撃音",
                      "A soft, low thud",
                      "低沉柔和的撞击声",
                      "Un golpe suave y grave")
        }
    }

    var symbol: String {
        switch self {
        case .connect:
            return "antenna.radiowaves.left.and.right"
        case .inward:
            return "arrow.down.circle.fill"
        case .outward:
            return "arrow.up.circle.fill"
        case .success:
            return "checkmark.circle.fill"
        case .failure:
            return "exclamationmark.circle.fill"
        }
    }

    /// How long a one-shot sound lasts, so the playing
    /// state can clear itself. The two transfer sounds
    /// loop until stopped and have no fixed length.
    var oneShotDuration: Double? {
        switch self {
        case .connect: return 0.95
        case .success: return 1.5
        case .failure: return 0.95
        case .inward, .outward: return nil
        }
    }

    @MainActor
    func play() {
        let sound = Pudd1eShareSoundPlayer.shared
        switch self {
        case .connect: sound.playConnect()
        case .inward: sound.startTransfer(direction: .inward)
        case .outward: sound.startTransfer(direction: .outward)
        case .success: sound.playSuccess()
        case .failure: sound.playFailure()
        }
    }
}

struct BetaEffectPlaybackView: View {
    static var title: String {
        CL("エフェクト再生", "Effect Playback",
           "效果播放", "Reproducción de efectos")
    }
    static var detail: String {
        CL("ベータ版のみ。音付きで全てのエフェクトを再生します",
           "Beta only. Play every effect with sound",
           "仅限测试版。带声音播放全部效果",
           "Solo beta. Reproduce todos los efectos con sonido")
    }

    @State private var phase: ParticleTransferPhase = .idle
    @State private var direction: ParticleTransferDirection = .inward
    @State private var activeEffect: BetaEffectKind?
    @State private var activeSound: BetaEffectSoundKind?
    @State private var playingAll = false
    @State private var playbackTask: Task<Void, Never>?
    @State private var soundTask: Task<Void, Never>?
    @State private var generation = 0

    /// A representative pattern, so the data grains ride
    /// on the sphere just as they do on the real screens.
    private static let particles =
        ParticleCode.displayParticles(
            onIndices: [0, 3, 7, 12, 18, 25, 34, 43, 52, 61],
            count: Presets.all.count,
            listHash: ParticleCode.listHash(Presets.all.map(\.id)))

    var body: some View {
        Group {
            if BetaBuild.isBeta {
                content
            } else {
                ContentUnavailableView(
                    CL("ベータ版のみ", "Beta Only",
                       "仅限测试版", "Solo beta"),
                    systemImage: "sparkles",
                    description: Text(CL(
                        "エフェクト再生は正式版では表示されません。",
                        "Effect playback does not appear in release versions.",
                        "正式版不显示效果播放。",
                        "La reproducción de efectos no aparece en versiones finales.")))
            }
        }
        .navigationTitle(Self.title)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: Binding(
            get: { activeEffect != nil },
            set: { if !$0 { stopPlayback() } })) {
            fullScreenEffect
        }
        .onDisappear { stopPlayback() }
    }

    private var content: some View {
        List {
            Section {
                VStack(spacing: 16) {
                    ParticleSphereView(
                        particles: Self.particles, code: "")
                        .accessibilityLabel(CL(
                            "青い粒子の球",
                            "Sphere of blue particles",
                            "蓝色粒子球",
                            "Esfera de partículas azules"))
                    .frame(maxWidth: 340)
                    if case .transferring(let progress) = phase {
                        ProgressView(value: progress)
                            .progressViewStyle(.linear)
                    }
                    Text(statusText)
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    if activeEffect != nil || activeSound != nil {
                        Button {
                            stopPlayback()
                        } label: {
                            Label(CL("停止", "Stop",
                                     "停止", "Detener"),
                                  systemImage: "stop.circle.fill")
                        }
                        .secondaryAction()
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
            } header: {
                Text(CL("プレビュー", "Preview",
                        "预览", "Vista previa"))
            } footer: {
                Text(CL("実際の共有や読み取りは行わず、設定も変更しません。",
                        "This does not share or read anything, and does not change settings.",
                        "不会实际共享或读取，也不会更改设置。",
                        "No comparte ni lee nada de verdad y no cambia los ajustes."))
            }

            Section {
                Button {
                    playAll()
                } label: {
                    HStack(spacing: DS.rowSpacing) {
                        RowLabel(
                            title: CL("全てのエフェクトを再生",
                                      "Play All Effects",
                                      "播放全部效果",
                                      "Reproducir todos los efectos"),
                            detail: CL("する側、される側、カメラの順に音付きで再生します",
                                       "Plays sending, receiving and camera effects in order, with sound",
                                       "按发送方、接收方、相机的顺序带声音播放",
                                       "Reproduce en orden envío, recepción y cámara, con sonido"),
                            symbol: "play.circle.fill", color: .blue)
                        Spacer(minLength: 0)
                        if playingAll {
                            ProgressView()
                        } else {
                            Image(systemName: "play.fill")
                                .foregroundStyle(.secondary)
                                .accessibilityHidden(true)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint(CL(
                    "全てのエフェクトを順に再生します",
                    "Plays every effect in order",
                    "依次播放全部效果",
                    "Reproduce cada efecto en orden"))

                ForEach(BetaEffectKind.allCases) { kind in
                    Button {
                        play(kind)
                    } label: {
                        HStack(spacing: DS.rowSpacing) {
                            RowLabel(title: kind.title,
                                     detail: kind.detail,
                                     symbol: kind.symbol,
                                     color: kind.color)
                            Spacer(minLength: 0)
                            if activeEffect == kind {
                                ProgressView()
                            } else {
                                Image(systemName: "play.fill")
                                    .foregroundStyle(.secondary)
                                    .accessibilityHidden(true)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(kind.detail ?? "")
                }
            } header: {
                Text(CL("エフェクト", "Effects",
                        "效果", "Efectos"))
            }

            Section {
                ForEach(BetaEffectSoundKind.allCases) { kind in
                    Button {
                        playSound(kind)
                    } label: {
                        HStack(spacing: DS.rowSpacing) {
                            RowLabel(title: kind.title,
                                     detail: kind.detail,
                                     symbol: kind.symbol,
                                     color: .cyan)
                            Spacer(minLength: 0)
                            if activeSound == kind {
                                ProgressView()
                            } else {
                                Image(systemName: "play.fill")
                                    .foregroundStyle(.secondary)
                                    .accessibilityHidden(true)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(kind.detail)
                }
            } header: {
                Text(CL("音", "Sounds", "声音", "Sonidos"))
            } footer: {
                Text(CL("吸い込まれる音と入ってくる音は、停止するまで繰り返されます。",
                        "The sucked-in and streaming-in sounds repeat until stopped.",
                        "吸入音和流入音会重复播放，直到停止。",
                        "Los sonidos de absorción y de entrada se repiten hasta detenerlos."))
            }
        }
        .listStyle(.insetGrouped)
    }

    /// Playback itself is not confined to the preview in
    /// the list. Every effect takes over the whole display
    /// exactly as on the real screens: the sending side
    /// keeps the sphere turning in three dimensions, then
    /// the round sphere is sucked in; the receiving side
    /// streams back into the round sphere; the camera-read
    /// celebration keeps its full-display warp. Only the
    /// title, status, progress and stop control float
    /// above it.
    @ViewBuilder
    private var fullScreenEffect: some View {
        if activeEffect == .cameraRead {
            CameraReadEffectView(
                particles: Self.particles,
                phase: phase,
                message: CL(
                    "エフェクト再生です。設定は変更されません。",
                    "Effect playback. Settings are not changed.",
                    "这是效果播放。不会更改设置。",
                    "Reproducción de efectos. No se cambian los ajustes.")) {
                stopPlayback()
            }
        } else if let activeEffect {
            ZStack {
                ParticleSphereView(
                    particles: Self.particles, code: "",
                    transferPhase: phase,
                    transferDirection: direction,
                    presentation: .roundEffect)
                    .accessibilityLabel(CL(
                        "青い粒子の球",
                        "Sphere of blue particles",
                        "蓝色粒子球",
                        "Esfera de partículas azules"))
                    .animation(.easeInOut(duration: 0.18),
                               value: phase)
                VStack(spacing: 14) {
                    Spacer(minLength: 0)
                    VStack(spacing: 14) {
                        Text(activeEffect.title)
                            .font(.title3.bold())
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false,
                                       vertical: true)
                        if case .transferring(let progress) =
                            phase {
                            ProgressView(value: progress)
                                .progressViewStyle(.linear)
                        }
                        Text(statusText)
                            .font(.headline)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false,
                                       vertical: true)
                        Button {
                            stopPlayback()
                        } label: {
                            Label(CL("停止", "Stop",
                                     "停止", "Detener"),
                                  systemImage: "stop.circle.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .secondaryAction()
                        .controlSize(.large)
                    }
                    .padding(20)
                    .frame(maxWidth: 560)
                    .glassEffect(
                        .regular,
                        in: RoundedRectangle(
                            cornerRadius: 28, style: .continuous))
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            // The sending effect is played as on the real
            // sending screen, which is always in light
            // appearance; the receiving effect follows
            // the app as its real screen does.
            .preferredColorScheme(
                activeEffect == .pudd1eShareSender
                    ? .light : nil)
        }
    }

    private var statusText: String {
        if let activeEffect {
            return activeEffect.statusText(for: phase)
        }
        if let activeSound {
            return activeSound.title + CL(
                "を再生しています。", " is playing.",
                "正在播放。", " se está reproduciendo.")
        }
        return CL("再生するエフェクトを選んでください。",
                  "Choose an effect to play.",
                  "请选择要播放的效果。",
                  "Elige un efecto para reproducir.")
    }

    private func play(_ kind: BetaEffectKind) {
        guard BetaBuild.isBeta else { return }
        stopPlayback()
        activeEffect = kind
        direction = kind.direction
        phase = .gathering(0.85)
        generation += 1
        let current = generation
        playbackTask = Task { @MainActor in
            _ = await runEffect(kind)
            if generation == current {
                finishPlayback()
            }
        }
    }

    private func playAll() {
        guard BetaBuild.isBeta else { return }
        stopPlayback()
        if let first = BetaEffectKind.allCases.first {
            activeEffect = first
            direction = first.direction
            phase = .gathering(0.85)
        }
        generation += 1
        let current = generation
        playingAll = true
        playbackTask = Task { @MainActor in
            for kind in BetaEffectKind.allCases {
                if Task.isCancelled { break }
                let finished = await runEffect(kind)
                if !finished || Task.isCancelled { break }
                if kind != BetaEffectKind.allCases.last {
                    let rested = await sleep(milliseconds: 350)
                    if !rested { break }
                }
            }
            if generation == current {
                finishPlayback()
            }
        }
    }

    /// One full effect, in the same order and timing as
    /// the real screens: the grains gather while the
    /// connection sound plays, stream in the effect's
    /// direction with its transfer sound, then settle
    /// around the checkmark with the completion sound.
    private func runEffect(_ kind: BetaEffectKind) async -> Bool {
        activeEffect = kind
        activeSound = nil
        direction = kind.direction
        phase = .gathering(0.85)
        let sound = Pudd1eShareSoundPlayer.shared
        sound.playConnect()
        guard await sleep(milliseconds: 550) else { return false }
        phase = .transferring(0)
        sound.startTransfer(direction: kind.soundDirection)
        // Display-paced updates. Progress itself is even;
        // ParticleSphereView applies the ease-in-out curve
        // to the visible motion, so it is slow at the start
        // and end and faster in the middle, with no visible
        // steps between phases.
        let startedAt = Date()
        while true {
            guard await sleep(milliseconds: 16) else {
                return false
            }
            let elapsed = Date().timeIntervalSince(startedAt)
            if elapsed >= 1.6 { break }
            phase = .transferring(elapsed / 1.6)
        }
        phase = .transferring(1)
        guard await sleep(milliseconds: 80) else { return false }
        phase = .complete
        sound.playSuccess()
        if kind == .cameraRead {
            UINotificationFeedbackGenerator()
                .notificationOccurred(.success)
        }
        return await sleep(milliseconds: 1700)
    }

    private func playSound(_ kind: BetaEffectSoundKind) {
        guard BetaBuild.isBeta else { return }
        stopPlayback()
        activeSound = kind
        kind.play()
        if let duration = kind.oneShotDuration {
            generation += 1
            let current = generation
            soundTask = Task { @MainActor in
                let finished = await sleep(
                    milliseconds: Int(duration * 1000))
                if finished, generation == current {
                    activeSound = nil
                    soundTask = nil
                }
            }
        }
    }

    private func finishPlayback() {
        playbackTask = nil
        activeEffect = nil
        playingAll = false
        phase = .idle
        Pudd1eShareSoundPlayer.shared.stop()
    }

    private func stopPlayback() {
        generation += 1
        playbackTask?.cancel()
        playbackTask = nil
        soundTask?.cancel()
        soundTask = nil
        activeEffect = nil
        activeSound = nil
        playingAll = false
        phase = .idle
        Pudd1eShareSoundPlayer.shared.stop()
    }

    private func sleep(milliseconds: Int) async -> Bool {
        do {
            try await Task.sleep(for: .milliseconds(milliseconds))
            return !Task.isCancelled
        } catch {
            return false
        }
    }
}
