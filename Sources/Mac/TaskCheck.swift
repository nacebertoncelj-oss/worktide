import BernaDesignSystem
import SwiftUI

/// The round "done" tick of a task. Under the pointer an open circle previews its tick.
struct TaskCheck: View {
    let title: String
    let isDone: Bool
    var size = WorktideMetrics.check
    /// The clickable area around the circle.
    var hitSize = BernaSize.icon
    let action: () -> Void

    @Environment(\.bernaTheme) private var theme
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(isDone ? theme.accent : .clear)
                Circle().strokeBorder(isDone || isHovered ? theme.accent : BernaColor.textTertiary, lineWidth: 1.5)
                if isDone || isHovered {
                    Image(systemName: "checkmark")
                        .font(.system(size: size * 0.55, weight: .bold))
                        .foregroundStyle(isDone ? theme.onAccent : theme.accentText)
                        .transition(BernaTransition.statusIcon)
                }
            }
            .frame(width: size, height: size)
            .frame(width: hitSize, height: hitSize)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .onHover { isHovered = $0 }
        .bernaClickPointer()
        .animation(BernaMotion.fast, value: isHovered)
        .animation(BernaMotion.fast, value: isDone)
        .help(isDone ? "Mark not done" : "Mark done")
        .accessibilityLabel((isDone ? "Mark not done: " : "Mark done: ") + title)
    }

    private struct PressStyle: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .scaleEffect(configuration.isPressed ? 0.9 : 1)
                .animation(BernaMotion.fast, value: configuration.isPressed)
        }
    }
}
