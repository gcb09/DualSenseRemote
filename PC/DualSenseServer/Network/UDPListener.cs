namespace DualSenseServer.Network;

using System.Net;
using System.Net.Sockets;
using System.Buffers.Binary;
using Microsoft.Extensions.Logging;
using DualSenseServer.Models;

/// <summary>
/// Listens for UDP packets from the iOS app, validates them, and raises events for parsed input.
/// Sends heartbeat ACK at 1 Hz per protocol spec.
/// </summary>
public sealed class UDPListener : IDisposable
{
    private readonly UdpClient _udpClient;
    private readonly int _port;
    private readonly ILogger<UDPListener> _logger;

    private CancellationTokenSource? _cts;
    private Task? _listenTask;
    private Task? _heartbeatTask;
    private IPEndPoint? _clientEndpoint;
    private DateTime _lastPacketTime = DateTime.UtcNow; // Fixed: initialize to UtcNow
    private uint _lastSequence;
    private bool _disposed;

    /// <summary>Raised when a new client sends its first valid packet.</summary>
    public event Action<IPEndPoint>? ClientConnected;

    /// <summary>Raised when client disconnects (5s timeout).</summary>
    public event Action? ClientDisconnected;

    /// <summary>Raised for every valid input packet received.</summary>
    public event Action<ControllerInput>? InputReceived;

    public UDPListener(int port, ILogger<UDPListener> logger)
    {
        _port = port;
        _logger = logger;
        _udpClient = new UdpClient(port)
        {
            Client = { ReceiveBufferSize = 65536 }
        };
    }

    public bool IsClientConnected => _clientEndpoint != null &&
        (DateTime.UtcNow - _lastPacketTime).TotalSeconds < 5;

    public IPEndPoint? ClientEndpoint => _clientEndpoint;

    public void Start()
    {
        if (_cts != null) return;
        _cts = new CancellationTokenSource();
        _listenTask = Task.Run(ListenLoop, _cts.Token);
        _heartbeatTask = Task.Run(HeartbeatLoop, _cts.Token);
        _logger.LogInformation("[UDPListener] Started on port {Port}", _port);
    }

    public void Stop()
    {
        _cts?.Cancel();
        Task.WaitAll(
            new[] { _listenTask, _heartbeatTask }.Where(t => t != null).ToArray(),
            TimeSpan.FromSeconds(2));
        _udpClient?.Close();
        _cts = null;
        _listenTask = null;
        _heartbeatTask = null;
    }

    private async Task ListenLoop()
    {
        try
        {
            while (!_cts!.Token.IsCancellationRequested)
            {
                var result = await _udpClient.ReceiveAsync(_cts.Token);
                ProcessPacket(result.Buffer, result.RemoteEndPoint);
            }
        }
        catch (OperationCanceledException) { }
        catch (Exception ex)
        {
            _logger.LogError(ex, "[UDPListener] Error");
        }
    }

    private async Task HeartbeatLoop()
    {
        try
        {
            while (!_cts!.Token.IsCancellationRequested)
            {
                await Task.Delay(TimeSpan.FromSeconds(1), _cts.Token);

                // Send heartbeat at 1 Hz if client connected
                if (_clientEndpoint != null && IsClientConnected)
                {
                    SendHeartbeat(_clientEndpoint, _lastSequence);
                }
                // Check for client timeout (5s no packets)
                else if (_clientEndpoint != null && !IsClientConnected)
                {
                    _logger.LogInformation("[UDPListener] Client timeout: {Endpoint}", _clientEndpoint);
                    _clientEndpoint = null;
                    ClientDisconnected?.Invoke();
                }
            }
        }
        catch (OperationCanceledException) { }
        catch (Exception ex)
        {
            _logger.LogError(ex, "[UDPListener] Heartbeat error");
        }
    }

    private void ProcessPacket(byte[] buffer, IPEndPoint remoteEP)
    {
        // Minimum packet size: 48 bytes (InputPacket)
        if (buffer.Length < 48) return;

        // Verify magic bytes (DNSD = 0x44534E44)
        uint magic = BinaryPrimitives.ReadUInt32LittleEndian(buffer);
        if (magic != ButtonMap.InputMagic) return;

        // Verify CRC32 (last 4 bytes of the 48-byte packet)
        // CRC covers bytes 0-43, stored at offset 44
        uint receivedCrc = BinaryPrimitives.ReadUInt32LittleEndian(buffer.AsSpan(44, 4));
        uint computedCrc = CRC32.Compute(buffer.AsSpan(0, 44));
        if (receivedCrc != computedCrc) return;

        // First packet from this client = new connection
        if (_clientEndpoint == null || !_clientEndpoint.Equals(remoteEP))
        {
            _clientEndpoint = remoteEP;
            _logger.LogInformation("[UDPListener] Client connected: {Endpoint}", remoteEP);
            ClientConnected?.Invoke(remoteEP);
        }

        _lastPacketTime = DateTime.UtcNow;

        // Parse input fields (matching Protocol.md byte layout)
        var input = new ControllerInput(
            Sequence: BinaryPrimitives.ReadUInt32LittleEndian(buffer.AsSpan(4, 4)),
            Timestamp: BinaryPrimitives.ReadUInt64LittleEndian(buffer.AsSpan(8, 8)),
            Buttons: BinaryPrimitives.ReadUInt32LittleEndian(buffer.AsSpan(16, 4)),
            LX: BinaryPrimitives.ReadInt16LittleEndian(buffer.AsSpan(20, 2)),
            LY: BinaryPrimitives.ReadInt16LittleEndian(buffer.AsSpan(22, 2)),
            RX: BinaryPrimitives.ReadInt16LittleEndian(buffer.AsSpan(24, 2)),
            RY: BinaryPrimitives.ReadInt16LittleEndian(buffer.AsSpan(26, 2)),
            LT: buffer[28],
            RT: buffer[29],
            Battery: buffer[30]
        );

        _lastSequence = input.Sequence;
        InputReceived?.Invoke(input);
    }

    private void SendHeartbeat(IPEndPoint endpoint, uint sequence)
    {
        // Heartbeat packet: 16 bytes (magic + sequence + server_time + crc32)
        var ack = new byte[16];
        BinaryPrimitives.WriteUInt32LittleEndian(ack, ButtonMap.HeartbeatMagic); // "HBTH"
        BinaryPrimitives.WriteUInt32LittleEndian(ack.AsSpan(4), sequence);
        BinaryPrimitives.WriteUInt64LittleEndian(ack.AsSpan(8), (ulong)DateTimeOffset.UtcNow.ToUnixTimeMilliseconds());
        BinaryPrimitives.WriteUInt32LittleEndian(ack.AsSpan(12), CRC32.Compute(ack.AsSpan(0, 12)));

        try
        {
            _udpClient.Send(ack, ack.Length, endpoint);
        }
        catch
        {
            // Ignore send errors - client may have disconnected
        }
    }

    public void Dispose()
    {
        if (_disposed) return;
        _disposed = true;
        Stop();
        _udpClient?.Dispose();
    }

    /// <summary>
    /// CRC32 implementation matching the Swift version (polynomial 0xEDB88320).
    /// </summary>
    internal static class CRC32
    {
        private static readonly uint[] Table = InitializeTable();

        private static uint[] InitializeTable()
        {
            var table = new uint[256];
            for (uint i = 0; i < 256; i++)
            {
                uint crc = i;
                for (int j = 0; j < 8; j++)
                {
                    crc = (crc & 1) != 0 ? 0xEDB88320 ^ (crc >> 1) : crc >> 1;
                }
                table[i] = crc;
            }
            return table;
        }

        public static uint Compute(ReadOnlySpan<byte> data)
        {
            uint crc = 0xFFFFFFFF;
            foreach (byte b in data)
            {
                crc = Table[(crc ^ b) & 0xFF] ^ (crc >> 8);
            }
            return ~crc;
        }
    }
}