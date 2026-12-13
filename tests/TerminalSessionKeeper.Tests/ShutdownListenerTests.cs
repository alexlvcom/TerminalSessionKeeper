using System.Runtime.InteropServices;
using TerminalSessionKeeper.Ui;

namespace TerminalSessionKeeper.Tests;

public sealed class ShutdownListenerTests
{
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    private static extern IntPtr FindWindowEx(IntPtr parent, IntPtr after, string? className, string windowName);

    [DllImport("user32.dll")]
    private static extern IntPtr SendMessage(IntPtr handle, int message, IntPtr wParam, IntPtr lParam);

    [Fact]
    public void SetupFindsTheListenerByTitleAndItsCloseRequestShutsTheAppDown()
    {
        // Setup and uninstall look the window up by title and post WM_CLOSE (installer/TerminalSessionKeeper.iss).
        var shutdownRequested = false;
        using var listener = new ShutdownListenerWindow(() => shutdownRequested = true);

        // A running installation has the same title. Never close another process.
        Assert.True(listener.IsHandleCreated);
        var handle = IntPtr.Zero;
        do
        {
            handle = FindWindowEx(IntPtr.Zero, handle, null, "TerminalSessionKeeperListener");
            Assert.NotEqual(IntPtr.Zero, handle);
        } while (handle != listener.Handle);

        SendMessage(handle, 0x0010, IntPtr.Zero, IntPtr.Zero);
        Assert.True(shutdownRequested);
    }
}
