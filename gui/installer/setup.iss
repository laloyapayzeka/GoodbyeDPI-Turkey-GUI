; GoodbyeDPI-Turkey arayüzü kurulum betiği (Inno Setup 6).
; Derleme: önce gui\dist'e publish edin, sonra  iscc /DAppVersion=1.1 installer\setup.iss
; Çıktı: gui\installer\Output\GoodbyeDPI-Turkey-GUI-v<sürüm>-Setup.exe

#ifndef AppVersion
  #define AppVersion "1.1"
#endif
#define AppName "GoodbyeDPI-Turkey"
#define AppExe "GoodbyeDPI-Turkey-GUI.exe"
#define LegacyExe "Hub.exe"
#define SvcName "GoodbyeDPI"

[Setup]
AppId={{6B0F3C1E-6A57-4E0B-9C3E-2D6F1B7A9E41}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} v{#AppVersion}
AppPublisher=laloyapayzeka
AppPublisherURL=https://github.com/laloyapayzeka/GoodbyeDPI-Turkey-GUI
AppSupportURL=https://github.com/laloyapayzeka/GoodbyeDPI-Turkey-GUI/issues
VersionInfoVersion={#AppVersion}
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
; Program Files dışına (ör. C:\GoodbyeDPI) kurulursa normal kullanıcılar dosyaları değiştirip
; SYSTEM olarak çalışan hizmet üzerinden yetki yükseltebilir; klasör seçimi kapalı.
DisableDirPage=yes
UsePreviousAppDir=no
PrivilegesRequired=admin
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
OutputDir=Output
OutputBaseFilename=GoodbyeDPI-Turkey-GUI-v{#AppVersion}-Setup
SetupIconFile=..\Assets\hub.ico
UninstallDisplayIcon={app}\{#AppExe}
UninstallDisplayName={#AppName} v{#AppVersion}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
CloseApplications=no

[Languages]
Name: "turkish"; MessagesFile: "compiler:Languages\Turkish.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "..\dist\*"; DestDir: "{app}"; Excludes: "*.pdb"; Flags: ignoreversion recursesubdirs createallsubdirs

[InstallDelete]
; v1.0 "Hub" adıyla kurulmuştu
Type: files; Name: "{app}\{#LegacyExe}"
Type: files; Name: "{app}\{#LegacyExe}.config"

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"
Name: "{autoprograms}\{#AppName} kaldır"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
; Kurulum yönetici olarak çalıştığı için ilk açılış UAC sormadan görevleri kurar.
Filename: "{app}\{#AppExe}"; Parameters: "--show"; WorkingDir: "{app}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent

[UninstallRun]
Filename: "{sys}\taskkill.exe"; Parameters: "/f /im {#AppExe}"; Flags: runhidden; RunOnceId: "KillHub"
Filename: "{sys}\schtasks.exe"; Parameters: "/delete /tn ""GoodbyeDPI-Turkey GUI Autostart"" /f"; Flags: runhidden; RunOnceId: "DelAutostartTask"
Filename: "{sys}\schtasks.exe"; Parameters: "/delete /tn ""GoodbyeDPI-Turkey GUI"" /f"; Flags: runhidden; RunOnceId: "DelShowTask"
Filename: "{sys}\sc.exe"; Parameters: "stop {#SvcName}"; Flags: runhidden; RunOnceId: "StopSvc"
Filename: "{sys}\taskkill.exe"; Parameters: "/f /im goodbyedpi.exe"; Flags: runhidden; RunOnceId: "KillEngine"
Filename: "{sys}\sc.exe"; Parameters: "delete {#SvcName}"; Flags: runhidden; RunOnceId: "DelSvc"
Filename: "{sys}\sc.exe"; Parameters: "stop WinDivert"; Flags: runhidden; RunOnceId: "StopWinDivert"
Filename: "{sys}\sc.exe"; Parameters: "delete WinDivert"; Flags: runhidden; RunOnceId: "DelWinDivert"

[Code]
var
  SvcWasRunning: Boolean;

// Arayüz .NET Framework 4.8 ister; Windows 10 (1903+) ve 11'de hazır gelir.
function InitializeSetup(): Boolean;
var
  Release: Cardinal;
  Code: Integer;
begin
  Result := True;
  if RegQueryDWordValue(HKLM, 'SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full', 'Release', Release) and (Release >= 528040) then
    Exit;
  if MsgBox('Bu program .NET Framework 4.8 gerektirir ve bilgisayarınızda bulunamadı.' + #13#10#13#10 +
            'İndirme sayfası açılsın mı? (Kurduktan sonra bu kurulumu tekrar çalıştırın.)', mbConfirmation, MB_YESNO) = IDYES then
    ShellExec('open', 'https://dotnet.microsoft.com/download/dotnet-framework/net48', '', '', SW_SHOWNORMAL, ewNoWait, Code);
  Result := False;
end;

// Sistem araçları tam yolla ve System32'de çalıştırılır; kurulumun indirildiği klasördeki
// aynı adlı dosyalar (ör. find.exe) yönetici yetkisiyle çalışamaz.
function Run(const Exe, Params: String): Integer;
begin
  if not Exec(ExpandConstant('{sys}\') + Exe, Params, ExpandConstant('{sys}'), SW_HIDE, ewWaitUntilTerminated, Result) then
    Result := -1;
end;

function ServiceStateIs(const State: String): Boolean;
begin
  Result := Run('cmd.exe', '/d /c ""' + ExpandConstant('{sys}\sc.exe') + '" query {#SvcName} | "' +
                ExpandConstant('{sys}\find.exe') + '" "' + State + '""') = 0;
end;

// Güncellemede dosyalar kilitli olmasın: arayüzü ve GoodbyeDPI'ı durdur, sonra geri aç.
function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  WaitStep: Integer;
begin
  SvcWasRunning := ServiceStateIs('RUNNING');
  Run('taskkill.exe', '/f /im {#AppExe}');
  // Arayüzün kendi "Windows ile başlat" görevi artık yok; önceki sürümlerden kalanı sil.
  Run('schtasks.exe', '/delete /tn "GoodbyeDPI-Turkey GUI Autostart" /f');
  // v1.0 ("Hub") üzerine kuruluyorsa eski görevleri de kaldır.
  if FileExists(ExpandConstant('{app}\{#LegacyExe}')) then
  begin
    Run('taskkill.exe', '/f /im {#LegacyExe}');
    Run('schtasks.exe', '/delete /tn "Hub Autostart" /f');
    Run('schtasks.exe', '/delete /tn "Hub" /f');
  end;
  if SvcWasRunning then
  begin
    Run('sc.exe', 'stop {#SvcName}');
    for WaitStep := 0 to 30 do
    begin
      if ServiceStateIs('STOPPED') then
        Break;
      if WaitStep < 30 then
        Sleep(500);
    end;
  end;
  Run('taskkill.exe', '/f /im goodbyedpi.exe');
  // Sürücü .sys dosyasını kilitlemesin diye durdurulur; başka programlar için silinmez.
  Run('sc.exe', 'stop WinDivert');
  Result := '';
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if (CurStep = ssPostInstall) and SvcWasRunning then
  begin
    if (Run('sc.exe', 'start {#SvcName}') <> 0) and (not WizardSilent) then
      MsgBox('GoodbyeDPI hizmeti yeniden başlatılamadı. Uygulamayı açıp hizmeti yeniden başlatabilirsiniz.', mbInformation, MB_OK);
  end;
end;
