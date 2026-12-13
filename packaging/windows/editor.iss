; Inno Setup script for the editor's Windows installer.
;
;   iscc /DAppVersion=0.1.0 /DNumericVersion=0.1.0.0 /DSourceDir=STAGED
;        /DOutputDir=OUT /DOutputName=editor-0.1.0-windows-x86_64-setup
;        packaging\windows\editor.iss
;
; STAGED is the folder the zip package is made from (bin\editor.exe with its DLLs,
; share\, README.md, INSTALL.md). It is installed as it is, so the program keeps finding
; share\editor\shaders and its icon beside bin\. A user without administrator rights can
; install for themselves alone; the setup asks.
;
; The installer is not signed: Windows SmartScreen warns about it until "More info" and
; "Run anyway" are chosen.

#ifndef AppVersion
  #error AppVersion must be defined
#endif
#ifndef NumericVersion
  #error NumericVersion must be defined
#endif
#ifndef SourceDir
  #error SourceDir must be defined
#endif
#ifndef OutputDir
  #error OutputDir must be defined
#endif
#ifndef OutputName
  #error OutputName must be defined
#endif

[Setup]
; Identifies the application to Windows across versions: never change it.
AppId={{27A32DBD-7CD7-443F-8808-E39F2F258AAB}
AppName=Editor
AppVersion={#AppVersion}
AppVerName=Editor {#AppVersion}
AppPublisher=Bent Bracke
AppPublisherURL=https://github.com/bracke/editor
AppSupportURL=https://github.com/bracke/editor/issues
VersionInfoVersion={#NumericVersion}
DefaultDirName={autopf}\Editor
DefaultGroupName=Editor
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
UninstallDisplayIcon={app}\bin\editor.exe
; The setup program's own icon, the one editor.exe carries (relative to this script).
SetupIconFile=editor.ico
OutputDir={#OutputDir}
OutputBaseFilename={#OutputName}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\Editor"; Filename: "{app}\bin\editor.exe"; WorkingDir: "{userdocs}"
Name: "{autodesktop}\Editor"; Filename: "{app}\bin\editor.exe"; WorkingDir: "{userdocs}"; Tasks: desktopicon

[Run]
Filename: "{app}\bin\editor.exe"; WorkingDir: "{userdocs}"; Description: "{cm:LaunchProgram,Editor}"; Flags: nowait postinstall skipifsilent
