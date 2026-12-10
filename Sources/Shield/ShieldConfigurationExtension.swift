import BernaDesignSystem
import ManagedSettings
import ManagedSettingsUI
import SwiftUI
import UIKit

/// The screen iOS draws over a locked app in focus: it says why the app is locked and where focus
/// ends. iOS owns the layout; we set the icon, texts and colours. Its button cannot open
/// Worktide; `ShieldActionExtension` posts a notification that does (as in Still Focused).
final class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    override func configuration(shielding application: Application) -> ShieldConfiguration {
        focusShield
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        focusShield
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        focusShield
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        focusShield
    }

    private var focusShield: ShieldConfiguration {
        ShieldConfiguration(
            backgroundBlurStyle: .systemUltraThinMaterialDark,
            backgroundColor: dark(BernaColor.background),
            icon: UIImage(named: "LaunchLogo"),
            title: .init(text: "You’re in focus", color: dark(BernaColor.textPrimary)),
            subtitle: .init(text: "Open Worktide to end it.", color: dark(BernaColor.textSecondary)),
            primaryButtonLabel: .init(text: "Back to work", color: dark(BernaColor.textOnInverse)),
            primaryButtonBackgroundColor: dark(BernaColor.inverse)
        )
    }

    /// Berna colours resolve per interface style; the phone app is dark only.
    private func dark(_ color: Color) -> UIColor {
        UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark))
    }
}
