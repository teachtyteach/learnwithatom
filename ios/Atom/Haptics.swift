import UIKit

/// The site asks for a buzz in milliseconds. Short is a tap, long or a pattern is a celebration.
final class Haptics {
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private let notice = UINotificationFeedbackGenerator()

    func play(ms: Int, count: Int) {
        if ms == 0 { return }
        if count > 1 { notice.notificationOccurred(.success) }
        else if ms <= 10 { light.impactOccurred(intensity: 0.6) }
        else if ms <= 40 { light.impactOccurred() }
        else { medium.impactOccurred() }
    }
}
