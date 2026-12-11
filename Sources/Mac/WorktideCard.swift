import BernaDesignSystem
import SwiftUI

/// A card of the Mac window, on Berna glass; in focus only its outline (Nace, 2026-12-08, as on
/// the phone). Both are drawn and fade into each other, so the card changes smoothly.
struct WorktideCard<Content: View>: View {
    var padding: CGFloat = BernaSpacing.lg
    var isOutline = false
    @ViewBuilder let content: Content

    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("trialCardEdge") private var trialCardEdge = LightTrial.CardEdge.current

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                BernaGlassSurface().opacity(isOutline ? 0 : 1)
                    // Trial "Shadow": a firmer shadow in the light look.
                    .shadow(color: isLightTrial(.shadow) && !isOutline ? BernaColor.shadow : .clear, radius: BernaSpacing.sm, y: BernaSpacing.xxs)
                // Trial "Border": a thin edge in the light look.
                if isLightTrial(.border), !isOutline {
                    RoundedRectangle(cornerRadius: BernaRadius.xxl, style: .continuous)
                        .strokeBorder(BernaColor.border, lineWidth: 1)
                }
                RoundedRectangle(cornerRadius: BernaRadius.xxl, style: .continuous)
                    .strokeBorder(BernaColor.border, lineWidth: 1)
                    .opacity(isOutline ? 1 : 0)
            }
            // A click on the card is the card's: it does not reach the window behind and clear
            // the selection.
            .contentShape(RoundedRectangle(cornerRadius: BernaRadius.xxl, style: .continuous))
    }

    private func isLightTrial(_ edge: LightTrial.CardEdge) -> Bool {
        colorScheme == .light && trialCardEdge == edge
    }
}
