//
//  SettingsView.swift
//  DualSenseRemote
//
//  Settings screen for the app.
//

import SwiftUI

struct SettingsView: View {
    @StateObject private var network = UDPClient.shared
    @Environment(\.dismiss) private var dismiss
    @AppStorage("sendRate") private var sendRate = 120
    @AppStorage("hapticsEnabled") private var hapticsEnabled = true
    @AppStorage("showDebugInfo") private var showDebugInfo = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Connection") {
                    HStack {
                        Image(systemName: network.isConnected ? "wifi" : "wifi.slash")
                            .foregroundColor(network.isConnected ? .green : .red)
                        Text(network.isConnected ? "Connected" : "Disconnected")
                    }

                    if !network.discoveredServers.isEmpty {
                        ForEach(network.discoveredServers) { server in
                            HStack {
                                Text(server.name)
                                Spacer()
                                Text(server.ip.isEmpty ? "Resolving..." : server.ip)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }

                    Button("Refresh Discovery") {
                        network.stop()
                        network.start()
                    }
                }

                Section("Performance") {
                    Picker("Send Rate", selection: $sendRate) {
                        Text("60 Hz").tag(60)
                        Text("90 Hz").tag(90)
                        Text("120 Hz (default)").tag(120)
                    }
                    .onChange(of: sendRate) { _, _ in
                        // ControllerStateManager would need to restart timer
                    }
                }

                Section("Feedback") {
                    Toggle("Haptics", isOn: $hapticsEnabled)
                        .onChange(of: hapticsEnabled) { _, enabled in
                            if !enabled {
                                // Stop any ongoing haptics
                            }
                        }
                }

                Section("Debug") {
                    Toggle("Show Debug Overlay", isOn: $showDebugInfo)
                }

                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                    Link("GitHub Repository", destination: URL(string: "https://github.com/yourusername/DualSenseRemote")!)
                    Link("ViGEmBus Driver", destination: URL(string: "https://github.com/ViGEm/ViGEmBus/releases")!)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}