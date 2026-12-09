namespace DualSenseServer.Models;

/// <summary>
/// Represents parsed controller input from the iOS app.
/// Matches the InputPacket binary format defined in Shared/Protocol.md
/// </summary>
public readonly record struct ControllerInput(
    uint Sequence,
    ulong Timestamp,
    uint Buttons,
    short LX,
    short LY,
    short RX,
    short RY,
    byte LT,
    byte RT,
    byte Battery
);

/// <summary>
/// Button bitmask constants matching the protocol specification.
/// </summary>
public static class ButtonMap
{
    // Face buttons (bits 0-3)
    public const uint Cross       = 1u << 0;  // ×
    public const uint Circle      = 1u << 1;  // ○
    public const uint Square      = 1u << 2;  // □
    public const uint Triangle    = 1u << 3;  // △

    // Shoulders (bits 4-7)
    public const uint L1          = 1u << 4;
    public const uint R1          = 1u << 5;
    public const uint L2_Digital  = 1u << 6;  // L2 pressed as button
    public const uint R2_Digital  = 1u << 7;  // R2 pressed as button

    // D-Pad (bits 8-11)
    public const uint DpadUp      = 1u << 8;
    public const uint DpadDown    = 1u << 9;
    public const uint DpadLeft    = 1u << 10;
    public const uint DpadRight   = 1u << 11;

    // Stick presses (bits 16-17)
    public const uint L3          = 1u << 16;
    public const uint R3          = 1u << 17;

    // System buttons (bits 18-22)
    public const uint Options     = 1u << 18;
    public const uint Create      = 1u << 19;
    public const uint PS          = 1u << 20;
    public const uint Touchpad    = 1u << 21;
    public const uint Mute        = 1u << 22;

    // Magic numbers for packet validation
    public const uint InputMagic  = 0x44534E44; // "DNSD"
    public const uint HeartbeatMagic = 0x48425448; // "HBTH"
}