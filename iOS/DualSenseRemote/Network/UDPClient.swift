//
//  UDPClient.swift
//  DualSenseRemote
//
//  Network client using Network.framework for UDP + Bonjour discovery.
//

import Network
import Foundation
import Combine

final class UDPClient: ObservableObject {
    static let shared = UDPClient()

    @Published var isConnected = false
    @Published var discoveredServers: [ServerInfo] = []
    @Published var connectionError: String?

    private var connection: NWConnection?
    private let queue = DispatchQueue(label: "udp.client.queue", qos: .userInteractive)
    private var serverEndpoint: NWEndpoint?
    private var sequence: UInt32 = 0
    private var heartbeatTimer: Timer?
    private var reconnectTimer: Timer?
    private var reconnectAttempt = 0
    private let maxReconnectDelay: TimeInterval = 30
    private let browser: NWBrowser
    private var browserStarted = false

    private init() {
        // Bonjour browser for "_dualsense._udp" service
        let parameters = NWParameters.udp
        parameters.allowLocalEndpointReuse = true
        browser = NWBrowser(for: .bonjour(type: "_dualsense._udp", domain: nil), using: parameters)
    }

    func start() {
        guard !browserStarted else { return }
        browserStarted = true

        browser.browseResultsChangedHandler = { [weak self] results, changes in
            self?.processDiscoveryResults(results)
        }
        browser.start(queue: queue)
        print("[UDPClient] Started Bonjour discovery")
    }

    func stop() {
        stopHeartbeat()
        stopReconnect()
        connection?.cancel()
        connection = nil
        browser.cancel()
        browserStarted = false
        isConnected = false
        discoveredServers = []
        print("[UDPClient] Stopped")
    }

    func connect(to server: ServerInfo) {
        stopReconnect()
        serverEndpoint = NWEndpoint.hostPort(
            host: NWEndpoint.Host(server.ip),
            port: NWEndpoint.Port(integerLiteral: server.port)
        )
        establishConnection()
    }

    func send(_ packet: InputPacket) {
        guard let connection = connection, isConnected else { return }
        let data = packet.encode()
        connection.send(content: data, completion: .contentProcessed { [weak self] error in
            if let error = error {
                print("[UDPClient] Send error: \(error)")
                self?.handleDisconnect()
            }
        })
    }

    // MARK: - Private

    private func establishConnection() {
        guard let endpoint = serverEndpoint else { return }

        connection = NWConnection(to: endpoint, using: .udp)
        connection?.stateUpdateHandler = { [weak self] state in
            self?.handleStateChange(state)
        }
        connection?.start(queue: queue)
        print("[UDPClient] Connecting to \(endpoint)")
    }

    private func handleStateChange(_ state: NWConnection.State) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            switch state {
            case .ready:
                self.isConnected = true
                self.connectionError = nil
                self.reconnectAttempt = 0
                self.startHeartbeat()
                print("[UDPClient] Connected")
                HapticEngine.shared.connectionSuccess()

            case .failed(let error):
                self.isConnected = false
                self.connectionError = error.localizedDescription
                print("[UDPClient] Connection failed: \(error)")
                self.handleDisconnect()

            case .cancelled:
                self.isConnected = false
                print("[UDPClient] Cancelled")

            default:
                break
            }
        }
    }

    private func startHeartbeat() {
        heartbeatTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.receiveHeartbeat()
        }
    }

    private func stopHeartbeat() {
        heartbeatTimer?.invalidate()
        heartbeatTimer = nil
    }

    private func receiveHeartbeat() {
        // Heartbeats are received via the connection's receive handler
        // We set up a receive loop when connection is ready
        connection?.receive(minimumIncompleteLength: 16, maximumLength: 16) { [weak self] data, _, isComplete, error in
            if let data = data, data.count >= 16 {
                if let heartbeat = HeartbeatPacket.decode(data) {
                    DispatchQueue.main.async {
                        // Heartbeat received - connection alive
                        // Could track latency here: Date().timeIntervalSince1970 * 1000 - Double(heartbeat.serverTime)
                    }
                }
            }
            if !isComplete, error == nil {
                self?.receiveHeartbeat() // Continue receiving
            }
        }
    }

    private func handleDisconnect() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.isConnected = false
            HapticEngine.shared.connectionLost()
            self.scheduleReconnect()
        }
    }

    private func scheduleReconnect() {
        stopReconnect()
        guard let endpoint = serverEndpoint else { return }

        let delay = min(pow(2.0, Double(reconnectAttempt)), maxReconnectDelay)
        reconnectAttempt += 1

        reconnectTimer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
            print("[UDPClient] Reconnecting (attempt \(self?.reconnectAttempt ?? 0))...")
            self?.establishConnection()
        }
    }

    private func stopReconnect() {
        reconnectTimer?.invalidate()
        reconnectTimer = nil
    }

    private func processDiscoveryResults(_ results: Set<NWBrowser.Result>) {
        let servers = results.compactMap { result -> ServerInfo? in
            guard case let .service(name, _, _, _) = result.endpoint,
                  let metadata = result.metadata,
                  let txtData = metadata.txtRecord?.data,
                  let port = metadata.port else { return nil }

            // Parse TXT record for additional info
            var version = "1.0"
            if let versionData = txtData["version"], let v = String(data: versionData, encoding: .utf8) {
                version = v
            }

            return ServerInfo(
                name: name,
                ip: "", // Will be resolved via metadata
                port: port.intValue,
                version: version
            )
        }

        DispatchQueue.main.async {
            self.discoveredServers = Array(servers)
        }
    }
}

// MARK: - Server Info

struct ServerInfo: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let ip: String
    let port: Int
    let version: String
}