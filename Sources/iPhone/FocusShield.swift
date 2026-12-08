import BernaDesignSystem
import SwiftUI

// Locking apps in focus (Screen Time) is built but switched off for the first App Store version:
// Apple has to approve Family Controls for distribution first (Nace, 2026-11-13). To switch it
// on, set SCREEN_TIME and the family-controls entitlement in project.yml (both are there,
// commented out).

#if SCREEN_TIME
import FamilyControls
import ManagedSettings

/// Locks the chosen apps while focus is on, through Screen Time. Which apps is chosen once, in
/// the system's own picker, and kept on this phone.
@MainActor
final class FocusShield: ObservableObject {
    /// The apps, categories and websites to lock.
    @Published var selection: FamilyActivitySelection {
        didSet { defaults.set(try? JSONEncoder().encode(selection), forKey: "focusSelection") }
    }

    private let managed = ManagedSettingsStore()
    private let defaults = UserDefaults.standard

    init() {
        selection = defaults.data(forKey: "focusSelection")
            .flatMap { try? JSONDecoder().decode(FamilyActivitySelection.self, from: $0) } ?? FamilyActivitySelection()
    }

    var hasSelection: Bool {
        !(selection.applicationTokens.isEmpty && selection.categoryTokens.isEmpty && selection.webDomainTokens.isEmpty)
    }

    /// Asks for Screen Time access if the app does not have it yet. `false` when it was refused.
    func authorize() async -> Bool {
        let center = AuthorizationCenter.shared
        if center.authorizationStatus == .approved { return true }
        try? await center.requestAuthorization(for: .individual)
        return center.authorizationStatus == .approved
    }

    /// Locks the chosen apps, or with `false` unlocks everything.
    func setLocked(_ isLocked: Bool) {
        guard isLocked, AuthorizationCenter.shared.authorizationStatus == .approved else {
            managed.clearAllSettings()
            return
        }
        managed.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
        managed.shield.applicationCategories = selection.categoryTokens.isEmpty ? nil : .specific(selection.categoryTokens)
        managed.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens
    }
}

/// On the root view: the lock follows the focus state, so it also works when the Mac starts focus.
struct FocusLock: ViewModifier {
    @EnvironmentObject private var store: DayStore
    @StateObject private var shield = FocusShield()

    func body(content: Content) -> some View {
        content
            .environmentObject(shield)
            .onChange(of: store.isFocusing, initial: true) { _, isFocusing in
                shield.setLocked(isFocusing)
            }
            .onChange(of: shield.selection) { shield.setLocked(store.isFocusing) }
    }
}

/// "Start focus" / "End focus", and beside it the choice of apps to lock. The first start asks
/// for Screen Time access and which apps to lock; focus starts either way.
struct FocusBar: View {
    @EnvironmentObject private var store: DayStore
    @EnvironmentObject private var shield: FocusShield
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isChoosingApps = false
    /// Focus starts once the apps to lock are chosen.
    @State private var startsFocusAfterChoosing = false

    var body: some View {
        HStack(spacing: BernaSpacing.sm) {
            Button(store.isFocusing ? "End focus" : "Start focus") {
                if store.isFocusing { setFocus(false) } else { startFocus() }
            }
            .buttonStyle(.berna(store.isFocusing ? .ghost : .primary))

            if !store.isFocusing {
                BernaIconButton(systemImage: "lock.app.dashed", label: "Apps to lock in focus", variant: .plain) {
                    Task { if await shield.authorize() { isChoosingApps = true } }
                }
            }
        }
        .familyActivityPicker(isPresented: $isChoosingApps, selection: $shield.selection)
        .onChange(of: isChoosingApps) { _, isChoosing in
            guard !isChoosing, startsFocusAfterChoosing else { return }
            startsFocusAfterChoosing = false
            setFocus(true)
        }
    }

    private func startFocus() {
        Task {
            if await shield.authorize(), !shield.hasSelection {
                startsFocusAfterChoosing = true
                isChoosingApps = true
            } else {
                setFocus(true)
            }
        }
    }

    private func setFocus(_ isOn: Bool) {
        withAnimation(reduceMotion ? nil : BernaMotion.standard) {
            if isOn { store.startFocus() } else { store.endFocus() }
        }
    }
}

#else

/// Without Screen Time there is nothing to lock.
struct FocusLock: ViewModifier {
    func body(content: Content) -> some View { content }
}

/// "Start focus" / "End focus".
struct FocusBar: View {
    @EnvironmentObject private var store: DayStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(store.isFocusing ? "End focus" : "Start focus") {
            withAnimation(reduceMotion ? nil : BernaMotion.standard) {
                if store.isFocusing { store.endFocus() } else { store.startFocus() }
            }
        }
        .buttonStyle(.berna(store.isFocusing ? .ghost : .primary))
    }
}

#endif
