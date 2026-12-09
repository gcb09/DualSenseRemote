namespace DualSenseServer.Services;

using Microsoft.Win32;

/// <summary>
/// Manages auto-start with Windows (via Registry Run key).
/// </summary>
public sealed class AutoStartService
{
    private const string AppName = "DualSenseRemoteServer";
    private readonly string _exePath;
    private readonly string _registryValue;

    public AutoStartService()
    {
        _exePath = Environment.ProcessPath
            ?? System.Diagnostics.Process.GetCurrentProcess().MainModule?.FileName
            ?? "";
        _registryValue = $"\"{_exePath}\" --minimized";
    }

    /// <summary>
    /// Gets or sets whether the app starts automatically with Windows.
    /// </summary>
    public bool IsEnabled
    {
        get
        {
            using var key = Registry.CurrentUser.OpenSubKey(@"Software\Microsoft\Windows\CurrentVersion\Run", false);
            var value = key?.GetValue(AppName)?.ToString();
            return value == _registryValue;
        }
        set
        {
            using var key = Registry.CurrentUser.OpenSubKey(@"Software\Microsoft\Windows\CurrentVersion\Run", true);
            if (value)
            {
                key?.SetValue(AppName, _registryValue);
            }
            else
            {
                key?.DeleteValue(AppName, false);
            }
        }
    }
}