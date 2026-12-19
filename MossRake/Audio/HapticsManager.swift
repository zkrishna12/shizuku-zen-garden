import CoreHaptics
import UIKit

final class HapticsManager {
    static let shared = HapticsManager()

    private var engine: CHHapticEngine?
    private let softImpact = UIImpactFeedbackGenerator(style: .soft)
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let selectionGen = UISelectionFeedbackGenerator()
    private var lastRakeTick: TimeInterval = 0

    var isEnabled: Bool = true

    private init() {
        prepareEngine()
        softImpact.prepare()
        lightImpact.prepare()
        selectionGen.prepare()
    }

    private func prepareEngine() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            engine = try CHHapticEngine()
            engine?.isAutoShutdownEnabled = true
            try engine?.start()
        } catch {
            engine = nil
        }
    }

    func playToolSelect() {
        guard isEnabled else { return }
        selectionGen.selectionChanged()
    }

    func playRakeGrain(speed: CGFloat) {
        guard isEnabled else { return }
        let now = CACurrentMediaTime()
        let interval = max(0.032, 0.085 - Double(min(1.0, speed / 900.0)) * 0.05)
        guard now - lastRakeTick >= interval else { return }
        lastRakeTick = now

        let intensity = min(0.55, max(0.14, Float(speed / 950.0) * 0.55))
        if let engine = engine, CHHapticEngine.capabilitiesForHardware().supportsHaptics {
            let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.25)
            let power = CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity)
            let event = CHHapticEvent(eventType: .hapticTransient, parameters: [power, sharpness], relativeTime: 0)
            do {
                let pattern = try CHHapticPattern(events: [event], parameters: [])
                let player = try engine.makePlayer(with: pattern)
                try player.start(atTime: 0)
                return
            } catch {
                // Fall back to UIImpactFeedbackGenerator
            }
        }
        softImpact.impactOccurred(intensity: CGFloat(intensity))
    }

    func playStonePlace() {
        guard isEnabled else { return }
        softImpact.impactOccurred(intensity: 0.68)
    }

    func playMossPlace() {
        guard isEnabled else { return }
        lightImpact.impactOccurred(intensity: 0.35)
    }

    func playRipple() {
        guard isEnabled else { return }
        softImpact.impactOccurred(intensity: 0.32)
    }
}
