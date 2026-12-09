namespace DualSenseServer.ViGEm;

using System.Collections.Concurrent;
using System.Threading;
using Nefarius.ViGEm.Client;
using Nefarius.ViGEm.Client.Targets;
using Nefarius.ViGEm.Client.Targets.Xbox360;
using DualSenseServer.Models;

/// <summary>
/// Creates a virtual Xbox 360 controller via ViGEmBus and updates its state from parsed input.
/// Xbox 360 is widely supported in Windows games and works with the current NuGet package.
/// Thread-safe: all ViGEm operations run on a dedicated serial thread.
/// </summary>
public sealed class DualSenseEmulator : IDisposable
{
    private readonly ViGEmClient _client;
    private readonly IXbox360Controller _controller;
    private readonly Thread _workerThread;
    private readonly ConcurrentQueue<ControllerInput> _inputQueue = new();
    private readonly ManualResetEventSlim _workSignal = new(false);
    private bool _disposed;
    private bool _connected;

    public DualSenseEmulator()
    {
        _client = new ViGEmClient();
        _controller = _client.CreateXbox360Controller();
        _controller.AutoSubmitReport = false;

        // Dedicated worker thread for all ViGEm operations (thread-safety)
        _workerThread = new Thread(WorkerLoop)
        {
            IsBackground = true,
            Name = "ViGEm-Worker",
            Priority = ThreadPriority.AboveNormal
        };
        _workerThread.Start();
    }

    /// <summary>
    /// Connects the virtual controller (makes it visible to Windows/games).
    /// </summary>
    public void Connect()
    {
        if (_connected) return;
        _controller.Connect();
        _connected = true;
    }

    /// <summary>
    /// Disconnects the virtual controller.
    /// </summary>
    public void Disconnect()
    {
        if (!_connected) return;
        _controller.Disconnect();
        _connected = false;
    }

    /// <summary>
    /// Queues a controller input update for processing on the worker thread.
    /// Non-blocking, safe to call from any thread (e.g., UDP listener).
    /// </summary>
    public void UpdateState(ControllerInput input)
    {
        if (!_connected) return;

        _inputQueue.Enqueue(input);
        _workSignal.Set(); // Wake worker thread
    }

    private void WorkerLoop()
    {
        while (!_disposed)
        {
            _workSignal.Wait();
            _workSignal.Reset();

            // Process all queued inputs (coalesce to latest)
            ControllerInput? latest = null;
            while (_inputQueue.TryDequeue(out var input))
            {
                latest = input;
            }

            if (latest.HasValue)
            {
                ApplyInput(latest.Value);
            }
        }
    }

    private void ApplyInput(ControllerInput input)
    {
        try
        {
            // Buttons: build bitmask using Xbox360Button.Value (UInt16)
            ushort buttons = 0;

            // Face buttons: Cross→A, Circle→B, Square→X, Triangle→Y
            if ((input.Buttons & ButtonMap.Cross)    != 0) buttons |= Xbox360Button.A.Value;
            if ((input.Buttons & ButtonMap.Circle)   != 0) buttons |= Xbox360Button.B.Value;
            if ((input.Buttons & ButtonMap.Square)   != 0) buttons |= Xbox360Button.X.Value;
            if ((input.Buttons & ButtonMap.Triangle) != 0) buttons |= Xbox360Button.Y.Value;

            // Shoulders
            if ((input.Buttons & ButtonMap.L1)         != 0) buttons |= Xbox360Button.LeftShoulder.Value;
            if ((input.Buttons & ButtonMap.R1)         != 0) buttons |= Xbox360Button.RightShoulder.Value;

            // D-Pad
            if ((input.Buttons & ButtonMap.DpadUp)    != 0) buttons |= Xbox360Button.Up.Value;
            if ((input.Buttons & ButtonMap.DpadDown)  != 0) buttons |= Xbox360Button.Down.Value;
            if ((input.Buttons & ButtonMap.DpadLeft)  != 0) buttons |= Xbox360Button.Left.Value;
            if ((input.Buttons & ButtonMap.DpadRight) != 0) buttons |= Xbox360Button.Right.Value;

            // Stick presses
            if ((input.Buttons & ButtonMap.L3) != 0) buttons |= Xbox360Button.LeftThumb.Value;
            if ((input.Buttons & ButtonMap.R3) != 0) buttons |= Xbox360Button.RightThumb.Value;

            // System buttons → Xbox Guide/Back/Start
            if ((input.Buttons & ButtonMap.Options) != 0) buttons |= Xbox360Button.Start.Value;
            if ((input.Buttons & ButtonMap.Create)  != 0) buttons |= Xbox360Button.Back.Value;
            if ((input.Buttons & ButtonMap.PS)      != 0) buttons |= Xbox360Button.Guide.Value;

            _controller.SetButtonsFull(buttons);

            // Sticks: protocol uses int16 (-32768..32767), Xbox 360 uses short (-32768..32767)
            // Y axis inverted for both sticks (protocol: up = negative)
            _controller.SetAxisValue(Xbox360Axis.LeftThumbX,  input.LX);
            _controller.SetAxisValue(Xbox360Axis.LeftThumbY,  (short)-input.LY);
            _controller.SetAxisValue(Xbox360Axis.RightThumbX, input.RX);
            _controller.SetAxisValue(Xbox360Axis.RightThumbY, (short)-input.RY);

            // Triggers: protocol uses uint8 (0..255), Xbox 360 uses byte (0..255)
            _controller.SetSliderValue(Xbox360Slider.LeftTrigger,  input.LT);
            _controller.SetSliderValue(Xbox360Slider.RightTrigger, input.RT);

            // Submit the report to ViGEm
            _controller.SubmitReport();
        }
        catch (Exception ex)
        {
            // Log but don't crash the worker thread
            System.Diagnostics.Debug.WriteLine($"[ViGEm] Update error: {ex.Message}");
        }
    }

    public void Dispose()
    {
        if (_disposed) return;
        _disposed = true;

        _workSignal.Set(); // Wake worker to exit
        _workerThread.Join(TimeSpan.FromSeconds(2));

        Disconnect();
        _client?.Dispose();
        _workSignal.Dispose();
    }
}