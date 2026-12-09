//
//  PacketEncoder.swift
//  DualSenseRemote
//
//  Binary packet encoding/decoding per Shared/Protocol.md
//

import Foundation

/// Input packet sent from iPhone to PC (48 bytes)
struct InputPacket {
    // Fixed header
    let magic: UInt32 = 0x44534E44  // "DNSD"

    // Variable fields
    var sequence: UInt32 = 0
    let timestamp: UInt64
    var buttons: UInt32 = 0
    var lx: Int16 = 0
    var ly: Int16 = 0
    var rx: Int16 = 0
    var ry: Int16 = 0
    var lt: UInt8 = 0
    var rt: UInt8 = 0
    var battery: UInt8 = 100

    // Padding/reserved (must be zero)
    let padding: UInt8 = 0
    let reserved1: UInt32 = 0
    let reserved2: UInt32 = 0
    let reserved3: UInt32 = 0

    // Computed
    var crc32: UInt32 = 0

    init() {
        self.timestamp = mach_absolute_time()
    }

    /// Encodes the packet to binary Data (48 bytes) with CRC32
    mutating func encode() -> Data {
        sequence &+= 1

        var data = Data()
        data.reserveCapacity(48)

        // Write all fields in little-endian order
        data.append(contentsOf: withUnsafeBytes(of: magic.littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: sequence.littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: timestamp.littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: buttons.littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: lx.littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: ly.littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: rx.littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: ry.littleEndian) { Array($0) })
        data.append(lt)
        data.append(rt)
        data.append(battery)
        data.append(padding)
        data.append(contentsOf: withUnsafeBytes(of: reserved1.littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: reserved2.littleEndian) { Array($0) })
        data.append(contentsOf: withUnsafeBytes(of: reserved3.littleEndian) { Array($0) })

        // Calculate and append CRC32 of bytes 0-43
        crc32 = CRC32.calculate(data)
        data.append(contentsOf: withUnsafeBytes(of: crc32.littleEndian) { Array($0) })

        return data
    }
}

/// Heartbeat/ACK packet from PC to iPhone (16 bytes)
struct HeartbeatPacket {
    let magic: UInt32 = 0x48425448  // "HBTH"
    var sequence: UInt32 = 0
    var serverTime: UInt64 = 0
    var crc32: UInt32 = 0

    /// Decodes a heartbeat packet from raw data
    static func decode(_ data: Data) -> HeartbeatPacket? {
        guard data.count >= 16 else { return nil }

        var packet = HeartbeatPacket()
        packet.magic = data.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: 0, as: UInt32.self).littleEndian }
        packet.sequence = data.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: 4, as: UInt32.self).littleEndian }
        packet.serverTime = data.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: 8, as: UInt64.self).littleEndian }
        packet.crc32 = data.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: 12, as: UInt32.self).littleEndian }

        // Verify magic
        guard packet.magic == 0x48425448 else { return nil }

        // Verify CRC32
        let payload = data.prefix(12)
        let computed = CRC32.calculate(payload)
        guard computed == packet.crc32 else { return nil }

        return packet
    }
}

/// Button bitmask constants matching protocol spec
struct ButtonMap {
    // Face buttons (bits 0-3)
    static let cross: UInt32       = 1 << 0   // ×
    static let circle: UInt32      = 1 << 1   // ○
    static let square: UInt32      = 1 << 2   // □
    static let triangle: UInt32    = 1 << 3   // △

    // Shoulders (bits 4-7)
    static let l1: UInt32          = 1 << 4
    static let r1: UInt32          = 1 << 5
    static let l2Digital: UInt32   = 1 << 6
    static let r2Digital: UInt32   = 1 << 7

    // D-Pad (bits 8-11)
    static let dpadUp: UInt32      = 1 << 8
    static let dpadDown: UInt32    = 1 << 9
    static let dpadLeft: UInt32    = 1 << 10
    static let dpadRight: UInt32   = 1 << 11

    // Stick presses (bits 16-17)
    static let l3: UInt32          = 1 << 16
    static let r3: UInt32          = 1 << 17

    // System buttons (bits 18-22)
    static let options: UInt32     = 1 << 18
    static let create: UInt32      = 1 << 19
    static let ps: UInt32          = 1 << 20
    static let touchpad: UInt32    = 1 << 21
    static let mute: UInt32        = 1 << 22
}

/// CRC32 implementation (polynomial 0xEDB88320)
enum CRC32 {
    private static let table: [UInt32] = (0..<256).map { i in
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