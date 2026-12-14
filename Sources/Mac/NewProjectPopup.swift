import BernaDesignSystem
import SwiftUI

/// The popup for a new project (Nace, 2026-11-16: a popup, not a card in the list). It opens
/// over the window from "New project" or ⇧⌘N; Return creates, Escape or a click outside cancels.
struct NewProjectPopup: View {
    @EnvironmentObject private var store: DayStore
    @Environment(\.bernaTheme) private var theme
    @State private var name = ""
    @FocusState private var isFocused: Bool

    private var trimmed: String { name.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        ZStack {
            BernaColor.scrim
                .ignoresSafeArea()
                .onTapGesture(perform: close)

            VStack(alignment: .leading, spacing: BernaSpacing.md) {
                Text("New project")
                    .font(BernaFont.subheadlineStrong)
                    .foregroundStyle(BernaColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)

                TextField("Project name", text: $name)
                    .textFieldStyle(.plain)
                    .font(BernaFont.footnote)
                    .foregroundStyle(BernaColor.textPrimary)
                    .tint(theme.accent)
                    .focused($isFocused)
                    .onSubmit(add)
                    .padding(.horizontal, BernaSpacing.md)
                    .frame(height: BernaSize.controlSmall)
                    .background(BernaColor.fill, in: RoundedRectangle(cornerRadius: BernaRadius.md, style: .continuous))

                HStack(spacing: BernaSpacing.sm) {
                    Spacer()
                    Button("Cancel", action: close)
                        .buttonStyle(.berna(.ghost, size: .compact))
                        .keyboardShortcut(.cancelAction)
                    Button("Create", action: add)
                        .buttonStyle(.berna(.primary, size: .compact))
                        .disabled(trimmed.isEmpty)
                }
            }
            .padding(BernaSpacing.lg)
            .frame(width: WorktideMetrics.popupWidth)
            // Solid under the glass edge: the popup stands above the dimmed window.
            .background { BernaGlassSurface() }
            .background(BernaColor.backgroundGrouped, in: RoundedRectangle(cornerRadius: BernaRadius.xxl, style: .continuous))
        }
        .onAppear { isFocused = true }
    }

    private func add() {
        guard !trimmed.isEmpty else { return }
        // At the top, where it is seen (Nace, 2026-12-08, as on the phone).
        let id = store.addProject(trimmed, atTop: true).id
        name = ""
        withAnimation(BernaMotion.standard) { store.adding = .task(id) }
    }

    private func close() {
        guard store.adding == .project else { return }
        withAnimation(BernaMotion.standard) { store.adding = nil }
    }
}
