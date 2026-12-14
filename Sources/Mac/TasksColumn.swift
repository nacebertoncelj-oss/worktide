import BernaDesignSystem
import SwiftUI

/// Every task of the day, by project, with the ones on their own under "Others" among them.
/// Projects are optional. Everything is added, renamed and reordered in place.
struct TasksColumn: View {
    /// The cards scroll in their own box under the heading.
    let scrolls: Bool
    @EnvironmentObject private var store: DayStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var groupDrag = GroupDrag()

    /// What is for editing leaves first going into focus and comes back last (Berna sequence).
    private var controlsMotion: Animation? {
        FocusSequence.controls(isFocusing: store.isFocusing, reduceMotion: reduceMotion)
    }

    /// The cards, top to bottom: the projects, with "Others" (the tasks on their own) at its place
    /// among them, as on the phone. A project whose tasks are all done leaves the list; one with no
    /// task today stays, ready for new ones. "Others" shows while it has tasks left or its field is
    /// open. In focus only cards with tasks left.
    private var cards: [Project?] {
        store.shownGroups(addingToOthers: store.adding == .task(nil)).map { id in
            store.projects.first { $0.id == id }
        }
    }

    /// Every task of the day is done.
    private var isAllDone: Bool {
        !store.dayTasks.isEmpty && store.dayTasks.allSatisfy(\.isDone)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BernaSpacing.sm) {
            HStack {
                Text("Tasks")
                    .font(BernaFont.footnoteStrong)
                    .foregroundStyle(BernaColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                // Focus is not the time for new projects.
                if !store.isFocusing {
                    Button { withAnimation(BernaMotion.standard) { store.adding = .project } } label: {
                        Label("New project", systemImage: "plus")
                    }
                    .buttonStyle(.berna(.secondary, size: .compact))
                    .help("New project (⇧⌘N)")
                    .transition(.opacity.animation(controlsMotion))
                }
            }
            // As tall as the Schedule heading, so the two cards start level.
            .frame(minHeight: BernaSize.controlCompact)
            .padding(.horizontal, BernaSpacing.xs)

            ColumnScroll(isOn: scrolls) {
                VStack(alignment: .leading, spacing: BernaSpacing.sm) {
                    if store.isLoading {
                        LoadingCard()
                            .transition(BernaTransition.fade)
                    } else {
                        if store.content.hasExamples, !store.isFocusing {
                            ExamplesNotice()
                                .transition(BernaTransition.fade.animation(controlsMotion))
                        }

                        if isAllDone {
                            Text("All done for today")
                                .font(BernaFont.footnote)
                                .foregroundStyle(BernaColor.textSecondary)
                                .padding(.horizontal, BernaSpacing.xs)
                                .transition(BernaTransition.fade)
                        }

                        // With ⌘N and no task selected a new task goes to "Others".
                        ForEach(Array(cards.enumerated()), id: \.element?.id) { index, project in
                            TaskListCard(project: project)
                                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(GroupDrag.space)) } action: {
                                    groupDrag.frames[project?.id] = $0
                                }
                                .animation(
                                    FocusSequence.card(index, isFocusing: store.isFocusing, reduceMotion: reduceMotion),
                                    value: store.isFocusing
                                )
                                .transition(BernaTransition.fade.animation(controlsMotion))
                        }
                    }

                    if !store.isFocusing {
                        Text("Drag a task onto the schedule to give it a time.")
                            .font(BernaFont.caption)
                            .foregroundStyle(BernaColor.textSecondary)
                            .padding(.horizontal, BernaSpacing.xs)
                            .transition(.opacity.animation(controlsMotion))
                    }
                }
                // A project's heading is dragged to move it up or down among the cards.
                .coordinateSpace(.named(GroupDrag.space))
                .environmentObject(groupDrag)
            }
        }
    }
}

/// The task list while the plan is still coming from iCloud.
private struct LoadingCard: View {
    var body: some View {
        WorktideCard(padding: WorktideMetrics.rowInset) {
            VStack(spacing: 0) {
                ForEach([0.7, 0.45, 0.6], id: \.self) { share in
                    HStack(spacing: BernaSpacing.sm) {
                        BernaSkeleton(.circle, height: WorktideMetrics.check)
                            .frame(width: BernaSize.icon)
                        BernaSkeleton()
                            .containerRelativeFrame(.horizontal) { width, _ in width * share }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, WorktideMetrics.rowPadding)
                    .frame(minHeight: WorktideMetrics.row)
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Loading tasks")
    }
}

/// Shown while the example data is there: one click starts an empty plan.
private struct ExamplesNotice: View {
    @EnvironmentObject private var store: DayStore

    var body: some View {
        WorktideCard(padding: BernaSpacing.md) {
            HStack(spacing: BernaSpacing.sm) {
                VStack(alignment: .leading, spacing: BernaSpacing.xxs) {
                    Text("These are examples")
                        .font(BernaFont.footnoteStrong)
                        .foregroundStyle(BernaColor.textPrimary)
                    Text("Clear them when you are ready to plan your own day.")
                        .font(BernaFont.caption)
                        .foregroundStyle(BernaColor.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Button("Keep") { withAnimation(BernaMotion.standard) { store.keepExamples() } }
                    .buttonStyle(.berna(.ghost, size: .compact))
                Button("Clear examples") { withAnimation(BernaMotion.standard) { store.clearExamples() } }
                    .buttonStyle(.berna(.secondary, size: .compact))
            }
        }
    }
}
