# TerminalSessionKeeper contributor instructions

Run `dotnet test tests/TerminalSessionKeeper.Tests/TerminalSessionKeeper.Tests.csproj -c Release` on Windows. Keep installer upgrades compatible with existing settings. Test shutdown through the application listener and wait for the instance mutex before replacing files.

Use the existing WPF theme and dialog components. Check keyboard navigation, light and dark themes, and scaling across monitors.

## Build Output

Keep only the current build and the latest release in the Git-ignored output folders (`dist/` and `publish/`). Delete older installers, packages and temporary publish or verification copies after a successful build; published versions remain available from GitHub Releases. Check the contents before deleting and never remove source files or anything that cannot be rebuilt.
