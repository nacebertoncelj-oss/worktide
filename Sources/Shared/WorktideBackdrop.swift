import BernaDesignSystem
import SwiftUI

/// What lies behind Worktide's glass cards (Nace, 2026-11-16): colour clouds at the edges, the
/// middle dark. The Mac has blue lower left, violet right and teal at the bottom; the phone has
/// blue top left and violet bottom right. Cloud sizes are shares of the screen's longer side.
struct WorktideBackdrop: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { geometry in
            let side = max(geometry.size.width, geometry.size.height)
            ZStack {
                base
                ForEach(Array(Self.clouds.enumerated()), id: \.offset) { _, cloud in
                    let size = side * cloud.size
                    Circle()
                        .fill(RadialGradient(colors: [cloud.color, .clear], center: .center, startRadius: 0, endRadius: size / 2))
                        .frame(width: size, height: size)
                        .position(x: geometry.size.width * cloud.at.x, y: geometry.size.height * cloud.at.y)
                        .opacity(cloud.strength)
                }
            }
        }
        .ignoresSafeArea()
    }

    /// On the Mac the light look's backdrop is a little darker, so the white cards stand off it
    /// (Nace, 2026-12-11).
    private var base: Color {
        #if os(macOS)
        colorScheme == .light ? BernaColor.backdrop : BernaColor.backgroundGrouped
        #else
        BernaColor.backgroundGrouped
        #endif
    }

    private typealias Cloud = (color: Color, size: CGFloat, at: UnitPoint, strength: Double)

    #if os(macOS)
    private static let clouds: [Cloud] = [
        (BernaColor.cloudBlue, 0.85, UnitPoint(x: -0.05, y: 0.9), 0.45),
        (BernaColor.cloudViolet, 0.85, UnitPoint(x: 1.05, y: 0.6), 0.45),
        (BernaColor.cloudTeal, 0.68, UnitPoint(x: 0.6, y: 1.15), 0.4),
    ]
    #else
    private static let clouds: [Cloud] = [
        (BernaColor.cloudBlue, 0.8, UnitPoint(x: -0.05, y: -0.05), 0.45),
        (BernaColor.cloudViolet, 0.8, UnitPoint(x: 1.05, y: 1.05), 0.45),
    ]
    #endif
}
