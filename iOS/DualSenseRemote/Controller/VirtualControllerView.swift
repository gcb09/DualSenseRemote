//
//  VirtualControllerView.swift
//  DualSenseRemote
//
//  Main controller layout composing all touch zones.
//

import SwiftUI
import CoreHaptics

struct VirtualControllerView: View {
    @StateObject private var controller = ControllerStateManager()
    @StateObject private var network = UDPClient.shared
    @StateObject private var haptics = HapticEngine.shared

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Background
                Color(.systemBackground).ignoresSafeArea()

                // ===== LEFT SIDE =====

                // Left Stick
                StickZone(
                    position: CGPoint(x: geo.size.width * 0.15, y: geo.size.height * 0.65),
                    radius: 80,
                    isLeft: true,
                    onUpdate: { x, y in controller.updateLeftStick(x, y) }
                )

                // D-Pad
                DPadZone(
                    position: CGPoint(x: geo.size.width * 0.15, y: geo.size.height * 0.3),
                    size: 120,
                    onPress: { dir in controller.setDPad(dir, true) },
                    onRelease: { dir in controller.setDPad(dir, false) }
                )

                // L1 Shoulder
                ShoulderButtonZone(
                    position: CGPoint(x: geo.size.width * 0.15, y: geo.size.height * 0.1),
                    isLeft: true,
                    onPress: { controller.setShoulder(.L1, true); haptics.lightImpact() },
                    onRelease: { controller.setShoulder(.L1, false) }
                )

                // L2 Trigger
                TriggerZone(
                    position: CGPoint(x: geo.size.width * 0.15, y: geo.size.height * 0.02),
                    isLeft: true,
                    onUpdate: { val in controller.updateTrigger(.L2, val) }
                )

                // ===== RIGHT SIDE =====

                // Right Stick
                StickZone(
                    position: CGPoint(x: geo.size.width * 0.85, y: geo.size.height * 0.65),
                    radius: 80,
                    isLeft: false,
                    onUpdate: { x, y in controller.updateRightStick(x, y) }
                )

                // Face Buttons (△ ○ × □)
                FaceButtonZone(
                    position: CGPoint(x: geo.size.width * 0.85, y: geo.size.height * 0.3),
                    radius: 45,
                    onPress: { btn in
                        controller.setFaceButton(btn, true)
                        haptics.lightImpact()
                    },
                    onRelease: { btn in controller.setFaceButton(btn, false) }
                )

                // R1 Shoulder
                ShoulderButtonZone(
                    position: CGPoint(x: geo.size.width * 0.85, y: geo.size.height * 0.1),
                    isLeft: false,
                    onPress: { controller.setShoulder(.R1, true); haptics.lightImpact() },
                    onRelease: { controller.setShoulder(.R1, false) }
                )

                // R2 Trigger
                TriggerZone(
                    position: CGPoint(x: geo.size.width * 0.85, y: geo.size.height * 0.02),
                    isLeft: false,
                    onUpdate: { val in controller.updateTrigger(.R2, val) }
                )

                // ===== CENTER =====

                // System Buttons (Options, Create, PS)
                SystemButtonZone(
                    position: CGPoint(x: geo.size.width * 0.5, y: geo.size.height * 0.12),
                    buttons: [.options, .create, .ps],
                    onPress: { btn in
                        controller.setSystemButton(btn, true)
                        if btn == .ps { haptics.heavyImpact() }
                        else { haptics.lightImpact() }
                    },
                    onRelease: { btn in controller.setSystemButton(btn, false) }
                )

                // ===== STATUS OVERLAY =====

                VStack {
                    HStack {
                        ConnectionIndicator(isConnected: network.isConnected)
                        Spacer()
                        BatteryIndicator(level: controller.batteryLevel)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)

                    Spacer()

                    // Debug info (only in debug builds)
                    #if DEBUG
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("Seq: \(controller.sequence)")
                        Text("Rate: \(controller.sendRate, specifier: "%.0f") Hz")
                        Text("Latency: \(controller.lastSendLatency, specifier: "%.1f") ms")
                    }
                    .font(.caption.monospaced())
                    .foregroundColor(.secondary)
                    .padding(8)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                    .padding()
                    #endif
                }

                // ===== CONNECTION SHEET =====

                if !network.isConnected && !network.discoveredServers.isEmpty {
                    ServerSelectionSheet(servers: network.discoveredServers) { server in
                        network.connect(to: server)
                    }
                }
            }
            .gesture(DragGesture(minimumDistance: 0).onChanged { _ in }.onEnded { _ in })
            .onAppear {
                UIDevice.current.isBatteryMonitoringEnabled = true
                network.start()
                controller.startSending(to: network)
            }
            .onDisappear {
                controller.stopSending()
                network.stop()
            }
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .preferredColorScheme(.dark)
    }
}

// MARK: - Connection Indicator

struct ConnectionIndicator: View {
    let isConnected: Bool

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(isConnected ? Color.green : Color.orange)
                .frame(width: 10, height: 10)
                .shadow(color: isConnected ? .green : .orange, radius: isConnected ? 4 : 0)

            Text(isConnected ? "Connected" : "Connecting...")
                .font(.caption.weight(.medium))
                .foregroundColor(.primary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
    }
}

// MARK: - Battery Indicator

struct BatteryIndicator: View {
    let level: UInt8

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: batteryIcon)
                .font(.caption)
                .foregroundColor(batteryColor)

            Text("\(level)%")
                .font(.caption.monospaced())
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
    }

    private var batteryIcon: String {
        switch level {
        case 100: return "battery.100"
        case 75..<100: return "battery.75"
        case 50..<75: return "battery.50"
        case 25..<50: return "battery.25"
        default: return "battery.0"
        }
    }

    private var batteryColor: Color {
        switch level {
        case 50...100: return .green
        case 20..<50: return .orange
        default: return .red
        }
    }
}

// MARK: - Server Selection Sheet

struct ServerSelectionSheet: View {
    let servers: [ServerInfo]
    let onSelect: (ServerInfo) -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Handle bar
            RoundedRectangle(cornerRadius: 2.5)
                .fill(Color.secondary.opacity(0.5))
                .frame(width: 40, height: 5)
                .padding(.top, 12)

            Text("Select Server")
                .font(.headline)
                .padding()

            Divider()

            List(servers) { server in
                HStack {
                    VStack(alignment: .leading) {
                        Text(server.name)
                            .font(.body.weight(.medium))
                        Text(server.ip)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundColor(.secondary)
                }
                .contentShape(Rectangle())
                .onTapGesture { onSelect(server) }
            }
            .listStyle(.plain)
        }
        .frame(maxWidth: .infinity, maxHeight: 300)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
        .padding()
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}