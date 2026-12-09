//
//  ControllerStateManager.swift
//  DualSenseRemote
//
//  Aggregates input state from touch zones and sends UDP packets at 60-120 Hz.
//

import Foundation
import Combine

final class ControllerStateManager: ObservableObject {
    // Input state
    @Published var leftStickX: Int16 = 0
    @Published var leftStickY: Int16 = 0
    @Published var rightStickX: Int16 = 0
    @Published var rightStickY: Int16 = 0
    @Published var leftTrigger: UInt8 = 0
    @Published var rightTrigger: UInt8 = 0
    @Published var buttons: UInt32 = 0
    @Published var batteryLevel: UInt8 = 100

    // Debug
    @Published var sequence: UInt32 = 0
    @Published var sendRate: Double = 0
    @Published var lastSendLatency: Double = 0

    private var sendTimer: Timer?
    private var lastSendTime: CFAbsoluteTime = 0
    private var sendCount = 0
    private var rateCalcTime: CFAbsoluteTime = 0
    private weak var network: UDPClient?
    private var packet = InputPacket()

    // Button bit positions (matching Protocol.md)
    private enum ButtonBit: UInt32 {
        case cross = 0, circle = 1, square = 2, triangle = 3
        case l1 = 4, r1 = 5, l2Digital = 6, r2Digital = 7
        case dpadUp = 8, dpadDown = 9, dpadLeft = 10, dpadRight = 11
        case l3 = 16, r3 = 17
        case options = 18, create = 19, ps = 20, touchpad = 21, mute = 22
    }

    func startSending(to network: UDPClient) {
        self.network = network
        rateCalcTime = CFAbsoluteTimeGetCurrent()

        // Send at 120 Hz (8.33ms interval)
        sendTimer = Timer.scheduledTimer(withTimeInterval: 1.0/120.0, repeats: true) { [weak self] _ in
            self?.sendPacket()
        }
        // Ensure timer fires even during scroll/touch
        RunLoop.main.add(sendTimer!, forMode: .common)
    }

    func stopSending() {
        sendTimer?.invalidate()
        sendTimer = nil
    }

    // MARK: - Input Updates

    func updateLeftStick(_ x: Int16, _ y: Int16) {
        leftStickX = x
        leftStickY = y
    }

    func updateRightStick(_ x: Int16, _ y: Int16) {
        rightStickX = x
        rightStickY = y
    }

    func updateTrigger(_ trigger: Trigger, _ value: UInt8) {
        switch trigger {
        case .L2:
            leftTrigger = value
            // Also set digital button when past threshold
            setButton(.l2Digital, value > 128)
        case .R2:
            rightTrigger = value
            setButton(.r2Digital, value > 128)
        }
    }

    func setFaceButton(_ button: FaceButton, _ pressed: Bool) {
        let bit: ButtonBit
        switch button {
        case .cross: bit = .cross
        case .circle: bit = .circle
        case .square: bit = .square
        case .triangle: bit = .triangle
        }
        setButton(bit, pressed)
    }

    func setShoulder(_ shoulder: Shoulder, _ pressed: Bool) {
        let bit: ButtonBit = shoulder == .L1 ? .l1 : .r1
        setButton(bit, pressed)
    }

    func setDPad(_ direction: DPadDirection, _ pressed: Bool) {
        let bit: ButtonBit
        switch direction {
        case .up: bit = .dpadUp
        case .down: bit = .dpadDown
        case .left: bit = .dpadLeft
        case .right: bit = .dpadRight
        }
        setButton(bit, pressed)
    }

    func setSystemButton(_ button: SystemButton, _ pressed: Bool) {
        let bit: ButtonBit
        switch button {
        case .options: bit = .options
        case .create: bit = .create
        case .ps: bit = .ps
        }
        setButton(bit, pressed)
    }

    func setStickPress(_ stick: Stick, _ pressed: Bool) {
        let bit: ButtonBit = stick == .left ? .l3 : .r3
        setButton(bit, pressed)
    }

    private func setButton(_ bit: ButtonBit, _ pressed: Bool) {
        if pressed {
            buttons |= (1 << bit.rawValue)
        } else {
            buttons &= ~(1 << bit.rawValue)
        }
    }

    // MARK: - Packet Sending

    private func sendPacket() {
        let startTime = CFAbsoluteTimeGetCurrent()

        // Update battery periodically
        updateBatteryIfNeeded()

        // Populate packet
        packet.buttons = buttons
        packet.lx = leftStickX
        packet.ly = leftStickY
        packet.rx = rightStickX
        packet.ry = rightStickY
        packet.lt = leftTrigger
        packet.rt = rightTrigger
        packet.battery = batteryLevel

        // Send
        network?.send(packet)

        // Debug metrics
        let latency = (CFAbsoluteTimeGetCurrent() - startTime) * 1000
        lastSendLatency = latency
        sequence = packet.sequence
        sendCount += 1

        // Calculate send rate every second
        let now = CFAbsoluteTimeGetCurrent()
        if now - rateCalcTime >= 1.0 {
            sendRate = Double(sendCount) / (now - rateCalcTime)
            sendCount = 0
            rateCalcTime = now
        }
    }

    private func updateBatteryIfNeeded() {
        // Update battery level from system (throttled)
        let newLevel = UInt8(UIDevice.current.batteryLevel * 100)
        if newLevel != batteryLevel && newLevel > 0 {
            batteryLevel = newLevel
        }
    }
}

// MARK: - Helper Enums

enum Trigger { case L2, R2 }
enum Shoulder { case L1, R1 }
enum Stick { case left, right }