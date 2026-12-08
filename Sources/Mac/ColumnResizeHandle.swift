import BernaDesignSystem
import SwiftUI

/// The handle in the gap between the tasks and the schedule. It shows only under the pointer;
/// dragging it changes how the width is shared (it snaps to an even split when close to it),
/// a double click puts it back to even.
struct ColumnResizeHandle: View {
    @Binding var width: CGFloat
    let defaultWidth: CGFloat

    @Environment(\.bernaTheme) private var theme
    @State private var isHovered = false
    /// The width when the drag began; `nil` while not dragging.
    @State private var widthAtDragStart: CGFloat?

    private var isDragging: Bool { widthAtDragStart != nil }

    var body: some View {
        // A hairline, not a bar (Nace, 2026-11-17: more minimal); the whole gap still takes the drag.
        Capsule()
            .fill(isDragging ? theme.accent : BernaColor.border)
            .frame(width: 3) // Nace, 2026-11-18: 3 pt; between the 2 and 4 pt steps of the scale
            .padding(.vertical, BernaSpacing.sm)
            .opacity(isHovered || isDragging ? 1 : 0)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .pointerStyle(.columnResize)
            .onHover { isHovered = $0 }
            .gesture(
                DragGesture(minimumDistance: 1, coordinateSpace: .global)
                    .onChanged { drag in
                        let start = widthAtDragStart ?? width
                        widthAtDragStart = start
                        width = start + drag.translation.width
                    }
                    .onEnded { _ in widthAtDragStart = nil }
            )
            .onTapGesture(count: 2) {
                withAnimation(BernaMotion.standard) { width = defaultWidth }
            }
            .animation(BernaMotion.fast, value: isHovered)
            .animation(BernaMotion.fast, value: isDragging)
            .help("Drag to resize. Double-click to reset.")
            .accessibilityHidden(true)
    }
}
