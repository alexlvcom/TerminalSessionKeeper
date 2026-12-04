using Microsoft.Win32;
using TerminalSessionKeeper.Logging;

namespace TerminalSessionKeeper.Services;

/// <summary>
/// Current-user autostart via the standard Run key. A scheduled task would be needed only to
/// gain elevation or to set a start delay, and the app needs neither: it snapshots on its own
/// timer once it is up, so a few seconds either way at logon changes nothing.
/// <para>
/// Setup up to 1.4.4 implemented its "Start with Windows" task as a Startup-folder shortcut,
/// which this class did not see: Settings showed autostart off while the shortcut kept
/// launching the app. Such a shortcut still counts as enabled, and turning autostart off
/// removes it along with the Run value.
/// </para>
/// </summary>
public sealed class StartupManager
{
    public const string DefaultRunKeyPath = @"Software\Microsoft\Windows\CurrentVersion\Run";
    public const string ValueName = "TerminalSessionKeeper";

    /// <summary>Shortcut names older setups placed in the Startup folder.</summary>
    public static readonly string[] LegacyShortcutNames =
        ["Terminal Session Keeper.lnk", "TerminalSessionKeeper.lnk"];

    private readonly ILog _log;
    private readonly string _runKeyPath;
    private readonly string _startupFolder;

    public StartupManager(ILog log)
        : this(log, DefaultRunKeyPath, Environment.GetFolderPath(Environment.SpecialFolder.Startup))
    {
    }

    /// <summary>Test seam: a scratch registry key and folder instead of the real ones.</summary>
    public StartupManager(ILog log, string runKeyPath, string startupFolder)
    {
        _log = log;
        _runKeyPath = runKeyPath;
        _startupFolder = startupFolder;
    }

    public bool IsEnabled => HasRunValue() || LegacyShortcuts().Any();

    public bool TrySetEnabled(bool enabled)
    {
        try
        {
            using var key = Registry.CurrentUser.CreateSubKey(_runKeyPath, writable: true);
            if (key is null) return false;

            if (enabled)
            {
                var path = Environment.ProcessPath;
                if (string.IsNullOrEmpty(path))
                {
                    _log.Warn("Could not determine the executable path; startup registration skipped.");
                    return false;
                }

                key.SetValue(ValueName, $"\"{path}\"", RegistryValueKind.String);
                _log.Info($"Registered for startup: {path}");
            }
            else
            {
                key.DeleteValue(ValueName, throwOnMissingValue: false);
                _log.Info("Removed the startup registration.");
            }

            // Either way the Run value is now the only registration: a leftover shortcut would
            // launch the app although autostart is off, or a second time when it is on.
            foreach (var shortcut in LegacyShortcuts().ToList())
            {
                File.Delete(shortcut);
                _log.Info($"Removed the startup shortcut {shortcut}");
            }

            return true;
        }
        catch (Exception ex) when (ex is System.Security.SecurityException or UnauthorizedAccessException or IOException)
        {
            _log.Error("Could not change the startup registration.", ex);
            return false;
        }
    }

    private bool HasRunValue()
    {
        try
        {
            using var key = Registry.CurrentUser.OpenSubKey(_runKeyPath, writable: false);
            return key?.GetValue(ValueName) is string value && value.Length > 0;
        }
        catch (Exception ex) when (ex is System.Security.SecurityException or UnauthorizedAccessException or IOException)
        {
            _log.Warn($"Could not read the startup registration. {ex.Message}");
            return false;
        }
    }

    private IEnumerable<string> LegacyShortcuts()
    {
        if (string.IsNullOrEmpty(_startupFolder)) yield break;
        foreach (var name in LegacyShortcutNames)
        {
            var path = Path.Combine(_startupFolder, name);
            if (File.Exists(path)) yield return path;
        }
    }
}
