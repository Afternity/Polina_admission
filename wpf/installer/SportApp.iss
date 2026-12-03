[Setup]
AppId=SportApp.Exam
AppName=SportApp
AppVersion=1.2.0
DefaultDirName={localappdata}\Programs\SportApp
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
OutputDir=..\publish
OutputBaseFilename=SportApp-setup
SetupIconFile=..\src\SportApp\Images\app.ico
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
UninstallDisplayIcon={app}\SportApp.exe

[Languages]
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; Flags: unchecked

[Files]
Source: "..\publish\SportApp.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\publish\*.dll"; DestDir: "{app}"; Flags: ignoreversion skipifsourcedoesntexist
Source: "..\publish\Images\*"; DestDir: "{app}\Images"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\SportApp"; Filename: "{app}\SportApp.exe"
Name: "{autodesktop}\SportApp"; Filename: "{app}\SportApp.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\SportApp.exe"; Description: "{cm:LaunchProgram,SportApp}"; Flags: nowait postinstall skipifsilent
