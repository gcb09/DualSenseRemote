# DualSense Remote - UDP Protocol Specification

**Version:** 1.0  
**Port:** 26760 (UDP)  
**Update Rate:** 60–120 Hz  
**Encoding:** Little-endian, packed structs

---

## 1. Input Packet (iOS → PC)

**Size:** 48 bytes  
**Sent by:** iPhone app at 60–120 Hz  
**Received by:** PC server

### C# Definition
```csharp
[StructLayout(LayoutKind.Sequential, Pack = 1)]
public struct InputPacket {
    public uint Magic;           // 0x44534E44 ("DNSD")
    public uint Sequence;        // Monotonic sequence number
    public ulong Timestamp;      // Microseconds since boot (mach_absolute_time)
    public uint Buttons;         // Button bitmask (see below)
    public short LX, LY;         // Left stick: -32768..32767
    public short RX, RY;         // Right stick: -32768..32767
    public byte LT, RT;          // Triggers: 0..255
    public byte Battery;         // iOS battery level 0..100
    public byte Padding;         // Reserved (0)
    public uint Reserved1;       // Reserved (0)
    public uint Reserved2;       // Reserved (0)
    public uint Reserved3;       // Reserved (0)
    public uint CRC32;           // CRC32 of bytes 0-43
}
```

### Swift Definition
```swift
struct InputPacket {
    let magic: UInt32 = 0x44534E44  // "DNSD"
    var sequence: UInt32 = 0
    let timestamp: UInt64
    var buttons: UInt32 = 0
    var lx: Int16 = 0, ly: Int16 = 0
    var rx: Int16 = 0, ry: Int16 = 0
    var lt: UInt8 = 0, rt: UInt8 = 0
    var battery: UInt8 = 100
    let padding: UInt8 = 0
    let reserved1: UInt32 = 0
    let reserved2: UInt32 = 0
    let reserved3: UInt32 = 0
    var crc32: UInt32 = 0
}
```

### Byte Layout
| Offset | Size | Field | Description |
|--------|------|-------|-------------|
| 0      | 4    | magic | Always `0x44 0x53 0x4E 0x44` ("DNSD") |
| 4      | 4    | sequence | Incrementing packet ID |
| 8      | 8    | timestamp | iOS `mach_absolute_time()` |
| 16     | 4    | buttons | Button bitmask |
| 20     | 2    | lx | Left stick X |
| 22     | 2    | ly | Left stick Y |
| 24     | 2    | rx | Right stick X |
| 26     | 2    | ry | Right stick Y |
| 28     | 1    | lt | Left trigger (0-255) |
| 29     | 1    | rt | Right trigger (0-255) |
| 30     | 1    | battery | Battery % (0-100) |
| 31     | 1    | padding | Always 0 |
| 32     | 12   | reserved | Reserved for future use (always 0) |
| 44     | 4    | crc32 | Checksum of bytes 0-43 |

### Button Bitmask (32-bit)
| Bit | Button | Bit | Button |
|-----|--------|-----|--------|
| 0   | Cross (×) | 16  | L3 (left stick press) |
| 1   | Circle (○) | 17  | R3 (right stick press) |
| 2   | Square (□) | 18  | Options |
| 3   | Triangle (△) | 19  | Create |
| 4   | L1 | 20  | PS Button |
| 5   | R1 | 21  | Touchpad Click |
| 6   | L2 (digital) | 22  | Mute (mic) |
| 7   | R2 (digital) | 23-31 | Reserved |
| 8   | D-Pad Up | | |
| 9   | D-Pad Down | | |
| 10  | D-Pad Left | | |
| 11  | D-Pad Right | | |
| 12-15 | Reserved | | |

---

## 2. Heartbeat / ACK Packet (PC → iOS)

**Size:** 16 bytes  
**Sent by:** PC server at 1 Hz  
**Received by:** iPhone app

### C# Definition
```csharp
[StructLayout(LayoutKind.Sequential, Pack = 1)]
public struct HeartbeatPacket {
    public uint Magic;       // 0x48425448 ("HBTH")
    public uint Sequence;    // Echo of last input sequence
    public ulong ServerTime; // Server timestamp (ms since epoch)
    public uint CRC32;       // CRC32 of bytes 0-11
}
```

### Byte Layout
| Offset | Size | Field | Description |
|--------|------|-------|-------------|
| 0      | 4    | magic | Always `0x48 0x42 0x54 0x48` ("HBTH") |
| 4      | 4    | sequence | Echo of last received input sequence |
| 8      | 4    | server_time | Milliseconds since Unix epoch (lower 32 bits) |
| 12     | 4    | crc32 | Checksum of bytes 0-11 |

---

## 3. Discovery (Bonjour/mDNS)

**Service Type:** `_dualsense._udp`  
**TXT Record Keys:**
- `version` = "1.0"
- `port` = "26760"
- `name` = "DualSense Server"

---

## 4. CRC32 Algorithm

**Polynomial:** 0xEDB88320 (standard CRC-32)  
**Initial:** 0xFFFFFFFF  
**Final XOR:** 0xFFFFFFFF  
**Reflect In/Out:** true

### C# Implementation
```csharp
public static class CRC32 {
    private static readonly uint[] Table = InitializeTable();
    
    private static uint[] InitializeTable() {
        var table = new uint[256];
        for (uint i = 0; i < 256; i++) {
            uint crc = i;
            for (int j = 0; j < 8; j++) {
                crc = (crc & 1) != 0 ? 0xEDB88320 ^ (crc >> 1) : crc >> 1;
            }
            table[i] = crc;
        }
        return table;
    }
    
    public static uint Compute(ReadOnlySpan<byte> data) {
        uint crc = 0xFFFFFFFF;
        foreach (byte b in data) {
            crc = Table[(crc ^ b) & 0xFF] ^ (crc >> 8);
        }
        return ~crc;
    }
}
```

### Swift Implementation
```swift
struct CRC32 {
    static let table: [UInt32] = (0..<256).map { i in
        var crc = UInt32(i)
        for _ in 0..<8 {
            crc = (crc & 1) != 0 ? 0xEDB88320 ^ (crc >> 1) : crc >> 1
        }
        return crc
    }
    
    static func calculate(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFFFFFF
        for byte in data {
            crc = table[Int((crc ^ UInt32(byte)) & 0xFF)] ^ (crc >> 8)
        }
        return ~crc
    }
}
```

---

## 5. Connection Flow

```
iOS App                          PC Server
   |                                |
   |--- Bonjour Discovery --------->|
   |<-- Service Info (IP, Port) ----|
   |                                |
   |=== Input Packets (60-120 Hz) ===>|
   |<--- Heartbeat/ACK (1 Hz) -------|
   |                                |
   | (5s no packets = disconnect)   |
```

---

## 6. Timing Requirements

| Parameter | Value | Notes |
|-----------|-------|-------|
| Input Rate | 60–120 Hz | 8.3–16.7 ms interval |
| Heartbeat Rate | 1 Hz | Every 1 second |
| Client Timeout | 5 seconds | No packets → disconnect |
| Reconnect Backoff | 1, 2, 4, 8, 16, 30s | Exponential, max 30s |
| Target Latency | < 20 ms | End-to-end WiFi + processing |

---

## 7. Implementation Notes

1. **Magic bytes** must be verified on every packet
2. **CRC32** must match - discard corrupted packets silently
3. **Sequence numbers** help detect packet loss/reordering
4. **Sticks** use full int16 range (-32768..32767), center = 0
5. **Triggers** are uint8 (0..255), 0 = released, 255 = fully pressed
6. **Battery** reported by iOS (0-100, 255 = unknown)
7. **Reserved fields** must be zero - future expansion
8. **Firewall**: PC must allow inbound UDP 26760
9. **Bonjour**: Requires `NSBonjourServices` in iOS Info.plist