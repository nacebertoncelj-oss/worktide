import BernaDesignSystem
import SwiftUI

/// A project's name (double-click to rename) and its menu, or "Others", quiet as if disabled
/// (as on the phone), which only moves. The heading is dragged to move the card up or down.
struct ProjectHeader: View {
    let project: Project?
    @Binding var isConfirmingDelete: Bool

    @EnvironmentObject private var store: DayStore
    @EnvironmentObject private var groupDrag: GroupDrag

    var body: some View {
        HStack(alignment: .center, spacing: BernaSpacing.sm) {
            if let project, store.editingProjectID == project.id {
                BernaRenameField(project.name, placeholder: "Project name", font: BernaFont.footnoteStrong) {
                    store.renameProject(project.id, to: $0)
                } onEnd: {
                    store.editingProjectID = nil
                }
            } else {
                Text(project?.name ?? "Others")
                    .font(BernaFont.footnoteStrong)
                    .bernaColorFade(
                        store.isFocusing,
                        normal: project == nil ? BernaColor.iconSubtle : BernaColor.textPrimary,
                        muted: project == nil ? BernaColor.iconSubtle : BernaColor.textSecondary
                    )
                    .lineLimit(1)
                    .onTapGesture(count: 2) {
                        if let project, !store.isFocusing { store.editingProjectID = project.id }
                    }
                    .help(project == nil ? "Drag to move" : "Double-click to rename, drag to move")
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: BernaSpacing.sm)
            }

            // The project's menu, always there (Nace, 2026-11-17: in place of the "done" count).
            BernaRowMenu { menuItems }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .help(project == nil ? "Others options" : "Project options")
                // Not in focus: the list is then only ticked off.
                .opacity(store.isFocusing ? 0 : 1)
                .allowsHitTesting(!store.isFocusing)
        }
        .padding(.horizontal, WorktideMetrics.rowPadding)
        .frame(minHeight: WorktideMetrics.row)
        .contentShape(Rectangle())
        .gesture(dragToMove, isEnabled: !store.isFocusing)
        .bernaContextMenu {
            guard !store.isFocusing else { return [] }
            let up = store.neighbourGroup(of: project?.id, -1), down = store.neighbourGroup(of: project?.id, 1)
            let moves: [BernaMenuEntry] = [
                .button("Move Up", disabled: up == nil) { if let up { store.moveGroup(project?.id, to: up) } },
                .button("Move Down", disabled: down == nil) { if let down { store.moveGroup(project?.id, to: down) } },
            ]
            guard let project else { return moves }
            return [.button("Rename") { store.editingProjectID = project.id }] + moves + [
                .divider,
                .button("Delete Project", destructive: true) {
                    if store.taskCount(in: project.id) == 0 { store.deleteProject(project.id) } else { isConfirmingDelete = true }
                },
            ]
        }
    }

    /// Past the next card on screen, "Others" included: hidden projects (all done) do not count.
    @ViewBuilder
    private var menuItems: some View {
        let up = store.neighbourGroup(of: project?.id, -1), down = store.neighbourGroup(of: project?.id, 1)
        if let project {
            Button("Rename") { store.editingProjectID = project.id }
        }
        Button("Move Up") { if let up { change { store.moveGroup(project?.id, to: up) } } }
            .disabled(up == nil)
        Button("Move Down") { if let down { change { store.moveGroup(project?.id, to: down) } } }
            .disabled(down == nil)
        if let project {
            Divider()
            Button("Delete Project", role: .destructive) {
                // An empty project goes at once; one with tasks asks first.
                if store.taskCount(in: project.id) == 0 {
                    change { store.deleteProject(project.id) }
                } else {
                    isConfirmingDelete = true
                }
            }
        }
    }

    /// The card follows the pointer: over another card, it takes that card's place.
    private var dragToMove: some Gesture {
        DragGesture(coordinateSpace: .named(GroupDrag.space))
            .onChanged { value in
                guard let target = groupDrag.card(at: value.location), target != project?.id else { return }
                change { store.moveGroup(project?.id, to: target) }
            }
    }

    private func change(_ action: () -> Void) {
        withAnimation(BernaMotion.standard, action)
    }
}

/// Where each card is while a heading is dragged.
final class GroupDrag: ObservableObject {
    static let space = "tasksColumn"
    /// Not published: only read while dragging.
    var frames: [Project.ID?: CGRect] = [:]

    /// The card under the pointer; `.none` between cards.
    func card(at point: CGPoint) -> Project.ID?? {
        frames.first { $0.value.contains(point) }.map(\.key)
    }
}
