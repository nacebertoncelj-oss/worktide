import BernaDesignSystem
import SwiftUI

/// The Mac planning window: the orb band on top, tasks by project beside the day's schedule.
/// The day is in the title bar, with arrows to the previous and next day (⌘← and ⌘→).
struct PlanningView: View {
    @EnvironmentObject private var store: DayStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.undoManager) private var undoManager
    @Environment(\.scenePhase) private var scenePhase
    /// The tasks column's width where the user chose their own; 0 is the default, an even split.
    @AppStorage("tasksColumnCustomWidth") private var customTasksWidth = 0.0
    /// Room for the two columns and the gap between them.
    @State private var columnsWidth: CGFloat = 0
    /// Too narrow for the columns side by side: the schedule goes under the tasks.
    private var isNarrow: Bool {
        columnsWidth < WorktideMetrics.tasksMinWidth + WorktideMetrics.scheduleMinWidth + BernaSpacing.xxl
    }
    @StateObject private var menu = WorktideMenu()
    /// Which way the columns slide when another day comes in: +1 from the right (a later day),
    /// −1 from the left, 0 only a fade.
    @State private var slide: CGFloat = 0
    /// The challenge that ends focus is open.
    @State private var isEndingFocus = false

    var body: some View {
        Group {
            // Side by side, each column scrolls on its own under its heading; stacked in a narrow
            // window, the whole window scrolls.
            if isNarrow {
                ScrollView { content }
            } else {
                content
            }
        }
        .background { WorktideBackdrop() }
        // New project opens as a popup over the window.
        .overlay {
            if store.adding == .project {
                NewProjectPopup().transition(BernaTransition.fade)
            }
            if isEndingFocus {
                ChallengePopup(isShown: $isEndingFocus).transition(BernaTransition.fade)
            }
        }
        // Worktide's own right-click menu, above everything in the window.
        .worktideMenuHost(menu)
        .frame(
            minWidth: WorktideMetrics.scheduleMinWidth + BernaSpacing.xxl * 2,
            maxWidth: .infinity,
            minHeight: WorktideMetrics.windowMinHeight
        )
        // The window's width, less the padding around the content. Measured on the frame, which
        // is as wide as the window; the scroll view itself grows with what is inside it.
        .onGeometryChange(for: CGFloat.self) { $0.size.width - BernaSpacing.xxl * 2 } action: { columnsWidth = $0 }
        .navigationTitle(store.day.formatted(.dateTime.weekday(.wide).day().month(.wide)))
        .toolbar {
            ToolbarItemGroup(placement: .navigation) {
                Button { show(-1) { store.showDay(offsetBy: -1) } } label: {
                    Label("Previous day", systemImage: "chevron.left")
                }
                .keyboardShortcut(.leftArrow, modifiers: .command)
                .help("Previous day (⌘←)")

                Button { show(1) { store.showDay(offsetBy: 1) } } label: {
                    Label("Next day", systemImage: "chevron.right")
                }
                .keyboardShortcut(.rightArrow, modifiers: .command)
                .help("Next day (⌘→)")
            }
            ToolbarItemGroup(placement: .primaryAction) {
                Button("Today") { show(store.day > .now ? -1 : 1) { store.showToday() } }
                    .keyboardShortcut("t", modifiers: .command)
                    .help("Back to today (⌘T)")
                    .disabled(store.isToday)
                SettingsLink {
                    Label("Settings", systemImage: "gearshape")
                }
                .help("Settings (⌘,)")
            }
        }
        // Undo and Redo in the Edit menu work through the window's undo manager.
        .onAppear { store.undoManager = undoManager }
        .onChange(of: undoManager) { _, manager in store.undoManager = manager }
        // Coming back to the app on a new day brings yesterday's unfinished tasks along.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                show { store.moveUnfinishedToToday() }
                // And whatever the phone changed meanwhile.
                store.sync?.fetchNow()
            }
        }
        // Left open over midnight, the window goes on to the new day by itself.
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            show { store.startNewDay() }
        }
        // Into focus and out, as a sequence (Berna "Mode change: a sequence"), also when the
        // phone starts focus.
        .animation(reduceMotion ? nil : BernaMotion.calm, value: store.isFocusing)
        // Focus starts, here or on the phone: names being typed are kept (the fields end as on a
        // click elsewhere), the New project popup and a menu close, and the undo steps from
        // before focus go: in focus nothing is edited, also not by ⌘Z.
        .onChange(of: store.isFocusing) { _, isFocusing in
            // Focus ended on the phone: the challenge is not needed any more.
            guard isFocusing else { isEndingFocus = false; return }
            NSApp.keyWindow?.makeFirstResponder(nil)
            if store.adding == .project { store.adding = nil }
            menu.shown = nil
            undoManager?.removeAllActions()
        }
        // Reduce Motion: every change in the window cuts instead of moving.
        .transaction { if reduceMotion { $0.animation = nil } }
    }

    /// The orb band over the two columns.
    private var content: some View {
        VStack(spacing: BernaSpacing.xxl) {
            FocusBand { withAnimation(BernaMotion.standard) { isEndingFocus = true } }
            columnsLayout {
                TasksColumn(scrolls: !isNarrow)
                    .frame(width: isNarrow ? nil : tasksWidth)
                ScheduleColumn(scrolls: !isNarrow)
                    .frame(minWidth: WorktideMetrics.scheduleMinWidth, maxWidth: .infinity)
            }
            // In the gap between the columns: drag to give one of them more room.
            .overlay(alignment: .topLeading) {
                if !isNarrow {
                    ColumnResizeHandle(
                        width: Binding { tasksWidth } set: { setTasksWidth($0) },
                        defaultWidth: halfWidth
                    )
                    .frame(width: BernaSpacing.xxl)
                    .offset(x: tasksWidth)
                }
            }
            // Another day fades in as a whole; the orb above stays and steps to that day's stage.
            .id(store.day)
            .transition(slideTransition)
        }
        .padding([.horizontal, .top], BernaSpacing.xxl)
        // The columns' own scroll boxes run to the window's bottom edge.
        .padding(.bottom, isNarrow ? BernaSpacing.xxl : 0)
        // A click outside the cards clears the selected task.
        .background {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { store.selectedTaskID = nil }
        }
    }

    /// Side by side, or the schedule under the tasks in a narrow window.
    private var columnsLayout: AnyLayout {
        isNarrow
            ? AnyLayout(VStackLayout(spacing: BernaSpacing.xxl))
            : AnyLayout(HStackLayout(alignment: .top, spacing: BernaSpacing.xxl))
    }

    /// Both columns equally wide.
    private var halfWidth: CGFloat { clamped((columnsWidth - BernaSpacing.xxl) / 2) }

    /// An even split, or the user's own width kept inside what the window allows right now.
    private var tasksWidth: CGFloat {
        customTasksWidth == 0 ? halfWidth : clamped(CGFloat(customTasksWidth))
    }

    /// Near the middle the handle snaps to the even split, which then follows the window's size;
    /// anywhere else the width is the user's own.
    private func setTasksWidth(_ width: CGFloat) {
        let width = clamped(width)
        customTasksWidth = abs(width - halfWidth) <= WorktideMetrics.splitSnapDistance ? 0 : Double(width)
    }

    /// Neither column goes below its least width.
    private func clamped(_ width: CGFloat) -> CGFloat {
        let most = columnsWidth - BernaSpacing.xxl - WorktideMetrics.scheduleMinWidth
        return max(WorktideMetrics.tasksMinWidth, min(width, most))
    }

    /// - Parameter direction: Which way the columns slide in; see `slide`.
    private func show(_ direction: CGFloat = 0, _ change: () -> Void) {
        slide = direction
        withAnimation(BernaMotion.standard, change)
    }

    /// The new columns come in a short way from the side as the old ones leave to the other
    /// side, both fading (Nace, 2026-11-18: animate the switch); with no side only a fade.
    private var slideTransition: AnyTransition {
        guard slide != 0 else { return BernaTransition.fade }
        let distance = BernaSpacing.huge * slide
        return .asymmetric(
            insertion: .opacity.combined(with: .offset(x: distance)),
            removal: .opacity.combined(with: .offset(x: -distance))
        )
    }
}

/// A column's cards in their own scroll box, from the top of the first card to the window's
/// bottom, so they scroll under the column's heading (Nace, 2026-11-16). Off in a narrow window,
/// where the whole window scrolls.
struct ColumnScroll<Content: View>: View {
    let isOn: Bool
    @ViewBuilder let content: Content

    @EnvironmentObject private var store: DayStore
    /// How long the fades at the box's top and bottom are right now: none where the list is at
    /// its end, so the first and the last card are whole there.
    @State private var topFade: CGFloat = 0
    @State private var bottomFade: CGFloat = 0

    var body: some View {
        if isOn {
            GeometryReader { box in
                ScrollView {
                    content
                        .padding(.horizontal, BernaSpacing.xxl)
                        .padding(.bottom, BernaSpacing.xxl)
                        .frame(minHeight: box.size.height, alignment: .top)
                        // A click beside the cards clears the selected task, as outside the box.
                        .background {
                            Color.clear
                                .contentShape(Rectangle())
                                .onTapGesture { store.selectedTaskID = nil }
                        }
                }
                // No scroll bars: the fades at the edges already show there is more (Nace, 2026-11-17).
                .scrollIndicators(.hidden)
                // Cards fade out softly as they go under the heading and at the window's bottom
                // (Berna pattern "list under fixed content"); a fade grows with the first points
                // of scrolling away from that end.
                .onScrollGeometryChange(for: [CGFloat].self) { geometry in
                    let above = geometry.contentOffset.y + geometry.contentInsets.top
                    let below = geometry.contentSize.height + geometry.contentInsets.bottom
                        - geometry.contentOffset.y - geometry.containerSize.height
                    return [above, below].map { min(max($0, 0), BernaSpacing.xxl) }
                } action: { _, fades in
                    topFade = fades[0]
                    bottomFade = fades[1]
                }
                .mask {
                    VStack(spacing: 0) {
                        LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                            .frame(height: topFade)
                        Color.black
                        LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                            .frame(height: bottomFade)
                    }
                }
            }
            // The box is wider than the column, so the cards' shadows are not cut at its sides.
            .padding(.horizontal, -BernaSpacing.xxl)
        } else {
            content
        }
    }
}
