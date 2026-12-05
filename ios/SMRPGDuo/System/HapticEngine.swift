import CoreHaptics
import UIKit

/// Plays Super Mario RPG companion haptics using CoreHaptics (with UIImpactFeedbackGenerator fallback).
final class HapticEngine {
    private var engine: CHHapticEngine?
    private let supportsHaptics: Bool
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)

    init() {
        supportsHaptics = CHHapticEngine.capabilitiesForHardware().supportsHaptics
        if supportsHaptics {
            createEngine()
        }
    }

    private func createEngine() {
        do {
            let e = try CHHapticEngine()
            e.playsHapticsOnly = true
            e.resetHandler = { [weak self] in
                try? self?.engine?.start()
            }
            e.stoppedHandler = { _ in }
            try e.start()
            engine = e
        } catch {
            engine = nil
        }
    }

    func play(_ haptic: SMRPGHaptic) {
        guard haptic != .none else { return }
        guard supportsHaptics, let engine else {
            playFallback(haptic)
            return
        }

        let events: [CHHapticEvent]
        switch haptic {
        case .none:
            return
        case .tick:
            events = [transient(time: 0, intensity: 0.4, sharpness: 0.8)]
        case .click:
            events = [transient(time: 0, intensity: 0.65, sharpness: 0.7)]
        case .win:
            events = [
                transient(time: 0, intensity: 0.75, sharpness: 0.65),
                transient(time: 0.09, intensity: 0.95, sharpness: 0.85)
            ]
        case .hit:
            events = [transient(time: 0, intensity: 0.9, sharpness: 0.5)]
        case .encounter:
            events = [
                continuous(time: 0, duration: 0.06, intensity: 0.35, sharpness: 0.5),
                continuous(time: 0.09, duration: 0.11, intensity: 0.75, sharpness: 0.75)
            ]
        case .timedHit:
            events = [transient(time: 0, intensity: 1.0, sharpness: 0.95)]
        case .levelUp:
            events = [
                continuous(time: 0, duration: 0.04, intensity: 0.4, sharpness: 0.55),
                continuous(time: 0.10, duration: 0.04, intensity: 0.65, sharpness: 0.75),
                continuous(time: 0.20, duration: 0.09, intensity: 0.95, sharpness: 0.95)
            ]
        @unknown default:
            return
        }

        do {
            try engine.start()
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            playFallback(haptic)
        }
    }

    private func transient(time: TimeInterval, intensity: Float, sharpness: Float) -> CHHapticEvent {
        CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
            ],
            relativeTime: time
        )
    }

    private func continuous(time: TimeInterval, duration: TimeInterval, intensity: Float, sharpness: Float) -> CHHapticEvent {
        CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
            ],
            relativeTime: time,
            duration: duration
        )
    }

    private func playFallback(_ haptic: SMRPGHaptic) {
        switch haptic {
        case .tick: lightImpact.impactOccurred()
        case .click, .win, .timedHit: mediumImpact.impactOccurred()
        default: heavyImpact.impactOccurred()
        }
    }
}
