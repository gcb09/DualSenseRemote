//
//  ContentView.swift
//  DualSenseRemote
//
//  Root view - shows controller or settings based on state.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var network = UDPClient.shared
    @State private var showSettings = false

    var body: some View {
        ZStack {
            if network.isConnected {
                VirtualControllerView()
            } else {
                // Connection screen
                VStack(spacing: 24) {
                    Image(systemName: "gamecontroller.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.blue)

                    Text("DualSense Remote")
                        .font(.largeTitle.weight(.bold))

                    Text("Use your iPhone as a DualSense controller")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)

                    if network.discoveredServers.isEmpty {
                        VStack(spacing: 12) {
                            ProgressView()
                                .scaleEffect(1.5)
                            Text("Searching for server...")
                                .foregroundColor(.secondary)
                        }
                        .padding(.top, 20)
                    } else {
                        VStack(spacing: 12) {
                            Text("Found \(network.discoveredServers.count) server(s)")
                                .font(.headline)

                            ForEach(network.discoveredServers) { server in
                                Button(action: { network.connect(to: server) }) {
                                    HStack {
                                        Image(systemName: "desktopcomputer")
                                        Text(server.name)
                                        Spacer()
                                        Text(server.ip.isEmpty ? "Resolving..." : server.ip)
                                            .foregroundColor(.secondary)
                                    }
                                    .padding()
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.top, 20)
                    }

                    if let error = network.connectionError {
                        Text("Error: \(error)")
                            .font(.caption)
                            .foregroundColor(.red)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }

                    Button(action: { showSettings = true }) {
                        Label("Settings", systemImage: "gear")
                            .font(.caption)
                    }
                    .padding(.top, 40)
                }
                .padding()
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: network.isConnected)
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }
}