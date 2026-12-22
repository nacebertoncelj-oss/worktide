import SwiftUI
import BernaDesignSystem

// --- TWEAKS KONZOLA ---
// Plavajoči gumb v Liquid Glass spodaj desno; ob dotiku se panel z možnostmi razširi navzgor.
// Vsebino sestavi klicatelj (TweakSection + kontrole). Panel je steklo, kontrole v njem so polne
// (steklo ne leži na steklu). Gumb in panel si delita BernaGlassContainer.
struct TweaksConsole<Content: View>: View {
    @State private var isOpen = false
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        BernaGlassContainer {
            VStack(alignment: .trailing, spacing: BernaSpacing.sm) {
                if isOpen {
                    VStack(alignment: .leading, spacing: BernaSpacing.lg) {
                        content
                    }
                    .padding(BernaSpacing.lg)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .bernaFloating(in: RoundedRectangle(cornerRadius: BernaRadius.xxl, style: .continuous))
                    .transition(.scale(scale: 0.9, anchor: .bottomTrailing).combined(with: .opacity))
                }

                BernaIconButton(
                    systemImage: isOpen ? "xmark" : "slider.horizontal.3",
                    label: isOpen ? "Zapri Tweaks" : "Odpri Tweaks",
                    variant: .surface
                ) {
                    withAnimation(BernaMotion.standard) { isOpen.toggle() }
                }
            }
        }
    }
}

// Naslovljena skupina kontrol v panelu.
struct TweakSection<Content: View>: View {
    let title: String
    private let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BernaSpacing.xs) {
            Text(title)
                .font(BernaFont.subheadlineStrong)
                .foregroundStyle(BernaColor.textPrimary)
            content
        }
    }
}
