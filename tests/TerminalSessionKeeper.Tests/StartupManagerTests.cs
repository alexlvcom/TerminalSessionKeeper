using Microsoft.Win32;
using TerminalSessionKeeper.Logging;
using TerminalSessionKeeper.Services;
using Xunit;

/// <summary>
/// Runs against a scratch HKCU key and temp folder, never the real Run key or Startup folder.
/// </summary>
public sealed class StartupManagerTests : IDisposable
{
    private readonly string _runKey = $@"Software\TerminalSessionKeeper.Tests\Run-{Guid.NewGuid():N}";
    private readonly string _folder = Directory.CreateTempSubdirectory("tsk-startup-").FullName;

    private StartupManager Create() => new(NullLog.Instance, _runKey, _folder);

    [Fact]
    public void ShortcutFromOlderSetupCountsAsEnabled()
    {
        var shortcut = Path.Combine(_folder, "Terminal Session Keeper.lnk");
        File.WriteAllText(shortcut, "");

        Assert.True(Create().IsEnabled);
    }

    [Fact]
    public void TurningOffRemovesRunValueAndShortcuts()
    {
        var manager = Create();
        Assert.True(manager.TrySetEnabled(true));
        foreach (var name in StartupManager.LegacyShortcutNames)
            File.WriteAllText(Path.Combine(_folder, name), "");

        Assert.True(manager.TrySetEnabled(false));

        Assert.False(manager.IsEnabled);
        Assert.Empty(Directory.GetFiles(_folder));
        using var key = Registry.CurrentUser.OpenSubKey(_runKey);
        Assert.Null(key?.GetValue(StartupManager.ValueName));
    }

    [Fact]
    public void TurningOnReplacesShortcutWithRunValue()
    {
        File.WriteAllText(Path.Combine(_folder, "Terminal Session Keeper.lnk"), "");
        var manager = Create();

        Assert.True(manager.TrySetEnabled(true));

        Assert.True(manager.IsEnabled);
        Assert.Empty(Directory.GetFiles(_folder));
        using var key = Registry.CurrentUser.OpenSubKey(_runKey);
        Assert.Equal($"\"{Environment.ProcessPath}\"", key?.GetValue(StartupManager.ValueName));
    }

    [Fact]
    public void NothingRegisteredIsDisabled() => Assert.False(Create().IsEnabled);

    public void Dispose()
    {
        Registry.CurrentUser.DeleteSubKeyTree(@"Software\TerminalSessionKeeper.Tests", throwOnMissingSubKey: false);
        Directory.Delete(_folder, recursive: true);
    }
}
