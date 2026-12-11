import CoreText
import MetalKit
import simd

/// Draws the orb: a Fibonacci-distributed point sphere distorted by noise (see `OrbShader`).
/// Taken from Still Focused's `FocusOrbRenderer`; the stage comes from an `OrbStepper` instead of
/// the session clock. `targetIntensity` is the calm orb outside focus or the full one in focus.
@MainActor
final class OrbRenderer: NSObject {
    /// Mirrors `OrbUniforms` in the shader; keep the field order and padding in sync.
    private struct Uniforms {
        var dotA0, dotA1, dotB0, dotB1: SIMD4<Float>
        var haloA, haloB: SIMD4<Float>
        var coreA, coreB: SIMD4<Float>
        var rimDot, rimHalo: SIMD4<Float>
        var phase: Float
        var spin: Float
        var intensity: Float
        var aspect: Float
        var pointScale: Float
        var halo: Float
        var zoom: Float
        var p: Float
        var patternA, patternB: Float
        var amplitudeA, amplitudeB: Float
        var size: Float
        var haloSize, haloAlpha, gain: Float
        var coreGain, coreHaloAlpha, coreRadius, coreLum: Float
        var born: Float
        var tilt, yaw: Float
        var sunW: Float
        var rim: Float
        var typeA, typeB, cycleBlend, cycleTime, ramp: Float
        var prominence: SIMD2<Float>
        var prominenceAmount: Float
        var coronaAlpha: Float
        var digitMix: Float
        var digitCount: Float
        /// x: 1 draws the orb in dark ink, for a light background; y is padding.
        var ink: SIMD2<Float> = .zero
    }

    /// Still Focused draws 16 000 points at this orb size (points); smaller orbs draw fewer and
    /// smaller points, so they are not one white disc.
    static let referenceSide: CGFloat = 294
    static let referenceParticleCount = 16_000

    /// Stage 1's sphere fills this share of the view; the rest is room for stage 5 and the sun.
    let zoom: Float
    var stepper: OrbStepper
    /// 0 calm … 1 full; the orb eases towards it.
    var targetIntensity: Float
    private var intensity: Float
    /// 1: a fifth of the points draw `digitText`. Set through `setDigits`.
    private var targetDigitMix: Float = 0
    private var digitMix: Float = 0
    private var digitText: String?
    private var digits: MTLBuffer
    private var digitCount = 0
    private let device: MTLDevice
    /// Dark ink in place of light, for a light background (the Mac's light look).
    var isInk = false

    private let commandQueue: MTLCommandQueue
    private let pipeline: MTLRenderPipelineState
    private let coronaPipeline: MTLRenderPipelineState
    /// The same, laid over what is below instead of added to it: ink darkens, light brightens.
    private let inkPipeline: MTLRenderPipelineState
    private let inkCoronaPipeline: MTLRenderPipelineState
    private let particles: MTLBuffer
    private let particleCount: Int

    private var phase: Float = 0
    private var spin: Float = 0
    private var lastFrameTime: CFTimeInterval?
    private var stage = OrbStageState()

    init?(device: MTLDevice, pixelFormat: MTLPixelFormat, stage: Int, zoom: Float, particleCount: Int, intensity: Float) {
        guard
            let queue = device.makeCommandQueue(),
            let library = try? device.makeLibrary(source: OrbShader.source, options: nil),
            let vertex = library.makeFunction(name: "orb_vertex"),
            let fragment = library.makeFunction(name: "orb_fragment"),
            let coronaVertex = library.makeFunction(name: "corona_vertex"),
            let coronaFragment = library.makeFunction(name: "corona_fragment")
        else { return nil }

        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = vertex
        descriptor.fragmentFunction = fragment
        let attachment = descriptor.colorAttachments[0]!
        attachment.pixelFormat = pixelFormat
        attachment.isBlendingEnabled = true
        attachment.rgbBlendOperation = .add
        attachment.alphaBlendOperation = .add
        attachment.sourceRGBBlendFactor = .one
        attachment.sourceAlphaBlendFactor = .one
        attachment.destinationRGBBlendFactor = .one
        attachment.destinationAlphaBlendFactor = .one

        guard let pipeline = try? device.makeRenderPipelineState(descriptor: descriptor) else { return nil }
        descriptor.vertexFunction = coronaVertex
        descriptor.fragmentFunction = coronaFragment
        guard let coronaPipeline = try? device.makeRenderPipelineState(descriptor: descriptor) else { return nil }
        // Ink: premultiplied colour over what is below.
        attachment.destinationRGBBlendFactor = .oneMinusSourceAlpha
        attachment.destinationAlphaBlendFactor = .oneMinusSourceAlpha
        guard let inkCoronaPipeline = try? device.makeRenderPipelineState(descriptor: descriptor) else { return nil }
        descriptor.vertexFunction = vertex
        descriptor.fragmentFunction = fragment
        guard
            let inkPipeline = try? device.makeRenderPipelineState(descriptor: descriptor),
            let particles = Self.makeParticles(device: device, count: particleCount),
            let digits = device.makeBuffer(length: MemoryLayout<SIMD2<Float>>.stride)
        else { return nil }

        self.commandQueue = queue
        self.pipeline = pipeline
        self.coronaPipeline = coronaPipeline
        self.inkPipeline = inkPipeline
        self.inkCoronaPipeline = inkCoronaPipeline
        self.particles = particles
        self.particleCount = particleCount
        self.digits = digits
        self.device = device
        self.zoom = zoom
        self.stepper = OrbStepper(stage: stage)
        self.intensity = intensity
        self.targetIntensity = intensity
        super.init()
    }

    /// Call when drawing resumes after a pause so the first frame does not integrate the gap.
    func resetClock() {
        lastFrameTime = nil
    }

    /// Rest at the target intensity at once (Reduce Motion).
    func settleIntensity() {
        intensity = targetIntensity
        digitMix = targetDigitMix
    }

    /// The orb draws `text` with a fifth of its points; `nil` sends them back to the sphere.
    func setDigits(_ text: String?) {
        targetDigitMix = text == nil ? 0 : 1
        guard let text, text != digitText else { return }
        digitText = text
        let points = Self.glyphPoints(text)
        guard !points.isEmpty,
              let buffer = device.makeBuffer(bytes: points, length: MemoryLayout<SIMD2<Float>>.stride * points.count)
        else { return }
        digits = buffer
        digitCount = points.count
    }

    /// Points spread over `text` as drawn in a bold system font: x from -0.5 to 0.5 across the
    /// text, y on the same scale, up positive.
    private static func glyphPoints(_ text: String, count: Int = 1_500) -> [SIMD2<Float>] {
        let font = CTFontCreateUIFontForLanguage(.emphasizedSystem, 120, nil)
            ?? CTFontCreateWithName("Helvetica-Bold" as CFString, 120, nil)
        // Drawn in the context's fill colour (white), not CoreText's default black.
        let string = NSAttributedString(string: text, attributes: [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorFromContextAttributeName as String): true,
        ])
        let line = CTLineCreateWithAttributedString(string)
        var ascent: CGFloat = 0, descent: CGFloat = 0
        let width = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, nil))
        let pad: CGFloat = 4
        let w = Int(width + pad * 2), h = Int(ascent + descent + pad * 2)
        guard w > 0, h > 0,
              let context = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w,
                                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
        else { return [] }
        context.setFillColor(gray: 1, alpha: 1)
        context.textPosition = CGPoint(x: pad, y: pad + descent)
        CTLineDraw(line, context)
        guard let data = context.data?.assumingMemoryBound(to: UInt8.self) else { return [] }

        var inside: [SIMD2<Float>] = []
        for y in 0 ..< h {
            for x in 0 ..< w where data[y * w + x] > 128 {
                // Bitmap rows run top down; up is positive in the orb.
                inside.append(SIMD2(Float(x) - Float(w) / 2, Float(h) / 2 - Float(y)))
            }
        }
        guard !inside.isEmpty else { return [] }
        var generator = SystemRandomNumberGenerator()
        let scale = 1 / Float(w)
        return (0 ..< count).map { _ in
            let point = inside.randomElement(using: &generator)!
            return point * scale
        }
    }

    /// Points spread evenly over the unit sphere (Fibonacci lattice), each with a random seed
    /// for its twinkle phase. Stored as float4: xyz direction, w seed.
    private static func makeParticles(device: MTLDevice, count: Int) -> MTLBuffer? {
        var generator = SystemRandomNumberGenerator()
        var points = [SIMD4<Float>]()
        points.reserveCapacity(count)
        let golden: Float = .pi * (3 - Float(5).squareRoot())
        for index in 0 ..< count {
            let y = 1 - (Float(index) + 0.5) / Float(count) * 2
            let ring = (1 - y * y).squareRoot()
            let angle = golden * Float(index)
            // A little jitter breaks the lattice so the sphere reads as dust, not a grid.
            var dir = SIMD3(cos(angle) * ring, y, sin(angle) * ring)
            dir += SIMD3(
                Float.random(in: -0.02 ... 0.02, using: &generator),
                Float.random(in: -0.02 ... 0.02, using: &generator),
                Float.random(in: -0.02 ... 0.02, using: &generator)
            )
            dir = simd_normalize(dir)
            points.append(SIMD4(dir, Float.random(in: 0 ..< 1, using: &generator)))
        }
        return device.makeBuffer(bytes: points, length: MemoryLayout<SIMD4<Float>>.stride * points.count)
    }

    private func advance(to now: CFTimeInterval) {
        let dt = min(now - (lastFrameTime ?? now), 1.0 / 20)
        lastFrameTime = now

        stepper.advance(by: dt)
        stage = .at(stepper.from, to: stepper.to, x: stepper.x, local: stepper.local, phase: phase)

        // A quick lift when focus starts, a slower settle when it ends (as in Still Focused).
        let tau: Float = targetIntensity > intensity ? 0.9 : 2.2
        intensity += (targetIntensity - intensity) * (1 - exp(-Float(dt) / tau))
        digitMix += (targetDigitMix - digitMix) * (1 - exp(-Float(dt) / 0.6))

        // The calm orb also moves slowly.
        phase += Float(dt) * simd_mix(0.22, 0.85 * stage.waveSpeed, intensity)
        spin += Float(dt) * simd_mix(0.05, stage.spin, intensity)
    }

    private func uniforms(in view: MTKView, pass: Float) -> Uniforms {
        let size = view.drawableSize
        let side = min(view.bounds.width, view.bounds.height)
        // Drawable pixels per point, scaled down with the orb so a small orb keeps fine points.
        let pointScale = size.width / max(view.bounds.width, 1) * side * CGFloat(zoom) / Self.referenceSide
        let s = stage
        return Uniforms(
            dotA0: s.dotA0, dotA1: s.dotA1, dotB0: s.dotB0, dotB1: s.dotB1,
            haloA: s.haloA, haloB: s.haloB,
            coreA: s.coreA, coreB: s.coreB,
            rimDot: OrbStageRow.rimDot, rimHalo: OrbStageRow.rimHalo,
            phase: phase,
            spin: spin,
            intensity: intensity,
            aspect: Float(size.width / max(size.height, 1)),
            pointScale: Float(pointScale),
            halo: pass,
            zoom: zoom,
            p: s.p,
            patternA: Float(s.patternA), patternB: Float(s.patternB),
            amplitudeA: s.amplitudeA, amplitudeB: s.amplitudeB,
            size: s.size,
            haloSize: s.haloSize, haloAlpha: s.haloAlpha, gain: s.gain,
            coreGain: s.coreGain, coreHaloAlpha: s.coreHaloAlpha, coreRadius: s.coreRadius, coreLum: s.coreLum,
            born: s.born,
            tilt: s.tilt, yaw: s.yaw,
            sunW: s.sunW,
            rim: s.rim,
            typeA: Float(s.typeA), typeB: Float(s.typeB), cycleBlend: s.cycleBlend, cycleTime: s.cycleTime, ramp: s.ramp,
            prominence: s.prominence,
            prominenceAmount: s.prominenceAmount,
            coronaAlpha: s.coronaAlpha,
            digitMix: digitMix,
            digitCount: Float(digitCount),
            ink: SIMD2(isInk ? 1 : 0, 0)
        )
    }
}

extension OrbRenderer: MTKViewDelegate {
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        guard
            let drawable = view.currentDrawable,
            let pass = view.currentRenderPassDescriptor,
            let buffer = commandQueue.makeCommandBuffer(),
            let encoder = buffer.makeRenderCommandEncoder(descriptor: pass)
        else { return }

        advance(to: CACurrentMediaTime())

        // The sun's corona under everything (one quad, skipped outside the sun), then the halo
        // (big, faint sprites), then the sharp points on top.
        if stage.coronaAlpha > 0 {
            var uniforms = uniforms(in: view, pass: 0)
            encoder.setRenderPipelineState(isInk ? inkCoronaPipeline : coronaPipeline)
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
            encoder.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
            encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
        }
        encoder.setRenderPipelineState(isInk ? inkPipeline : pipeline)
        encoder.setVertexBuffer(particles, offset: 0, index: 0)
        encoder.setVertexBuffer(digits, offset: 0, index: 2)
        for passKind: Float in [1, 0] {
            var uniforms = uniforms(in: view, pass: passKind)
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
            encoder.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
            encoder.drawPrimitives(type: .point, vertexStart: 0, vertexCount: particleCount)
        }
        encoder.endEncoding()
        buffer.present(drawable)
        buffer.commit()
    }
}
