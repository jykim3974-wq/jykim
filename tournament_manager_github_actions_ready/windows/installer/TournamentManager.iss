#define MyAppName "Tournament Manager"
#define MyAppVersion "1.0.0"
#define MyAppPublisher "Tournament Manager"
#define MyAppExeName "tournament_manager.exe"

[Setup]
AppId={{A7C68F5C-8846-4CB4-82F2-TOURNAMENT001}}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\Tournament Manager
DefaultGroupName=Tournament Manager
DisableProgramGroupPage=yes
OutputDir=..\..\build\installer
OutputBaseFilename=TournamentManager_Setup
Compression=lzma
SolidCompression=yes
WizardStyle=modern
ArchitecturesInstallIn64BitMode=x64
UninstallDisplayIcon={app}\{#MyAppExeName}

[Languages]
Name: "korean"; MessagesFile: "compiler:Languages\Korean.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "바탕화면 바로가기 만들기"; GroupDescription: "추가 아이콘:"; Flags: unchecked

[Files]
Source: "build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\Tournament Manager"; Filename: "{app}\{#MyAppExeName}"
Name: "{autodesktop}\Tournament Manager"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "Tournament Manager 실행"; Flags: nowait postinstall skipifsilent