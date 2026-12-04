#ifndef AppVersion
#define AppVersion "1.3.0"
#endif

[Setup]
AppId={{8B6AE52F-34C1-4190-8C9B-67F75D271CE3}
AppName=Terminal Session Keeper
AppVersion={#AppVersion}
AppPublisher=alexlvcom
AppPublisherURL=https://github.com/alexlvcom/TerminalSessionKeeper
AppSupportURL=https://github.com/alexlvcom/TerminalSessionKeeper/issues
DefaultDirName={autopf}\Terminal Session Keeper
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
DisableProgramGroupPage=yes
OutputDir=..\dist
OutputBaseFilename=TerminalSessionKeeper-Setup
SetupIconFile=..\src\TerminalSessionKeeper\Resources\app.ico
UninstallDisplayIcon={app}\TerminalSessionKeeper.exe
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
WizardImageFile=images\wizard-164x314.bmp,images\wizard-192x386.bmp,images\wizard-246x459.bmp,images\wizard-273x556.bmp,images\wizard-328x604.bmp,images\wizard-355x700.bmp,images\wizard-410x797.bmp
WizardSmallImageFile=images\wizard-small-55x55.bmp,images\wizard-small-64x68.bmp,images\wizard-small-83x80.bmp,images\wizard-small-92x97.bmp,images\wizard-small-110x106.bmp,images\wizard-small-119x123.bmp,images\wizard-small-138x140.bmp
CloseApplications=yes
RestartApplications=no

[Tasks]
Name: desktopicon; Description: "{cm:CreateDesktopIcon}"; Flags: unchecked
Name: startup; Description: "Start with Windows"; Flags: unchecked

[Files]
Source: "..\publish\installer\*"; DestDir: "{app}"; Excludes: "*.pdb"; Flags: ignoreversion recursesubdirs createallsubdirs

[InstallDelete]
Type: files; Name: "{autoprograms}\TerminalSessionKeeper.lnk"
Type: files; Name: "{autodesktop}\TerminalSessionKeeper.lnk"
Type: files; Name: "{autostartup}\TerminalSessionKeeper.lnk"
Type: files; Name: "{userprograms}\TerminalSessionKeeper.lnk"
Type: files; Name: "{userdesktop}\TerminalSessionKeeper.lnk"
Type: files; Name: "{userstartup}\TerminalSessionKeeper.lnk"
Type: files; Name: "{commonprograms}\TerminalSessionKeeper.lnk"
Type: files; Name: "{commondesktop}\TerminalSessionKeeper.lnk"
Type: files; Name: "{commonstartup}\TerminalSessionKeeper.lnk"
; Setup up to 1.4.4 made "Start with Windows" a Startup-folder shortcut that the app's own
; setting did not see. Autostart is now only the Run value the app manages (see [Code]).
Type: files; Name: "{userstartup}\Terminal Session Keeper.lnk"
Type: files; Name: "{commonstartup}\Terminal Session Keeper.lnk"

[Icons]
Name: "{autoprograms}\Terminal Session Keeper"; Filename: "{app}\TerminalSessionKeeper.exe"
Name: "{autodesktop}\Terminal Session Keeper"; Filename: "{app}\TerminalSessionKeeper.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\TerminalSessionKeeper.exe"; Flags: nowait shellexec; Check: RestartAfterUpgrade
Filename: "{app}\TerminalSessionKeeper.exe"; Description: "Start Terminal Session Keeper"; Flags: nowait postinstall skipifsilent shellexec; Check: OfferFirstLaunch

[Code]
const
  RunKey = 'Software\Microsoft\Windows\CurrentVersion\Run';
  RunValue = 'TerminalSessionKeeper';

var
  WasRunning: Boolean;
  AutostartWasOn: Boolean;
  TasksPageShown: Boolean;

{ Autostart is on when the app's Run value or an older setup's Startup shortcut exists. }
procedure InitializeWizard;
begin
  AutostartWasOn := RegValueExists(HKCU, RunKey, RunValue)
    or FileExists(ExpandConstant('{userstartup}\Terminal Session Keeper.lnk'))
    or FileExists(ExpandConstant('{userstartup}\TerminalSessionKeeper.lnk'))
    or FileExists(ExpandConstant('{commonstartup}\Terminal Session Keeper.lnk'));
end;

function TasksOnCommandLine: Boolean; forward;

{ The task mirrors the current state, not the selection remembered from the last install:
  autostart turned off in Settings must stay off after an upgrade. Silent setup passes
  through this page too; an explicit /TASKS or /MERGETASKS wins over the current state. }
procedure CurPageChanged(CurPageID: Integer);
begin
  if (CurPageID = wpSelectTasks) and not TasksPageShown then
  begin
    TasksPageShown := True;
    if TasksOnCommandLine then
      Exit;
    if AutostartWasOn then
      WizardSelectTasks('startup')
    else
      WizardSelectTasks('!startup');
  end;
end;

function TasksOnCommandLine: Boolean;
var
  I: Integer;
  Param: String;
begin
  Result := False;
  for I := 1 to ParamCount do
  begin
    Param := Uppercase(ParamStr(I));
    if (Pos('/TASKS=', Param) = 1) or (Pos('/MERGETASKS=', Param) = 1) then
    begin
      Result := True;
      Exit;
    end;
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  Wanted: Boolean;
begin
  if CurStep <> ssPostInstall then
    Exit;

  { Fallback for a run that never reached the tasks page: keep the current state. }
  if TasksPageShown or TasksOnCommandLine then
    Wanted := WizardIsTaskSelected('startup')
  else
    Wanted := AutostartWasOn;

  Log(Format('Autostart was on: %d; tasks page shown: %d; wanted: %d.', [Ord(AutostartWasOn), Ord(TasksPageShown), Ord(Wanted)]));
  if Wanted then
    RegWriteStringValue(HKCU, RunKey, RunValue, '"' + ExpandConstant('{app}\TerminalSessionKeeper.exe') + '"')
  else
    RegDeleteValue(HKCU, RunKey, RunValue);
end;

function RestartAfterUpgrade: Boolean;
begin
  Result := WasRunning;
end;

function OfferFirstLaunch: Boolean;
begin
  Result := not WasRunning;
end;

function StopApplication: Boolean;
var
  AppWindow: HWND;
  Attempt: Integer;
  ErrorCode: Integer;
begin
  Result := (not CheckForMutexes('TerminalSessionKeeper.Singleton')) and (not CheckForMutexes('Local\TerminalSessionKeeper.SingleInstance'));
  if Result then
    Exit;

  Log('Requesting application shutdown.');
  AppWindow := FindWindowByWindowName('TerminalSessionKeeperListener');
  if AppWindow <> 0 then
    PostMessage(AppWindow, $0010, 0, 0); { WM_CLOSE: clean exit }

  for Attempt := 1 to 50 do
  begin
    if (not CheckForMutexes('TerminalSessionKeeper.Singleton')) and (not CheckForMutexes('Local\TerminalSessionKeeper.SingleInstance')) then
    begin
      Result := True;
      Exit;
    end;
    Sleep(100);
  end;

  if CheckForMutexes('TerminalSessionKeeper.Singleton') or CheckForMutexes('Local\TerminalSessionKeeper.SingleInstance') then
  begin
    Exec('taskkill.exe', '/F /IM TerminalSessionKeeper.exe', '', SW_HIDE, ewWaitUntilTerminated, ErrorCode);
    Sleep(200);
  end;

  Result := (not CheckForMutexes('TerminalSessionKeeper.Singleton')) and (not CheckForMutexes('Local\TerminalSessionKeeper.SingleInstance'));
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  Result := '';
  WasRunning := CheckForMutexes('TerminalSessionKeeper.Singleton') or CheckForMutexes('Local\TerminalSessionKeeper.SingleInstance');
  if WasRunning and not StopApplication then
    Result := 'Terminal Session Keeper is running. Please close it before running setup.';
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usAppMutexCheck then
  begin
    if not StopApplication then
      RaiseException('Terminal Session Keeper is running. Please close it before uninstalling.');
  end;

  if CurUninstallStep = usPostUninstall then
    RegDeleteValue(HKCU, RunKey, RunValue);
end;
