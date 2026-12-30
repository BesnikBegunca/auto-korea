; Instaluesi për Windows (Inno Setup 6)
[Setup]
AppId={{8E1D2F64-91B7-4C0A-A5E3-7C44D2B9A6F1}
AppName=Auto Korea
AppVersion={#Version}
AppPublisher=Besnik Begunca
DefaultDirName={autopf}\Auto Korea
DisableDirPage=yes
DisableProgramGroupPage=yes
DisableReadyPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\dist
OutputBaseFilename=Auto-Korea-Windows
SetupIconFile=..\app\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\autokorea.exe
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes

[Files]
Source: "..\app\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{autodesktop}\Auto Korea"; Filename: "{app}\autokorea.exe"
Name: "{autoprograms}\Auto Korea"; Filename: "{app}\autokorea.exe"

[Run]
Filename: "{app}\autokorea.exe"; Description: "Hap Auto Korea"; Flags: nowait postinstall skipifsilent
