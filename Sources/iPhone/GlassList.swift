import BernaDesignSystem
import SwiftUI

/// Rows on a card on Berna glass, with dividers between them, as in a `BernaSection`.
/// Rows place their divider with `bernaDividerInset`, as in a `BernaSection`.
/// What a `GlassList` card is drawn with: glass, or in focus only its outline and no lines
/// between the rows (Nace, 2026-12-08). The two are drawn over each other and fade into each
/// other, so the card changes smoothly.
enum GlassListSurface { case glass, outline }

struct GlassList<Content: View>: View {
    var surface: GlassListSurface = .glass
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            Group(subviews: content) { subviews in
                ForEach(subviews) { subview in
                    subview
                    if subview.id != subviews.last?.id {
                        BernaDivider()
                            .padding(.leading, subview.containerValues.bernaDividerInset)
                            .padding(.trailing, BernaSpacing.lg)
                            .opacity(surface == .glass ? 1 : 0)
                    }
                }
            }
        }
        // A row swiped to the side stays inside the card's corners.
        .clipShape(RoundedRectangle(cornerRadius: BernaRadius.xxl, style: .continuous))
        .background {
            BernaGlassSurface().opacity(surface == .glass ? 1 : 0)
            RoundedRectangle(cornerRadius: BernaRadius.xxl, style: .continuous)
                .strokeBorder(BernaColor.border, lineWidth: 1)
                .opacity(surface == .outline ? 1 : 0)
        }
    }
}
