//
//  HapticEngine.swift
//  DualSenseRemote
//
//  Core Haptics wrapper for tactile feedback matching DualSense feel.
//

import CoreHaptics
import UIKit

final class HapticEngine: ObservableObject {
    static let shared = HapticEngine()

    private var engine: CHHapticEngine?
    private var continuousPlayer: CHHapticAdvancedPatternPlayer?
    private let engineQueue = DispatchQueue(label: "haptic.engine.queue", qos: .userInteractive)

    private init() {
        prepareEngine()
    }

    private func prepareEngine() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            print("[Haptics] Device does not support Core Haptics")
            return
        }

        do {
            engine = try CHHapticEngine()
            engine?.stoppedHandler = { [weak self] reason in
                print("[Haptics] Engine stopped: \(reason)")
                self?.restartEngine()
            }
            engine?.resetHandler = { [weak self] in
                print("[Haptics] Engine reset")
                self?.restartEngine()
            }
            try engine?.start()
            print("[Haptics] Engine started successfully")
        } catch {
            print("[Haptics] Failed to start engine: \(error)")
        }
    }

    private func restartEngine() {
        engineQueue.async { [weak self] in
            do {
                try self?.engine?.start()
            } catch {
                print("[Haptics] Failed to restart: \(error)")
            }
        }
    }

    // MARK: - Public Haptic Events

    /// Light tap - for face buttons, shoulder buttons
    func lightImpact() {
        playTransient(intensity: 0.5, sharpness: 0.8)
    }

    /// Medium impact - for D-pad, stick press
    func mediumImpact() {
        playTransient(intensity: 0.7, sharpness: 0.6)
    }

    /// Heavy impact - for PS button, strong confirmation
    func heavyImpact() {
        playTransient(intensity: 1.0, sharpness: 0.4)
    }

    /// Selection changed - for stick activation/deactivation
    func selectionChanged() {
        playTransient(intensity: 0.3, sharpness: 1.0)
    }

    /// Trigger press - continuous haptic simulating adaptive trigger resistance
    func triggerPress(value: Float) {
        let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: value)
        let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3)
        let event = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [intensity, sharpness],
            relativeTime: 0,
            duration: 0.1
        )
        playPattern([event])
    }

    /// Stick movement - subtle feedback proportional to deflection
    func stickMove(distance: Float) {
        let intensity = min(0.4, distance * 0.5)
        playTransient(intensity: intensity, sharpness: 0.7)
    }

    /// Stick press (L3/R3) - distinct click
    func stickPress() {
        playTransient(intensity: 0.8, sharpness: 0.9)
    }

    /// Connection established - success pattern
    func connectionSuccess() {
        let events = [
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.8)
            ], relativeTime: 0),
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.8),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.6)
            ], relativeTime: 0.08),
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.4)
            ], relativeTime: 0.16)
        ]
        playPattern(events)
    }

    /// Connection lost - warning pattern
    func connectionLost() {
        let events = [
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.8),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3)
            ], relativeTime: 0),
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.6),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.2)
            ], relativeTime: 0.12),
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.4),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.1)
            ], relativeTime: 0.24)
        ]
        playPattern(events)
    }

    // MARK: - Private Helpers

    private func playTransient(intensity: Float, sharpness: Float) {
        let event = CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness)
            ],
            relativeTime: 0
        )
        playPattern([event])
    }

    private func playPattern(_ events: [CHHapticEvent]) {
        guard let engine = engine else { return }

        engineQueue.async { [weak self] in
            do {
                let pattern = try CHHapticPattern(events: events, parameters: [])
                let player = try engine.makePlayer(with: pattern)
                try player.start(atTime: CHHapticTimeImmediate)
            } catch {
                print("[Haptics] Play error: \(error)")
                // Try to restart engine on failure
                self?.restartEngine()
            }
        }
    }
}