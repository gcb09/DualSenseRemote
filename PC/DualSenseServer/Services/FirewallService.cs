namespace DualSenseServer.Services;

using System.Diagnostics;
using Microsoft.Extensions.Logging;

/// <summary>
/// Manages Windows Firewall rule for the DualSense Remote server (UDP port 26760).
/// Uses netsh commands for compatibility with single-file publish.
/// </summary>
public sealed class FirewallService
{
    private const string RuleName = "DualSense Remote Server";
    private const int Port = 26760;
    private readonly ILogger<FirewallService> _logger;

    public FirewallService(ILogger<FirewallService> logger)
    {
        _logger = logger;
    }

    /// <summary>
    /// Creates the inbound firewall rule if it doesn't exist.
    /// Call on application startup.
    /// </summary>
    public void EnsureRuleExists()
    {
        try
        {
            // Check if rule already exists
            if (RuleExists())
            {
                _logger.LogInformation("[Firewall] Rule already exists for UDP port {Port}", Port);
                return;
            }

            // Create new rule using netsh (without elevation - will fail silently if no admin)
            var args = $"advfirewall firewall add rule name=\"{RuleName}\" " +
                       $"dir=in action=allow protocol=UDP localport={Port} " +
                       $"description=\"Allows DualSense Remote Server UDP traffic (port {Port})\" " +
                       $"profile=private,public enable=yes";

            var result = RunNetSh(args);
            if (result.ExitCode == 0)
            {
                _logger.LogInformation("[Firewall] Created inbound rule for UDP port {Port}", Port);
            }
            else
            {
                _logger.LogWarning("[Firewall] Could not create rule (exit code {ExitCode}): {Error}. Run as Administrator to enable firewall rule automatically.",
                    result.ExitCode, result.ErrorOutput);
            }
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "[Firewall] Failed to create rule");
        }
    }

    /// <summary>
    /// Removes the firewall rule (call on uninstall).
    /// </summary>
    public void RemoveRule()
    {
        try
        {
            var args = $"advfirewall firewall delete rule name=\"{RuleName}\"";
            var result = RunNetSh(args);
            if (result.ExitCode == 0)
            {
                _logger.LogInformation("[Firewall] Removed rule");
            }
            else
            {
                _logger.LogWarning("[Firewall] Failed to remove rule (exit code {ExitCode}): {Error}",
                    result.ExitCode, result.ErrorOutput);
            }
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "[Firewall] Failed to remove rule");
        }
    }

    private bool RuleExists()
    {
        var args = $"advfirewall firewall show rule name=\"{RuleName}\"";
        var result = RunNetSh(args);
        // Parse output more precisely - look for exact rule name line
        return result.ExitCode == 0 && result.Output.Split('\n')
            .Any(line => line.Trim().StartsWith("Rule Name:") && line.Contains(RuleName));
    }

    private (int ExitCode, string Output, string ErrorOutput) RunNetSh(string arguments)
    {
        var startInfo = new ProcessStartInfo
        {
            FileName = "netsh",
            Arguments = arguments,
            RedirectStandardOutput = true,
            RedirectStandardError = true,
            UseShellExecute = false,
            CreateNoWindow = true,
            // No Verb = "runas" - will fail if not admin, but won't hang on invisible UAC prompt
        };

        using var process = Process.Start(startInfo);
        if (process == null) return (-1, "", "Failed to start netsh");

        process.WaitForExit(10000);
        var output = process.StandardOutput.ReadToEnd();
        var error = process.StandardError.ReadToEnd();
        return (process.ExitCode, output, error);
    }
}