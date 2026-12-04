# Repository Instructions

## Requests That Belong To Another Project

- Before acting on a request or screenshot, compare the app or product it refers to with the current session's project. Use the session and repository context to identify the current project. A screenshot may show a different app even when its title displays the current repository.
- If the request appears to belong to another app or project, tell the user which app it appears to belong to. Ask whether they meant to send it in that project's session or explicitly want you to handle it from this chat. Wait for their answer before changing, building, testing, deploying, or otherwise starting that work in either project. Naming or showing the other app alone does not confirm a switch.
- Proceed when the user explicitly confirms the target and that they want the work done from this session. Repositories that are documented parts of the same app, such as its mobile client and backend, are within the same project when the task calls for both.

- When starting user-visible changes after a release, set the application version to the next intended release version.
- Do not bump the version again for additional changes or testing iterations before that release. Application versions must correspond to published releases, not individual development changes.
- Keep all changes planned for the same unreleased version under one changelog heading in `CHANGELOG.md`.
- After implementing a user-visible app change, publish and deploy it to the local installation, then restart the running app so the user can test the result.
- Keep version values in `src/TerminalSessionKeeper/TerminalSessionKeeper.csproj` in sync: `Version` and `InformationalVersion` use `N.N.N`; `FileVersion` and `AssemblyVersion` use `N.N.N.0`.
- Do not include commit hashes, source revision IDs, or other unique build identifiers in the About window version.
- Never put the version in a window title. Set `TitleVersion` (e.g. `v1.4.0`) on the window instead: the kit draws it right-aligned in the title row, without brackets. On Settings and main windows clicking it opens Updates; update dialogs show it as plain text. Small update-result popups keep the version only in their message.

## Start From The Latest Code

- Before any change, run `git fetch --tags` and `git pull --ff-only` on the working branch and build on top of the result. Other machines and agent sessions push commits, tags, and releases, so never edit, build, version, install, or deploy a stale checkout.
- Choose a new version only after comparing it with the latest remote tags and releases; never reuse a released version or build one older than the published release.
- Fetch again before building, installing, committing, or pushing. If the remote moved, pull and rebuild first.
- If the pull cannot fast-forward, stop and report it. Do not continue on old code, and do not force-push.
- Shared standard: "Start From The Latest Code" in the AlexLV app standards (`docs/windows-apps-common-standards.md` and `docs/mobile-apps-common-standards.md` in alexlv.com).

## Installer and local deployment

- Build the Windows installer with `powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "& 'E:\projects\TerminalSessionKeeper\scripts\build-installer.ps1'"` on Windows. Requires .NET 8 SDK and Inno Setup 6.
- The output is `dist/TerminalSessionKeeper-Setup.exe`, with `dist/SHA256SUMS.txt`. GitHub releases ship these files instead of the standalone application EXE.
- Default to a current-user installation without elevation at `%LOCALAPPDATA%\Programs\Terminal Session Keeper`.
- The installed EXE is `%LOCALAPPDATA%\Programs\Terminal Session Keeper\TerminalSessionKeeper.exe`. For the local Windows account this is `C:\Users\Standfest\AppData\Local\Programs\Terminal Session Keeper\TerminalSessionKeeper.exe`.
- Deploy through the installer. Stop the running app first, run setup, and restart the installed EXE. Do not deploy to or restart the old source-tree `bin` copy.
- Setup and uninstall close the app through `WM_CLOSE` on `TerminalSessionKeeperListener`, then wait for the `TerminalSessionKeeper.Singleton` mutex to be released. Setup uses `PrepareToInstall` and restarts a previously running app after upgrade. Do not add an `AppMutex` directive that prompts before automatic shutdown.
- Autostart has one mechanism: the `TerminalSessionKeeper` value under `HKCU\Software\Microsoft\Windows\CurrentVersion\Run`, which the Settings toggle reads and writes. The installer's `startup` task ("Start with Windows") writes the same value and never creates a Startup-folder shortcut. Setup preselects the task from the current state, not the remembered task selection, so autostart turned off in Settings stays off after an upgrade. Setup and the app remove the Startup-folder shortcut older setups created; the app treats one as enabled until then. The value must target the installed EXE.
- Keep user settings, logs, and snapshots in `%LOCALAPPDATA%\TerminalSessionKeeper`; upgrades and uninstall must preserve them.
- About (Diagnostics tab) must show the actual running EXE path from `Environment.ProcessPath`, not a hard-coded installation path.

## GitHub updates

- Default to checking immediately on startup and daily while running. Settings must support hourly, daily, weekly, calendar-monthly, and never. Never disables startup and scheduled checks while leaving manual checks available. Keep checks asynchronous and prevent overlapping network checks or downloads; a manual check joins one already in flight.
- Offer Update/Later for a newer stable release with `TerminalSessionKeeper-Setup.exe`. Download only after Update is clicked. Verify the GitHub SHA-256 digest or published `SHA256SUMS.txt` before launching setup.
- Keep background failures quiet. Manual Check for updates lives on the Settings Updates tab, reporting results to the user.
- Run tests with `dotnet test tests/TerminalSessionKeeper.Tests/TerminalSessionKeeper.Tests.csproj -c Release`.

## UI and themes

- Every window and dialog is WPF styled by the shared AlexLV Windows UI kit, vendored byte-identically in `src/TerminalSessionKeeper/AlexLV.WindowsUi/`. The canonical copy is `C:\projects\AlexLV.WindowsUi` (see its README); change it there and copy it to every app. The tray icon, its menu and the message loop stay WinForms; `TrayMenuStyler` themes the menu and `WinFormsHosting.ShowModeless` opens modeless windows. Tray Keeper is the reference implementation.
- Every window derives from `ThemedWindow` (XAML root `ui:ThemedWindow`) so it never flashes light before its first themed frame. Use `MessageDialog`, never `MessageBox`.
- Keep `<InvariantGlobalization>false</InvariantGlobalization>`: WPF text layout creates real cultures, and invariant mode crashes the first `TextBox` it measures. A test guards it.
- The approved design is `design/ui-redesign.html`; update it before a visible redesign.
- Appearance → Theme offers System (default), Light and Dark, separate from the tab-colour options. System follows the Windows app mode live. A new theme previews at once; any close without Save restores the saved theme.
- Settings tabs (Snapshots, Restoring, Environment, Appearance, General, Updates, About, Diagnostics) must fit the fixed 780×700 window (eight tab headers need one row) without vertical scrolling; move overflowing content to another tab. `WindowTests` checks every tab in both themes.
- Accent: `#1D7347` light, `#78E0A0` dark (the icon's prompt green). Surfaces stay neutral.
- Version and release notes come only from `CHANGELOG.md` (embedded, parsed by `Changelog.cs`) and the csproj `<Version>`.

## About window layout

- Show the app icon before the app name. Paths live on the Diagnostics tab, selectable for copying; focus the footer Save button initially so diagnostic paths and release notes are not preselected.
- Include a "Copy details" button (Diagnostics tab) to copy diagnostic paths and release notes to the clipboard without requiring manual selection.

## Automated release identity

- Keep tag-driven GitHub Actions release publishing with `GITHUB_TOKEN`. GitHub showing `github-actions` as release author is expected and accepted by the owner. Do not add a personal token or manual publishing only to change this label. Commit authorship is separate.
- Order changelog and release notes by user impact. Use Main changes for the major features, followed by Other updates for smaller UI and wording refinements.

## Shared Update And What’s New Standards

- Follow the canonical desktop standards at `~/sites/alexlv.com/docs/windows-apps-common-standards.md` in WSL, discoverable through the `alexlv-apps` (My Apps) skill. Its published copy is `public/docs/windows-apps-common-standards.md` in that project; keep both identical when changing a shared convention.
- Every Update click and retry must refresh the latest authorized stable release before downloading, skipping superseded offers and using the refreshed URL and matching SHA-256. A failed refresh or withdrawn offer must stop; never fall back to an older installer.
- Show What’s New once per PC after installation or upgrade, using the running version’s embedded changelog Main changes, with Got it and full history. Acknowledge only after rendering; normal restarts and downgrades stay quiet. Keep acknowledgement separate from synced settings. Locked apps show it after successful unlock.
- After an upgrade, What’s New lists the Main changes of every release since the previously acknowledged version, newest first; a fresh install shows only the running release. Upgrades from releases without an acknowledgement record infer the previous version from existing settings.
- A manual update check always returns a real result: it joins a background check in flight instead of refusing. The non-overlap guard covers only the network request; the Update/Later offer is modeless, and a later check brings an open offer forward.
- Retain regression coverage for a feed advancing while an offer is open, refresh failure, matching installer/checksum selection, and release acknowledgement. Verify the window’s wrapping, keyboard dismissal, and installed version before delivery.

## Third-Party Accounts And Setups

When adding, changing, or removing a third-party service, integration, account, project, billing arrangement, or provider setup for this project, update the private AlexLV app directory in the same task. Update the relevant app entry's `details.third_party` in `public/apps.json` and the matching section in `public/docs/third-party-accounts.md`. For a project without an app card, update the inventory document without adding a card unless requested. Include the provider, purpose, environment, project or account identity, and relevant billing details when known. Remove or correct obsolete details and distinguish confirmed facts from information that could not be verified. Never put passwords, API keys, tokens, private keys, or other secrets in the directory, Git, or logs.

The directory checkout is `~/sites/alexlv.com` on the home PC or `~/source/alexlvcom` on the work laptop. Follow its `AGENTS.md`, deploy changes to the configured DEV site, and verify the updated protected page and document before reporting the task complete. Include the directory repository in the session's final Git sweep.
