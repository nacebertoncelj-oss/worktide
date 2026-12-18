import BernaDesignSystem
import SwiftUI

/// A project's name over its tasks. Press and hold for its menu.
struct ProjectHeading: View {
    let project: Project?
    let group: TaskGroup

    @EnvironmentObject private var store: DayStore
    @EnvironmentObject private var list: TodayList
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var name: String { project?.name ?? "Others" }

    var body: some View {
        HStack(spacing: BernaSpacing.sm) {
            Text(name)
                .font(BernaFont.headline)
                // One size in and out of focus: a changing size moved the name apart from its card
                // on the way into focus; only the colour quietens. "Others" is quiet throughout,
                // as if disabled (Nace, 2026-12-10: as in Reminders).
                .bernaColorFade(
                    store.isFocusing,
                    normal: project == nil ? BernaColor.iconSubtle : BernaColor.textPrimary,
                    muted: project == nil ? BernaColor.iconSubtle : BernaColor.textSecondary
                )
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
        }
        .padding(.vertical, BernaSpacing.xs)
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: BernaRadius.md, style: .continuous))
        // The system menu (Nace, 2026-12-08, to try): our own press lost to the list's scrolling.
        // Also the VoiceOver way to these actions.
        .contextMenu {
            // Grey icons: a project's menu is a secondary thing (Nace, 2026-12-08).
            if !store.isFocusing {
                if let project { menu(for: project).tint(BernaColor.textSecondary) } else { othersMenu.tint(BernaColor.textSecondary) }
            }
        }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(TodayList.space)) } action: {
            list.frames[.header(group)] = $0
        }
        .onDisappear { list.frames[.header(group)] = nil }
    }

    @ViewBuilder
    private func menu(for project: Project) -> some View {
        // Past the next group on screen, "Others" included: hidden projects (all done) do not count.
        let up = store.neighbourGroup(of: project.id, -1), down = store.neighbourGroup(of: project.id, 1)
        Button("Rename", systemImage: "pencil") {
            list.projectName = project.name
            list.naming = (project.id, true)
        }
        Button("Move Up", systemImage: "arrow.up") {
            if let up { withAnimation(motion) { store.moveGroup(project.id, to: up) } }
        }
        .disabled(up == nil)
        Button("Move Down", systemImage: "arrow.down") {
            if let down { withAnimation(motion) { store.moveGroup(project.id, to: down) } }
        }
        .disabled(down == nil)
        Divider()
        Button("Delete Project", systemImage: "trash", role: .destructive) {
            // A project with tasks is asked about first: they go with it, on every day.
            if store.taskCount(in: project.id) > 0 {
                list.deleting = project
            } else {
                withAnimation(motion) { store.deleteProject(project.id) }
            }
        }
    }

    /// "Others" only moves: it cannot be renamed or deleted.
    @ViewBuilder
    private var othersMenu: some View {
        let up = store.neighbourGroup(of: nil, -1), down = store.neighbourGroup(of: nil, 1)
        Button("Move Up", systemImage: "arrow.up") {
            if let up { withAnimation(motion) { store.moveGroup(nil, to: up) } }
        }
        .disabled(up == nil)
        Button("Move Down", systemImage: "arrow.down") {
            if let down { withAnimation(motion) { store.moveGroup(nil, to: down) } }
        }
        .disabled(down == nil)
    }

    private var motion: Animation? { reduceMotion ? nil : BernaMotion.standard }
}
