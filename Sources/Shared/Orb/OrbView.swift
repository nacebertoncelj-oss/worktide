import MetalKit
import SwiftUI

/// The orb. Every finished task moves it one stage (six stages, then round again); unticking a
/// task steps it back. Outside focus it is calm: smaller, dimmer and slow; in focus it grows by
/// `focusGrowth` and comes alive. Stands still, in the right stage, under Reduce Motion.
struct OrbView: View {
    /// How much larger the orb is in focus than outside it (Nace, 2026-11-13: 15 %).
    nonisolated static let focusGrowth: CGFloat = 1.15
    /// The shader draws the orb at 82 % at intensity 0 and at full size at 1; this intensity
    /// makes the calm orb exactly `focusGrowth` smaller than the active one.
    fileprivate nonisolated static let calmIntensity = Float((1 / focusGrowth - 0.82) / 0.18)

    /// Finished tasks of the day shown.
    var doneCount: Int
    /// Width and height, in points: the room the orb needs in focus.
    var side: CGFloat
    /// Focus is on.
    var isActive: Bool
    /// The orb draws this text (the focus time) with a fifth of its points.
    var digits: String? = nil
    /// Dark ink in place of light, for a light background.
    var isInk = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        OrbMetalView(
            doneCount: doneCount, side: side, isActive: isActive, digits: digits, isInk: isInk,
            isRunning: !reduceMotion
        )
            .frame(width: side, height: side)
            .accessibilityElement()
            .accessibilityLabel("Orb, stage \(DayPlan.orbStage(doneCount: doneCount))")
    }
}

#if os(macOS)
private typealias PlatformViewRepresentable = NSViewRepresentable
#else
private typealias PlatformViewRepresentable = UIViewRepresentable
#endif

private struct OrbMetalView: PlatformViewRepresentable {
    var doneCount: Int
    var side: CGFloat
    var isActive: Bool
    var digits: String?
    var isInk: Bool
    var isRunning: Bool

    private var intensity: Float { isActive ? 1 : OrbView.calmIntensity }

    /// Stage 1's sphere against the view, as on the design canvas: small, with room around it
    /// for stage 5 and the sun.
    private static let zoom: Float = 0.84

    func makeCoordinator() -> Coordinator { Coordinator(doneCount: doneCount) }

    #if os(macOS)
    func makeNSView(context: Context) -> MTKView { makeView(context: context) }
    func updateNSView(_ view: MTKView, context: Context) { apply(to: view, coordinator: context.coordinator) }
    #else
    func makeUIView(context: Context) -> MTKView { makeView(context: context) }
    func updateUIView(_ view: MTKView, context: Context) { apply(to: view, coordinator: context.coordinator) }
    #endif

    private func makeView(context: Context) -> MTKView {
        let view = MTKView()
        #if os(macOS)
        view.layer?.isOpaque = false
        #else
        view.isOpaque = false
        view.backgroundColor = .clear
        #endif
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        view.colorPixelFormat = .bgra8Unorm
        view.preferredFramesPerSecond = 30
        view.framebufferOnly = true

        let scale = side * CGFloat(Self.zoom) / OrbRenderer.referenceSide
        if let device = MTLCreateSystemDefaultDevice(),
           let renderer = OrbRenderer(
               device: device,
               pixelFormat: view.colorPixelFormat,
               stage: DayPlan.orbStage(doneCount: doneCount),
               zoom: Self.zoom,
               particleCount: Int(CGFloat(OrbRenderer.referenceParticleCount) * min(1, scale)),
               intensity: intensity
           ) {
            view.device = device
            view.delegate = renderer
            context.coordinator.renderer = renderer
        }
        apply(to: view, coordinator: context.coordinator)
        return view
    }

    private func apply(to view: MTKView, coordinator: Coordinator) {
        guard let renderer = coordinator.renderer else { return }
        let stage = DayPlan.orbStage(doneCount: doneCount)
        renderer.targetIntensity = intensity
        renderer.setDigits(digits)
        renderer.isInk = isInk
        if isRunning {
            if doneCount != coordinator.doneCount {
                renderer.stepper.setStage(stage, direction: doneCount > coordinator.doneCount ? 1 : -1)
            }
            if view.isPaused { renderer.resetClock() }
            view.isPaused = false
            view.enableSetNeedsDisplay = false
        } else {
            // One still frame in the right stage, then nothing.
            renderer.stepper.jump(toStage: stage)
            renderer.settleIntensity()
            view.isPaused = true
            view.enableSetNeedsDisplay = true
            #if os(macOS)
            view.needsDisplay = true
            #else
            view.setNeedsDisplay()
            #endif
        }
        coordinator.doneCount = doneCount
    }

    final class Coordinator {
        var renderer: OrbRenderer?
        var doneCount: Int

        init(doneCount: Int) {
            self.doneCount = doneCount
        }
    }
}
