import Foundation
import simd

/// The orb's stages, taken from Still Focused (`Still_Focused/Sources/App/Orb/OrbStages.swift`,
/// itself a port of `Animation reference/orb-stages-reference.js`; keep the numbers in sync).
/// Same table, steps and look. Only the clock differs: here a finished task moves the orb one
/// stage (`OrbStepper`), instead of time since Start.
///
/// Phases 0–4 are stages 1–5, phase 5 the passage (the collapsed point bursting into the sun),
/// phase 6 the sun: stage 6.
enum OrbStageTimeline {
    static let passage = 5
    static let sun = 6

    /// Seconds a step out of each phase takes.
    static let steps: [Double] = [2.5, 2.5, 2.5, 2.5, 1.25, 1.25, 2.5]

    /// The phase that shows stage 1…6.
    static func phase(ofStage stage: Int) -> Int { stage >= 6 ? sun : max(0, stage - 1) }

    /// Stage 5 collapses like gravity taking over (accelerating); the sun bursts out and settles
    /// (fast out, a little past, back). Every other step eases in and out.
    static func stepEase(_ k: Int, _ x: Double) -> Double {
        if k == 4 { return x * x * x * x }
        if k == 5 { return easeOutBack(x, 1.35) }
        return easeInOut(x)
    }

    // Easing kit of the reference.
    static func seg(_ x: Double, _ a: Double, _ b: Double) -> Double { clamp01((x - a) / (b - a)) }
    static func clamp01(_ x: Double) -> Double { min(1, max(0, x)) }
    static func easeInOut(_ x: Double) -> Double { x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2 }
    static func easeOut(_ x: Double) -> Double { 1 - pow(1 - x, 3) }
    static func easeOutBack(_ x: Double, _ s: Double) -> Double {
        let y = x - 1
        return 1 + (s + 1) * y * y * y + s * y * y
    }
}

/// One row per phase: look and motion of the shell, the halo and the core. Rows 0–4 are stages 1–5,
/// row 5 the passage, row 6 the sun (every point is core, radius 1, stage 1's size).
struct OrbStageRow {
    var size: Float          // sphere size; 0.75 is stage 1
    var amplitude: Float     // wave amplitude
    var waveSpeed: Float     // × 0.85/s
    var spin: Float          // rad/s
    var haloSize: Float
    var haloAlpha: Float
    var gain: Float          // brightness
    var dot0: SIMD4<Float>   // two dot colours, half the points each
    var dot1: SIMD4<Float>
    var halo: SIMD4<Float>
    var coreRadius: Float
    var coreLum: Float
    var core: SIMD4<Float>

    static let rows: [OrbStageRow] = [
        row(0.750, 0.115, 1.00, 0.13, 6.0, 0.045, 1.00, "#ffffff", "#ffffff", "#ffffff", 0.000, 0.0, "#ffffff"),
        row(0.814, 0.135, 1.25, 0.17, 7.0, 0.08, 1.10, "#e8f0ff", "#dfe9ff", "#a9c4ff", 0.000, 0.0, "#e6f0ff"),
        row(0.878, 0.150, 1.55, 0.24, 8.0, 0.11, 1.15, "#d6f2ff", "#cfe4ff", "#5fc8ff", 0.075, 0.8, "#e6f0ff"),
        row(0.942, 0.160, 1.70, 0.28, 8.0, 0.12, 1.15, "#ece0ff", "#dcd4ff", "#b08cff", 0.112, 0.8, "#f3ecff"),
        row(1.006, 0.165, 1.60, 0.26, 8.5, 0.14, 1.15, "#8fb4ff", "#c48cff", "#a890ff", 0.150, 0.8, "#ffe6b0"),
        row(0.110, 0.050, 1.00, 0.13, 9.0, 0.30, 2.20, "#fff1cf", "#fff1cf", "#ffd36a", 1.000, 2.2, "#fff1cf"),
        row(0.750, 0.115, 1.00, 0.13, 7.0, 0.14, 1.15, "#ffd36a", "#ffe08a", "#ffb84a", 1.000, 1.4, "#ffd36a"),
    ]

    static let rimDot = hex("#ff8a2e")
    static let rimHalo = hex("#ff7a1e")

    private static func row(
        _ size: Float, _ amplitude: Float, _ waveSpeed: Float, _ spin: Float, _ haloSize: Float, _ haloAlpha: Float,
        _ gain: Float, _ dot0: String, _ dot1: String, _ halo: String, _ coreRadius: Float, _ coreLum: Float, _ core: String
    ) -> OrbStageRow {
        OrbStageRow(
            size: size, amplitude: amplitude, waveSpeed: waveSpeed, spin: spin, haloSize: haloSize, haloAlpha: haloAlpha,
            gain: gain, dot0: hex(dot0), dot1: hex(dot1), halo: hex(halo), coreRadius: coreRadius, coreLum: coreLum, core: hex(core)
        )
    }

    private static func hex(_ string: String) -> SIMD4<Float> {
        let value = UInt32(string.dropFirst(), radix: 16) ?? 0xFFFFFF
        return SIMD4(Float((value >> 16) & 0xFF) / 255, Float((value >> 8) & 0xFF) / 255, Float(value & 0xFF) / 255, 1)
    }
}

/// What the shader needs for one frame.
struct OrbStageState {
    var p: Float = 0
    var patternA: Int = 0
    var patternB: Int = 0
    var amplitudeA: Float = 0.115
    var amplitudeB: Float = 0.115
    var size: Float = 1            // relative to stage 1
    var haloSize: Float = 6
    var haloAlpha: Float = 0.045
    var gain: Float = 1
    var coreGain: Float = 1
    var coreHaloAlpha: Float = 0.045
    var coreRadius: Float = 0
    var coreLum: Float = 0
    var born: Float = 0
    var tilt: Float = 0.42
    var yaw: Float = 0
    var sunW: Float = 0
    var rim: Float = 0
    var typeA: Int = 0
    var typeB: Int = 0
    var cycleBlend: Float = 0
    var cycleTime: Float = 0
    var ramp: Float = 0
    var prominence: SIMD2<Float> = SIMD2(1, 0)
    var prominenceAmount: Float = 0
    var coronaAlpha: Float = 0
    var waveSpeed: Float = 1       // × 0.85/s
    var spin: Float = 0.13
    var dotA0: SIMD4<Float> = .one
    var dotA1: SIMD4<Float> = .one
    var dotB0: SIMD4<Float> = .one
    var dotB1: SIMD4<Float> = .one
    var haloA: SIMD4<Float> = .one
    var haloB: SIMD4<Float> = .one
    var coreA: SIMD4<Float> = .one
    var coreB: SIMD4<Float> = .one

    /// How much quieter the core's points and their halo are in stages 3–5 (see `at`).
    static let coreDotDim: Float = 0.25
    static let coreHaloDim: Float = 0.15

    /// The look while phase `k` is held (`k2 == k`) or steps into `k2` by `x` (0…1, linear).
    /// `local` is the seconds since `k` was entered; `phase` is the renderer's wave clock (for the
    /// slow wobble and the corona's breathing).
    static func at(_ k: Int, to k2: Int, x: Double, local: Double, phase ph: Float) -> OrbStageState {
        typealias T = OrbStageTimeline
        let rows = OrbStageRow.rows
        let a = rows[k], b = rows[k2]
        let p = k == k2 ? 0 : Float(T.stepEase(k, T.clamp01(x)))
        let eio = T.easeInOut, eo = T.easeOut, seg = T.seg

        var s = OrbStageState()
        s.p = p
        s.patternA = k
        s.patternB = k2
        s.amplitudeA = a.amplitude
        s.amplitudeB = b.amplitude
        s.size = simd_mix(a.size, b.size, p) / rows[0].size
        s.haloSize = simd_mix(a.haloSize, b.haloSize, p)
        s.haloAlpha = simd_mix(a.haloAlpha, b.haloAlpha, p)
        // The step: a swell of light at its middle. The collapse: a flash the instant the sphere is
        // smallest, fading as the sun grows out of it.
        let flash: Float = k == T.passage ? Float(1.6 * (1 - eo(seg(local, 0, 0.9)))) : 0
        let swell = sin(.pi * p) * 0.35
        s.gain = simd_mix(a.gain, b.gain, p) + swell + flash
        // The core: born in the step into stage 3 and growing with each step. Back from the sun into
        // stage 1 it keeps the sun's radius and light while it fades out.
        let born = { (row: Int) -> Float in row >= 2 ? 1 : 0 }
        s.born = simd_mix(born(k), born(k2), p)
        s.coreRadius = k == T.sun ? a.coreRadius : simd_mix(a.coreRadius, b.coreRadius, p)
        s.coreLum = k == T.sun ? a.coreLum : simd_mix(a.coreLum, b.coreLum, p)
        // Stage 5 (unstable): the tilt itself wobbles, blended in and out with its neighbours.
        let wobble: Float = (k == 4 ? 1 - p : 0) + (k2 == 4 && k != 4 ? p : 0)
        s.tilt = 0.42 + wobble * 0.18 * sin(ph * 0.3)
        s.yaw = wobble * 0.15 * cos(ph * 0.3)
        // In the passage the shell dims back, but the core keeps stage 5's brightness and glow.
        let keep: Float = k == T.passage ? 1 : (k2 == T.passage ? p : 0)
        s.coreGain = simd_mix(s.gain, rows[4].gain + swell, keep)
        s.coreHaloAlpha = simd_mix(s.haloAlpha, rows[4].haloAlpha, keep)
        // The sun: every point becomes core, and the core type changes every 2 s, cross-fading over 0.4 s.
        // A step out of the sun fades all of it out by p.
        let leaving: Float = k2 == T.sun ? 0 : p
        s.sunW = k == T.sun ? 1 - leaving : (k2 == T.sun ? p : 0)
        s.rim = k == T.sun ? 1 - leaving : 0
        // The core inside a shell (stages 3–5) is quieter than the reference: the app draws many
        // points and a halo for every one, which piled up into one white disc. The passage and the sun
        // keep their full light.
        let quiet = 1 - max(keep, s.sunW)
        s.coreGain *= simd_mix(1, Self.coreDotDim, quiet)
        s.coreHaloAlpha *= simd_mix(1, Self.coreHaloDim, quiet)
        if k == T.sun {
            let cycle = floor(local / 2)
            s.cycleBlend = Float(eio(seg(local - cycle * 2, 1.6, 2)))
            s.typeA = Int(cycle) % 4
            s.typeB = (Int(cycle) + 1) % 4
            s.cycleTime = Float(local - cycle * 2)
            s.ramp = Float(eio(seg(local, 1, 4))) * (1 - leaving)
        }
        if s.sunW > 0 {
            let burst: Float = k == T.sun ? Float(1 + 1.2 * (1 - eo(seg(local, 0, 2.5)))) : 1
            let breath = 0.8 + 0.2 * sin(ph * 0.4)
            s.coronaAlpha = min(1, 0.42 * breath * s.sunW * burst)
            // Prominences: every 5.5 s a small arc lifts off the rim and falls back, at a place of its own.
            let event = floor(max(0, local) / 5.5)
            let angle = (sin(event * 12.9898) * 43758.5453).truncatingRemainder(dividingBy: 1) * 2 * .pi
            s.prominence = SIMD2(Float(cos(angle)), Float(sin(angle)))
            s.prominenceAmount = (k == T.sun ? s.sunW : 0) * Float(sin(.pi * seg(local - event * 5.5, 0.6, 4.2)))
        }
        s.waveSpeed = simd_mix(a.waveSpeed, b.waveSpeed, p)
        s.spin = simd_mix(a.spin, b.spin, p)
        s.dotA0 = a.dot0; s.dotA1 = a.dot1; s.haloA = a.halo; s.coreA = a.core
        s.dotB0 = b.dot0; s.dotB1 = b.dot1; s.haloB = b.halo; s.coreB = b.core
        return s
    }
}
