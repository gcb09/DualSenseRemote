using System.Windows.Forms;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using DualSenseServer.ViGEm;
using DualSenseServer.Network;
using DualSenseServer.UI;
using DualSenseServer.Services;

// Build host with DI container
var builder = Host.CreateApplicationBuilder(args);

// Configure logging
builder.Logging.ClearProviders();
builder.Logging.AddConsole();
builder.Logging.SetMinimumLevel(LogLevel.Information);

// Register services
builder.Services.AddSingleton<DualSenseEmulator>();
builder.Services.AddSingleton<AutoStartService>();
builder.Services.AddSingleton<FirewallService>();
builder.Services.AddSingleton<UDPListener>(sp =>
    new UDPListener(26760, sp.GetRequiredService<ILogger<UDPListener>>()));
builder.Services.AddSingleton<TrayApplication>();

var host = builder.Build();

// Get the tray application (starts services in StartAsync)
var trayApp = host.Services.GetRequiredService<TrayApplication>();
await trayApp.StartAsync(CancellationToken.None);

// Run WinForms message loop on a hidden form (required for NotifyIcon context menu)
var messageLoopForm = new Form { Visible = false, ShowInTaskbar = false };
Application.Run(messageLoopForm);

// Cleanup on exit
await trayApp.StopAsync(CancellationToken.None);
host.Dispose();