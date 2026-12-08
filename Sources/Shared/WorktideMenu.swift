// Mac only: the phone uses the system menus.
#if os(macOS)
#if os(macOS)
import AppKit
#endif
import BernaDesignSystem
import SwiftUI

/// One line of the right-click menu.
enum MenuEntry {
    case button(String, destructive: Bool = false, disabled: Bool = false, action: () -> Void)
    case divider
}

/// Worktide's own menu, on the Mac on a right click (Nace, 2026-11-16: not the system one). The
/// phone uses the system menus (Nace, 2026-12-08: all phone menus are the system's). The window
/// shows it where it was opened; any click outside closes it.
@MainActor
final class WorktideMenu: ObservableObject {
    /// The coordinate space the menu is placed in: the whole window content.
    static let space = "worktideMenu"

    struct Shown {
        let at: CGPoint
        let entries: [MenuEntry]
    }

    @Published var shown: Shown?
}

private enum MenuMetrics {
    /// The narrowest the menu gets.
    static let width = BernaSize.controlLarge * 4
    static let row = BernaSize.controlCompact
}

extension View {
    #if os(macOS)
    /// Opens Worktide's own menu on a right click (or control-click) on this view.
    func worktideMenu(onOpen: @escaping () -> Void = {}, _ entries: @escaping () -> [MenuEntry]) -> some View {
        modifier(MenuTrigger(onOpen: onOpen, entries: entries))
    }

    #endif

    /// Where the menu is drawn: put on the window's root view.
    func worktideMenuHost(_ menu: WorktideMenu) -> some View {
        modifier(MenuHost(menu: menu))
    }
}

#if os(macOS)
private struct MenuTrigger: ViewModifier {
    let onOpen: () -> Void
    let entries: () -> [MenuEntry]

    @EnvironmentObject private var menu: WorktideMenu
    @State private var origin: CGPoint = .zero

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGPoint.self) { $0.frame(in: .named(WorktideMenu.space)).origin } action: {
                origin = $0
            }
            .overlay {
                RightClickCatcher { point in
                    // Nothing to offer (in focus): no menu.
                    let entries = entries()
                    guard !entries.isEmpty else { return }
                    onOpen()
                    withAnimation(BernaMotion.fast) {
                        menu.shown = .init(at: CGPoint(x: origin.x + point.x, y: origin.y + point.y), entries: entries)
                    }
                }
            }
    }
}

#endif

private struct MenuHost: ViewModifier {
    @ObservedObject var menu: WorktideMenu

    func body(content: Content) -> some View {
        content
            .coordinateSpace(.named(WorktideMenu.space))
            .environmentObject(menu)
            .overlay(alignment: .topLeading) {
                if let shown = menu.shown {
                    GeometryReader { window in
                        ZStack(alignment: .topLeading) {
                            Color.clear
                                .contentShape(Rectangle())
                                .onTapGesture { close() }
                            MenuPanel(entries: shown.entries, close: close)
                                .fixedSize()
                                .onGeometryChange(for: CGSize.self) { $0.size } action: { panelSize = $0 }
                                .offset(place(shown.at, in: window.size))
                                .transition(BernaTransition.pop)
                        }
                    }
                    #if os(macOS)
                    .onExitCommand(perform: close)
                    #endif
                }
            }
    }

    @State private var panelSize: CGSize = .zero

    /// At the pointer, kept inside the window.
    private func place(_ point: CGPoint, in window: CGSize) -> CGSize {
        CGSize(
            width: min(point.x, window.width - panelSize.width - BernaSpacing.sm),
            height: min(point.y, window.height - panelSize.height - BernaSpacing.sm)
        )
    }

    private func close() {
        withAnimation(BernaMotion.fast) { menu.shown = nil }
    }
}

private struct MenuPanel: View {
    let entries: [MenuEntry]
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(entries.enumerated()), id: \.offset) { _, entry in
                switch entry {
                case let .button(title, destructive, disabled, action):
                    MenuRow(title: title, destructive: destructive) {
                        close()
                        withAnimation(BernaMotion.standard, action)
                    }
                    .disabled(disabled)
                case .divider:
                    Rectangle()
                        .fill(BernaColor.border)
                        .frame(height: 1)
                        .padding(.vertical, BernaSpacing.xxs)
                        .padding(.horizontal, BernaSpacing.sm)
                }
            }
        }
        .padding(BernaSpacing.xs)
        .frame(minWidth: MenuMetrics.width, alignment: .leading)
        .bernaFloating(in: RoundedRectangle(cornerRadius: BernaRadius.lg, style: .continuous))
    }
}

private struct MenuRow: View {
    let title: String
    let destructive: Bool
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(BernaFont.footnote)
                .foregroundStyle(destructive ? BernaColor.danger : BernaColor.textPrimary)
                .opacity(isEnabled ? 1 : 0.4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, BernaSpacing.sm)
                .frame(height: MenuMetrics.row)
                .background(
                    isHovered && isEnabled ? BernaColor.fill : .clear,
                    in: RoundedRectangle(
                        cornerRadius: BernaRadius.concentric(in: BernaRadius.lg, inset: BernaSpacing.xs),
                        style: .continuous
                    )
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

#if os(macOS)
/// Lets only right clicks and control-clicks through to itself; every other click goes to the view below.
private struct RightClickCatcher: NSViewRepresentable {
    let onClick: (CGPoint) -> Void

    func makeNSView(context: Context) -> CatcherView { CatcherView() }

    func updateNSView(_ view: CatcherView, context: Context) {
        view.onClick = onClick
    }

    final class CatcherView: NSView {
        var onClick: (CGPoint) -> Void = { _ in }

        override var isFlipped: Bool { true }

        override func hitTest(_ point: NSPoint) -> NSView? {
            guard let event = NSApp.currentEvent else { return nil }
            let isMenuClick = event.type == .rightMouseDown
                || (event.type == .leftMouseDown && event.modifierFlags.contains(.control))
            return isMenuClick ? super.hitTest(point) : nil
        }

        override func rightMouseDown(with event: NSEvent) {
            onClick(convert(event.locationInWindow, from: nil))
        }

        override func mouseDown(with event: NSEvent) {
            onClick(convert(event.locationInWindow, from: nil))
        }
    }
}
#endif
#endif
