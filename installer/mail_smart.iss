; Installer di Mail Smart per Windows (Inno Setup).
;
; Prima:  flutter build windows --release
; Poi:    apri questo file con Inno Setup e premi Compile (Ctrl+F9),
;         oppure da terminale:  & "C:\Program Files\Inno Setup 7\ISCC.exe" installer\mail_smart.iss
; Risultato: installer\Output\MailSmart-Setup.exe

#define AppName      "Mail Smart"
#define AppExe       "mail_smart_client.exe"
#define AppPublisher "Michele Valiati"
#define AppURL       "https://mickylus.github.io/Mail-Smart-Client/"
#define RepoURL      "https://github.com/Mickylus/Mail-Smart-Client"
#define BuildDir     "..\build\windows\x64\runner\Release"
; DLL di sistema a 64 bit. Inno Setup 6 è a 32 bit: per lui "System32" è in realtà
; SysWOW64 (DLL a 32 bit), e quella vera si raggiunge da "Sysnative".
#define WinDir       GetEnv("SystemRoot")
#define System64     DirExists(WinDir + "\Sysnative") ? WinDir + "\Sysnative" : WinDir + "\System32"
; La versione viene letta dall'exe, che la prende da "version:" in pubspec.yaml.
#define AppVersion   GetVersionNumbersString(BuildDir + "\" + AppExe)

[Setup]
; AppId identifica l'app per aggiornamenti e disinstallazione: non cambiarlo mai.
AppId={{0E27EEDE-4E59-4F4A-ADCB-8E2800513000}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#AppPublisher}
AppPublisherURL={#AppURL}
AppSupportURL={#RepoURL}/issues
AppUpdatesURL={#RepoURL}/releases
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
; Si installa anche senza permessi di amministratore (solo per l'utente corrente).
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
SetupIconFile=..\windows\runner\resources\app_icon.ico
; Logo in alto a destra nelle pagine della procedura guidata.
WizardSmallImageFile=wizard_small.png
UninstallDisplayIcon={app}\{#AppExe}
OutputDir=Output
; Nome fisso: il sito può puntare a .../releases/latest/download/MailSmart-Setup.exe
OutputBaseFilename=MailSmart-Setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
; Dati scritti nell'installer: SignPath li controlla prima di firmarlo.
VersionInfoVersion={#AppVersion}
VersionInfoProductName={#AppName}
VersionInfoProductVersion={#AppVersion}
#ifdef Sign
; Solo nella release firmata (ISCC /DSign): la prima compilazione si ferma dopo
; aver creato qui il programma di disinstallazione da firmare, la seconda lo usa.
SignedUninstaller=yes
SignedUninstallerDir=uninstaller
#endif
; Il registro toccato alla disinstallazione è quello dell'utente che usa l'app.
UsedUserAreasWarning=no

[Languages]
Name: "italian"; MessagesFile: "compiler:Languages\Italian.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
; Tutta la cartella prodotta da Flutter: exe, DLL e cartella data.
Source: "{#BuildDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
; Librerie Visual C++ richieste da Flutter, messe accanto all'exe: così l'app parte
; anche sui PC che non hanno il "Visual C++ Redistributable" installato.
Source: "{#System64}\msvcp140.dll";     DestDir: "{app}"; Flags: ignoreversion
Source: "{#System64}\vcruntime140.dll";  DestDir: "{app}"; Flags: ignoreversion
Source: "{#System64}\vcruntime140_1.dll"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent
; Aggiornamento avviato dall'app (lib/background/updater.dart): la si riapre.
Filename: "{app}\{#AppExe}"; Flags: nowait runasoriginaluser; Check: ShouldRelaunch

[UninstallRun]
; L'app può essere ancora attiva vicino all'orologio: le si chiede di chiudersi.
Filename: "{app}\{#AppExe}"; Parameters: "--quit"; Flags: runhidden; RunOnceId: "QuitApp"

[Registry]
; Avvio con Windows (windows/runner/desktop.cpp) e notifiche
; (lib/background/notifier.dart): li crea l'app, qui si tolgono.
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: none; ValueName: "MailSmart"; Flags: dontcreatekey uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\AppUserModelId\Mickylus.MailSmart"; ValueType: none; Flags: dontcreatekey uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\CLSID\{{7d0b1c52-5a0e-4c55-9b0c-2f6f4b8a91e3}"; ValueType: none; Flags: dontcreatekey uninsdeletekey

[Code]
function ShouldRelaunch: Boolean;
begin
  Result := ExpandConstant('{param:relaunch|0}') = '1';
end;
