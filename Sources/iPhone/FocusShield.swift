import BernaDesignSystem
import FamilyControls
import ManagedSettings
import SwiftUI
import UserNotifications

// Locking apps in focus (Screen Time), on since v2. Family Controls works with development
// signing; TestFlight and the App Store need Apple's approval of the Distribution entitlement.

/// Locks the chosen apps while focus is on, through Screen Time. Which apps is chosen in the
/// system's own picker and kept on this phone (the tokens belong to this device, not synced).
@MainActor
final class FocusShield: ObservableObject {
    /// The apps, categories and websites to lock.
    @Published var selection: FamilyActivitySelection {
        didSet { defaults.set(try? JSONEncoder().encode(selection), forKey: "focusSelection") }
    }
    /// Screen Time access, also when it changes in iOS Settings.
    @Published private(set) var status = AuthorizationCenter.shared.authorizationStatus
    /// The system picker is open.
    @Published var isChoosingApps = false
    /// Focus starts once the picker closes: the first "Start focus" (spec 1.4).
    var startsFocusAfterChoosing = false
    /// The picker is open for the first choice while focus already runs (started on the Mac).
    var isChoosingInFocus = false
    /// The first "Start focus" has asked for access and apps, whatever the answer: it is asked
    /// once per phone, then the lock button is the way back.
    var hasAskedForApps: Bool {
        get { defaults.bool(forKey: "hasAskedForApps") }
        set { defaults.set(newValue, forKey: "hasAskedForApps") }
    }

    private let managed = ManagedSettingsStore()
    private let defaults = UserDefaults.standard

    init() {
        selection = defaults.data(forKey: "focusSelection")
            .flatMap { try? JSONDecoder().decode(FamilyActivitySelection.self, from: $0) } ?? FamilyActivitySelection()
        AuthorizationCenter.shared.$authorizationStatus.receive(on: RunLoop.main).assign(to: &$status)
    }

    /// How many apps, categories and websites are chosen.
    var chosenCount: Int {
        selection.applicationTokens.count + selection.categoryTokens.count + selection.webDomainTokens.count
    }

    /// Focus will lock something: access is approved and something is chosen.
    var willLock: Bool { status == .approved && chosenCount > 0 }

    /// Asks for Screen Time access if the app does not have it yet. `false` when it was refused
    /// (or cannot be given, as in the simulator).
    func authorize() async -> Bool {
        let center = AuthorizationCenter.shared
        if center.authorizationStatus != .approved {
            try? await center.requestAuthorization(for: .individual)
            status = center.authorizationStatus
        }
        guard status == .approved else { return false }
        // The shield's "Back to work" reaches Worktide through a notification (asked once by iOS).
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert])
        return true
    }

    /// Focus started or ended, here or on the other device: the lock follows, and a picker still
    /// open closes, so the apps cannot be changed in focus.
    func focusChanged(_ isFocusing: Bool) {
        setLocked(isFocusing)
        if isFocusing { isChoosingApps = false }
    }

    /// Focus came from the Mac before this phone was ever asked: it asks now, once, so focus
    /// started on the Mac locks the phone too (Nace, 2026-12-11). Only in the foreground: iOS
    /// cannot ask in the background, and a failed ask would count as asked.
    func askInFocusIfNeeded() {
        guard !hasAskedForApps, !isChoosingInFocus, chosenCount == 0, status != .denied else { return }
        isChoosingInFocus = true
        Task {
            if await authorize() {
                isChoosingApps = true
            } else {
                hasAskedForApps = true
                isChoosingInFocus = false
            }
        }
    }

    /// Locks the chosen apps, or with `false` unlocks everything. In focus nothing is cleared when
    /// access does not read as approved (it can, briefly, at launch): the lock already set stays.
    func setLocked(_ isLocked: Bool) {
        guard isLocked else {
            managed.clearAllSettings()
            return
        }
        guard status == .approved else { return }
        managed.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
        managed.shield.applicationCategories = selection.categoryTokens.isEmpty ? nil : .specific(selection.categoryTokens)
        managed.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens
    }
}

/// On the root view: the system picker, for both the lock button and the first "Start focus".
/// The lock itself follows the store (`WorktidePhoneApp`), not this view.
struct FocusLock: ViewModifier {
    @EnvironmentObject private var store: DayStore
    @EnvironmentObject private var shield: FocusShield
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            .onChange(of: shield.status) { shield.setLocked(store.isFocusing) }
            .onChange(of: store.isFocusing, initial: true) { askInFocusIfNeeded() }
            .onChange(of: scenePhase) { askInFocusIfNeeded() }
            .familyActivityPicker(
                headerText: "Choose apps to lock in focus",
                footerText: "They stay locked until you end focus.",
                isPresented: $shield.isChoosingApps,
                // In focus the choice is kept as it was: apps are not unlocked by editing the list.
                // The first choice, asked in focus, is the exception.
                selection: Binding { shield.selection } set: {
                    if !store.isFocusing || shield.isChoosingInFocus { shield.selection = $0 }
                }
            )
            .onChange(of: shield.isChoosingApps) { _, isChoosing in
                guard !isChoosing else { return }
                // The first choice, made in focus: the lock applies at once.
                if shield.isChoosingInFocus {
                    shield.isChoosingInFocus = false
                    shield.hasAskedForApps = true
                    shield.setLocked(store.isFocusing)
                    return
                }
                // Closed because focus started (from the Mac): the ask did not finish, so the
                // next "Start focus" asks again.
                guard !store.isFocusing else {
                    shield.startsFocusAfterChoosing = false
                    return
                }
                shield.hasAskedForApps = true
                guard shield.startsFocusAfterChoosing else { return }
                shield.startsFocusAfterChoosing = false
                withAnimation(UIAccessibility.isReduceMotionEnabled ? nil : BernaMotion.standard) { store.startFocus() }
            }
    }

    private func askInFocusIfNeeded() {
        if store.isFocusing, scenePhase == .active { shield.askInFocusIfNeeded() }
    }
}

/// "Start focus" / "End focus". The first start on this phone asks for Screen Time access and
/// which apps to lock; focus starts whatever the answer. "End focus" goes through the challenge.
struct FocusBar: View {
    @EnvironmentObject private var store: DayStore
    @EnvironmentObject private var shield: FocusShield
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isChallenging = false
    @State private var isIntroShown = false
    /// The first "Start focus" on this phone explains the lock first (Nace, 2026-12-10).
    @AppStorage("hasSeenFocusIntro") private var hasSeenFocusIntro = false

    var body: some View {
        Button(store.isFocusing ? "End focus" : "Start focus") {
            if store.isFocusing {
                isChallenging = true
            } else if !hasSeenFocusIntro {
                isIntroShown = true
            } else {
                startFocus()
            }
        }
        .buttonStyle(.berna(store.isFocusing ? .ghost : .primary))
        .alert("Focus locks your apps", isPresented: $isIntroShown) {
            Button("Continue") {
                hasSeenFocusIntro = true
                startFocus()
            }
        } message: {
            Text("While you’re in focus, the apps you choose can’t be opened. End focus in Worktide to use them again.")
        }
        .fullScreenCover(isPresented: $isChallenging) {
            ChallengeView(onComplete: endFocus, onCancel: { isChallenging = false })
                .preferredColorScheme(.dark)
                // See-through, so the challenge can fade away over the list when it is done.
                .presentationBackground(.clear)
        }
        // Focus ended on the Mac: the challenge closes by itself.
        .onChange(of: store.isFocusing) { _, isFocusing in
            if !isFocusing { isChallenging = false }
        }
    }

    private func startFocus() {
        guard !shield.hasAskedForApps else {
            setFocus(true)
            // Phones that chose apps before the shield's notification existed are asked here.
            if shield.willLock {
                Task { _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) }
            }
            return
        }
        Task {
            if await shield.authorize(), shield.chosenCount == 0 {
                shield.startsFocusAfterChoosing = true
                shield.isChoosingApps = true
            } else {
                shield.hasAskedForApps = true
                setFocus(true)
            }
        }
    }

    private func endFocus() {
        // The challenge has already faded away: the cover goes without sliding.
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { isChallenging = false }
        setFocus(false)
    }

    private func setFocus(_ isOn: Bool) {
        withAnimation(reduceMotion ? nil : BernaMotion.standard) {
            if isOn { store.startFocus() } else { store.endFocus() }
        }
    }
}

/// The lock at the bottom left, the one place to choose the apps that lock in focus (spec 1).
struct LockButton: View {
    @EnvironmentObject private var shield: FocusShield
    @State private var isRefusedAlertShown = false

    var body: some View {
        Button {
            if shield.status == .denied { isRefusedAlertShown = true } else { askAndChoose() }
        } label: {
            // A settings icon, not a lock (Nace, 2026-12-10).
            Image(systemName: "gearshape")
                .font(BernaFont.headline)
                .foregroundStyle(BernaColor.textSecondary)
                .frame(width: BernaSize.controlMedium, height: BernaSize.controlMedium)
                .bernaFloating(in: Circle(), interactive: true)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Locked apps")
        .accessibilityValue(value)
        .alert("Screen Time is off", isPresented: $isRefusedAlertShown) {
            Button("Try Again", action: askAndChoose)
            Button("Not Now", role: .cancel) {}
        } message: {
            Text("To lock apps in focus, allow Worktide in Settings → Screen Time.")
        }
    }

    private var value: String {
        if shield.status == .denied { return "Screen Time is off" }
        return shield.chosenCount == 0 ? "None chosen" : "\(shield.chosenCount) chosen"
    }

    private func askAndChoose() {
        Task {
            if await shield.authorize() {
                shield.isChoosingApps = true
            } else if shield.status != .denied {
                // Asking failed without an answer (an error): the same way to Settings.
                isRefusedAlertShown = true
            }
        }
    }
}
