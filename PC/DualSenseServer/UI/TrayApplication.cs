namespace DualSenseServer.UI;

using System.Drawing;
using System.IO;
using System.Net;
using System.Windows.Forms;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using DualSenseServer.ViGEm;
using DualSenseServer.Network;
using DualSenseServer.Services;
using DualSenseServer.Models;

/// <summary>
/// System tray application - runs in background, shows connection status, manages services.
/// </summary>
public sealed class TrayApplication : IHostedService, IDisposable
{
    private readonly NotifyIcon _trayIcon;
    private readonly ContextMenuStrip _contextMenu;
    private readonly DualSenseEmulator _emulator;
    private readonly UDPListener _listener;
    private readonly AutoStartService _autoStart;
    private readonly FirewallService _firewall;
    private readonly ILogger<TrayApplication> _logger;

    // Hidden form for UI thread marshaling (NotifyIcon doesn't support InvokeRequired/BeginInvoke)
    private readonly Form _uiThreadForm;

    private ToolStripMenuItem _statusItem = null!;
    private ToolStripMenuItem _clientItem = null!;
    private ToolStripMenuItem _autoStartItem = null!;

    public TrayApplication(
        DualSenseEmulator emulator,
        UDPListener listener,
        AutoStartService autoStart,
        FirewallService firewall,
        ILogger<TrayApplication> logger)
    {
        _emulator = emulator;
        _listener = listener;
        _autoStart = autoStart;
        _firewall = firewall;
        _logger = logger;

        // Create hidden form for UI thread marshaling
        _uiThreadForm = new Form { Visible = false, ShowInTaskbar = false, WindowState = FormWindowState.Minimized };
        _uiThreadForm.CreateControl(); // Ensure handle is created

        // Build context menu
        _contextMenu = new ContextMenuStrip();
        _statusItem = new ToolStripMenuItem("Status: Disconnected") { Enabled = false };
        _clientItem = new ToolStripMenuItem("No client connected") { Enabled = false };
        _autoStartItem = new ToolStripMenuItem("Auto-start with Windows", null, (s, e) => ToggleAutoStart())
        {
            Checked = _autoStart.IsEnabled
        };

        _contextMenu.Items.Add(_statusItem);
        _contextMenu.Items.Add(_clientItem);
        _contextMenu.Items.Add(new ToolStripSeparator());
        _contextMenu.Items.Add("Open Settings", null, (s, e) => ShowSettings());
        _contextMenu.Items.Add(_autoStartItem);
        _contextMenu.Items.Add(new ToolStripSeparator());
        _contextMenu.Items.Add("Exit", null, (s, e) => Environment.Exit(0));

        // Tray icon (custom DualSense icon)
        _trayIcon = new NotifyIcon
        {
            Icon = LoadAppIcon(),
            Text = "DualSense Remote Server",
            Visible = true,
            ContextMenuStrip = _contextMenu
        };
        _trayIcon.DoubleClick += (s, e) => ShowSettings();

        // Subscribe to listener events
        _listener.ClientConnected += OnClientConnected;
        _listener.ClientDisconnected += OnClientDisconnected;
        _listener.InputReceived += OnInputReceived;
    }

    public Task StartAsync(CancellationToken cancellationToken)
    {
        _logger.LogInformation("Starting DualSense Remote Server...");

        // Ensure firewall rule exists
        _firewall.EnsureRuleExists();

        // Connect virtual controller
        _emulator.Connect();

        // Start listening for iPhone
        _listener.Start();

        UpdateStatus(connected: false);
        _logger.LogInformation("Server started. Listening on UDP port 26760.");

        return Task.CompletedTask;
    }

    public Task StopAsync(CancellationToken cancellationToken)
    {
        _logger.LogInformation("Stopping DualSense Remote Server...");

        _listener.Stop();
        _emulator.Disconnect();
        _trayIcon.Visible = false;

        return Task.CompletedTask;
    }

    private void OnClientConnected(IPEndPoint endpoint)
    {
        _logger.LogInformation("Client connected: {Endpoint}", endpoint);
        InvokeOnUI(() => UpdateStatus(connected: true, endpoint));
    }

    private void OnClientDisconnected()
    {
        _logger.LogInformation("Client disconnected");
        InvokeOnUI(() => UpdateStatus(connected: false));
    }

    private void OnInputReceived(ControllerInput input)
    {
        // Forward to virtual controller (thread-safe via queue)
        _emulator.UpdateState(input);

        // Update tray tooltip with battery (thread-safe)
        InvokeOnUI(() => _trayIcon.Text = $"DualSense Remote - Battery: {input.Battery}%");
    }

    private void UpdateStatus(bool connected, IPEndPoint? endpoint = null)
    {
        if (connected)
        {
            _statusItem.Text = "Status: Connected";
            _statusItem.ForeColor = Color.Green;
            _clientItem.Text = $"Client: {endpoint}";
        }
        else
        {
            _statusItem.Text = "Status: Waiting for connection...";
            _statusItem.ForeColor = Color.Orange;
            _clientItem.Text = "No client connected";
        }
    }

    private void ToggleAutoStart()
    {
        _autoStart.IsEnabled = !_autoStart.IsEnabled;
        _autoStartItem.Checked = _autoStart.IsEnabled;
    }

    private void ShowSettings()
    {
        // TODO: Show WPF settings window
        MessageBox.Show(
            "DualSense Remote Server\n\n" +
            $"Status: {_statusItem.Text}\n" +
            $"Client: {_clientItem.Text}\n" +
            $"Auto-start: {(_autoStart.IsEnabled ? "Enabled" : "Disabled")}",
            "Settings",
            MessageBoxButtons.OK,
            MessageBoxIcon.Information);
    }

    // Helper to marshal to UI thread using hidden form
    private void InvokeOnUI(Action action)
    {
        if (_uiThreadForm.InvokeRequired)
        {
            _uiThreadForm.BeginInvoke(action);
        }
        else
        {
            action();
        }
    }

    public void Dispose()
    {
        _listener.ClientConnected -= OnClientConnected;
        _listener.ClientDisconnected -= OnClientDisconnected;
        _listener.InputReceived -= OnInputReceived;
        _trayIcon?.Dispose();
        _contextMenu?.Dispose();
        _uiThreadForm?.Dispose();
    }

    private static Icon LoadAppIcon()
    {
        try
        {
            // Load from the application's main icon (set via ApplicationIcon in csproj)
            var exePath = Environment.ProcessPath ?? System.Diagnostics.Process.GetCurrentProcess().MainModule?.FileName;
            if (!string.IsNullOrEmpty(exePath) && File.Exists(exePath))
            {
                using var icon = Icon.ExtractAssociatedIcon(exePath);
                if (icon != null)
                    return new Icon(icon, new Size(16, 16)); // Tray icons need 16x16
            }
        }
        catch { }
        return SystemIcons.Application;
    }
}