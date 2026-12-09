; Instalador do Last Explorer (Inno Setup 7).
; Compilar:  tools\innosetup\ISCC.exe installer\LastExplorer.iss   (ou installer\gerar_instalador.bat)
; Entrada:   build\LastExplorer.exe + build\LastExplorer.pck (gerados por tools\exportar.bat)
; Saída:     dist\LastExplorer_Setup_<versão>.exe

#define AppName "Last Explorer"
#define AppVersion "0.2.1"
#define AppExe "LastExplorer.exe"

[Setup]
AppId={{7C2E4B1A-5D3F-4E8A-9B61-2F0C8D4A7E35}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#AppName}
AppComments=Exploração urbana fotorrealista com terror psicológico.
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
; instala sem pedir administrador (pasta do usuário); para todos os usuários: LastExplorer_Setup.exe /ALLUSERS
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=commandline
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
OutputDir=..\dist
OutputBaseFilename=LastExplorer_Setup_{#AppVersion}
SetupIconFile=LastExplorer.ico
UninstallDisplayIcon={app}\{#AppExe}
UninstallDisplayName={#AppName}
WizardStyle=modern
DisableWelcomePage=no
DisableReadyPage=no
WizardImageFile=wizard_side.bmp
WizardSmallImageFile=wizard_small.bmp
WizardImageStretch=yes
Compression=lzma2/max
SolidCompression=yes
LZMANumBlockThreads=4
VersionInfoVersion={#AppVersion}.0
VersionInfoProductName={#AppName}
VersionInfoDescription=Instalador do {#AppName}
ShowLanguageDialog=no

[Languages]
Name: "ptbr"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"

[Messages]
ptbr.WelcomeLabel2=Isto vai instalar o [name/ver] no seu computador.%n%nUm trecho abandonado de cidade espera por você: ruas, um banco, um prédio comercial, casas, um galpão e o bosque do antigo ramal. Escolha o horário, ligue a lanterna e explore no seu ritmo.%n%nRecomenda-se fechar outros programas antes de continuar.

[Tasks]
Name: "desktopicon"; Description: "Criar atalho na Área de Trabalho"; GroupDescription: "Atalhos:"

[Files]
Source: "..\build\{#AppExe}"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\build\LastExplorer.pck"; DestDir: "{app}"; Flags: ignoreversion
Source: "LEIA-ME.txt"; DestDir: "{app}"; Flags: ignoreversion isreadme
Source: "..\docs\CREDITS.md"; DestDir: "{app}"; DestName: "CREDITOS.md"; Flags: ignoreversion

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"
Name: "{group}\Leia-me"; Filename: "{app}\LEIA-ME.txt"
Name: "{group}\Créditos e licenças"; Filename: "{app}\CREDITOS.md"
Name: "{group}\Desinstalar {#AppName}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "Jogar {#AppName} agora"; WorkingDir: "{app}"; Flags: nowait postinstall skipifsilent
; atualização pelo próprio jogo (instalador rodando com /SILENT): reabre o jogo no fim
Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"; Flags: nowait; Check: WizardSilent

; Os saves e configurações ficam em %APPDATA%\Godot\app_userdata\Last Explorer e NÃO são apagados na desinstalação.
