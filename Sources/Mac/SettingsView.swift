import BernaDesignSystem
import SwiftUI

/// The Settings window (⌘,).
struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    /// Temporary (Nace, 2026-12-11): which "new project" button the Tasks heading has.
    @AppStorage("trialPlusButton") private var trialPlusButton = false
    @AppStorage("trialBand") private var trialBand = LightTrial.Band.current
    @AppStorage("trialAddTask") private var trialAddTask = LightTrial.AddTask.current
    @AppStorage("trialRowMenu") private var trialRowMenu = LightTrial.RowMenu.current
    @AppStorage("trialCardEdge") private var trialCardEdge = LightTrial.CardEdge.current
    @AppStorage("trialGrips") private var trialGrips = LightTrial.Grips.always

    private let lengths: [Double] = [0.5, 1, 1.5, 2]

    var body: some View {
        VStack(spacing: BernaSpacing.xl) {
            BernaSection("Day", footer: "The schedule shows these hours. A task outside them still shows.") {
                BernaRow("Day starts") {
                    hourPicker("Day starts", selection: $settings.dayStart, range: 5 ... settings.dayEnd - 1)
                }
                BernaRow("Day ends") {
                    hourPicker("Day ends", selection: $settings.dayEnd, range: settings.dayStart + 1 ... 23)
                }
                BernaRow("New task length") {
                    Picker("New task length", selection: $settings.defaultTaskLength) {
                        ForEach(lengths, id: \.self) { length in
                            Text(length < 1 ? "30 min" : "\(length.formatted()) h").tag(length)
                        }
                    }
                    .labelsHidden()
                    .fixedSize()
                }
                BernaRow("Unfinished tasks", subtitle: "When a new day starts") {
                    Picker("Unfinished tasks", selection: $settings.movesUnfinishedToToday) {
                        Text("Move to today").tag(true)
                        Text("Stay on their day").tag(false)
                    }
                    .labelsHidden()
                    .fixedSize()
                }
            }

            // Temporary: to choose between the two buttons, then this goes.
            BernaSection("Trial") {
                BernaRow("New project button") {
                    Picker("New project button", selection: $trialPlusButton) {
                        Text("Button").tag(false)
                        Text("Round +").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .fixedSize()
                }
            }

            // Temporary: the light look's options, to choose from (Nace, 2026-12-11).
            BernaSection("Trial: light look", footer: "Orb band, card edge and backdrop change in the light look only.") {
                trialRow("Orb band", $trialBand)
                trialRow("Card edge", $trialCardEdge)
                trialRow("Add task", $trialAddTask)
                trialRow("Project menu", $trialRowMenu)
                trialRow("Drag grips", $trialGrips)
            }

            BernaSection("Appearance") {
                BernaRow("Appearance") {
                    Picker("Appearance", selection: $settings.appearance) {
                        ForEach(AppSettings.Appearance.allCases) { appearance in
                            Text(appearance.rawValue.capitalized).tag(appearance)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .fixedSize()
                }
            }
        }
        .padding(BernaSpacing.xxl)
        .frame(width: WorktideMetrics.settingsWidth)
        .bernaScreenBackground(grouped: true)
    }

    private func trialRow<Option: Hashable & Identifiable & RawRepresentable & CaseIterable>(
        _ title: String, _ selection: Binding<Option>
    ) -> some View where Option.RawValue == String, Option.AllCases: RandomAccessCollection {
        BernaRow(title) {
            Picker(title, selection: selection) {
                ForEach(Option.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
        }
    }

    private func hourPicker(_ title: String, selection: Binding<Double>, range: ClosedRange<Double>) -> some View {
        Picker(title, selection: selection) {
            ForEach(Array(stride(from: range.lowerBound, through: range.upperBound, by: 1)), id: \.self) { hour in
                Text(DayPlan.timeLabel(hour)).tag(hour)
            }
        }
        .labelsHidden()
        .fixedSize()
    }
}
