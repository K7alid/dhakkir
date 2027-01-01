; Per-user installer, no admin rights. Build from the project root:
;   iscc /DAppVersion=0.1.0 packaging\windows\dhakkir.iss
; Keep this file UTF-8 with BOM.

#ifndef AppVersion
  #error Pass the version from pubspec.yaml: /DAppVersion=x.y.z
#endif
#ifndef BuildDir
  #define BuildDir "..\..\build\windows\x64\runner\Release"
#endif

#define AppName "ذَكِّر"
#define AppExe "dhakkir.exe"
; Must match windows/runner/main.cpp and lib/platform/desktop/autostart.dart.
#define AppMutexName "dev.dhakkir.dhakkir.single"
#define RunValue "Dhakkir"

[Setup]
AppId=dev.dhakkir.dhakkir
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=K7alid
AppPublisherURL=https://github.com/K7alid
PrivilegesRequired=lowest
DefaultDirName={localappdata}\Programs\Dhakkir
DisableDirPage=yes
DisableProgramGroupPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
OutputDir=..\..\build\installer
OutputBaseFilename=dhakkir-{#AppVersion}-windows-x64-setup
SetupIconFile=..\..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#AppExe}
UninstallDisplayName={#AppName}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
; The app hides in the tray and ignores polite close requests; see [Code].
CloseApplications=force

[Languages]
Name: "arabic"; MessagesFile: "compiler:Languages\Arabic.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[InstallDelete]
; Assets dropped by a newer version must not linger.
Type: filesandordirs; Name: "{app}\data"

[Files]
Source: "{#BuildDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Registry]
; The app writes this value itself; the installer only removes it.
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: none; ValueName: "{#RunValue}"; Flags: dontcreatekey uninsdeletevalue

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent

[Code]
procedure StopRunningApp;
var
  ResultCode: Integer;
begin
  if CheckForMutexes('{#AppMutexName}') then
  begin
    { Without elevation this can only end the current user's processes. }
    Exec(ExpandConstant('{sys}\taskkill.exe'), '/F /IM {#AppExe}', '',
      SW_HIDE, ewWaitUntilTerminated, ResultCode);
    Sleep(500);
  end;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  StopRunningApp;
  Result := '';
end;

function InitializeUninstall: Boolean;
begin
  StopRunningApp;
  Result := True;
end;
