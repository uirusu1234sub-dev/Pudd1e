// SPDX-License-Identifier: GPL-3.0-only
// Pudd1e — Quick Start-style blue grains, restored only
// inside the Developer item. The rotating sphere, fine
// background pixels, shutterless camera reading and the
// full-screen warp live here so the ordinary profile and
// Pudd1eShare screens stay free of them until the
// developer items are revealed for this launch.
import AVFoundation
import CoreImage
import SwiftUI
import UIKit

struct CameraReadEffectView: View {
    let particles: [ParticleCode.DisplayParticle]
    let phase: ParticleTransferPhase
    let message: String
    let onClose: () -> Void

    private var titleText: String {
        if phase == .complete {
            return CL("読み取りました。", "Pattern read.",
                      "已读取图案。", "Patrón leído.")
        }
        return CL("読み取っています…", "Reading the pattern…",
                  "正在读取图案…", "Leyendo el patrón…")
    }

    var body: some View {
        ZStack {
            ParticleSphereView(
                particles: particles, code: "",
                transferPhase: phase,
                transferDirection: .outward,
                presentation: .fullScreenWarpEffect)
                .accessibilityLabel(CL(
                    "青い粒子の球",
                    "Sphere of blue particles",
                    "蓝色粒子球",
                    "Esfera de partículas azules"))
                .animation(.easeInOut(duration: 0.18), value: phase)
                .onTapGesture { onClose() }
            VStack(spacing: 14) {
                Spacer(minLength: 0)
                VStack(spacing: 14) {
                    Text(titleText)
                        .font(.title3.bold())
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    if !message.isEmpty {
                        Text(message)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false,
                                       vertical: true)
                    }
                    Button {
                        onClose()
                    } label: {
                        Label(CL("閉じる", "Close",
                                 "关闭", "Cerrar"),
                              systemImage: "xmark.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .primaryAction()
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
        .accessibilityElement(children: .contain)
    }
}

enum ParticleTransferPhase: Equatable {
    case idle
    /// The other iPhone is nearby; the value is how strongly
    /// the cloud is pulled inward, from 0 to 1.
    case gathering(Double)
    /// Settings are moving; the value is progress, 0 to 1.
    case transferring(Double)
    case complete

    var kind: Int {
        switch self {
        case .idle: return 0
        case .gathering: return 1
        case .transferring: return 2
        case .complete: return 3
        }
    }

    var intensity: Double {
        switch self {
        case .idle: return 0
        case .gathering(let value): return min(1, max(0, value))
        case .transferring, .complete: return 1
        }
    }

    var progress: Double {
        switch self {
        case .transferring(let value):
            return min(1, max(0, value))
        case .complete: return 1
        case .idle, .gathering: return 0
        }
    }
}

/// The one easing curve used by every effect. It is a
/// smootherstep ease-in-out, in the same spirit as the
/// system animations: very slow at the start and end,
/// faster through the middle, and with zero velocity at
/// both ends so phases join without a visible seam.
enum ParticleEffectMotion {
    static let transitionDuration = 0.65

    static func clamped(_ value: Double) -> Double {
        min(1, max(0, value))
    }

    static func easeInOut(_ value: Double) -> Double {
        let x = clamped(value)
        return x * x * x * (x * (x * 6 - 15) + 10)
    }

    static func transition(elapsed: Double) -> Double {
        easeInOut(elapsed / transitionDuration)
    }

    static func mix(_ from: Double, _ to: Double,
                    _ weight: Double) -> Double {
        from + (to - from) * clamped(weight)
    }
}

enum ParticleTransferDirection {
    /// Grains are sucked into the centre.
    case inward
    /// Grains stream in from the centre and settle into
    /// the sphere.
    case outward
}

/// How the cloud is presented. The Pudd1eShare entry on
/// the profiles screen keeps the small framed sphere.
/// The sending and receiving screens show the same round
/// sphere turning in three dimensions over the whole
/// display, sucked in on one side and streaming in on
/// the other. Only the camera-read celebration warps
/// the whole pictured display.
enum ParticleSpherePresentation {
    case framed
    case roundEffect
    case fullScreenWarpEffect

    var fillsDisplay: Bool { self != .framed }
    var isRoundEffect: Bool { self == .roundEffect }
}

struct ParticleSphereView: View, Animatable {
    let particles: [ParticleCode.DisplayParticle]
    let chunks: [[UInt8]]
    /// The fine background-colour layer for each chunk and
    /// phase, rendered once as a small bitmap and scaled up
    /// without smoothing. Drawing thousands of separate
    /// blocks every frame would make scrolling stutter.
    let invisibleImages: [CGImage]
    let transferPhase: ParticleTransferPhase
    let transferDirection: ParticleTransferDirection
    let presentation: ParticleSpherePresentation
    /// Whether a code rides in the background pixels.
    /// Screens with nothing to share draw no layer.
    let hasBackgroundCode: Bool
    /// Displayed intensity and progress. Parents animate
    /// changes to the phase with an ease-in-out curve, and
    /// SwiftUI interpolates these two values, so chunky
    /// Bluetooth progress and signal-strength changes move
    /// smoothly instead of jumping.
    var displayedIntensity: Double
    var displayedProgress: Double

    var animatableData: AnimatablePair<Double, Double> {
        get {
            AnimatablePair(displayedIntensity, displayedProgress)
        }
        set {
            displayedIntensity = newValue.first
            displayedProgress = newValue.second
        }
    }

    init(particles: [ParticleCode.DisplayParticle], code: String,
         transferPhase: ParticleTransferPhase = .idle,
         transferDirection: ParticleTransferDirection = .inward,
         presentation: ParticleSpherePresentation = .framed) {
        self.particles = particles
        self.transferPhase = transferPhase
        self.transferDirection = transferDirection
        self.presentation = presentation
        self.hasBackgroundCode = !code.isEmpty
        self.displayedIntensity = transferPhase.intensity
        self.displayedProgress = transferPhase.progress
        let chunks = TemporalPixelCode.chunks(for: code)
        self.chunks = chunks
        self.invisibleImages = chunks.flatMap { chunk in
            [0, 1].compactMap {
                TemporalPixelCode.overlayImage(for: chunk, phase: $0)
            }
        }
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @State private var isVisible = false
    @State private var transferPhaseStartedAt = Date()
    @State private var previousTransferPhase:
        ParticleTransferPhase = .idle
    @State private var previousPhaseElapsedAtTransition = 0.0
    @State private var phaseTransitionStartedAt = Date()

    struct Grain {
        var x: Double
        var y: Double
        var z: Double
        var alpha: Double
        var shade: Double
        var phase: Double
        var speed: Double
    }

    private struct Projected {
        var x: Double
        var y: Double
        var alpha: Double
        var shade: Double
        var trailX: Double
        var trailY: Double
        var hasTrail: Bool
    }

    /// Fine decorative grains, fixed once so the cloud keeps
    /// its shape while it turns. Most sit near the surface,
    /// which makes the limb dense and the centre filled, with
    /// a sparse halo past the edge like the original pattern.
    /// No grain carries a size: every grain is drawn at the
    /// one uniform diameter.
    static let decorativeGrains: [Grain] = {
        var seed: UInt64 = 0x51AB3C9D27E4F608
        func rand() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double((seed >> 33) % 100000) / 100000
        }
        var grains: [Grain] = []
        grains.reserveCapacity(13000)
        for _ in 0..<13000 {
            let u = 2 * rand() - 1
            let theta = 2 * Double.pi * rand()
            let ring = sqrt(max(0, 1 - u * u))
            let roll = rand()
            let distance: Double
            let alpha: Double
            if roll < 0.12 {
                // Sparse halo just past the surface.
                distance = 1.01 + 0.13 * rand()
                alpha = 0.10 + 0.30 * rand()
            } else if roll < 0.50 {
                // Interior grains, so the middle is filled.
                distance = pow(rand(), 0.38)
                alpha = 0.22 + 0.42 * rand()
            } else {
                // The shell that gives the sphere its edge.
                distance = 0.78 + 0.22 * pow(rand(), 0.45)
                alpha = 0.28 + 0.50 * rand()
            }
            grains.append(Grain(
                x: distance * ring * cos(theta),
                y: distance * u,
                z: distance * ring * sin(theta),
                alpha: alpha,
                shade: rand(),
                phase: rand(),
                speed: 0.92 + 0.16 * rand()))
        }
        return grains
    }()

    /// The sphere is round on every presentation: one
    /// radius from the shorter side, used for both axes,
    /// never stretched to the display's height. Effect
    /// screens sit it a little above centre, clear of the
    /// status panel along the bottom.
    static func sphereRadius(
        for size: CGSize,
        presentation: ParticleSpherePresentation) -> Double {
        let side = Double(min(size.width, size.height))
        switch presentation {
        case .framed:
            return side * 0.425
        case .roundEffect:
            return side * 0.465
        case .fullScreenWarpEffect:
            return side * 0.54
        }
    }

    static func sceneCenter(
        for size: CGSize,
        presentation: ParticleSpherePresentation) -> CGPoint {
        CGPoint(
            x: size.width / 2,
            y: size.height * (presentation.isRoundEffect
                ? 0.42 : 0.5))
    }

    /// The characteristic turn of the sphere, kept
    /// exactly as it has always been: one slow turn in
    /// about forty seconds around the vertical axis, with
    /// a gentle nod. The background code was added behind
    /// this motion; the motion itself does not change
    /// for it, on any screen.
    static func rotationAngleY(time: Double) -> Double {
        -0.42 + time * 0.16
    }

    static func rotationAngleX(time: Double,
                               reduceMotion: Bool) -> Double {
        0.20 + (reduceMotion ? 0 : sin(time * 0.11) * 0.05)
    }

    /// Where the fine background pixels sit: a rectangle
    /// fixed to the sphere, wider than the sphere and
    /// reaching above and below it, so most of the code
    /// lies in background the turning grains do not
    /// cover. The camera reader maps the same rectangle
    /// from the sphere it finds in the capture.
    static func backgroundCodeRect(
        for size: CGSize,
        presentation: ParticleSpherePresentation) -> CGRect {
        let center = sceneCenter(
            for: size, presentation: presentation)
        let radius = sphereRadius(
            for: size, presentation: presentation)
        let width = TemporalPixelCode.codeWidthInRadii * radius
        let height = TemporalPixelCode.codeHeightInRadii * radius
        return CGRect(
            x: Double(center.x) - width / 2,
            y: Double(center.y)
                + TemporalPixelCode.codeCenterYOffsetInRadii
                    * radius - height / 2,
            width: width, height: height)
    }

    /// The whole round sphere's size through a transfer:
    /// it shrinks as it is sucked in on the sending side
    /// and grows back as it streams in on the receiving
    /// side, eased slow-fast-slow like every other part
    /// of the effect. Individual grains spiral inside it.
    static func transferRadialScale(
        phase: ParticleTransferPhase,
        direction: ParticleTransferDirection,
        intensity: Double, progress: Double) -> Double {
        switch phase {
        case .idle:
            return 1
        case .gathering:
            let eased = ParticleEffectMotion.easeInOut(intensity)
            return direction == .inward
                ? 1 - 0.06 * eased
                : 0.78 + 0.14 * eased
        case .transferring:
            let eased = ParticleEffectMotion.easeInOut(progress)
            return direction == .inward
                ? ParticleEffectMotion.mix(1, 0.16, eased)
                : ParticleEffectMotion.mix(0.18, 1, eased)
        case .complete:
            return 1
        }
    }

    var body: some View {
        Group {
            if presentation.fillsDisplay {
                fullScreenScene
            } else {
                scene
                    .aspectRatio(1, contentMode: .fit)
                    .background(
                        Color(uiColor:
                                .secondarySystemGroupedBackground),
                        in: RoundedRectangle(
                            cornerRadius: DS.imageRadius,
                            style: .continuous))
                    .clipShape(RoundedRectangle(
                        cornerRadius: DS.imageRadius,
                        style: .continuous))
            }
        }
        .onAppear { isVisible = true }
        .onDisappear { isVisible = false }
        .task(id: phaseTransitionStartedAt) {
            // Once the blend has finished, drop the outgoing
            // phase so timelines can pause or slow down
            // instead of running at effect pace while idle.
            try? await Task.sleep(for: .milliseconds(700))
            guard !Task.isCancelled else { return }
            previousTransferPhase = .idle
        }
        .onChange(of: transferPhase) { oldPhase, newPhase in
            if oldPhase.kind != newPhase.kind {
                // Keep the outgoing phase alive briefly and
                // blend it into the incoming one. This is
                // what makes gathering to transferring,
                // transferring to complete, and the warp
                // reversing direction on the receiving side
                // join seamlessly instead of snapping.
                previousTransferPhase = oldPhase
                previousPhaseElapsedAtTransition = max(
                    0, Date().timeIntervalSince(
                        transferPhaseStartedAt))
                phaseTransitionStartedAt = Date()
                transferPhaseStartedAt = Date()
            }
        }
    }

    private var scene: some View {
        ZStack {
            // The information lives in the fine pixels of
            // the background, underneath the grains, in
            // the framed entry and on the sending screen
            // alike. Only this layer needs 60 fps for its
            // gentle breathing; the cloud itself turns at
            // 30 fps, so the expensive grain drawing is
            // not doubled. The sphere in front of it keeps
            // turning exactly as before.
            if hasBackgroundCode {
                TimelineView(.animation(minimumInterval: 1.0 / 60.0,
                                        paused: !isVisible || reduceMotion)) { timeline in
                    Canvas { context, size in
                        drawInvisibleCode(in: &context, size: size,
                                          date: timeline.date)
                    }
                }
            }
            TimelineView(.animation(
                minimumInterval: presentation.fillsDisplay
                    && (transferPhase != .idle
                        || previousTransferPhase != .idle)
                    ? 1.0 / 60.0 : 1.0 / 30.0,
                paused: ParticleCode.sphereAnimationPaused(
                    reduceMotion: reduceMotion,
                    isVisible: isVisible))) { timeline in
                Canvas { context, size in
                    draw(in: &context, size: size, date: timeline.date)
                }
            }
            if transferPhase != .idle
                || previousTransferPhase != .idle {
                transferOverlay
            }
        }
    }

    /// The effect scene at display size. Pudd1eShare keeps
    /// its round sphere on a quiet backdrop; only the
    /// camera-read celebration remaps the backdrop, grains,
    /// spirals, trails, core and checkmark together with a
    /// Metal distortion shader, so that pictured screen
    /// itself twists and opens back outward. Controls and
    /// status text sit above this view in each effect
    /// screen and stay readable.
    private var fullScreenScene: some View {
        GeometryReader { geometry in
            TimelineView(.animation(
                minimumInterval: transferPhase == .idle
                    && previousTransferPhase == .idle
                    ? 1.0 / 30.0 : 1.0 / 60.0,
                paused: reduceMotion || !isVisible)) { timeline in
                scene
                    .frame(width: geometry.size.width,
                           height: geometry.size.height)
                    .background(fullScreenBackdrop)
                    .distortionEffect(
                        ShaderLibrary.default.pudd1eScreenWarp(
                            .float2(geometry.size),
                            .float(Float(screenWarpStrength(
                                date: timeline.date))),
                            .float(Float(
                                timeline.date
                                    .timeIntervalSinceReferenceDate
                                    .truncatingRemainder(
                                        dividingBy: 1000)))),
                        maxSampleOffset: geometry.size,
                        isEnabled: presentation
                            == .fullScreenWarpEffect
                            && !reduceMotion
                            && (transferPhase != .idle
                                || previousTransferPhase != .idle))
            }
        }
        .ignoresSafeArea()
    }

    private var fullScreenBackdrop: some View {
        // The round Pudd1eShare sphere sits on a neutral
        // backdrop, near-black or near-white, so the blue
        // grains and the fine background pixels behind
        // them read cleanly to a camera. The camera-read
        // celebration keeps its deep blue field.
        LinearGradient(
            colors: presentation.isRoundEffect
                ? (colorScheme == .dark
                    ? [Color(red: 0.02, green: 0.02, blue: 0.03),
                       Color.black,
                       Color(red: 0.03, green: 0.03, blue: 0.04)]
                    // One even light level, not a gradient
                    // and not clipped white: the fine
                    // background pixels sit on a single
                    // known backdrop, so the other camera
                    // measures their colour differences
                    // against the same level everywhere.
                    : [Color(red: 0.94, green: 0.95, blue: 0.96),
                       Color(red: 0.94, green: 0.95, blue: 0.96),
                       Color(red: 0.94, green: 0.95, blue: 0.96)])
                : (colorScheme == .dark
                    ? [Color(red: 0.005, green: 0.015, blue: 0.055),
                       Color(red: 0.01, green: 0.05, blue: 0.16),
                       Color.black]
                    : [Color(red: 0.90, green: 0.96, blue: 1),
                       Color(red: 0.74, green: 0.88, blue: 1),
                       Color(red: 0.94, green: 0.98, blue: 1)]),
            startPoint: .topLeading,
            endPoint: .bottomTrailing)
        .ignoresSafeArea()
    }

    private func transitionElapsed(date: Date) -> Double {
        max(0, date.timeIntervalSince(phaseTransitionStartedAt))
    }

    private func transitionWeight(date: Date) -> Double {
        if reduceMotion { return 1 }
        return ParticleEffectMotion.transition(
            elapsed: transitionElapsed(date: date))
    }

    private func previousPhaseElapsed(date: Date) -> Double {
        previousPhaseElapsedAtTransition
            + transitionElapsed(date: date)
    }

    private func screenWarpStrength(date: Date) -> Double {
        guard !reduceMotion else { return 0 }
        let current = Self.screenWarpStrength(
            phase: transferPhase,
            direction: transferDirection,
            elapsed: max(
                0, date.timeIntervalSince(
                    transferPhaseStartedAt)),
            intensity: displayedIntensity,
            progress: displayedProgress)
        let weight = transitionWeight(date: date)
        guard weight < 1,
              previousTransferPhase != transferPhase else {
            return current
        }
        let previous = Self.screenWarpStrength(
            phase: previousTransferPhase,
            direction: transferDirection,
            elapsed: previousPhaseElapsed(date: date),
            intensity: previousTransferPhase.intensity,
            progress: previousTransferPhase.progress)
        return ParticleEffectMotion.mix(previous, current, weight)
    }

    /// Positive values suck the pictured screen into the
    /// centre; negative values open it back outward. The
    /// gathering phase always pulls inward as the other
    /// iPhone approaches. Completion releases with a small
    /// rebound instead of snapping flat.
    static func screenWarpStrength(
        phase: ParticleTransferPhase,
        direction: ParticleTransferDirection,
        elapsed: Double,
        intensity: Double? = nil,
        progress: Double? = nil) -> Double {
        switch phase {
        case .idle:
            return 0
        case .gathering(let value):
            let eased = ParticleEffectMotion.easeInOut(
                intensity ?? value)
            return 0.18 + 0.52 * eased
        case .transferring(let value):
            // Slow at both ends and strongest through the
            // middle. The start and end strengths match the
            // gathering and completion values, so the warp
            // does not jump when the phase changes.
            let eased = ParticleEffectMotion.easeInOut(
                progress ?? value)
            let strength = 0.58
                + 0.42 * sin(Double.pi * eased)
            return direction == .inward
                ? strength : -strength * 0.82
        case .complete:
            let time = max(0, elapsed)
            let release = 0.58
                * (1 - ParticleEffectMotion.easeInOut(
                    time / 1.15))
                + 0.10 * exp(-time * 2.2) * sin(time * 7)
            return direction == .inward
                ? release : -release
        }
    }

    /// The bright core, contracting spiral arms and, on
    /// completion, the checkmark. The grains themselves are
    /// transformed in the main drawing; this layer only
    /// adds the centre they are sucked into.
    @ViewBuilder
    private var transferOverlay: some View {
        TimelineView(.animation(
            minimumInterval: presentation.fillsDisplay
                && (transferPhase != .idle
                    || previousTransferPhase != .idle)
                ? 1.0 / 60.0 : 1.0 / 30.0,
            paused: ParticleCode.sphereAnimationPaused(
                reduceMotion: reduceMotion,
                isVisible: isVisible))) { timeline in
            GeometryReader { geometry in
                ZStack {
                    Circle()
                        .fill(RadialGradient(
                            colors: [
                                Color.blue.opacity(
                                    0.20 * overlayIntensity(
                                        date: timeline.date)),
                                Color.cyan.opacity(
                                    0.08 * overlayIntensity(
                                        date: timeline.date)),
                                Color.blue.opacity(0),
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: min(geometry.size.width,
                                           geometry.size.height) / 2))
                        .frame(
                            width: min(geometry.size.width,
                                       geometry.size.height),
                            height: min(geometry.size.width,
                                        geometry.size.height))
                        .offset(y: Self.sceneCenter(
                            for: geometry.size,
                            presentation: presentation).y
                            - geometry.size.height / 2)
                    if !reduceMotion {
                        Canvas { context, size in
                            drawBlendedTransferSpirals(
                                in: &context, size: size,
                                date: timeline.date)
                        }
                    }
                    Circle()
                        .fill(RadialGradient(
                            colors: [
                                Color.white.opacity(0.95),
                                Color(red: 0.35, green: 0.72, blue: 1)
                                    .opacity(0.75),
                                Color.blue.opacity(0),
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: coreDiameter(
                                side: min(geometry.size.width,
                                          geometry.size.height),
                                date: timeline.date) / 2))
                        .frame(
                            width: coreDiameter(
                                side: min(geometry.size.width,
                                          geometry.size.height),
                                date: timeline.date),
                            height: coreDiameter(
                                side: min(geometry.size.width,
                                          geometry.size.height),
                                date: timeline.date))
                        .blur(radius: 14)
                        .opacity(coreOpacity(date: timeline.date))
                        .offset(y: Self.sceneCenter(
                            for: geometry.size,
                            presentation: presentation).y
                            - geometry.size.height / 2)
                    if transferPhase == .complete {
                        Image(systemName: "checkmark")
                            .font(.system(size: 40, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 84, height: 84)
                            .background(
                                Color.blue.opacity(0.82), in: .circle)
                            .glassEffect(.regular, in: .circle)
                            .scaleEffect(checkmarkScale(
                                date: timeline.date))
                            .opacity(checkmarkOpacity(
                                date: timeline.date))
                            .offset(y: Self.sceneCenter(
                                for: geometry.size,
                                presentation: presentation).y
                                - geometry.size.height / 2)
                    }
                }
                .frame(width: geometry.size.width,
                       height: geometry.size.height)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func overlayIntensity(date: Date) -> Double {
        let weight = transitionWeight(date: date)
        guard weight < 1,
              previousTransferPhase != transferPhase else {
            return displayedIntensity
        }
        return ParticleEffectMotion.mix(
            previousTransferPhase.intensity,
            displayedIntensity, weight)
    }

    private func drawBlendedTransferSpirals(
        in context: inout GraphicsContext,
        size: CGSize, date: Date) {
        let weight = transitionWeight(date: date)
        if weight < 1,
           previousTransferPhase != transferPhase {
            drawTransferSpirals(
                in: &context, size: size,
                phase: previousTransferPhase,
                elapsed: previousPhaseElapsed(date: date),
                intensity: previousTransferPhase.intensity,
                progress: previousTransferPhase.progress,
                opacityScale: 1 - weight)
        }
        drawTransferSpirals(
            in: &context, size: size,
            phase: transferPhase,
            elapsed: max(
                0, date.timeIntervalSince(
                    transferPhaseStartedAt)),
            intensity: displayedIntensity,
            progress: displayedProgress,
            opacityScale: weight)
    }

    private func coreDiameter(side: CGFloat, date: Date) -> CGFloat {
        let current = coreDiameterValue(
            phase: transferPhase,
            elapsed: max(
                0, date.timeIntervalSince(
                    transferPhaseStartedAt)),
            intensity: displayedIntensity,
            progress: displayedProgress)
        let weight = transitionWeight(date: date)
        guard weight < 1,
              previousTransferPhase != transferPhase else {
            return side * CGFloat(max(0, current))
        }
        let previous = coreDiameterValue(
            phase: previousTransferPhase,
            elapsed: previousPhaseElapsed(date: date),
            intensity: previousTransferPhase.intensity,
            progress: previousTransferPhase.progress)
        return side * CGFloat(max(
            0, ParticleEffectMotion.mix(
                previous, current, weight)))
    }

    private func coreDiameterValue(
        phase: ParticleTransferPhase, elapsed: Double,
        intensity: Double, progress: Double) -> Double {
        let pulse = reduceMotion
            ? 0 : 0.035 * sin(elapsed * 5.2)
        let base: Double
        switch phase {
        case .idle:
            base = 0
        case .gathering:
            base = 0.16 + 0.20
                * ParticleEffectMotion.easeInOut(intensity)
        case .transferring:
            base = 0.34 + 0.22
                * ParticleEffectMotion.easeInOut(progress)
        case .complete:
            if elapsed < 0.22 {
                base = ParticleEffectMotion.mix(
                    0.56, 0.64,
                    ParticleEffectMotion.easeInOut(
                        elapsed / 0.22))
            } else {
                base = ParticleEffectMotion.mix(
                    0.64, 0.42,
                    ParticleEffectMotion.easeInOut(
                        (elapsed - 0.22) / 0.78))
            }
        }
        return base + pulse
    }

    private func coreOpacity(date: Date) -> Double {
        let current = coreOpacityValue(
            phase: transferPhase,
            elapsed: max(
                0, date.timeIntervalSince(
                    transferPhaseStartedAt)),
            intensity: displayedIntensity)
        let weight = transitionWeight(date: date)
        guard weight < 1,
              previousTransferPhase != transferPhase else {
            return current
        }
        let previous = coreOpacityValue(
            phase: previousTransferPhase,
            elapsed: previousPhaseElapsed(date: date),
            intensity: previousTransferPhase.intensity)
        return ParticleEffectMotion.mix(
            previous, current, weight)
    }

    private func coreOpacityValue(
        phase: ParticleTransferPhase, elapsed: Double,
        intensity: Double) -> Double {
        switch phase {
        case .idle:
            return 0
        case .gathering:
            return 0.25 + 0.45
                * ParticleEffectMotion.easeInOut(intensity)
        case .transferring:
            return 0.92
        case .complete:
            return 1 - 0.45
                * ParticleEffectMotion.easeInOut(elapsed / 0.8)
        }
    }

    private func checkmarkScale(date: Date) -> Double {
        if reduceMotion { return 1 }
        let elapsed = max(
            0, date.timeIntervalSince(transferPhaseStartedAt))
        let value = ParticleEffectMotion.easeInOut(
            (elapsed - 0.10) / 0.50)
        // A small overshoot that settles exactly at 1.
        return 0.72 + 0.28 * value
            + 0.06 * sin(value * Double.pi)
    }

    private func checkmarkOpacity(date: Date) -> Double {
        if reduceMotion { return 1 }
        let elapsed = max(
            0, date.timeIntervalSince(transferPhaseStartedAt))
        return ParticleEffectMotion.easeInOut(
            (elapsed - 0.08) / 0.34)
    }

    /// Five spiral arms turning into the centre while
    /// settings move, drawn under the grains' own trails.
    private func drawTransferSpirals(
        in context: inout GraphicsContext,
        size: CGSize, phase: ParticleTransferPhase,
        elapsed: Double, intensity rawIntensity: Double,
        progress: Double, opacityScale: Double) {
        let side = Double(min(size.width, size.height))
        let center = Self.sceneCenter(for: size, presentation: presentation)
        let intensity = rawIntensity * opacityScale
        guard intensity > 0.001 else { return }
        let direction: Double
        switch transferDirection {
        case .inward: direction = 1
        case .outward: direction = -1
        }
        // Every orbit is a circle around the sphere's own
        // centre, measured from the shorter side for both
        // axes, and it shrinks or grows with the round
        // sphere itself through the transfer.
        let overallScale = Self.transferRadialScale(
            phase: phase, direction: transferDirection,
            intensity: rawIntensity, progress: progress)
        for arm in 0..<5 {
            var path = Path()
            let steps = 80
            for step in 0...steps {
                let fraction = Double(step) / Double(steps)
                let spiralOuter =
                    presentation == .fullScreenWarpEffect
                    ? 0.60
                    : presentation.isRoundEffect ? 0.47 : 0.43
                let radiusFraction = (0.025
                    + spiralOuter * fraction)
                    * overallScale
                    * (1 - 0.10
                       * ParticleEffectMotion.easeInOut(progress))
                let angle = Double(arm) * 2 * Double.pi / 5
                    + direction * (elapsed * 2.4
                                   + fraction * 5.6)
                let point = CGPoint(
                    x: Double(center.x)
                        + side * radiusFraction
                        * cos(angle),
                    y: Double(center.y)
                        + side * radiusFraction
                        * sin(angle))
                if step == 0 {
                    path.move(to: point)
                } else {
                    path.addLine(to: point)
                }
            }
            // A wide faint pass under a narrow bright one
            // gives the arms a glowing edge.
            context.stroke(
                path,
                with: .color(Color(
                    red: 0.15, green: 0.55, blue: 1)
                    .opacity(0.16 * intensity)),
                style: StrokeStyle(
                    lineWidth: max(3, side * 0.011),
                    lineCap: .round))
            context.stroke(
                path,
                with: .color(Color(
                    red: 0.45, green: 0.80, blue: 1)
                    .opacity(0.42 * intensity)),
                style: StrokeStyle(
                    lineWidth: max(1.2, side * 0.004),
                    lineCap: .round))
        }
        // Speed lines racing along the transfer direction:
        // inward on the sending iPhone, outward on the
        // receiving one.
        if case .transferring = phase {
            var streaks = Path()
            for index in 0..<42 {
                let seed = Double(index) * 0.61803398875
                let cycleRaw = seed + elapsed * 0.85
                let cycle = ParticleEffectMotion.easeInOut(
                    cycleRaw - floor(cycleRaw))
                let angle = seed * 2 * Double.pi
                    + direction * elapsed * 0.45
                let outer = (presentation
                    == .fullScreenWarpEffect ? 0.66 : 0.50)
                    * overallScale
                let inner = (presentation
                    == .fullScreenWarpEffect ? 0.08 : 0.06)
                    * overallScale
                let head = direction > 0
                    ? outer - (outer - inner) * cycle
                    : inner + (outer - inner) * cycle
                let tail = direction > 0
                    ? head + 0.075
                    : head - 0.075
                streaks.move(to: CGPoint(
                    x: Double(center.x)
                        + side * tail * cos(angle),
                    y: Double(center.y)
                        + side * tail * sin(angle)))
                streaks.addLine(to: CGPoint(
                    x: Double(center.x)
                        + side * head * cos(angle),
                    y: Double(center.y)
                        + side * head * sin(angle)))
            }
            context.stroke(
                streaks,
                with: .color(Color(
                    red: 0.55, green: 0.85, blue: 1)
                    .opacity(0.38 * intensity)),
                style: StrokeStyle(
                    lineWidth: max(1, side * 0.0032),
                    lineCap: .round))
        }
        // Shockwave rings bursting out on completion.
        if phase == .complete {
            for ringIndex in 0..<3 {
                let rawValue = (elapsed
                    - Double(ringIndex) * 0.14) / 0.85
                guard rawValue > 0, rawValue < 1 else { continue }
                let value = ParticleEffectMotion.easeInOut(rawValue)
                let radiusFraction =
                    presentation == .fullScreenWarpEffect
                    ? 0.05 + 0.62 * value
                    : 0.08 + 0.44 * value
                let radiusX = side * radiusFraction
                let radiusY = side * radiusFraction
                var wave = Path()
                wave.addEllipse(in: CGRect(
                    x: Double(center.x) - radiusX,
                    y: Double(center.y) - radiusY,
                    width: radiusX * 2, height: radiusY * 2))
                context.stroke(
                    wave,
                    with: .color(Color(
                        red: 0.45, green: 0.80, blue: 1)
                        .opacity(0.55 * (1 - value))),
                    style: StrokeStyle(
                        lineWidth: max(
                            1, side * 0.006 * (1 - value)),
                        lineCap: .round))
            }
        }
        // A dashed ring contracting toward the core.
        let ringFraction = (presentation
            == .fullScreenWarpEffect
            ? 0.64 - 0.18 * intensity
            : 0.49 - 0.10 * intensity)
            * overallScale
            * (1 + 0.018 * sin(elapsed * 5))
        let ringRadiusX = side * ringFraction
        let ringRadiusY = side * ringFraction
        var ring = Path()
        ring.addEllipse(in: CGRect(
            x: Double(center.x) - ringRadiusX,
            y: Double(center.y) - ringRadiusY,
            width: ringRadiusX * 2, height: ringRadiusY * 2))
        context.stroke(
            ring,
            with: .color(Color.blue.opacity(0.28 * intensity)),
            style: StrokeStyle(
                lineWidth: max(1, side * 0.003),
                lineCap: .round,
                dash: [2, 7],
                dashPhase: CGFloat(elapsed * 26 * direction)))
    }

    /// Faint rings and spokes reaching every edge of an
    /// effect screen. They are part of the warped scene, so
    /// the bending of the screen itself is visible even
    /// where no grain happens to be.
    private func drawFullScreenBackdrop(
        in context: inout GraphicsContext,
        size: CGSize, date: Date) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let intensity = overlayIntensity(date: date)
        let elapsed = reduceMotion ? 0 : max(
            0, date.timeIntervalSince(transferPhaseStartedAt))
        let direction: Double =
            transferDirection == .inward ? 1 : -1
        var rings = Path()
        for index in 1...9 {
            let fraction = Double(index) / 9 * 0.78
            let radiusX = Double(size.width) * fraction
            let radiusY = Double(size.height) * fraction
            rings.addEllipse(in: CGRect(
                x: Double(center.x) - radiusX,
                y: Double(center.y) - radiusY,
                width: radiusX * 2, height: radiusY * 2))
        }
        context.stroke(
            rings,
            with: .color(Color.blue.opacity(
                (colorScheme == .dark ? 0.10 : 0.08)
                    + 0.10 * intensity)),
            style: StrokeStyle(lineWidth: 1))
        var spokes = Path()
        for index in 0..<24 {
            let angle = Double(index) * Double.pi / 12
                + direction * elapsed * 0.08
            spokes.move(to: center)
            spokes.addLine(to: CGPoint(
                x: Double(center.x)
                    + Double(size.width) * 0.78 * cos(angle),
                y: Double(center.y)
                    + Double(size.height) * 0.78 * sin(angle)))
        }
        context.stroke(
            spokes,
            with: .color(Color.cyan.opacity(
                (colorScheme == .dark ? 0.055 : 0.045)
                    + 0.07 * intensity)),
            style: StrokeStyle(lineWidth: 1))
    }

    /// The fine background layer. Each chunk is drawn
    /// as one bitmap of exactly columns by rows pixels,
    /// scaled up without smoothing into the rectangle
    /// fixed to the sphere. Two phases breathe gently
    /// around the same steady sign, so the layer is hard
    /// for a person to pick out, does not flicker, and a
    /// camera still reads the same sign however its
    /// exposure falls across frames. Reduce Motion holds
    /// the mean strength still.
    private func drawInvisibleCode(in context: inout GraphicsContext,
                                   size: CGSize, date: Date) {
        guard hasBackgroundCode, !chunks.isEmpty,
              invisibleImages.count == chunks.count * 2 else { return }
        let frame = Int(date.timeIntervalSinceReferenceDate * 60)
        let pair = frame / 2
        let phase = reduceMotion ? 0 : frame % 2
        let image = invisibleImages[(pair % chunks.count) * 2 + phase]
        var context = context
        if reduceMotion {
            context.opacity = TemporalPixelCode.meanAlpha
                / TemporalPixelCode.phaseAlpha(0)
        }
        context.draw(
            Image(decorative: image, scale: 1).interpolation(.none),
            in: Self.backgroundCodeRect(
                for: size, presentation: presentation))
    }

    private func draw(in context: inout GraphicsContext,
                      size: CGSize, date: Date) {
        let center = Self.sceneCenter(
            for: size, presentation: presentation)
        // One radius from the shorter side for both axes:
        // the cloud is a round sphere on every screen,
        // never stretched to the display's height.
        let sphereRadius = Self.sphereRadius(
            for: size, presentation: presentation)
        // One diameter for every grain on screen: decorative,
        // data and sync grains alike, near or far.
        let grainDiameter = max(
            1.35, Double(min(size.width, size.height))
                * (presentation.isRoundEffect ? 0.0085
                   : presentation == .fullScreenWarpEffect
                   ? 0.0052 : 0.0046))
        let blendWeight = transitionWeight(date: date)
        let time = reduceMotion
            ? 0 : date.timeIntervalSinceReferenceDate
        // The characteristic three-dimensional turn,
        // unchanged: one slow turn in about forty
        // seconds, with a gentle nod, so the cloud always
        // reads as a sphere and never settles into a
        // flat disc. It turns while waiting, gathering,
        // transferring and complete alike.
        let angleY = Self.rotationAngleY(time: time)
        let angleX = Self.rotationAngleX(
            time: time, reduceMotion: reduceMotion)
        let dark = colorScheme == .dark

        func project(x: Double, y: Double, z: Double,
                     alpha: Double, shade: Double,
                     turn: Double) -> Projected {
            let cosY = cos(turn), sinY = sin(turn)
            let x1 = x * cosY + z * sinY
            let z1 = -x * sinY + z * cosY
            let cosX = cos(angleX), sinX = sin(angleX)
            let y1 = y * cosX - z1 * sinX
            let z2 = y * sinX + z1 * cosX
            let perspective = 3.4 / (3.4 - z2)
            let depth = min(1, max(0, (z2 + 1.15) / 2.3))
            return Projected(
                x: Double(center.x)
                    + x1 * sphereRadius * perspective,
                y: Double(center.y)
                    + y1 * sphereRadius * perspective,
                alpha: alpha * (0.16 + 0.84 * pow(depth, 1.35)),
                shade: min(1, max(0, shade * 0.75 + depth * 0.25)),
                trailX: Double(center.x), trailY: Double(center.y),
                hasTrail: false)
        }

        // Pudd1eShare transfer effect. The sending iPhone's
        // grains spiral into the centre; the receiving
        // iPhone's grains stream out of the centre and settle
        // into the sphere. Every grain keeps the uniform
        // diameter: the streak behind it is a trail, not a
        // larger grain.
        let transferElapsed = reduceMotion ? 0 : max(
            0, date.timeIntervalSince(transferPhaseStartedAt))
        func transferPoint(
            _ grain: Projected, radialScale: Double,
            twist: Double) -> (x: Double, y: Double) {
            let dx = grain.x - Double(center.x)
            let dy = grain.y - Double(center.y)
            let cosTwist = cos(twist)
            let sinTwist = sin(twist)
            return (
                Double(center.x)
                    + (dx * cosTwist - dy * sinTwist) * radialScale,
                Double(center.y)
                    + (dx * sinTwist + dy * cosTwist) * radialScale)
        }
        func transformed(
            _ grain: Projected, grainPhase: Double,
            speed: Double, index: Int,
            phase: ParticleTransferPhase, elapsed: Double,
            intensity: Double, progress: Double) -> Projected {
            var result = grain
            switch phase {
            case .idle:
                return result
            case .gathering:
                let easedIntensity =
                    ParticleEffectMotion.easeInOut(intensity)
                let pull = reduceMotion ? easedIntensity
                    : easedIntensity
                    * (0.72 + 0.28 * sin(
                        time * 2.2
                        + grainPhase * 2 * Double.pi))
                let point = transferPoint(
                    grain,
                    radialScale: Self.transferRadialScale(
                        phase: phase,
                        direction: transferDirection,
                        intensity: intensity, progress: progress)
                        * (1 - 0.07 * pull),
                    twist: reduceMotion
                        ? 0.18 * easedIntensity
                        : 0.28 * pull * sin(
                            time * 1.5
                            + grainPhase * 2 * Double.pi))
                result.x = point.x
                result.y = point.y
                result.alpha = min(
                    1, grain.alpha
                        * (1 + 0.35 * easedIntensity))
                result.shade = min(
                    1, grain.shade + 0.18 * easedIntensity)
                return result
            case .transferring:
                let easedProgress =
                    ParticleEffectMotion.easeInOut(progress)
                if reduceMotion {
                    let point = transferPoint(
                        grain,
                        radialScale: Self.transferRadialScale(
                            phase: phase,
                            direction: transferDirection,
                            intensity: intensity,
                            progress: progress),
                        twist: transferDirection == .outward
                            ? -0.35 * easedProgress
                            : 0.35 * easedProgress)
                    result.x = point.x
                    result.y = point.y
                    result.alpha = min(
                        1, grain.alpha
                            * (1 + 0.25 * easedProgress))
                    return result
                }
                let inward = transferDirection == .inward
                let cycleRaw = grainPhase
                    + elapsed * (0.34 + 0.24 * speed)
                    + easedProgress * 0.55
                let cycle = cycleRaw - floor(cycleRaw)
                // Each grain's journey is slow at both ends
                // and faster through the middle. Its alpha
                // is zero at the wrap point, so the loop
                // itself has no visible seam.
                let easedCycle =
                    ParticleEffectMotion.easeInOut(cycle)
                let overallScale = Self.transferRadialScale(
                    phase: phase, direction: transferDirection,
                    intensity: intensity, progress: progress)
                func radialAndTwist(
                    _ value: Double) -> (Double, Double) {
                    if inward {
                        return (
                            (pow(1 - value, 1.45) * 0.98 + 0.015)
                                * overallScale,
                            value * value * 6.8
                                + elapsed * 0.75)
                    }
                    return (
                        (pow(value, 0.72) * 0.98 + 0.015)
                            * overallScale,
                        -(value * value * 6.8
                          + elapsed * 0.75))
                }
                let (radialScale, twist) =
                    radialAndTwist(easedCycle)
                let point = transferPoint(
                    grain, radialScale: radialScale, twist: twist)
                result.x = point.x
                result.y = point.y
                let fade = pow(sin(Double.pi * cycle), 0.35)
                let brightness = inward
                    ? 0.38 + 1.05 * easedCycle
                    : 1.22 - 0.42 * easedCycle
                result.alpha = min(
                    1, grain.alpha * fade * brightness * 1.35)
                result.shade = min(
                    1, grain.shade
                        + (inward ? 0.38 * easedCycle
                           : 0.38 * (1 - easedCycle)))
                // Trails on alternate decorative grains and
                // every data grain: dense enough to read as
                // streams, without doubling the drawing work.
                if index % 2 == 0 || index >= 13000 {
                    let previous = max(0, cycle - 0.09)
                    let (previousScale, previousTwist) =
                        radialAndTwist(
                            ParticleEffectMotion.easeInOut(
                                previous))
                    let trail = transferPoint(
                        grain, radialScale: previousScale,
                        twist: previousTwist)
                    result.trailX = trail.x
                    result.trailY = trail.y
                    result.hasTrail = true
                }
                return result
            case .complete:
                if reduceMotion { return result }
                let radialScale: Double
                let twist: Double
                if elapsed < 0.22 {
                    let value = ParticleEffectMotion.easeInOut(
                        elapsed / 0.22)
                    radialScale = ParticleEffectMotion.mix(
                        0.42, 0.10, value)
                    twist = value * 1.8
                } else {
                    let value = ParticleEffectMotion.easeInOut(
                        (elapsed - 0.22) / 0.78)
                    radialScale = 0.10 + 0.90 * value
                        + 0.045 * sin(value * Double.pi)
                    twist = (1 - value) * 1.8
                }
                let point = transferPoint(
                    grain, radialScale: radialScale, twist: twist)
                result.x = point.x
                result.y = point.y
                result.alpha = min(1, grain.alpha * 1.18)
                result.shade = min(1, grain.shade + 0.16)
                if index % 2 == 0 || index >= 13000 {
                    let trail = transferPoint(
                        grain,
                        radialScale: max(0.03, radialScale * 0.82),
                        twist: twist - 0.16)
                    result.trailX = trail.x
                    result.trailY = trail.y
                    result.hasTrail = elapsed < 0.9
                }
                return result
            }
        }

        // Blend the outgoing and incoming phase for every
        // grain. Positions, alpha, shade and trails all
        // cross over with the same ease-in-out weight, so
        // no grain teleports when the phase changes.
        let previousElapsed = reduceMotion ? 0
            : previousPhaseElapsed(date: date)
        func blendedTransformed(
            _ grain: Projected, grainPhase: Double,
            speed: Double, index: Int) -> Projected {
            let current = transformed(
                grain, grainPhase: grainPhase, speed: speed,
                index: index, phase: transferPhase,
                elapsed: transferElapsed,
                intensity: displayedIntensity,
                progress: displayedProgress)
            guard blendWeight < 1,
                  previousTransferPhase != transferPhase else {
                return current
            }
            let previous = transformed(
                grain, grainPhase: grainPhase, speed: speed,
                index: index, phase: previousTransferPhase,
                elapsed: previousElapsed,
                intensity: previousTransferPhase.intensity,
                progress: previousTransferPhase.progress)
            return Projected(
                x: ParticleEffectMotion.mix(
                    previous.x, current.x, blendWeight),
                y: ParticleEffectMotion.mix(
                    previous.y, current.y, blendWeight),
                alpha: ParticleEffectMotion.mix(
                    previous.alpha, current.alpha, blendWeight),
                shade: ParticleEffectMotion.mix(
                    previous.shade, current.shade, blendWeight),
                trailX: ParticleEffectMotion.mix(
                    previous.trailX, current.trailX, blendWeight),
                trailY: ParticleEffectMotion.mix(
                    previous.trailY, current.trailY, blendWeight),
                hasTrail: previous.hasTrail || current.hasTrail)
        }

        var projected: [Projected] = []
        projected.reserveCapacity(Self.decorativeGrains.count
                                  + particles.count)
        for (index, grain) in Self.decorativeGrains.enumerated() {
            // Slightly different speeds, faster at the equator,
            // so the cloud swirls instead of turning rigidly.
            let swirl = angleY * grain.speed
                + (reduceMotion ? 0 : time * 0.012 * (1 - grain.y * grain.y))
            let breathe = reduceMotion ? 1
                : 1 + 0.012 * sin(time * 0.7 + grain.phase * 2 * Double.pi)
            projected.append(blendedTransformed(
                project(
                    x: grain.x * breathe, y: grain.y * breathe,
                    z: grain.z * breathe,
                    alpha: grain.alpha, shade: grain.shade,
                    turn: swirl),
                grainPhase: grain.phase, speed: grain.speed,
                index: index))
        }
        // The data and sync grains ride on the sphere's surface,
        // keeping the arrangement that the flat photo carries,
        // at the same diameter as every other grain.
        for (offset, particle) in particles.enumerated() {
            let r2 = particle.x * particle.x + particle.y * particle.y
            let z = sqrt(max(0, 1 - r2)) * 0.86
            projected.append(blendedTransformed(
                project(
                    x: particle.x * 0.96, y: particle.y * 0.96, z: z,
                    alpha: 0.88, shade: 0.35, turn: angleY),
                grainPhase: particle.phase, speed: 1,
                index: 13000 + offset))
        }

        if presentation == .fullScreenWarpEffect {
            drawFullScreenBackdrop(
                in: &context, size: size, date: date)
        }
        // Thousands of grains are grouped by shade and opacity
        // into a few dozen paths, faint grains first, so the
        // cloud can stay dense without redrawing every grain
        // as its own shape each frame.
        // Trails first, under the grains, grouped the same
        // way so thousands of streaks stay a few dozen paths.
        var trailBuckets = [Path](repeating: Path(), count: 24)
        for grain in projected where grain.hasTrail {
            let alphaBucket = min(5, max(0, Int(grain.alpha * 6)))
            let shadeBucket = min(3, max(0, Int(grain.shade * 4)))
            var trail = Path()
            trail.move(to: CGPoint(x: grain.trailX, y: grain.trailY))
            trail.addLine(to: CGPoint(x: grain.x, y: grain.y))
            trailBuckets[alphaBucket * 4 + shadeBucket]
                .addPath(trail)
        }
        for (index, path) in trailBuckets.enumerated()
        where !path.isEmpty {
            let shade = (Double(index % 4) + 0.5) / 4
            let alpha = (Double(index / 4) + 0.5) / 6
            context.stroke(
                path,
                with: .color(Color(
                    red: 0.08 + 0.28 * shade,
                    green: 0.42 + 0.36 * shade,
                    blue: 1.0).opacity(alpha * 0.55)),
                style: StrokeStyle(
                    lineWidth: grainDiameter * 0.68,
                    lineCap: .round))
        }
        var buckets = [Path](repeating: Path(), count: 72)
        for grain in projected {
            let alphaBucket = min(5, max(0, Int(grain.alpha * 6)))
            let shadeBucket = min(11, max(0, Int(grain.shade * 12)))
            let rect = CGRect(x: grain.x - grainDiameter / 2,
                              y: grain.y - grainDiameter / 2,
                              width: grainDiameter,
                              height: grainDiameter)
            buckets[alphaBucket * 12 + shadeBucket].addEllipse(in: rect)
        }
        for (index, path) in buckets.enumerated() where !path.isEmpty {
            let shade = (Double(index % 12) + 0.5) / 12
            let alpha = (Double(index / 12) + 0.5) / 6
            let red = (dark ? 0.05 : 0.0)
                + ((dark ? 0.35 : 0.25) - (dark ? 0.05 : 0.0)) * shade
            let green = (dark ? 0.35 : 0.32)
                + ((dark ? 0.78 : 0.65) - (dark ? 0.35 : 0.32)) * shade
            context.fill(
                path,
                with: .color(Color(red: red, green: green, blue: 1.0)
                    .opacity(alpha)))
        }
    }
}

/// The blue particle code.
///
/// There is no QR code. Every visible particle has exactly
/// the same size; the preset state lives in the arrangement
/// of uniform blue dots on spiral rings — a dot is present or
/// absent in each data cell — in the spirit of Apple's Quick
/// Start pattern. The innermost and outermost rings are a
/// known sync pattern used to find the disc (centre, size,
/// rotation, squash and perspective) in a photo, so the
/// pattern can also be captured with the camera. The payload
/// (magic, version, preset count, a hash of the preset list,
/// the on/off bitmask and a CRC) is repeated across the
/// rings, interleaved, and decoded by soft majority vote; if
/// the CRC does not match, the least certain bits are flipped
/// in turn and rechecked. The CRC must match before anything
/// is restored. Patterns from the earlier size-coded format
/// (version 2, two bits in each particle's size) and from the
/// first flat format (version 1) are still read by the camera.

enum ParticleCode {
    /// The sphere and its invisible layer both stop when
    /// the view is off screen or Reduce Motion is on.
    static func sphereAnimationPaused(reduceMotion: Bool,
                                      isVisible: Bool) -> Bool {
        !isVisible || reduceMotion
    }
    static let dataRadii: [Double] = [0.36, 0.44, 0.52, 0.60, 0.68, 0.76, 0.84]
    /// The one radius of every visible particle in the flat
    /// pattern: decorative, data and sync alike. It is
    /// deliberately large — twice the earlier radius — so
    /// the pixels that carry the information survive a
    /// camera capture at guide-circle distance, with blur,
    /// moiré and compression, instead of vanishing between
    /// sensor pixels.
    static let uniformRadius: Double = 0.021
    /// Radii at which a cell is sampled to measure its particle
    /// in patterns from the earlier size-coded format:
    /// inside the small particle, between small and medium, and
    /// between medium and large.
    static let bandRadii: [Double] = [0.007, 0.0185, 0.028]
    /// Expected summed band score per size level, calibrated
    /// against the particle colour (the outer bands of a particle
    /// are darker, so the sums fall short of the level number).
    static let levelCentres: [Double] = [0, 1.0, 1.75, 2.6]
    static var dataSectors: [Int] {
        dataRadii.map { Int((2 * Double.pi * $0 / 0.08).rounded()) }
    }
    /// (radius, sectors, seed) of the known sync rings.
    static let syncRings: [(Double, Int, UInt64)] = [(0.28, 22, 11), (0.94, 74, 29)]
    static var capacity: Int { dataSectors.reduce(0, +) }

    static func hashBit(seed: UInt64, _ index: Int) -> Bool {
        var x = seed &* 0x9E3779B97F4A7C15 &+ UInt64(index + 1) &* 0xBF58476D1CE4E5B9
        x ^= x >> 30
        x = x &* 0xBF58476D1CE4E5B9
        x ^= x >> 27
        x = x &* 0x94D049BB133111EB
        x ^= x >> 31
        return x & 1 == 1
    }

    static func listHash(_ ids: [String]) -> UInt8 {
        var h: UInt32 = 2166136261
        for id in ids {
            for byte in id.utf8 {
                h ^= UInt32(byte)
                h = h &* 16777619
            }
            h ^= 0x2c
            h = h &* 16777619
        }
        return UInt8(truncatingIfNeeded: (h >> 16) ^ h)
    }

    private static func twist(_ radius: Double) -> Double {
        (radius - 0.28) * 2.2
    }

    private static func cellPosition(radius: Double, sectors: Int,
                                     index: Int) -> (Double, Double) {
        let angle = 2 * Double.pi * (Double(index) + 0.5) / Double(sectors)
            + twist(radius)
        return (radius * cos(angle), radius * sin(angle))
    }

    static func crc16(_ bytes: [UInt8]) -> UInt16 {
        var crc: UInt16 = 0xFFFF
        for byte in bytes {
            crc ^= UInt16(byte) << 8
            for _ in 0..<8 {
                crc = crc & 0x8000 != 0 ? (crc << 1) ^ 0x1021 : crc << 1
            }
        }
        return crc
    }

    private static func frameBits(onIndices: Set<Int>, count: Int,
                                  listHash: UInt8, version: UInt8) -> [Bool] {
        var mask = [UInt8](repeating: 0, count: (count + 7) / 8)
        for index in onIndices where index >= 0 && index < count {
            mask[index / 8] |= UInt8(1 << (index % 8))
        }
        var body: [UInt8] = [0x50, 0x44, version,
                             UInt8(truncatingIfNeeded: count), listHash]
        body.append(contentsOf: mask)
        let crc = crc16(body)
        let frame = body + [UInt8(crc >> 8), UInt8(crc & 0xFF)]
        var bits: [Bool] = []
        for byte in frame {
            for shift in stride(from: 7, through: 0, by: -1) {
                bits.append(byte >> UInt8(shift) & 1 == 1)
            }
        }
        return bits
    }

    /// Presence per data cell. The version 1 frame is repeated
    /// as many times as fits at one bit per cell, interleaved
    /// across the rings; a present uniform dot is a set bit.
    /// Cells past the last full repetition carry the start of
    /// the frame again: older readers ignore them, and the
    /// current reader counts them as extra votes.
    private static func presenceCells(onIndices: Set<Int>, count: Int,
                                      listHash: UInt8) -> [Bool] {
        let frame = frameBits(onIndices: onIndices, count: count,
                              listHash: listHash, version: 1)
        let repetitions = max(1, capacity / frame.count)
        let order = (0..<capacity).sorted {
            ($0 * 137) % capacity < ($1 * 137) % capacity
        }
        var cells = [Bool](repeating: false, count: capacity)
        for position in 0..<(repetitions * frame.count) {
            cells[order[position]] = frame[position % frame.count]
        }
        for position in (repetitions * frame.count)..<capacity {
            cells[order[position]] = frame[position % frame.count]
        }
        return cells
    }

    /// One data or sync grain in disc coordinates, for the
    /// animated sphere shown in the app. Grains carry no size:
    /// the sphere draws every grain at one uniform diameter.
    struct DisplayParticle {
        var x: Double
        var y: Double
        var phase: Double
    }

    static func displayParticles(onIndices: Set<Int>, count: Int,
                                 listHash: UInt8) -> [DisplayParticle] {
        var particles: [DisplayParticle] = []
        let cells = presenceCells(onIndices: onIndices, count: count,
                                  listHash: listHash)
        var index = 0
        for (ring, ringRadius) in dataRadii.enumerated() {
            let sectors = dataSectors[ring]
            for sector in 0..<sectors {
                if cells[index] {
                    let (x, y) = cellPosition(radius: ringRadius,
                                              sectors: sectors,
                                              index: sector)
                    particles.append(DisplayParticle(
                        x: x, y: y,
                        phase: Double((index * 37) % 101) / 101))
                }
                index += 1
            }
        }
        for (ringRadius, sectors, syncSeed) in syncRings {
            for sector in 0..<sectors where hashBit(seed: syncSeed, sector) {
                let (x, y) = cellPosition(radius: ringRadius,
                                          sectors: sectors, index: sector)
                particles.append(DisplayParticle(
                    x: x, y: y,
                    phase: Double((sector * 53) % 103) / 103))
            }
        }
        return particles
    }

    // MARK: Rendering

    /// Last rendered pattern. The profile screen re-renders on
    /// every keystroke; drawing 1600x1600 particles each time
    /// made it stutter, so an unchanged pattern is reused.
    private static var renderCache: (key: String, image: UIImage)?

    static func render(onIndices: Set<Int>, count: Int,
                       listHash: UInt8, dark: Bool = false) -> UIImage? {
        let cacheKey = "\(count)-\(listHash)-\(dark)-"
            + onIndices.sorted().map(String.init).joined(separator: ",")
        if let renderCache, renderCache.key == cacheKey {
            return renderCache.image
        }
        let size: CGFloat = 1600
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(
            size: CGSize(width: size, height: size), format: format)
        // One blue and one size for every particle: colour
        // and size carry no information. Only arrangement
        // does.
        let particleBlue = UIColor(red: 0.02, green: 0.34,
                                   blue: 1.00, alpha: 1)
        // The background follows the system appearance in both
        // light and dark mode. The decoder measures how
        // much bluer than red/green each point is, which a white
        // or near-black background does not affect, so both
        // appearances read back the same.
        let traits = UITraitCollection(
            userInterfaceStyle: dark ? .dark : .light)
        let background = UIColor.secondarySystemGroupedBackground
            .resolvedColor(with: traits)
        let image = renderer.image { ctx in
            background.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))
            let center = size / 2
            let radius = size * 0.44
            var seed: UInt64 = 0x123456789ABCDEF
            func rand() -> Double {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return Double((seed >> 33) % 100000) / 100000
            }
            // A flat blue particle, like the Quick Start
            // pattern. Every particle is drawn at the same
            // radius; only its position and opacity vary.
            func dot(x: Double, y: Double,
                     color: UIColor, alpha: Double) {
                let cx = center + CGFloat(x * Double(radius))
                let cy = center + CGFloat(y * Double(radius))
                let rp = CGFloat(uniformRadius * Double(radius))
                let rect = CGRect(x: cx - rp, y: cy - rp,
                                  width: 2 * rp, height: 2 * rp)
                color.withAlphaComponent(CGFloat(alpha)).setFill()
                ctx.cgContext.fillEllipse(in: rect)
            }
            // Pale decorative particles between the data cells, in
            // the middle and around the outside, so the whole
            // disc reads as one swirling cloud. They never sit
            // on a data centre.
            for (ring, ringRadius) in dataRadii.enumerated() {
                let sectors = dataSectors[ring]
                for sector in 0..<sectors {
                    let angle = 2 * Double.pi * Double(sector) / Double(sectors)
                        + twist(ringRadius) + 0.03
                    let rr = ringRadius - 0.04
                    dot(x: rr * cos(angle), y: rr * sin(angle),
                        color: particleBlue,
                        alpha: 0.10)
                    let outerAngle = angle + Double.pi / Double(sectors)
                    let outerRR = ringRadius + 0.04
                    dot(x: outerRR * cos(outerAngle),
                        y: outerRR * sin(outerAngle),
                        color: particleBlue,
                           alpha: 0.08)
                }
            }
            for _ in 0..<260 {
                let angle = rand() * 2 * Double.pi
                let rr = 0.22 * sqrt(rand())
                dot(x: rr * cos(angle), y: rr * sin(angle),
                    color: particleBlue,
                    alpha: 0.08 + rand() * 0.12)
            }
            for _ in 0..<220 {
                let angle = rand() * 2 * Double.pi
                let rr = 0.985 + rand() * 0.045
                dot(x: rr * cos(angle), y: rr * sin(angle),
                    color: particleBlue,
                    alpha: 0.08 + rand() * 0.12)
            }
            // Data particles: present or absent, all one size.
            let cells = presenceCells(onIndices: onIndices, count: count,
                                      listHash: listHash)
            var index = 0
            for (ring, ringRadius) in dataRadii.enumerated() {
                let sectors = dataSectors[ring]
                for sector in 0..<sectors {
                    if cells[index] {
                        let (x, y) = cellPosition(radius: ringRadius,
                                                  sectors: sectors,
                                                  index: sector)
                        dot(x: x, y: y,
                            color: particleBlue, alpha: 1)
                    }
                    index += 1
                }
            }
            // Sync rings: the known pattern, same size again.
            for (ringRadius, sectors, syncSeed) in syncRings {
                for sector in 0..<sectors where hashBit(seed: syncSeed, sector) {
                    let (x, y) = cellPosition(radius: ringRadius,
                                              sectors: sectors, index: sector)
                    dot(x: x, y: y,
                        color: particleBlue,
                        alpha: 1)
                }
            }
        }
        renderCache = (cacheKey, image)
        return image
    }

    // MARK: Decoding

    struct Decoded {
        var indices: [Int]
        var count: Int
        var listHash: UInt8
    }

    struct Geometry {
        var cx: Double
        var cy: Double
        var radius: Double
        var theta: Double
        var squash: Double
        var phi: Double
        var mirror: Bool
        var gx: Double = 0
        var gy: Double = 0
    }

    struct Sampler {
        var width: Int
        var height: Int
        var bytes: [UInt8]

        /// Bilinear sampling. The fine background pixels
        /// are only a few camera pixels across, so taking
        /// the single nearest sensor pixel makes the
        /// measured colour jump with sub-pixel alignment;
        /// interpolating between the four neighbours lets
        /// the alignment search settle between pixels and
        /// keeps a steadier sign from frame to frame.
        func rgb(_ x: Double, _ y: Double)
            -> (Double, Double, Double) {
            guard x >= -1, y >= -1,
                  x <= Double(width), y <= Double(height)
            else { return (0, 0, 0) }
            let x0 = Int(floor(x)), y0 = Int(floor(y))
            let fx = x - Double(x0), fy = y - Double(y0)
            func channel(_ ix: Int, _ iy: Int, _ component: Int)
                -> Double {
                let cx = min(width - 1, max(0, ix))
                let cy = min(height - 1, max(0, iy))
                return Double(bytes[(cy * width + cx) * 4
                                    + component])
            }
            func value(_ component: Int) -> Double {
                let top = channel(x0, y0, component) * (1 - fx)
                    + channel(x0 + 1, y0, component) * fx
                let bottom = channel(x0, y0 + 1, component)
                    * (1 - fx)
                    + channel(x0 + 1, y0 + 1, component) * fx
                return top * (1 - fy) + bottom * fy
            }
            return (value(0), value(1), value(2))
        }

        func raw(_ x: Double, _ y: Double) -> Double {
            let (r, g, b) = rgb(x, y)
            return max(0, (b - max(r, g)) / 255)
        }

        func sample(_ x: Double, _ y: Double, _ d: Double) -> Double {
            (raw(x, y) + raw(x - d, y) + raw(x + d, y)
                + raw(x, y - d) + raw(x, y + d)) / 5
        }
    }

    private static var syncCells: [((Double, Double), Bool)] {
        var cells: [((Double, Double), Bool)] = []
        for (ringRadius, sectors, seed) in syncRings {
            for sector in 0..<sectors {
                cells.append((cellPosition(radius: ringRadius,
                                           sectors: sectors, index: sector),
                              hashBit(seed: seed, sector)))
            }
        }
        return cells
    }

    private static var dataCells: [(Double, Double)] {
        var cells: [(Double, Double)] = []
        for (ring, ringRadius) in dataRadii.enumerated() {
            let sectors = dataSectors[ring]
            for sector in 0..<sectors {
                cells.append(cellPosition(radius: ringRadius,
                                          sectors: sectors, index: sector))
            }
        }
        return cells
    }

    /// Linear part of the geometry transform, computed
    /// once per score so searching thousands of geometries
    /// does not repeat the same trigonometry per sample.
    struct TransformCoefficients {
        var m11: Double
        var m12: Double
        var m21: Double
        var m22: Double
    }

    static func coefficients(
        for geometry: Geometry) -> TransformCoefficients {
        let mirror = geometry.mirror ? -1.0 : 1.0
        let ct = cos(geometry.theta), st = sin(geometry.theta)
        let cp = cos(geometry.phi), sp = sin(geometry.phi)
        // R(-phi) * squash * R(phi) * R(theta) * mirror.
        let a11 = ct * mirror, a12 = -st
        let a21 = st * mirror, a22 = ct
        let b11 = cp * a11 + sp * a21
        let b12 = cp * a12 + sp * a22
        let b21 = geometry.squash * (-sp * a11 + cp * a21)
        let b22 = geometry.squash * (-sp * a12 + cp * a22)
        return TransformCoefficients(
            m11: cp * b11 - sp * b21,
            m12: cp * b12 - sp * b22,
            m21: sp * b11 + cp * b21,
            m22: sp * b12 + cp * b22)
    }

    static func transform(
        _ point: (Double, Double), _ geometry: Geometry,
        _ coefficients: TransformCoefficients) -> (Double, Double) {
        let x = coefficients.m11 * point.0
            + coefficients.m12 * point.1
        let y = coefficients.m21 * point.0
            + coefficients.m22 * point.1
        let denominator = 1 + geometry.gx * x + geometry.gy * y
        return (geometry.cx + x * geometry.radius / denominator,
                geometry.cy + y * geometry.radius / denominator)
    }

    private static func transform(_ point: (Double, Double),
                                  _ geometry: Geometry) -> (Double, Double) {
        transform(point, geometry, coefficients(for: geometry))
    }

    /// How blue a cell centre is, measured inside the
    /// information pixel itself. The earlier reader averaged
    /// points 0.012 disc radii away in a cross, which sat
    /// outside the then-small pixels and diluted every
    /// reading toward the background; with the centre
    /// measured properly, present and absent cells separate
    /// cleanly. A median ring around the cell is subtracted
    /// at reduced weight, so glow, decorative grains and a
    /// colour cast in the photo cancel instead of counting
    /// as information.
    private static func centreScore(
        _ sampler: Sampler, _ geometry: Geometry,
        _ point: (Double, Double),
        coefficients: TransformCoefficients? = nil,
        subtractBackground: Bool = true) -> Double {
        let coefficients = coefficients
            ?? self.coefficients(for: geometry)
        let offsets: [(Double, Double)] = [
            (0, 0), (0.0045, 0), (-0.0045, 0),
            (0, 0.0045), (0, -0.0045),
            (0.0032, 0.0032), (0.0032, -0.0032),
            (-0.0032, 0.0032), (-0.0032, -0.0032),
        ]
        var centre = 0.0
        for offset in offsets {
            let (x, y) = transform(
                (point.0 + offset.0, point.1 + offset.1),
                geometry, coefficients)
            centre += sampler.raw(x, y)
        }
        centre /= Double(offsets.count)
        guard subtractBackground else { return centre }
        var ring: [Double] = []
        for step in 0..<8 {
            let angle = Double(step) * Double.pi / 4
            let (x, y) = transform(
                (point.0 + 0.032 * cos(angle),
                 point.1 + 0.032 * sin(angle)),
                geometry, coefficients)
            ring.append(sampler.raw(x, y))
        }
        ring.sort()
        let background = (ring[3] + ring[4]) / 2
        return centre - 0.35 * background
    }

    /// Coarse sync score for searching: the centre plus a
    /// ring just inside the information pixel. It stays
    /// informative while the geometry is still a few
    /// percent off, where a centre-only score has already
    /// fallen off the pixel.
    private static func syncScoreCoarse(
        _ sampler: Sampler, _ geometry: Geometry,
        _ cells: [((Double, Double), Bool)]) -> Double {
        let coefficients = coefficients(for: geometry)
        var total = 0.0
        for (point, bit) in cells {
            var value = 0.0
            let (cx, cy) = transform(point, geometry, coefficients)
            value += sampler.raw(cx, cy)
            for step in 0..<8 {
                let angle = Double(step) * Double.pi / 4
                let (x, y) = transform(
                    (point.0 + 0.01 * cos(angle),
                     point.1 + 0.01 * sin(angle)),
                    geometry, coefficients)
                value += sampler.raw(x, y)
            }
            value /= 9
            total += bit ? value : -value
        }
        return total / Double(cells.count)
    }

    /// Fine sync score for refining: centre measurements
    /// only, so the optimum sits exactly on the pixels.
    private static func syncScoreFine(
        _ sampler: Sampler, _ geometry: Geometry,
        _ cells: [((Double, Double), Bool)]) -> Double {
        let coefficients = coefficients(for: geometry)
        var total = 0.0
        for (point, bit) in cells {
            let value = centreScore(
                sampler, geometry, point,
                coefficients: coefficients,
                subtractBackground: false)
            total += bit ? value : -value
        }
        return total / Double(cells.count)
    }

    private static func syncScore(_ sampler: Sampler,
                                  _ geometry: Geometry,
                                  _ cells: [((Double, Double), Bool)]) -> Double {
        syncScoreCoarse(sampler, geometry, cells)
            + syncScoreFine(sampler, geometry, cells)
    }

    private static func refine(_ sampler: Sampler, _ start: Geometry,
                               _ cells: [((Double, Double), Bool)])
        -> (Geometry, Double) {
        var geometry = start
        var steps = [0.025, 0.025, 0.025, 0.025, 0.03, 0.12, 0.04, 0.04]
        var best = syncScore(sampler, geometry, cells)
        for _ in 0..<60 {
            var improved = false
            for parameter in 0..<8 {
                for sign in [1.0, -1.0] {
                    var candidate = geometry
                    switch parameter {
                    case 0: candidate.cx += sign * steps[parameter] * geometry.radius
                    case 1: candidate.cy += sign * steps[parameter] * geometry.radius
                    case 2: candidate.radius *= 1 + sign * steps[parameter]
                    case 3: candidate.theta += sign * steps[parameter]
                    case 4:
                        candidate.squash = min(1, max(0.55,
                            candidate.squash + sign * steps[parameter]))
                    case 5: candidate.phi += sign * steps[parameter]
                    case 6:
                        candidate.gx = min(0.45, max(-0.45,
                            candidate.gx + sign * steps[parameter]))
                    default:
                        candidate.gy = min(0.45, max(-0.45,
                            candidate.gy + sign * steps[parameter]))
                    }
                    let score = syncScore(sampler, candidate, cells)
                    if score > best + 1e-6 {
                        geometry = candidate
                        best = score
                        improved = true
                    }
                }
            }
            if !improved {
                steps = steps.map { $0 * 0.55 }
                if steps[3] < 0.0007 { break }
            }
        }
        return (geometry, best)
    }

    /// Median blue score on a ring of the given radius around a
    /// cell centre. Sampling a ring, rather than the centre
    /// point, measures how large the particle in the cell is and
    /// is not thrown off by a single sample point. Each
    /// sample point goes through the same geometry transform as
    /// the centre, so rotation, squash and perspective in a
    /// camera photo are accounted for.
    private static func bandScore(_ sampler: Sampler,
                                  _ geometry: Geometry,
                                  _ point: (Double, Double),
                                  _ bandRadius: Double) -> Double {
        var values: [Double] = []
        for step in 0..<8 {
            let angle = Double(step) * Double.pi / 4
            let (x, y) = transform(
                (point.0 + bandRadius * cos(angle),
                 point.1 + bandRadius * sin(angle)), geometry)
            values.append(sampler.raw(x, y))
        }
        values.sort()
        return (values[3] + values[4]) / 2
    }

    /// Votes to frame bytes, checking the magic, version, count
    /// and CRC. If the CRC fails, the least certain bits are
    /// flipped — singly, then in pairs among the weakest — and
    /// rechecked, which recovers a frame that blur, shrinking
    /// or JPEG compression left one or two bits short.
    private static func frameFromVotes(_ votes: [Double],
                                       version: UInt8,
                                       count: Int,
                                       recoverHeader: Bool = false)
        -> Decoded? {
        let frameBytes = votes.count / 8
        func valid(_ bytes: [UInt8]) -> Bool {
            bytes[0] == 0x50 && bytes[1] == 0x44
                && bytes[2] == version && Int(bytes[3]) == count
                && crc16(Array(bytes.dropLast(2)))
                    == UInt16(bytes[frameBytes - 2]) << 8
                        | UInt16(bytes[frameBytes - 1])
        }
        var bytes = [UInt8](repeating: 0, count: frameBytes)
        for i in 0..<votes.count where votes[i] > 0 {
            bytes[i / 8] |= UInt8(1 << (7 - i % 8))
        }
        if !valid(bytes) {
            // Normally only search flips when the header
            // already reads correctly, so a frame of a
            // different length or version is never flipped
            // into a false match. The recovery pass, run
            // after every plain reading has failed, also
            // flips the weakest header bits: the magic,
            // version, count and CRC together still have to
            // match exactly, so a wrong frame cannot be
            // flipped into a false one.
            if !recoverHeader {
                guard bytes[0] == 0x50, bytes[1] == 0x44,
                      bytes[2] == version,
                      Int(bytes[3]) == count else { return nil }
            }
            let weakest = votes.indices
                .sorted { abs(votes[$0]) < abs(votes[$1]) }
            var candidates: [[Int]] = weakest.prefix(16).map { [$0] }
            let pairPool = Array(weakest.prefix(16))
            for i in 0..<pairPool.count {
                for j in (i + 1)..<pairPool.count {
                    candidates.append([pairPool[i], pairPool[j]])
                }
            }
            if recoverHeader {
                let triplePool = Array(weakest.prefix(12))
                for i in 0..<triplePool.count {
                    for j in (i + 1)..<triplePool.count {
                        for k in (j + 1)..<triplePool.count {
                            candidates.append(
                                [triplePool[i], triplePool[j],
                                 triplePool[k]])
                        }
                    }
                }
            }
            var recovered: [UInt8]?
            for flips in candidates {
                var candidate = bytes
                for i in flips {
                    candidate[i / 8] ^= UInt8(1 << (7 - i % 8))
                }
                if valid(candidate) {
                    recovered = candidate
                    break
                }
            }
            guard let recovered else { return nil }
            bytes = recovered
        }
        let indices = (0..<count).filter {
            bytes[5 + $0 / 8] >> UInt8($0 % 8) & 1 == 1
        }
        return Decoded(indices: indices, count: count,
                       listHash: bytes[4])
    }

    private static func tryDecode(_ sampler: Sampler,
                                  _ geometry: Geometry) -> Decoded? {
        // Sync statistics per sampling band, from the known
        // large particles and the known empty sync cells. These
        // calibrate each band against the particle colour and
        // the photo's exposure and background.
        var bandOnes: [[Double]] = bandRadii.map { _ in [] }
        var bandZeros: [[Double]] = bandRadii.map { _ in [] }
        var centreOnes: [Double] = []
        var centreZeros: [Double] = []
        for (point, bit) in syncCells {
            for (band, bandRadius) in bandRadii.enumerated() {
                let value = bandScore(sampler, geometry, point,
                                      bandRadius)
                if bit { bandOnes[band].append(value) }
                else { bandZeros[band].append(value) }
            }
            let centre = centreScore(sampler, geometry, point)
            if bit { centreOnes.append(centre) }
            else { centreZeros.append(centre) }
        }
        guard !centreOnes.isEmpty, !centreZeros.isEmpty else { return nil }
        func mean(_ values: [Double]) -> Double {
            values.reduce(0, +) / Double(values.count)
        }
        func median(_ values: [Double]) -> Double {
            let sorted = values.sorted()
            let middle = sorted.count / 2
            return sorted.count % 2 == 1
                ? sorted[middle]
                : (sorted[middle - 1] + sorted[middle]) / 2
        }
        let bandMean1 = bandOnes.map(mean)
        let bandMean0 = bandZeros.map(mean)
        // Medians, not means: a few sync cells under a
        // decorative grain or a reflection must not move
        // the threshold for every data cell.
        let centreMean1 = median(centreOnes)
        let centreMean0 = median(centreZeros)
        guard bandMean1[0] - bandMean0[0] >= 0.08
                || centreMean1 - centreMean0 >= 0.06 else { return nil }

        // Measured size of the particle in each data cell, as the
        // summed calibrated band scores.
        let sizes: [Double] = dataCells.map { point in
            var total = 0.0
            for (band, bandRadius) in bandRadii.enumerated() {
                let span = bandMean1[band] - bandMean0[band]
                guard span > 0.01 else { continue }
                total += (bandScore(sampler, geometry, point,
                                    bandRadius) - bandMean0[band]) / span
            }
            return total
        }
        // Centre scores, for the flat presence format.
        let centreScores: [Double] = dataCells.map { point in
            centreScore(sampler, geometry, point)
        }
        let order = (0..<capacity).sorted {
            ($0 * 137) % capacity < ($1 * 137) % capacity
        }
        for count in 1...96 {
            let frameBytes = 5 + (count + 7) / 8 + 2
            let frameBitCount = frameBytes * 8

            // Version 2: two bits per cell in the particle size,
            // Gray-coded as 00, 01, 11, 10 for absent, small,
            // medium and large.
            let repetitions2 = capacity * 2 / frameBitCount
            if repetitions2 >= 1 {
                var votes = [Double](repeating: 0, count: frameBitCount)
                for position in 0..<(repetitions2 * frameBitCount) {
                    let size = sizes[order[position / 2]]
                    let evidence: Double
                    if position % 2 == 0 {
                        // High bit: medium and large are 1.
                        evidence = min(abs(size - levelCentres[0]),
                                       abs(size - levelCentres[1]))
                            - min(abs(size - levelCentres[2]),
                                  abs(size - levelCentres[3]))
                    } else {
                        // Low bit: small and medium are 1.
                        evidence = min(abs(size - levelCentres[0]),
                                       abs(size - levelCentres[3]))
                            - min(abs(size - levelCentres[1]),
                                  abs(size - levelCentres[2]))
                    }
                    votes[position % frameBitCount] += evidence
                }
                if let decoded = frameFromVotes(votes, version: 2,
                                                count: count) {
                    return decoded
                }
            }

            // Version 1: flat particles, presence only.
            if let decoded = presenceDecode(
                centreScores: centreScores, order: order,
                centreMean1: centreMean1, centreMean0: centreMean0,
                count: count, recoverHeader: false) {
                return decoded
            }
        }
        // Recovery pass: every plain reading failed, so
        // allow the weakest header bits to flip as well,
        // most plausible preset counts first. The magic,
        // version, count and CRC must still all match.
        for count in (1...96).sorted(
            by: { abs($0 - 64) < abs($1 - 64) }) {
            if let decoded = presenceDecode(
                centreScores: centreScores, order: order,
                centreMean1: centreMean1, centreMean0: centreMean0,
                count: count, recoverHeader: true) {
                return decoded
            }
        }
        return nil
    }

    /// Presence-format decoding for one preset count.
    /// Evidence from each cell is clipped, so one cell
    /// under a reflection or a decorative grain cannot
    /// outvote the repetitions. Cells past the last full
    /// repetition carry the start of the frame again and
    /// count as extra votes, after the plain reading.
    private static func presenceDecode(
        centreScores: [Double], order: [Int],
        centreMean1: Double, centreMean0: Double,
        count: Int, recoverHeader: Bool) -> Decoded? {
        let frameBytes = 5 + (count + 7) / 8 + 2
        let frameBitCount = frameBytes * 8
        let repetitions = capacity / frameBitCount
        guard repetitions >= 1,
              centreMean1 - centreMean0 >= 0.06 else { return nil }
        let threshold = (centreMean1 + centreMean0) / 2
        let span = centreMean1 - centreMean0
        func votes(through end: Int) -> [Double] {
            var result = [Double](
                repeating: 0, count: frameBitCount)
            for position in 0..<end {
                let evidence = (centreScores[order[position]]
                    - threshold) / span
                result[position % frameBitCount]
                    += min(1.5, max(-1.5, evidence))
            }
            return result
        }
        if !recoverHeader,
           let decoded = frameFromVotes(
            votes(through: repetitions * frameBitCount),
            version: 1, count: count) {
            return decoded
        }
        return frameFromVotes(
            votes(through: capacity), version: 1, count: count,
            recoverHeader: recoverHeader)
    }

    /// Centre, size, squash and tilt estimated from the
    /// strongly blue pixels, weighted by blueness, so a
    /// camera photo taken at an angle still starts close
    /// enough for the sync search. The threshold sits above
    /// decorative grains and glow, so mostly the
    /// information pixels themselves vote.
    static func momentsInitial(_ sampler: Sampler)
        -> (Double, Double, Double, Double, Double)? {
        var weight = 0.0
        var sumX = 0.0, sumY = 0.0
        var points: [(Double, Double, Double)] = []
        var y = 0
        while y < sampler.height {
            var x = 0
            while x < sampler.width {
                let value = sampler.raw(Double(x), Double(y))
                if value > 0.25 {
                    let w = value * value
                    points.append((Double(x), Double(y), w))
                    weight += w
                    sumX += Double(x) * w
                    sumY += Double(y) * w
                }
                x += 2
            }
            y += 2
        }
        guard points.count >= 80, weight > 0 else { return nil }
        let cx = sumX / weight
        let cy = sumY / weight
        var sxx = 0.0, syy = 0.0, sxy = 0.0
        for point in points {
            let dx = point.0 - cx, dy = point.1 - cy
            sxx += point.2 * dx * dx
            syy += point.2 * dy * dy
            sxy += point.2 * dx * dy
        }
        sxx /= weight; syy /= weight; sxy /= weight
        let trace = sxx + syy
        let disc = sqrt(max(0, (sxx - syy) * (sxx - syy) / 4 + sxy * sxy))
        let lambdaMax = trace / 2 + disc
        let lambdaMin = max(1, trace / 2 - disc)
        let phi = 0.5 * atan2(2 * sxy, sxx - syy)
        return (cx, cy, 2 * sqrt(lambdaMax),
                sqrt(lambdaMin / lambdaMax), phi)
    }

    static func makeSampler(_ image: UIImage) -> Sampler? {
        // Redraw upright (camera photos carry an orientation) and
        // downscale only to 2400 on the long side. The
        // earlier 1600 threw away sensor pixels the fine
        // background code needs when the sending screen
        // fills only part of the capture; the search
        // samples the same number of points either way.
        let longest = max(image.size.width, image.size.height)
        guard longest > 0 else { return nil }
        let scale = min(1, 2400 / longest)
        let size = CGSize(width: max(1, image.size.width * scale),
                          height: max(1, image.size.height * scale))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let upright = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        guard let cgImage = upright.cgImage else { return nil }
        let width = cgImage.width, height = cgImage.height
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        guard let context = CGContext(
            data: &bytes, width: width, height: height,
            bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        context.draw(cgImage, in: CGRect(x: 0, y: 0,
                                         width: width, height: height))
        return Sampler(width: width, height: height, bytes: bytes)
    }

    /// Reads the older blue-particle pattern. With an
    /// expected centre and radius from the live camera
    /// guide circle, the search starts there at small
    /// tilts only, so live frames can be checked
    /// continuously; without them, the whole photo is
    /// searched as before.
    static func decode(
        _ image: UIImage,
        expectedCenter: CGPoint? = nil,
        expectedRadiusFraction: CGFloat? = nil) -> Decoded? {
        guard let sampler = makeSampler(image) else { return nil }
        let cells = syncCells
        // Starting geometries: the weighted blue moments at
        // three radii, where the camera guide circle puts
        // the pattern in a capture, and the image centre at
        // two sizes. The earlier reader tried one moments
        // estimate and the image centre only; when the
        // estimate was a few percent off in centre or
        // radius, every rotation scored near zero and the
        // refinement never found the pattern.
        var initials: [(Double, Double, Double, Double, Double)] = []
        let live = expectedCenter != nil
            && expectedRadiusFraction != nil
        if let expectedCenter, let expectedRadiusFraction {
            let cx = Double(expectedCenter.x)
                * Double(sampler.width)
            let cy = Double(expectedCenter.y)
                * Double(sampler.height)
            let radius = Double(expectedRadiusFraction)
                * Double(sampler.width)
            for scale in [0.92, 1.0, 1.08] {
                initials.append((cx, cy, radius * scale, 1, 0))
            }
        }
        if let moments = momentsInitial(sampler) {
            initials.append(moments)
            if !live {
                initials.append((moments.0, moments.1,
                                 moments.2 * 0.92, 1, 0))
                initials.append((moments.0, moments.1,
                                 moments.2 * 1.06, 1, 0))
            }
        }
        if !live {
            initials.append((Double(sampler.width) / 2,
                             Double(sampler.height) * 0.36,
                             Double(sampler.width) * 0.25, 1, 0))
            initials.append((Double(sampler.width) / 2,
                             Double(sampler.height) / 2,
                             Double(min(sampler.width, sampler.height)) * 0.34,
                             1, 0))
            initials.append((Double(sampler.width) / 2,
                             Double(sampler.height) / 2,
                             Double(min(sampler.width, sampler.height)) * 0.44,
                             1, 0))
        }
        for mirror in [false, true] {
            // Score every starting geometry over all
            // rotations with the coarse score, keep the
            // strongest peaks across all of them, and refine
            // those. A peak from the right neighbourhood
            // outscores every wrong one by a wide margin.
            var candidates: [(Double, Geometry)] = []
            for (cx, cy, radius, squash, phi) in initials {
                let variants = [(squash, phi), (1.0, 0.0)]
                var seen = Set<String>()
                for (variantSquash, variantPhi) in variants {
                    let key = "\(Int(variantSquash * 100))-\(Int(variantPhi * 100))"
                    guard seen.insert(key).inserted else { continue }
                    var scored: [(Double, Int)] = []
                    let rotations = live
                        ? Array(stride(from: -18, through: 18,
                                       by: 3))
                        : Array(stride(from: 0, to: 360, by: 2))
                    for degree in rotations {
                        let geometry = Geometry(
                            cx: cx, cy: cy, radius: radius,
                            theta: Double(degree) * Double.pi / 180,
                            squash: variantSquash, phi: variantPhi,
                            mirror: mirror)
                        scored.append(
                            (syncScoreCoarse(sampler, geometry, cells),
                             degree))
                    }
                    scored.sort { $0.0 > $1.0 }
                    var peaks: [Int] = []
                    for (score, degree) in scored {
                        if peaks.allSatisfy({
                            min(abs(degree - $0), 360 - abs(degree - $0)) > 10
                        }) {
                            peaks.append(degree)
                            candidates.append((score, Geometry(
                                cx: cx, cy: cy, radius: radius,
                                theta: Double(degree) * Double.pi / 180,
                                squash: variantSquash, phi: variantPhi,
                                mirror: mirror)))
                        }
                        if peaks.count >= 3 { break }
                    }
                }
            }
            candidates.sort { $0.0 > $1.0 }
            var seen = Set<String>()
            var refined = 0
            for (_, start) in candidates {
                let key = "\(Int(start.cx / 20))-\(Int(start.cy / 20))"
                    + "-\(Int(start.radius / 20))"
                    + "-\(Int(start.theta * 180 / Double.pi / 10))"
                    + "-\(Int(start.squash * 100))"
                    + "-\(Int(start.phi * 100))"
                guard seen.insert(key).inserted else { continue }
                refined += 1
                if refined > (live ? 6 : 14) { break }
                let (geometry, _) = refine(sampler, start, cells)
                if let decoded = tryDecode(sampler, geometry) {
                    return decoded
                }
            }
        }
        return nil
    }
}

/// The code carried in the fine background pixels behind
/// the turning sphere.
///
/// The background rectangle fixed to the sphere is divided
/// into 128 by 214 pixels. Each pixel carries two bits in
/// two chrominance axes of matched luminance — red against
/// blue, and green against magenta — at a strength a person
/// can barely pick out against the backdrop. The sign of
/// each axis is steady and only its strength breathes
/// gently between frames, so the layer does not flicker
/// and a camera still recovers the same sign however its
/// exposure falls across frames. This follows the
/// mechanism of Apple's invisible optical label patent
/// (US 9,022,291): opposing colours, constant luminance,
/// embedded in the background of a moving image.
///
/// Known pilot pixels are spread over the whole rectangle.
/// A camera reader finds the sphere, maps the rectangle
/// from it, aligns itself on the pilots, and calibrates
/// each axis against them, so exposure and white balance
/// cancel. The alignment peak is only about one fine
/// pixel wide, so the reader searches centre, size and
/// tilt on a fine grid around each starting geometry
/// instead of trusting a coarse estimate: a starting
/// radius a few percent off otherwise scores the same
/// as noise and no hill climb finds the peak. That is
/// what made even a screenshot of the whole sending
/// screen unreadable. Measurements whose colour is far
/// more saturated than the faint tint — a blue grain
/// turning in front — are treated as covered and left
/// out, instead of voting with a strong wrong sign.
///
/// The header is repeated seven times. A data bit is
/// repeated as many times as the chunk leaves room
/// for, from three for the longest chunk to nine for a
/// typical settings code, in places ordered from the
/// clearest background — outside the sphere and the
/// panels — to the most covered, and spread out within
/// each band. Forty-eight parity bytes ride with the
/// data: the least reliable bytes are treated as
/// erasures and solved back from the parity, so a
/// handful of covered or compressed bytes cannot take
/// the code. A CRC must still match before anything
/// is restored. One chunk holds 2,123 bytes of the
/// code. Longer codes cycle through chunks for a
/// reader that collects frames; one camera still
/// carries one whole chunk. Captures of the earlier
/// three-repetition form are still read.
enum TemporalPixelCode {
    static let columns = 128
    static let rows = 214
    static let repetitions = 3
    static let headerRepetitions = 7
    /// Parity bytes after the data in each chunk, used
    /// to solve back the least reliable bytes.
    static let parityByteCount = 48
    /// The background rectangle in sphere radii, shared by
    /// the drawing and the camera reader.
    static let codeWidthInRadii = 2.15
    static let codeHeightInRadii = 3.6
    static let codeCenterYOffsetInRadii = 0.3
    /// Mean strength of the layer, and the two breathing
    /// phases around it. The sign never changes.
    /// Raised from a mean of 24: on the always-light
    /// sending screen the colour difference has to
    /// survive another camera's exposure, tone mapping
    /// and chroma subsampling, and the extra strength
    /// is what keeps the sign readable at guide-circle
    /// distance. It stays a faint tint a person has to
    /// look for, with no flicker: the sign is steady
    /// and only the strength breathes.
    static let meanAlpha = 32.0
    static func phaseAlpha(_ phase: Int) -> Double {
        phase == 0 ? 36 : 28
    }

    static var cellCount: Int { columns * rows }
    static var slotCount: Int { cellCount * 2 }
    /// Magic, version, index, count and a two-byte length.
    private static let headerBytes = 9
    private static var headerSlotCount: Int {
        headerBytes * 8 * headerRepetitions
    }
    static var dataCapacity: Int {
        dataSlots.count / repetitions / 8 - 2
            - parityByteCount
    }

    /// How many times each data bit is repeated for a
    /// chunk whose data, parity and CRC take this many
    /// bits. Short chunks use the room they leave for
    /// more copies instead of balanced filler, which is
    /// what makes a typical settings code survive
    /// grains, panels and camera compression.
    static func dataRepetitions(
        forDataBitCount bitCount: Int) -> Int {
        guard bitCount > 0 else { return repetitions }
        return min(9, max(repetitions,
                          dataSlots.count / bitCount))
    }

    private static func hash64(_ value: UInt64) -> UInt64 {
        var z = value &+ 0x9E37_79B9_7F4A_7C15
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// Centre of a cell in sphere radii.
    static func cellCenter(_ cell: Int) -> (Double, Double) {
        let column = cell % columns
        let row = cell / columns
        return (
            -codeWidthInRadii / 2
                + (Double(column) + 0.5) * codeWidthInRadii
                    / Double(columns),
            codeCenterYOffsetInRadii - codeHeightInRadii / 2
                + (Double(row) + 0.5) * codeHeightInRadii
                    / Double(rows))
    }

    /// How clear a cell's background is expected to be on
    /// the sending screen: outside the sphere and the
    /// panels is clearest, under the turning grains is
    /// covered, and under the status panel is worst.
    static func quality(cell: Int) -> Double {
        let (x, y) = cellCenter(cell)
        if abs(x) < 0.92, y > 1.5, y < 2.4 { return 0.05 }
        if abs(x) < 0.75, y < -1.32 { return 0.35 }
        let distance = sqrt(x * x + y * y)
        if distance < 1 { return 0.30 }
        if distance < 1.12 { return 0.65 }
        return 1
    }

    private static func qualityTier(cell: Int) -> Int {
        let quality = quality(cell: cell)
        if quality >= 0.99 { return 0 }
        if quality >= 0.6 { return 1 }
        if quality >= 0.25 { return 2 }
        return 3
    }

    /// Known pixels spread over the rectangle, one axis
    /// at a time, for alignment and calibration.
    static let pilotSlots: [Int] = {
        var slots: [Int] = []
        var cell = 0
        var turn = 0
        while cell < cellCount {
            slots.append(cell * 2 + turn % 2)
            cell += 13
            turn += 1
        }
        return slots
    }()

    static func pilotBit(slot: Int) -> Bool {
        hash64(UInt64(slot) &+ 0x51AB_3C9D_27E4_F608) >> 63 == 1
    }

    /// Every non-pilot slot, clearest background first and
    /// spread out within each band, so the copies of one
    /// bit land far apart and the first copy sits in the
    /// clearest background available.
    private static let orderedSlots: [Int] = {
        let pilots = Set(pilotSlots)
        var entries: [(tier: Int, hash: UInt64, slot: Int)] = []
        entries.reserveCapacity(slotCount)
        for slot in 0..<slotCount where !pilots.contains(slot) {
            let tier: Int = qualityTier(cell: slot / 2)
            let hash: UInt64 = hash64(UInt64(slot)
                                      &+ 0x6A09_E667_F3BC_C909)
            entries.append((tier: tier, hash: hash, slot: slot))
        }
        entries.sort { lhs, rhs in
            if lhs.tier != rhs.tier { return lhs.tier < rhs.tier }
            return lhs.hash < rhs.hash
        }
        return entries.map { $0.slot }
    }()

    static let headerSlots: [Int] =
        Array(orderedSlots.prefix(headerSlotCount))
    static let dataSlots: [Int] =
        Array(orderedSlots.dropFirst(headerSlotCount))

    static func chunks(for text: String) -> [[UInt8]] {
        let payload = [UInt8](text.utf8)
        guard payload.count <= dataCapacity * 65535 else { return [] }
        let count = max(1, (payload.count + dataCapacity - 1)
                        / dataCapacity)
        return (0..<count).map { index in
            let start = index * dataCapacity
            let end = min(payload.count, start + dataCapacity)
            let data = Array(payload[start..<end])
            var chunk: [UInt8] = [
                0x50, 0x57, 4,
                UInt8(index >> 8), UInt8(index & 0xFF),
                UInt8(count >> 8), UInt8(count & 0xFF),
                UInt8(data.count >> 8), UInt8(data.count & 0xFF),
            ]
            chunk += data
            chunk += parityBytes(for: data)
            let crc = ParticleCode.crc16(chunk)
            chunk += [UInt8(crc >> 8), UInt8(crc & 0xFF)]
            return chunk
        }
    }

    // MARK: Parity

    /// GF(256) tables for the parity bytes. Each parity
    /// byte is a fixed pseudo-random combination of all
    /// the data bytes, so any set of erased data bytes
    /// up to the number of surviving parity equations
    /// can be solved back by Gaussian elimination,
    /// whatever the chunk length.
    private static let gfExp: [UInt8] = {
        var table = [UInt8](repeating: 0, count: 512)
        var value = 1
        for index in 0..<255 {
            table[index] = UInt8(value)
            value <<= 1
            if value & 0x100 != 0 { value ^= 0x11D }
        }
        for index in 255..<512 {
            table[index] = table[index - 255]
        }
        return table
    }()
    private static let gfLog: [Int] = {
        var table = [Int](repeating: 0, count: 256)
        var value = 1
        for index in 0..<255 {
            table[value] = index
            value <<= 1
            if value & 0x100 != 0 { value ^= 0x11D }
        }
        return table
    }()

    private static func gfMultiply(
        _ a: UInt8, _ b: UInt8) -> UInt8 {
        if a == 0 || b == 0 { return 0 }
        return gfExp[gfLog[Int(a)] + gfLog[Int(b)]]
    }

    private static func gfDivide(
        _ a: UInt8, _ b: UInt8) -> UInt8 {
        if a == 0 { return 0 }
        return gfExp[(gfLog[Int(a)] - gfLog[Int(b)] + 255) % 255]
    }

    private static func parityCoefficient(
        row: Int, column: Int) -> UInt8 {
        let value = UInt8(truncatingIfNeeded: hash64(
            0xA076_1D64_78BD_642F
                ^ (UInt64(row) << 32) ^ UInt64(column)))
        return value == 0 ? 1 : value
    }

    private static func parityBytes(
        for data: [UInt8]) -> [UInt8] {
        (0..<parityByteCount).map { row in
            var result: UInt8 = 0
            for (column, byte) in data.enumerated() {
                result ^= gfMultiply(
                    parityCoefficient(row: row, column: column),
                    byte)
            }
            return result
        }
    }

    /// Solves erased data bytes back from the parity.
    /// `body` is data followed by parity, as read;
    /// `erased` holds data indices treated as unknown
    /// and `unusableRows` parity rows whose own byte
    /// was among the least reliable, so their equation
    /// cannot be trusted. Returns the repaired data,
    /// or nil when the surviving equations do not
    /// determine it; the caller still checks the CRC.
    private static func repairingErasures(
        body: [UInt8], length: Int,
        erased: [Int], unusableRows: Set<Int>) -> [UInt8]? {
        guard body.count >= length + parityByteCount
        else { return nil }
        var data = Array(body[0..<length])
        let unknownCount = erased.count
        if unknownCount == 0 { return data }
        let usableRows = (0..<parityByteCount)
            .filter { !unusableRows.contains($0) }
        guard usableRows.count >= unknownCount else {
            return nil
        }
        let erasedSet = Set(erased)
        // A random combination matrix is invertible with
        // overwhelming probability; if one choice of
        // rows is not, the next choice is tried.
        for rowStart in 0...(usableRows.count - unknownCount) {
            var matrix: [[UInt8]] = []
            var rhs: [UInt8] = []
            for row in usableRows[
                rowStart..<(rowStart + unknownCount)] {
                matrix.append(erased.map {
                    parityCoefficient(row: row, column: $0)
                })
                var known: UInt8 = 0
                for column in 0..<length
                where !erasedSet.contains(column) {
                    known ^= gfMultiply(
                        parityCoefficient(
                            row: row, column: column),
                        data[column])
                }
                rhs.append(body[length + row] ^ known)
            }
            var solved = true
            for column in 0..<unknownCount {
                guard let pivot = (column..<unknownCount)
                    .first(where: { matrix[$0][column] != 0 })
                else {
                    solved = false
                    break
                }
                if pivot != column {
                    matrix.swapAt(pivot, column)
                    rhs.swapAt(pivot, column)
                }
                let inverse = gfDivide(1, matrix[column][column])
                for index in column..<unknownCount {
                    matrix[column][index] = gfMultiply(
                        matrix[column][index], inverse)
                }
                rhs[column] = gfMultiply(rhs[column], inverse)
                for row in 0..<unknownCount
                where row != column
                    && matrix[row][column] != 0 {
                    let factor = matrix[row][column]
                    for index in column..<unknownCount {
                        matrix[row][index] ^= gfMultiply(
                            factor, matrix[column][index])
                    }
                    rhs[row] ^= gfMultiply(factor, rhs[column])
                }
            }
            if solved {
                for (index, column) in erased.enumerated() {
                    data[column] = rhs[index]
                }
                return data
            }
        }
        return nil
    }

    private static func bits(of bytes: [UInt8]) -> [Bool] {
        var bits: [Bool] = []
        bits.reserveCapacity(bytes.count * 8)
        for byte in bytes {
            for shift in stride(from: 7, through: 0, by: -1) {
                bits.append(byte >> UInt8(shift) & 1 == 1)
            }
        }
        return bits
    }

    /// The bit in every slot for one chunk. Unused slots
    /// carry balanced pseudo-random bits, so the layer
    /// looks the same whatever the code is.
    static func slotBits(for chunk: [UInt8]) -> [Bool] {
        var slots = (0..<slotCount).map {
            hash64(UInt64($0) &+ 0x1234_5678_9ABC_DEF0) >> 63 == 1
        }
        for slot in pilotSlots {
            slots[slot] = pilotBit(slot: slot)
        }
        guard chunk.count >= headerBytes + 2 else { return slots }
        let headerBits = bits(of: Array(chunk[0..<headerBytes]))
        for copy in 0..<headerRepetitions {
            for (offset, bit) in headerBits.enumerated() {
                let position = copy * headerBits.count + offset
                if position < headerSlots.count {
                    slots[headerSlots[position]] = bit
                }
            }
        }
        let dataBits = bits(of: Array(chunk[headerBytes...]))
        // Earlier chunks repeat every bit three times;
        // current chunks use all the room they leave.
        let copies = chunk[2] >= 4
            ? dataRepetitions(forDataBitCount: dataBits.count)
            : repetitions
        for copy in 0..<copies {
            for (offset, bit) in dataBits.enumerated() {
                let position = copy * dataBits.count + offset
                if position < dataSlots.count {
                    slots[dataSlots[position]] = bit
                }
            }
        }
        return slots
    }

    /// The two axis values of every cell for one chunk, as
    /// a perfect camera would measure them: one or minus
    /// one. The automatic tests corrupt copies of this to
    /// stand in for grains covering the background.
    static func softValues(for chunk: [UInt8])
        -> (a: [Double], b: [Double]) {
        let slots = slotBits(for: chunk)
        var a: [Double] = []
        var b: [Double] = []
        a.reserveCapacity(cellCount)
        b.reserveCapacity(cellCount)
        for cell in 0..<cellCount {
            a.append(slots[cell * 2] ? 1 : -1)
            b.append(slots[cell * 2 + 1] ? 1 : -1)
        }
        return (a, b)
    }

    /// One breathing phase of the background layer as a
    /// bitmap of exactly columns by rows pixels, to be
    /// scaled up without smoothing. The four colours are
    /// premultiplied at the phase strength and matched in
    /// luminance, so no pixel is brighter or darker than
    /// another; only its faint tint differs.
    static func overlayImage(for chunk: [UInt8],
                             phase: Int) -> CGImage? {
        let slots = slotBits(for: chunk)
        let alpha = phaseAlpha(phase)
        var pixels = [UInt8](repeating: 0,
                              count: columns * rows * 4)
        for cell in 0..<cellCount {
            let a = slots[cell * 2] ? 1.0 : -1.0
            let b = slots[cell * 2 + 1] ? 1.0 : -1.0
            let red = 128 + 60 * a - 60 * b
            let green = 128 - 19 * a + 42 * b
            let blue = 128 - 60 * a - 60 * b
            let offset = cell * 4
            pixels[offset] = UInt8(
                (red * alpha / 255).rounded())
            pixels[offset + 1] = UInt8(
                (green * alpha / 255).rounded())
            pixels[offset + 2] = UInt8(
                (blue * alpha / 255).rounded())
            pixels[offset + 3] = UInt8(alpha)
        }
        guard let context = CGContext(
            data: &pixels, width: columns, height: rows,
            bitsPerComponent: 8, bytesPerRow: columns * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        return context.makeImage()
    }

    /// Decodes one chunk from measured axis values, one
    /// per cell. The pilots calibrate each axis, so the
    /// values may arrive at any exposure or white balance
    /// as long as the signs survive. Covered copies are
    /// clipped and outvoted by the clear ones, and the
    /// weakest bits are flipped in turn if the CRC is a
    /// few bits short.
    /// Every set of up to `maxFlips` indices from a
    /// pool, smallest sets first, for the weakest-bit
    /// recovery in the decoder.
    private static func flipCandidates(
        pool: [Int], maxFlips: Int) -> [[Int]] {
        var result: [[Int]] = []
        func build(start: Int, current: [Int], size: Int) {
            if current.count == size {
                result.append(current)
                return
            }
            guard start < pool.count else { return }
            for index in start..<pool.count {
                if pool.count - index < size - current.count {
                    break
                }
                build(start: index + 1,
                      current: current + [pool[index]],
                      size: size)
            }
        }
        for size in 1...max(1, maxFlips) {
            build(start: 0, current: [], size: size)
        }
        return result
    }

    static func chunk(fromSoftA softA: [Double],
                      softB: [Double])
        -> (index: Int, count: Int, data: [UInt8])? {
        guard softA.count >= cellCount,
              softB.count >= cellCount else { return nil }
        var soft = [Double](repeating: 0, count: slotCount)
        for cell in 0..<cellCount {
            soft[cell * 2] = softA[cell]
            soft[cell * 2 + 1] = softB[cell]
        }
        // Calibrate each axis against its clear-background
        // pilots: midpoint and scale from the known plus
        // and minus pixels, away from the grains' bias.
        for axis in 0..<2 {
            var plus: [Double] = []
            var minus: [Double] = []
            for slot in pilotSlots
            where slot % 2 == axis
                && quality(cell: slot / 2) >= 0.65 {
                if pilotBit(slot: slot) {
                    plus.append(soft[slot])
                } else {
                    minus.append(soft[slot])
                }
            }
            guard plus.count > 40, minus.count > 40 else {
                return nil
            }
            func median(_ values: [Double]) -> Double {
                let sorted = values.sorted()
                return sorted[sorted.count / 2]
            }
            let plusMedian = median(plus)
            let minusMedian = median(minus)
            let scale = (plusMedian - minusMedian) / 2
            guard scale > 0.12 else { return nil }
            let midpoint = (plusMedian + minusMedian) / 2
            for cell in 0..<cellCount {
                let slot = cell * 2 + axis
                soft[slot] = (soft[slot] - midpoint) / scale
            }
        }
        func votes(slots: [Int], copies: Int,
                   bitCount: Int) -> [Double] {
            var result = [Double](repeating: 0, count: bitCount)
            for copy in 0..<copies {
                for offset in 0..<bitCount {
                    let position = copy * bitCount + offset
                    guard position < slots.count else { break }
                    let slot = slots[position]
                    let cellQuality = quality(cell: slot / 2)
                    result[offset] += cellQuality * cellQuality
                        * min(1, max(-1, soft[slot]))
                }
            }
            return result
        }
        func bytes(from votes: [Double]) -> [UInt8] {
            var bytes = [UInt8](repeating: 0,
                                 count: votes.count / 8)
            for index in votes.indices where votes[index] > 0 {
                bytes[index / 8] |= UInt8(1 << (7 - index % 8))
            }
            return bytes
        }
        func headerIsValid(_ header: [UInt8]) -> Bool {
            guard header.count == headerBytes,
                  header[0] == 0x50, header[1] == 0x57,
                  header[2] == 3 || header[2] == 4
            else { return false }
            let index = Int(header[3]) << 8 | Int(header[4])
            let count = Int(header[5]) << 8 | Int(header[6])
            let length = Int(header[7]) << 8 | Int(header[8])
            // The earlier form carried no parity, so its
            // chunks could hold a little more data.
            let capacity = header[2] == 4
                ? dataCapacity
                : dataSlots.count / repetitions / 8 - 2
            return count > 0 && index < count
                && length <= capacity
        }
        let headerVotes = votes(
            slots: headerSlots, copies: headerRepetitions,
            bitCount: headerBytes * 8)
        var header = bytes(from: headerVotes)
        if !headerIsValid(header) {
            // Flip the weakest header bits, singly and in
            // pairs, and keep only a header that reads
            // exactly; the data CRC still has to match.
            let weakest = headerVotes.indices
                .sorted { abs(headerVotes[$0])
                    < abs(headerVotes[$1]) }
            let candidates = flipCandidates(
                pool: Array(weakest.prefix(14)), maxFlips: 3)
            var recovered: [UInt8]?
            for flips in candidates {
                var candidate = header
                for flip in flips {
                    candidate[flip / 8] ^=
                        UInt8(1 << (7 - flip % 8))
                }
                if headerIsValid(candidate) {
                    recovered = candidate
                    break
                }
            }
            guard let recovered else { return nil }
            header = recovered
        }
        let index = Int(header[3]) << 8 | Int(header[4])
        let count = Int(header[5]) << 8 | Int(header[6])
        let length = Int(header[7]) << 8 | Int(header[8])
        let parityCount = header[2] == 4 ? parityByteCount : 0
        let bodyByteCount = length + parityCount + 2
        let copies = header[2] == 4
            ? dataRepetitions(
                forDataBitCount: bodyByteCount * 8)
            : repetitions
        let dataVotes = votes(
            slots: dataSlots, copies: copies,
            bitCount: bodyByteCount * 8)
        func dataIsValid(_ data: [UInt8]) -> Bool {
            guard data.count == bodyByteCount else {
                return false
            }
            let crc = ParticleCode.crc16(
                header + Array(data[0..<(length + parityCount)]))
            return crc == UInt16(data[length + parityCount]) << 8
                | UInt16(data[length + parityCount + 1])
        }
        var data = bytes(from: dataVotes)
        if !dataIsValid(data), parityCount > 0 {
            // Treat the least reliable bytes as erasures
            // and solve them back from the parity. A
            // parity byte among them simply removes its
            // equation. The CRC still has to match, so a
            // wrong repair is never accepted.
            let reliability = (0..<(length + parityCount)).map {
                byte in
                (0..<8).map {
                    abs(dataVotes[byte * 8 + $0])
                }.min() ?? 0
            }
            let leastReliable = reliability.indices
                .sorted { reliability[$0] < reliability[$1] }
            for erasureCount in
                [parityByteCount, 40, 32, 24, 16]
            where erasureCount <= length + parityCount {
                let chosen = Array(
                    leastReliable.prefix(erasureCount))
                let erased = chosen.filter { $0 < length }
                    .sorted()
                let unusableRows = Set(
                    chosen.filter { $0 >= length }
                        .map { $0 - length })
                guard let repaired = repairingErasures(
                    body: data, length: length,
                    erased: erased,
                    unusableRows: unusableRows)
                else { continue }
                var candidate = data
                candidate.replaceSubrange(
                    0..<length, with: repaired)
                if dataIsValid(candidate) {
                    data = candidate
                    break
                }
            }
        }
        if !dataIsValid(data) {
            let weakest = dataVotes.indices
                .sorted { abs(dataVotes[$0])
                    < abs(dataVotes[$1]) }
            // Up to five of the fourteen weakest bits.
            // A camera frame that is nearly readable
            // usually fails by a handful of bits, and the
            // header and CRC still have to match exactly,
            // so widening the search cannot turn a wrong
            // reading into an accepted one.
            let candidates = flipCandidates(
                pool: Array(weakest.prefix(14)), maxFlips: 5)
            var recovered: [UInt8]?
            for flips in candidates {
                var candidate = data
                for flip in flips {
                    candidate[flip / 8] ^=
                        UInt8(1 << (7 - flip % 8))
                }
                if dataIsValid(candidate) {
                    recovered = candidate
                    break
                }
            }
            guard let recovered else { return nil }
            data = recovered
        }
        return (index, count, Array(data[0..<length]))
    }

    static func assemble(_ chunks: [Int: [UInt8]],
                         count: Int) -> String? {
        guard chunks.count == count else { return nil }
        var data: [UInt8] = []
        for index in 0..<count {
            guard let part = chunks[index] else { return nil }
            data += part
        }
        return String(bytes: data, encoding: .utf8)
    }

    // MARK: Reading a camera capture

    /// What one capture or live frame yielded: the code
    /// when it read exactly, plus the measured axis
    /// values in cell coordinates and how well the pilots
    /// aligned. Live reading keeps the values from
    /// frames that nearly read and adds them together,
    /// so several imperfect frames can make one exact
    /// reading, as in the original pattern reader.
    struct PhotoEvidence {
        var code: String?
        var softA: [Double]
        var softB: [Double]
        var score: Double
    }

    /// Measured axis values at one cell centre. Fine
    /// measurements take a three-by-three neighbourhood
    /// inside the pixel and use a trimmed mean, so a
    /// blue grain turning in front of a few sample
    /// points cannot pull the whole cell with it. Coarse
    /// search measurements keep the wider cross average,
    /// whose basin a starting geometry a few pixels off
    /// can still fall into.
    private static func softAt(
        _ sampler: ParticleCode.Sampler,
        _ geometry: ParticleCode.Geometry,
        _ coefficients: ParticleCode.TransformCoefficients,
        cell: Int, smoothing: Double) -> (Double, Double) {
        let (x, y) = cellCenter(cell)
        let offsets: [(Double, Double)]
        if smoothing <= 0 {
            offsets = [(0, 0)]
        } else if smoothing > 0.006 {
            offsets = [(0, 0), (smoothing, 0),
                       (-smoothing, 0), (0, smoothing),
                       (0, -smoothing)]
        } else {
            offsets = [-smoothing, 0, smoothing].flatMap {
                dy in
                [-smoothing, 0, smoothing].map {
                    dx in (dx, dy)
                }
            }
        }
        // A sample far more saturated than the faint
        // tint can ever be is a blue grain turning in
        // front of the background, not the background
        // itself. Counting it gave covered copies a
        // strong vote for the wrong sign on both axes;
        // leaving covered samples out lets the clear
        // copies decide, and a fully covered cell
        // simply abstains.
        var samples: [(Double, Double, Double)] = []
        samples.reserveCapacity(offsets.count)
        for offset in offsets {
            let (px, py) = ParticleCode.transform(
                (x + offset.0, y + offset.1),
                geometry, coefficients)
            let rgb = sampler.rgb(px, py)
            let spread = max(rgb.0, rgb.1, rgb.2)
                - min(rgb.0, rgb.1, rgb.2)
            if spread <= 52,
               rgb.2 - max(rgb.0, rgb.1) <= 44 {
                samples.append(rgb)
            }
        }
        guard samples.count
                >= max(1, offsets.count / 3) else {
            return (0, 0)
        }
        func channelMean(_ component: Int) -> Double {
            let values = samples.map {
                component == 0 ? $0.0
                    : component == 1 ? $0.1 : $0.2
            }.sorted()
            let kept = values.count >= 5
                ? Array(values.dropFirst().dropLast())
                : values
            return kept.reduce(0, +) / Double(kept.count)
        }
        let red = channelMean(0)
        let green = channelMean(1)
        let blue = channelMean(2)
        // Undo the colour mixing at mean strength. The
        // pilot calibration in the decoder absorbs
        // whatever exposure and white balance did to the
        // overall scale.
        let a = (red - blue) / (120 * meanAlpha / 255)
        let b = ((green - (red + blue) / 2)
                 + 19 * meanAlpha / 255 * a)
            / (102 * meanAlpha / 255)
        return (a, b)
    }

    /// How well the pilots agree with a geometry, weighted
    /// toward the clear background. The right alignment
    /// stands out by a wide margin; a few percent off and
    /// the fine pixels no longer line up.
    private static func pilotScore(
        _ sampler: ParticleCode.Sampler,
        _ geometry: ParticleCode.Geometry,
        stride: Int, smoothing: Double) -> Double {
        let coefficients = ParticleCode.coefficients(
            for: geometry)
        var total = 0.0
        var weight = 0.0
        var position = 0
        while position < pilotSlots.count {
            let slot = pilotSlots[position]
            // Pilots under the sphere or the panel are
            // covered too often to judge alignment by;
            // the clear background pilots carry it.
            guard quality(cell: slot / 2) >= 0.65 else {
                position += stride
                continue
            }
            let soft = softAt(
                sampler, geometry, coefficients,
                cell: slot / 2, smoothing: smoothing)
            let value = slot % 2 == 0 ? soft.0 : soft.1
            let cellWeight = 0.35
                + 0.65 * quality(cell: slot / 2)
            total += cellWeight
                * min(1.4, max(-1.4, value))
                * (pilotBit(slot: slot) ? 1 : -1)
            weight += cellWeight
            position += stride
        }
        return weight > 0 ? total / weight : 0
    }

    /// Hill-climbs the geometry on the pilots, first
    /// with a wide neighbourhood average so the peak has
    /// a basin a starting geometry a few pixels off can
    /// fall into, then with the centre alone so the
    /// optimum sits exactly on the fine pixels.
    private static func refine(
        _ sampler: ParticleCode.Sampler,
        _ start: ParticleCode.Geometry,
        iterationLimit: Int = 60)
        -> (ParticleCode.Geometry, Double) {
        var geometry = start
        var best = pilotScore(
            sampler, geometry, stride: 2, smoothing: 0)
        for (smoothing, stride) in
            [(0.009, 4), (0.0037, 3), (0.0, 2)] {
            // Steps start inside the width of the
            // alignment peak — about one fine pixel —
            // and shrink from there.
            var steps = [0.006, 0.006, 0.006, 0.006,
                         0.01, 0.04, 0.015, 0.015]
            var stageBest = pilotScore(
                sampler, geometry, stride: stride,
                smoothing: smoothing)
            for _ in 0..<iterationLimit {
                var improved = false
                for parameter in 0..<8 {
                    for sign in [1.0, -1.0] {
                        var candidate = geometry
                        switch parameter {
                        case 0:
                            candidate.cx += sign * steps[parameter]
                                * geometry.radius
                        case 1:
                            candidate.cy += sign * steps[parameter]
                                * geometry.radius
                        case 2:
                            candidate.radius *= 1
                                + sign * steps[parameter]
                        case 3:
                            candidate.theta += sign
                                * steps[parameter]
                        case 4:
                            candidate.squash = min(
                                1, max(0.55, candidate.squash
                                       + sign * steps[parameter]))
                        case 5:
                            candidate.phi += sign
                                * steps[parameter]
                        case 6:
                            candidate.gx = min(
                                0.45, max(-0.45, candidate.gx
                                          + sign * steps[parameter]))
                        default:
                            candidate.gy = min(
                                0.45, max(-0.45, candidate.gy
                                          + sign * steps[parameter]))
                        }
                        let score = pilotScore(
                            sampler, candidate, stride: stride,
                            smoothing: smoothing)
                        if score > stageBest + 1e-6 {
                            geometry = candidate
                            stageBest = score
                            improved = true
                        }
                    }
                }
                if !improved {
                    steps = steps.map { $0 * 0.55 }
                    if steps[3] < 0.0005 { break }
                }
            }
            best = pilotScore(
                sampler, geometry, stride: 2, smoothing: 0)
        }
        return (geometry, best)
    }

    /// Removes the slowly varying local bias from one
    /// axis: backdrop gradient, vignetting, a colour
    /// cast, and the blue glow of the sphere itself all
    /// shift neighbouring cells together, while the
    /// code bits around a cell average near zero. Each
    /// cell is judged against the mean of the cells
    /// around it, itself excluded, so those shared
    /// shifts cancel instead of voting.
    private static func locallyNormalized(
        _ values: [Double]) -> [Double] {
        guard values.count >= cellCount else { return values }
        let stride = columns + 1
        var integral = [Double](
            repeating: 0, count: (rows + 1) * stride)
        for row in 0..<rows {
            var rowSum = 0.0
            for column in 0..<columns {
                rowSum += values[row * columns + column]
                integral[(row + 1) * stride + column + 1] =
                    integral[row * stride + column + 1] + rowSum
            }
        }
        func windowSum(row: Int, column: Int,
                       radius: Int) -> (Double, Int) {
            let top = max(0, row - radius)
            let bottom = min(rows - 1, row + radius)
            let left = max(0, column - radius)
            let right = min(columns - 1, column + radius)
            let sum = integral[(bottom + 1) * stride + right + 1]
                - integral[top * stride + right + 1]
                - integral[(bottom + 1) * stride + left]
                + integral[top * stride + left]
            return (sum, (bottom - top + 1) * (right - left + 1))
        }
        var result = [Double](repeating: 0, count: cellCount)
        for row in 0..<rows {
            for column in 0..<columns {
                let cell = row * columns + column
                let (sum, count) = windowSum(
                    row: row, column: column, radius: 4)
                let neighbours = max(1, count - 1)
                let localMean = (sum - values[cell])
                    / Double(neighbours)
                result[cell] = values[cell] - 0.85 * localMean
            }
        }
        return result
    }

    private static func softArrays(
        _ sampler: ParticleCode.Sampler,
        _ geometry: ParticleCode.Geometry,
        smoothing: Double) -> (a: [Double], b: [Double]) {
        let coefficients = ParticleCode.coefficients(
            for: geometry)
        var softA = [Double](repeating: 0, count: cellCount)
        var softB = [Double](repeating: 0, count: cellCount)
        for cell in 0..<cellCount {
            let soft = softAt(
                sampler, geometry, coefficients,
                cell: cell, smoothing: smoothing)
            softA[cell] = soft.0
            softB[cell] = soft.1
        }
        return (locallyNormalized(softA),
                locallyNormalized(softB))
    }

    /// The code in measured axis values, when the
    /// header and CRC check out exactly. Live reading
    /// calls this on values accumulated over frames.
    static func code(fromSoftA softA: [Double],
                     softB: [Double]) -> String? {
        guard let decoded = chunk(fromSoftA: softA,
                                  softB: softB),
              decoded.count == 1, decoded.index == 0,
              let code = String(bytes: decoded.data,
                                encoding: .utf8),
              !code.isEmpty else { return nil }
        return code
    }

    /// Clear-background pilots used by the fine grid
    /// alignment search, with everything the score
    /// needs precomputed so thousands of geometries
    /// can be tried against them.
    private static let alignmentPilots:
        [(x: Double, y: Double, axis: Int,
          sign: Double, weight: Double)] = {
        var pilots: [(Double, Double, Int, Double, Double)] = []
        for (position, slot) in pilotSlots.enumerated()
        where position % 3 == 0
            && quality(cell: slot / 2) >= 0.65 {
            let centre = cellCenter(slot / 2)
            pilots.append((
                centre.0, centre.1, slot % 2,
                pilotBit(slot: slot) ? 1 : -1,
                0.35 + 0.65 * quality(cell: slot / 2)))
        }
        return pilots
    }()

    /// Pilot agreement at one geometry, measured at
    /// the cell centres with covered samples left out.
    /// This is the score whose peak is about one fine
    /// pixel wide.
    private static func alignmentScore(
        _ sampler: ParticleCode.Sampler,
        _ geometry: ParticleCode.Geometry) -> Double {
        let coefficients = ParticleCode.coefficients(
            for: geometry)
        var total = 0.0
        var weight = 0.0
        for pilot in alignmentPilots {
            let (px, py) = ParticleCode.transform(
                (pilot.x, pilot.y), geometry, coefficients)
            let rgb = sampler.rgb(px, py)
            let spread = max(rgb.0, rgb.1, rgb.2)
                - min(rgb.0, rgb.1, rgb.2)
            weight += pilot.weight
            guard spread <= 52,
                  rgb.2 - max(rgb.0, rgb.1) <= 44
            else { continue }
            let a = (rgb.0 - rgb.2) / (120 * meanAlpha / 255)
            let b = ((rgb.1 - (rgb.0 + rgb.2) / 2)
                     + 19 * meanAlpha / 255 * a)
                / (102 * meanAlpha / 255)
            let value = pilot.axis == 0 ? a : b
            total += pilot.weight
                * min(1.4, max(-1.4, value)) * pilot.sign
        }
        return weight > 0 ? total / weight : 0
    }

    /// Searches centre, size and tilt on a fine grid
    /// around one starting geometry. A coarse starting
    /// estimate — blue moments, the guide circle, the
    /// full sending screen — is routinely a few
    /// percent off in size, which puts every pilot on
    /// the wrong fine pixel and scores like noise, so
    /// the peak has to be sampled, not climbed to.
    /// The grid steps are inside the peak's width:
    /// about half a percent in size, a few image
    /// pixels in centre, half a degree in tilt.
    private static func gridAlign(
        _ sampler: ParticleCode.Sampler,
        initial: (Double, Double, Double, Double, Double),
        mirror: Bool, live: Bool)
        -> (Double, ParticleCode.Geometry)? {
        let (cx, cy, radius, squash, phi) = initial
        guard radius > 20 else { return nil }
        // A near-round estimate carries no meaningful
        // tilt axis; only a clearly squashed one does.
        let variants = squash > 0.97
            ? [(1.0, 0.0)] : [(squash, phi), (1.0, 0.0)]
        let scales = live
            ? stride(from: 0.94, through: 1.06, by: 0.02)
            : stride(from: 0.92, through: 1.08, by: 0.01)
        let centreStep = max(2.0, radius * 0.008)
        let tiltDegrees = live
            ? stride(from: -6.0, through: 6.0, by: 1.0)
            : stride(from: -4.0, through: 4.0, by: 0.5)
        var best: (Double, ParticleCode.Geometry)?
        for (variantSquash, variantPhi) in variants {
            for scale in scales {
                for dxSteps in -2...2 {
                    for dySteps in -2...2 {
                        for degrees in tiltDegrees {
                            let geometry =
                                ParticleCode.Geometry(
                                    cx: cx + Double(dxSteps)
                                        * centreStep,
                                    cy: cy + Double(dySteps)
                                        * centreStep,
                                    radius: radius * scale,
                                    theta: degrees
                                        * Double.pi / 180,
                                    squash: variantSquash,
                                    phi: variantPhi,
                                    mirror: mirror)
                            let score = alignmentScore(
                                sampler, geometry)
                            if best == nil
                                || score > (best?.0 ?? 0) {
                                best = (score, geometry)
                            }
                        }
                    }
                }
            }
        }
        return best
    }

    /// Tries aligned geometries at a few measurement
    /// widths — the width that suits a sharp capture
    /// is not the width that suits a blurred or
    /// compressed one — then adds the best few
    /// together, since they measure the same cells
    /// and their noise differs.
    private static func evidence(
        _ sampler: ParticleCode.Sampler,
        from refined: [(Double, ParticleCode.Geometry)])
        -> PhotoEvidence? {
        var aligned: [(score: Double, a: [Double],
                       b: [Double])] = []
        for (score, geometry) in refined {
            for smoothing in [0.0028, 0.0, 0.0045] {
                let soft = softArrays(
                    sampler, geometry,
                    smoothing: smoothing)
                if smoothing == 0.0028 {
                    aligned.append((score, soft.a, soft.b))
                }
                if let code = code(fromSoftA: soft.a,
                                   softB: soft.b) {
                    return PhotoEvidence(
                        code: code, softA: soft.a,
                        softB: soft.b, score: score)
                }
            }
        }
        guard let strongest = aligned.first else {
            return nil
        }
        var combinedA = [Double](
            repeating: 0, count: cellCount)
        var combinedB = [Double](
            repeating: 0, count: cellCount)
        var totalWeight = 0.0
        for entry in aligned.prefix(4)
        where entry.score >= strongest.score * 0.55 {
            let weight = entry.score * entry.score
            totalWeight += weight
            for cell in 0..<cellCount {
                combinedA[cell] += entry.a[cell] * weight
                combinedB[cell] += entry.b[cell] * weight
            }
        }
        guard totalWeight > 0 else { return nil }
        for cell in 0..<cellCount {
            combinedA[cell] /= totalWeight
            combinedB[cell] /= totalWeight
        }
        return PhotoEvidence(
            code: code(fromSoftA: combinedA,
                       softB: combinedB),
            softA: combinedA, softB: combinedB,
            score: strongest.score)
    }

    private static func search(
        _ sampler: ParticleCode.Sampler,
        initials: [(Double, Double, Double, Double, Double)],
        rotations: [Int], mirrors: [Bool],
        refineLimit: Int,
        iterationLimit: Int) -> PhotoEvidence? {
        // Live frames arrive with the guide circle as
        // the starting geometry and a small tilt range;
        // photos may be rotated arbitrarily and fall
        // back to the coarse rotation search below.
        let live = rotations.count < 40
        var bestEvidence: PhotoEvidence?
        for mirror in mirrors {
            // Fine grid alignment around every starting
            // geometry first. This is the path that
            // reads a screenshot of the sending screen
            // and a camera frame aligned to the guide
            // circle, where the sphere is upright and
            // the starting size is a few percent off.
            var gridBest: [(Double, ParticleCode.Geometry)] =
                initials.compactMap {
                    gridAlign(sampler, initial: $0,
                              mirror: mirror, live: live)
                }
            gridBest.sort { $0.0 > $1.0 }
            if let strongest = gridBest.first,
               strongest.0 > 0.12 {
                var refined: [(Double,
                               ParticleCode.Geometry)] = []
                var seenGrid = Set<String>()
                for (_, start) in gridBest.prefix(4) {
                    let key = "\(Int(start.cx / 12))"
                        + "-\(Int(start.cy / 12))"
                        + "-\(Int(start.radius / 12))"
                    guard seenGrid.insert(key).inserted
                    else { continue }
                    let (geometry, score) = refine(
                        sampler, start,
                        iterationLimit: iterationLimit)
                    refined.append((score, geometry))
                    refined.append((
                        alignmentScore(sampler, start),
                        start))
                }
                refined.sort { $0.0 > $1.0 }
                if let found = evidence(
                    sampler, from: refined) {
                    if found.code != nil {
                        return found
                    }
                    if bestEvidence == nil
                        || found.score
                            > (bestEvidence?.score ?? 0) {
                        bestEvidence = found
                    }
                    // A live frame that aligned this well
                    // contributes its values to the
                    // accumulation; hunting rotations it
                    // cannot be at would only slow the
                    // next frame down.
                    if live {
                        return bestEvidence
                    }
                }
            }
            var candidates: [(Double, ParticleCode.Geometry)] = []
            for (cx, cy, radius, squash, phi) in initials {
                let variants = [(squash, phi), (1.0, 0.0)]
                var seen = Set<String>()
                for (variantSquash, variantPhi) in variants {
                    let key = "\(Int(variantSquash * 100))"
                        + "-\(Int(variantPhi * 100))"
                    guard seen.insert(key).inserted else { continue }
                    var scored: [(Double, Int)] = []
                    for degree in rotations {
                        let geometry = ParticleCode.Geometry(
                            cx: cx, cy: cy, radius: radius,
                            theta: Double(degree) * Double.pi / 180,
                            squash: variantSquash, phi: variantPhi,
                            mirror: mirror)
                        scored.append(
                            (pilotScore(sampler, geometry,
                                        stride: 4,
                                        smoothing: 0.009),
                             degree))
                    }
                    scored.sort { $0.0 > $1.0 }
                    var peaks: [Int] = []
                    for (score, degree) in scored {
                        if peaks.allSatisfy({
                            min(abs(degree - $0),
                                360 - abs(degree - $0)) > 10
                        }) {
                            peaks.append(degree)
                            candidates.append(
                                (score, ParticleCode.Geometry(
                                    cx: cx, cy: cy, radius: radius,
                                    theta: Double(degree)
                                        * Double.pi / 180,
                                    squash: variantSquash,
                                    phi: variantPhi,
                                    mirror: mirror)))
                        }
                        if peaks.count >= 3 { break }
                    }
                }
            }
            candidates.sort { $0.0 > $1.0 }
            var seen = Set<String>()
            var refined: [(Double, ParticleCode.Geometry)] = []
            for (_, start) in candidates {
                let key = "\(Int(start.cx / 20))"
                    + "-\(Int(start.cy / 20))"
                    + "-\(Int(start.radius / 20))"
                    + "-\(Int(start.theta * 180 / Double.pi / 10))"
                    + "-\(Int(start.squash * 100))"
                    + "-\(Int(start.phi * 100))"
                guard seen.insert(key).inserted else { continue }
                if refined.count >= refineLimit { break }
                let (geometry, score) = refine(
                    sampler, start,
                    iterationLimit: iterationLimit)
                guard score > 0.08 else { continue }
                refined.append((score, geometry))
            }
            refined.sort { $0.0 > $1.0 }
            if let found = evidence(sampler, from: refined) {
                if found.code != nil {
                    return found
                }
                if bestEvidence == nil
                    || found.score
                        > (bestEvidence?.score ?? 0) {
                    bestEvidence = found
                }
            }
        }
        return bestEvidence
    }

    /// Reads the background code from a photo of the
    /// sending screen, with the evidence behind the
    /// reading. The sphere is found from its blue
    /// grains, the background rectangle is mapped from
    /// it, and the pilots align and calibrate the
    /// reading. Only a reading whose header and CRC
    /// check out exactly returns a code.
    static func decodePhotoEvidence(
        _ image: UIImage) -> PhotoEvidence? {
        guard let sampler = ParticleCode.makeSampler(image)
        else { return nil }
        var initials: [(Double, Double, Double, Double, Double)] = []
        if let moments = ParticleCode.momentsInitial(sampler) {
            // The blue moments overstate the sphere
            // radius, because the shell grains and their
            // perspective vote hardest; the true radius
            // sits near nine tenths of it. The grid
            // search covers the remaining few percent.
            // The squash and tilt from the moments carry
            // over, since a tilted capture moves the far
            // background pixels by far more than one
            // pixel.
            for scale in [0.88, 0.92] {
                initials.append((moments.0, moments.1,
                                 moments.2 * scale,
                                 moments.3, moments.4))
            }
        }
        // The whole sending screen filling the photo —
        // a screenshot, or a capture taken square-on —
        // puts the sphere at a known place: centred
        // across, a little above the middle down, with
        // a radius of 0.465 of the width. This start is
        // exact for a screenshot, which the moments
        // estimate alone never was.
        initials.append((Double(sampler.width) / 2,
                         Double(sampler.height) * 0.42,
                         Double(sampler.width) * 0.465, 1, 0))
        initials.append((Double(sampler.width) / 2,
                         Double(sampler.height) / 2,
                         Double(min(sampler.width,
                                    sampler.height)) * 0.38,
                         1, 0))
        return search(
            sampler, initials: initials,
            rotations: Array(stride(from: 0, to: 360, by: 3)),
            mirrors: [false, true],
            refineLimit: 10, iterationLimit: 60)
    }

    static func decodePhoto(_ image: UIImage) -> String? {
        decodePhotoEvidence(image)?.code
    }

    /// One live camera frame, read continuously while
    /// the camera is pointed at the sending screen. The
    /// guide circle says roughly where the sphere is, so
    /// the search starts there, at a few sizes and small
    /// tilts, instead of hunting the whole frame; that
    /// is what lets reading run frame after frame with
    /// no shutter press. `expectedCenter` is in image
    /// coordinates (0 to 1 across and down) and
    /// `expectedRadiusFraction` is the guide radius as a
    /// fraction of the image width.
    static func decodeLiveFrame(
        _ image: UIImage, expectedCenter: CGPoint,
        expectedRadiusFraction: CGFloat) -> PhotoEvidence? {
        guard let sampler = ParticleCode.makeSampler(image)
        else { return nil }
        let cx = Double(expectedCenter.x) * Double(sampler.width)
        let cy = Double(expectedCenter.y) * Double(sampler.height)
        let radius = Double(expectedRadiusFraction)
            * Double(sampler.width)
        guard radius > 20 else { return nil }
        var initials: [(Double, Double, Double, Double, Double)] = []
        for scale in [0.94, 1.0, 1.06] {
            initials.append((cx, cy, radius * scale, 1, 0))
        }
        if let moments = ParticleCode.momentsInitial(sampler) {
            initials.append((moments.0, moments.1,
                             moments.2 * 0.90,
                             moments.3, moments.4))
        }
        return search(
            sampler, initials: initials,
            rotations: Array(stride(from: -18, through: 18,
                                    by: 3)),
            mirrors: [false, true],
            refineLimit: 6, iterationLimit: 34)
    }
}

/// Live camera reading, in the manner of the original
/// pattern reader: there is no shutter to press. While
/// the camera is pointed at the sending screen, frames
/// are read continuously as video; values from frames
/// that nearly read are added together, and the moment
/// a reading checks out exactly, the guide circle's
/// edge turns green and the screen says it read it,
/// then moves on by itself.
struct CameraPicker: View {
    @Binding var isPresented: Bool
    var onCapture: (UIImage) -> Void

    @StateObject private var reader = LiveCameraReader()
    @State private var successTask: Task<Void, Never>?

    var body: some View {
        GeometryReader { geometry in
            let guide = CameraGuideLayout.rect(
                in: geometry.size,
                safeAreaInsets: geometry.safeAreaInsets)
            ZStack {
                Color.black.ignoresSafeArea()
                CameraPreviewView(session: reader.session)
                    .ignoresSafeArea()
                Circle()
                    .strokeBorder(
                        reader.recognized
                            ? Color.green : Color.white,
                        lineWidth: reader.recognized ? 6 : 4)
                    .frame(width: guide.width,
                           height: guide.height)
                    .position(x: guide.midX, y: guide.midY)
                    .shadow(color: .black.opacity(0.45),
                            radius: 5)
                    .animation(.easeInOut(duration: 0.25),
                               value: reader.recognized)
                    .accessibilityHidden(true)
                VStack(spacing: 6) {
                    if reader.recognized {
                        Label(CL("読み取れたよ", "Got it.",
                                 "已读取。", "Leído."),
                              systemImage:
                                "checkmark.circle.fill")
                            .font(.headline)
                            .foregroundStyle(.green)
                    } else if reader.permissionDenied {
                        Text(CL("カメラの使用が許可されていません。設定で許可してください。",
                                "Camera use is not allowed. Allow it in Settings.",
                                "未允许使用相机。请在设置中允许。",
                                "No se permite usar la cámara. Permítelo en Ajustes."))
                            .font(.headline)
                            .multilineTextAlignment(.center)
                    } else if reader.unavailable {
                        Text(CL("この端末ではカメラを使えません。",
                                "The camera is not available on this device.",
                                "此设备无法使用相机。",
                                "La cámara no está disponible en este dispositivo."))
                            .font(.headline)
                            .multilineTextAlignment(.center)
                    } else {
                        Text(CL("青い円全体が入るようにカメラを向けてください",
                                "Point the camera so the whole blue circle fits inside",
                                "请将相机对准，使整个蓝色圆圈都在框内",
                                "Apunta la cámara para que todo el círculo azul quede dentro"))
                            .font(.headline)
                            .multilineTextAlignment(.center)
                        Text(CL("読み取れたら自動で進みます",
                                "It moves on by itself once it reads",
                                "读取成功后会自动继续",
                                "Avanzará solo cuando lo lea"))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .frame(maxWidth: 560)
                .glassEffect(
                    .regular,
                    in: RoundedRectangle(
                        cornerRadius: 24, style: .continuous))
                .position(
                    x: geometry.size.width / 2,
                    y: max(geometry.safeAreaInsets.top + 44,
                           guide.minY - 52))
                VStack {
                    Spacer(minLength: 0)
                    HStack {
                        Button {
                            cancel()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.headline.weight(.semibold))
                                .frame(width: 52, height: 52)
                                .glassEffect(.regular, in: .circle)
                        }
                        .accessibilityLabel(L("キャンセル"))
                        Spacer(minLength: 0)
                        if reader.permissionDenied {
                            Button {
                                if let url = URL(
                                    string: UIApplication
                                        .openSettingsURLString) {
                                    UIApplication.shared.open(url)
                                }
                            } label: {
                                Label(CL("設定を開く",
                                         "Open Settings",
                                         "打开设置",
                                         "Abrir Ajustes"),
                                      systemImage: "gearshape.fill")
                            }
                            .primaryAction()
                            .controlSize(.large)
                            Spacer(minLength: 0)
                        }
                        Button {
                            reader.flipCamera()
                        } label: {
                            Image(systemName:
                                    "arrow.triangle.2.circlepath")
                                .font(.headline.weight(.semibold))
                                .frame(width: 52, height: 52)
                                .glassEffect(.regular, in: .circle)
                        }
                        .accessibilityLabel(CL(
                            "カメラを切り替える", "Switch Camera",
                            "切换相机", "Cambiar de cámara"))
                        .disabled(reader.recognized
                                  || reader.permissionDenied
                                  || reader.unavailable)
                    }
                    .padding(.horizontal, 28)
                    .padding(.bottom,
                             max(24,
                                 geometry.safeAreaInsets.bottom
                                     + 12))
                }
            }
            .onAppear {
                reader.setGuide(viewSize: geometry.size,
                                guideRect: guide)
            }
            .onChange(of: geometry.size) { _, newSize in
                reader.setGuide(
                    viewSize: newSize,
                    guideRect: CameraGuideLayout.rect(
                        in: newSize,
                        safeAreaInsets: geometry.safeAreaInsets))
            }
        }
        // Only this reading screen is always in light
        // appearance, like the sending screen it reads.
        .preferredColorScheme(.light)
        .onAppear {
            reader.onRecognized = { image in
                successTask?.cancel()
                successTask = Task { @MainActor in
                    // Let the green edge and the message
                    // be seen before moving on.
                    try? await Task.sleep(
                        for: .milliseconds(800))
                    guard !Task.isCancelled else { return }
                    isPresented = false
                    onCapture(image)
                }
            }
            reader.start()
        }
        .onDisappear {
            successTask?.cancel()
            reader.stop()
        }
    }

    private func cancel() {
        successTask?.cancel()
        reader.stop()
        isPresented = false
    }
}

/// Where the guide circle and the floating controls sit.
/// The circle is as large as the display allows between
/// the instruction and the controls, overlapping
/// neither; the sending sphere is aligned to it, which
/// is also where the live reader starts its search.
enum CameraGuideLayout {
    static func rect(in size: CGSize,
                     safeAreaInsets: EdgeInsets) -> CGRect {
        let controlsHeight: CGFloat = 72
        let bottom = size.height - safeAreaInsets.bottom - 24
        let controlsTop = bottom - controlsHeight
        let topReserved = safeAreaInsets.top + 96
        let availableHeight = max(
            0, controlsTop - 24 - topReserved)
        let diameter = min(size.width * 0.92, availableHeight)
        let centerY = topReserved + availableHeight / 2
        return CGRect(x: (size.width - diameter) / 2,
                      y: centerY - diameter / 2,
                      width: diameter, height: diameter)
    }

    static func controlFrames(
        in size: CGSize,
        safeAreaInsets: EdgeInsets)
        -> (cancel: CGRect, flip: CGRect) {
        let side: CGFloat = 52
        let bottom = size.height - safeAreaInsets.bottom - 24
        let y = bottom - 72 + (72 - side) / 2
        return (
            CGRect(x: 28, y: y, width: side, height: side),
            CGRect(x: size.width - 28 - side, y: y,
                   width: side, height: side))
    }
}

private struct CameraPreviewView: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        view.backgroundColor = .black
        return view
    }

    func updateUIView(_ uiView: PreviewView,
                      context: Context) {
        uiView.previewLayer.session = session
        uiView.previewLayer.videoGravity = .resizeAspectFill
    }

    final class PreviewView: UIView {
        override class var layerClass: AnyClass {
            AVCaptureVideoPreviewLayer.self
        }
        var previewLayer: AVCaptureVideoPreviewLayer {
            layer as! AVCaptureVideoPreviewLayer
        }
    }
}

/// The capture session behind live reading. Frames are
/// analysed on their own queue as they arrive, at most
/// a few times a second; late frames are discarded by
/// the output itself, so analysis never piles up.
final class LiveCameraReader: NSObject, ObservableObject {
    @Published private(set) var recognized = false
    @Published private(set) var permissionDenied = false
    @Published private(set) var unavailable = false

    var onRecognized: ((UIImage) -> Void)?

    let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(
        label: "com.poth0le.app.live-camera-session")
    private let analysisQueue = DispatchQueue(
        label: "com.poth0le.app.live-camera-analysis",
        qos: .userInitiated)
    private let ciContext = CIContext(options: nil)

    private var position: AVCaptureDevice.Position = .back
    private var configured = false
    private var running = false

    // Analysis state, touched only on analysisQueue.
    private var viewSize = CGSize.zero
    private var guideRect = CGRect.zero
    private var lastAnalyzedAt = Date.distantPast
    private var analyzedFrames = 0
    private var accumulatedA: [Double] = []
    private var accumulatedB: [Double] = []
    private var accumulatedWeight = 0.0
    private var finished = false

    func setGuide(viewSize: CGSize, guideRect: CGRect) {
        analysisQueue.async { [weak self] in
            self?.viewSize = viewSize
            self?.guideRect = guideRect
        }
    }

    func start() {
        analysisQueue.async { [weak self] in
            self?.finished = false
            self?.resetAccumulation()
        }
        switch AVCaptureDevice.authorizationStatus(
            for: .video) {
        case .authorized:
            startSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) {
                [weak self] granted in
                guard let self else { return }
                if granted {
                    self.startSession()
                } else {
                    DispatchQueue.main.async {
                        self.permissionDenied = true
                    }
                }
            }
        default:
            permissionDenied = true
        }
    }

    func stop() {
        analysisQueue.async { [weak self] in
            self?.finished = true
        }
        sessionQueue.async { [weak self] in
            guard let self, self.running else { return }
            self.session.stopRunning()
            self.running = false
        }
    }

    func flipCamera() {
        sessionQueue.async { [weak self] in
            guard let self, self.configured else { return }
            let next: AVCaptureDevice.Position =
                self.position == .back ? .front : .back
            guard AVCaptureDevice.default(
                .builtInWideAngleCamera, for: .video,
                position: next) != nil else { return }
            self.position = next
            self.configureInput()
        }
        analysisQueue.async { [weak self] in
            self?.resetAccumulation()
        }
    }

    private func startSession() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if !self.configured {
                self.configured = self.configure()
            }
            guard self.configured else {
                DispatchQueue.main.async {
                    self.unavailable = true
                }
                return
            }
            if !self.running {
                self.session.startRunning()
                self.running = true
            }
        }
    }

    private func configure() -> Bool {
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        if session.canSetSessionPreset(.high) {
            session.sessionPreset = .high
        }
        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String:
                kCVPixelFormatType_32BGRA,
        ]
        output.setSampleBufferDelegate(
            self, queue: analysisQueue)
        guard session.canAddOutput(output) else { return false }
        session.addOutput(output)
        return configureInput()
    }

    @discardableResult
    private func configureInput() -> Bool {
        let wasRunning = session.isRunning
        if wasRunning { session.stopRunning() }
        session.beginConfiguration()
        for input in session.inputs {
            session.removeInput(input)
        }
        guard let device = AVCaptureDevice.default(
                .builtInWideAngleCamera, for: .video,
                position: position),
              let input = try? AVCaptureDeviceInput(
                device: device),
              session.canAddInput(input) else {
            session.commitConfiguration()
            if wasRunning { session.startRunning() }
            return false
        }
        session.addInput(input)
        if let connection = session.connections.first(
            where: { $0.output is AVCaptureVideoDataOutput }) {
            if connection.isVideoOrientationSupported {
                connection.videoOrientation = .portrait
            }
            // The analysed frames show the scene as it
            // is, never mirrored, whichever camera is in
            // use; the preview may mirror, the code must
            // not.
            if connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring
                    = false
                connection.isVideoMirrored = false
            }
        }
        session.commitConfiguration()
        if (try? device.lockForConfiguration()) != nil {
            if device.isFocusModeSupported(
                .continuousAutoFocus) {
                device.focusMode = .continuousAutoFocus
            }
            if device.isExposureModeSupported(
                .continuousAutoExposure) {
                device.exposureMode = .continuousAutoExposure
            }
            if device.isWhiteBalanceModeSupported(
                .continuousAutoWhiteBalance) {
                device.whiteBalanceMode
                    = .continuousAutoWhiteBalance
            }
            device.unlockForConfiguration()
        }
        if wasRunning { session.startRunning() }
        return true
    }

    private func resetAccumulation() {
        accumulatedA = []
        accumulatedB = []
        accumulatedWeight = 0
        analyzedFrames = 0
    }

    /// Guide circle in image coordinates. The preview
    /// fills the display and crops the frame, so the
    /// guide is mapped through the same crop the person
    /// sees.
    private func expectedGeometry(
        imageSize: CGSize)
        -> (center: CGPoint, radiusFraction: CGFloat)? {
        guard viewSize.width > 0, viewSize.height > 0,
              guideRect.width > 0,
              imageSize.width > 0, imageSize.height > 0
        else { return nil }
        let scale = max(viewSize.width / imageSize.width,
                        viewSize.height / imageSize.height)
        let offsetX = (viewSize.width
                       - imageSize.width * scale) / 2
        let offsetY = (viewSize.height
                       - imageSize.height * scale) / 2
        let center = CGPoint(
            x: ((guideRect.midX - offsetX) / scale)
                / imageSize.width,
            y: ((guideRect.midY - offsetY) / scale)
                / imageSize.height)
        let radiusFraction = (guideRect.width / 2 / scale)
            / imageSize.width
        guard center.x > 0, center.x < 1,
              center.y > 0, center.y < 1,
              radiusFraction > 0.05 else { return nil }
        return (center, radiusFraction)
    }

    private func succeed(with image: UIImage) {
        guard !finished else { return }
        finished = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.recognized = true
            UINotificationFeedbackGenerator()
                .notificationOccurred(.success)
            self.onRecognized?(image)
        }
    }

    private func analyze(_ image: UIImage) {
        guard !finished,
              let expected = expectedGeometry(
                imageSize: image.size) else { return }
        analyzedFrames += 1
        if let evidence = TemporalPixelCode.decodeLiveFrame(
            image, expectedCenter: expected.center,
            expectedRadiusFraction: expected.radiusFraction) {
            if evidence.code != nil {
                succeed(with: image)
                return
            }
            if evidence.score > 0.08,
               evidence.softA.count
                   == TemporalPixelCode.cellCount,
               evidence.softB.count
                   == TemporalPixelCode.cellCount {
                // Add this frame to the ones before it,
                // older frames fading, so a reading that
                // no single frame quite makes can still
                // check out exactly over several frames.
                let decay = 0.80
                if accumulatedA.count
                    != TemporalPixelCode.cellCount {
                    accumulatedA = [Double](
                        repeating: 0,
                        count: TemporalPixelCode.cellCount)
                    accumulatedB = [Double](
                        repeating: 0,
                        count: TemporalPixelCode.cellCount)
                    accumulatedWeight = 0
                }
                let weight = evidence.score * evidence.score
                for cell in 0..<TemporalPixelCode.cellCount {
                    accumulatedA[cell] =
                        accumulatedA[cell] * decay
                        + evidence.softA[cell] * weight
                    accumulatedB[cell] =
                        accumulatedB[cell] * decay
                        + evidence.softB[cell] * weight
                }
                accumulatedWeight =
                    accumulatedWeight * decay + weight
                if accumulatedWeight > 0 {
                    let combinedA = accumulatedA.map {
                        $0 / accumulatedWeight
                    }
                    let combinedB = accumulatedB.map {
                        $0 / accumulatedWeight
                    }
                    if TemporalPixelCode.code(
                        fromSoftA: combinedA,
                        softB: combinedB) != nil {
                        succeed(with: image)
                        return
                    }
                }
            }
        }
        // The older blue-particle pattern, checked every
        // few frames so the background code keeps the
        // analysis pace.
        if analyzedFrames % 3 == 0,
           ParticleCode.decode(
               image, expectedCenter: expected.center,
               expectedRadiusFraction:
                   expected.radiusFraction) != nil {
            succeed(with: image)
        }
    }
}

extension LiveCameraReader:
    AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection) {
        // Continuous video reading, a few frames a
        // second: often enough to feel immediate, sparse
        // enough that analysis never falls behind.
        let now = Date()
        guard !finished,
              now.timeIntervalSince(lastAnalyzedAt) >= 0.30,
              let pixelBuffer =
                CMSampleBufferGetImageBuffer(sampleBuffer)
        else { return }
        lastAnalyzedAt = now
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        guard let cgImage = ciContext.createCGImage(
            ciImage, from: ciImage.extent) else { return }
        analyze(UIImage(cgImage: cgImage))
    }
}
