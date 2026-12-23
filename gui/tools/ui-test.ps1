param(
    [Parameter(Mandatory)]
    [string]$Exe
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

# UI Automation ve klavye/fare girişi için gerekli bileşenler
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -AssemblyName System.Windows.Forms

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

public static class NativeUiInput {
    [DllImport("user32.dll")]
    public static extern bool SetForegroundWindow(IntPtr hWnd);

    [DllImport("user32.dll")]
    public static extern bool SetCursorPos(int x, int y);

    [DllImport("user32.dll")]
    public static extern void mouse_event(uint dwFlags, uint dx, uint dy, uint dwData, UIntPtr dwExtraInfo);

    public const uint MOUSEEVENTF_LEFTDOWN = 0x0002;
    public const uint MOUSEEVENTF_LEFTUP   = 0x0004;
}
'@

# Tüm beklemeler için tek yardımcı fonksiyon
function Wait-Until {
    param(
        [Parameter(Mandatory)][scriptblock]$Condition,
        [Parameter(Mandatory)][int]$Seconds,
        [Parameter(Mandatory)][string]$ErrorMessage
    )
    $deadline = (Get-Date).AddSeconds($Seconds)
    while ((Get-Date) -lt $deadline) {
        if (& $Condition) { return }
        Start-Sleep -Milliseconds 250
    }
    if (& $Condition) { return }
    throw $ErrorMessage
}

function Get-ServiceImagePath {
    $key = 'HKLM:\SYSTEM\CurrentControlSet\Services\GoodbyeDPI'
    if (-not (Test-Path $key)) { return $null }
    try { (Get-ItemProperty -Path $key -Name ImagePath -ErrorAction Stop).ImagePath }
    catch { $null }
}

function Split-ImagePath {
    param([string]$ImagePath)
    if ([string]::IsNullOrWhiteSpace($ImagePath)) { return @{ Exe = ''; Args = '' } }
    $s = $ImagePath.Trim()
    if ($s.StartsWith('"')) {
        $q = $s.IndexOf('"', 1)
        if ($q -lt 0) { return @{ Exe = $s.Trim('"'); Args = '' } }
        return @{ Exe = $s.Substring(1, $q - 1); Args = $s.Substring($q + 1).Trim() }
    }
    $m = [regex]::Match($s, '^(.*?\.exe)(?:\s+(.*))?$', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
    if ($m.Success) {
        return @{ Exe = $m.Groups[1].Value; Args = $m.Groups[2].Value.Trim() }
    }
    $sp = $s.IndexOf(' ')
    if ($sp -lt 0) { return @{ Exe = $s; Args = '' } }
    return @{ Exe = $s.Substring(0, $sp); Args = $s.Substring($sp + 1).Trim() }
}

function Find-ToggleButton {
    param(
        [Parameter(Mandatory)][System.Windows.Automation.AutomationElement]$Root,
        [Parameter(Mandatory)][string]$Name
    )
    $cond = [System.Windows.Automation.AndCondition]::new([System.Windows.Automation.Condition[]]@(
        [System.Windows.Automation.PropertyCondition]::new(
            [System.Windows.Automation.AutomationElement]::ControlTypeProperty,
            [System.Windows.Automation.ControlType]::Button
        ),
        [System.Windows.Automation.PropertyCondition]::new(
            [System.Windows.Automation.AutomationElement]::NameProperty,
            $Name
        ),
        [System.Windows.Automation.PropertyCondition]::new(
            [System.Windows.Automation.AutomationElement]::IsTogglePatternAvailableProperty,
            $true
        )
    ))
    return $Root.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $cond)
}

function Find-RadioButton {
    param(
        [Parameter(Mandatory)][System.Windows.Automation.AutomationElement]$Root,
        [Parameter(Mandatory)][string]$Name
    )
    $cond = [System.Windows.Automation.AndCondition]::new([System.Windows.Automation.Condition[]]@(
        [System.Windows.Automation.PropertyCondition]::new(
            [System.Windows.Automation.AutomationElement]::ControlTypeProperty,
            [System.Windows.Automation.ControlType]::RadioButton
        ),
        [System.Windows.Automation.PropertyCondition]::new(
            [System.Windows.Automation.AutomationElement]::NameProperty,
            $Name
        )
    ))
    return $Root.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $cond)
}

function Get-ToggleState {
    param([Parameter(Mandatory)][System.Windows.Automation.AutomationElement]$Element)
    $toggle = [System.Windows.Automation.TogglePattern]$Element.GetCurrentPattern(
        [System.Windows.Automation.TogglePattern]::Pattern
    )
    return $toggle.Current.ToggleState
}

function Set-ToggleState {
    param(
        [Parameter(Mandatory)][System.Windows.Automation.AutomationElement]$Element,
        [Parameter(Mandatory)][bool]$WantOn
    )
    $toggle = [System.Windows.Automation.TogglePattern]$Element.GetCurrentPattern(
        [System.Windows.Automation.TogglePattern]::Pattern
    )
    $target = if ($WantOn) { [System.Windows.Automation.ToggleState]::On } else { [System.Windows.Automation.ToggleState]::Off }
    if ($toggle.Current.ToggleState -ne $target) {
        $toggle.Toggle()
    }
}

# WPF RadioButton'da Click olayını tetiklemek için odak + boşluk, gerekirse fare tıklaması kullan
function Invoke-RadioSelect {
    param(
        [Parameter(Mandatory)][System.Windows.Automation.AutomationElement]$Window,
        [Parameter(Mandatory)][System.Windows.Automation.AutomationElement]$Radio
    )
    try {
        $hwnd = [IntPtr]$Window.Current.NativeWindowHandle
        if ($hwnd -ne [IntPtr]::Zero) {
            $null = [NativeUiInput]::SetForegroundWindow($hwnd)
        }
    } catch {}

    try {
        $Radio.SetFocus()
        Start-Sleep -Milliseconds 150
        [System.Windows.Forms.SendKeys]::SendWait(' ')
        Start-Sleep -Milliseconds 250
    } catch {}

    $selected = $false
    try {
        $sel = [System.Windows.Automation.SelectionItemPattern]$Radio.GetCurrentPattern(
            [System.Windows.Automation.SelectionItemPattern]::Pattern
        )
        $selected = $sel.Current.IsSelected
    } catch {}

    if (-not $selected) {
        $rect = $Radio.Current.BoundingRectangle
        if (-not $rect.IsEmpty -and $rect.Width -gt 0 -and $rect.Height -gt 0) {
            $x = [int][Math]::Round($rect.Left + ($rect.Width / 2.0))
            $y = [int][Math]::Round($rect.Top + ($rect.Height / 2.0))
            $null = [NativeUiInput]::SetCursorPos($x, $y)
            Start-Sleep -Milliseconds 80
            [NativeUiInput]::mouse_event([NativeUiInput]::MOUSEEVENTF_LEFTDOWN, 0, 0, 0, [UIntPtr]::Zero)
            Start-Sleep -Milliseconds 50
            [NativeUiInput]::mouse_event([NativeUiInput]::MOUSEEVENTF_LEFTUP, 0, 0, 0, [UIntPtr]::Zero)
        }
    }
}

function Write-Diagnostics {
    param([System.Windows.Automation.AutomationElement]$Window)

    Write-Host '--- TANILAMA ---'

    try {
        $svc = Get-Service -Name 'GoodbyeDPI' -ErrorAction SilentlyContinue
        if ($svc) {
            Write-Host "Hizmet: Status=$($svc.Status), StartType=$($svc.StartType)"
        } else {
            Write-Host 'Hizmet: Yok'
        }
    } catch {
        Write-Host "Hizmet okunamadı: $($_.Exception.Message)"
    }

    try {
        $procs = @(Get-Process -Name 'goodbyedpi' -ErrorAction SilentlyContinue)
        if ($procs.Count -gt 0) {
            Write-Host "goodbyedpi süreçleri: $(($procs | ForEach-Object { $_.Id }) -join ', ')"
        } else {
            Write-Host 'goodbyedpi süreçleri: Yok'
        }
    } catch {}

    try {
        $img = Get-ServiceImagePath
        Write-Host "ImagePath: $(if ($img) { $img } else { '(yok)' })"
    } catch {
        Write-Host "ImagePath okunamadı: $($_.Exception.Message)"
    }

    Write-Host 'Pencere metinleri:'
    try {
        if ($null -ne $Window) {
            $all = $Window.FindAll(
                [System.Windows.Automation.TreeScope]::Descendants,
                [System.Windows.Automation.Condition]::TrueCondition
            )
            foreach ($el in $all) {
                try {
                    $name = $el.Current.Name
                    if (-not [string]::IsNullOrWhiteSpace($name)) {
                        $ct = $el.Current.ControlType.ProgrammaticName
                        Write-Host "  [$ct] $name"
                    }
                } catch {}
            }
        } else {
            Write-Host '  (pencere bulunamadı)'
        }
    } catch {
        Write-Host "  Pencere metinleri okunamadı: $($_.Exception.Message)"
    }

    Write-Host 'Son 10 Sistem olayı:'
    try {
        $events = Get-WinEvent -LogName System -MaxEvents 10 -ErrorAction Stop
        foreach ($ev in $events) {
            $msg = (($ev.Message -replace '\r?\n', ' ') -replace '\s+', ' ').Trim()
            if ($msg.Length -gt 240) { $msg = $msg.Substring(0, 240) + '...' }
            Write-Host "  [$($ev.TimeCreated.ToString('HH:mm:ss'))] Id=$($ev.Id) $($ev.LevelDisplayName) $($ev.ProviderName): $msg"
        }
    } catch {
        Write-Host "  Sistem olayları okunamadı: $($_.Exception.Message)"
    }
}

$script:appProc = $null
$script:mainWin = $null
$script:mainSwitch = $null

try {
    if (-not (Test-Path -LiteralPath $Exe)) {
        throw "Kurulu exe bulunamadı: $Exe"
    }
    $Exe = (Resolve-Path -LiteralPath $Exe).Path
    $installDir = Split-Path -Parent $Exe
    $expectedEngine = Join-Path $installDir 'engine\goodbyedpi\x86_64\goodbyedpi.exe'

    # (1) Başlangıçta hizmet yok; programı --show ile başlat ve görev + ana pencereyi doğrula
    if (Get-Service -Name 'GoodbyeDPI' -ErrorAction SilentlyContinue) {
        throw 'Test başında GoodbyeDPI hizmeti zaten mevcut'
    }

    $script:appProc = Start-Process -FilePath $Exe -ArgumentList '--show' -PassThru

    Wait-Until -Seconds 30 -ErrorMessage 'Ana pencere 30 sn içinde açılmadı' -Condition {
        $script:appProc.Refresh()
        if ($script:appProc.HasExited) {
            throw "Program beklenmedik şekilde kapandı (çıkış kodu: $($script:appProc.ExitCode))"
        }
        $cond = [System.Windows.Automation.AndCondition]::new([System.Windows.Automation.Condition[]]@(
            [System.Windows.Automation.PropertyCondition]::new(
                [System.Windows.Automation.AutomationElement]::ProcessIdProperty,
                $script:appProc.Id
            ),
            [System.Windows.Automation.PropertyCondition]::new(
                [System.Windows.Automation.AutomationElement]::ControlTypeProperty,
                [System.Windows.Automation.ControlType]::Window
            )
        ))
        $script:mainWin = [System.Windows.Automation.AutomationElement]::RootElement.FindFirst(
            [System.Windows.Automation.TreeScope]::Children,
            $cond
        )
        return ($null -ne $script:mainWin)
    }

    Wait-Until -Seconds 20 -ErrorMessage '"GoodbyeDPI-Turkey GUI" zamanlanmış görevi 20 sn içinde oluşmadı' -Condition {
        schtasks.exe /query /tn 'GoodbyeDPI-Turkey GUI' *> $null
        return ($LASTEXITCODE -eq 0)
    }

    if (Get-Service -Name 'GoodbyeDPI' -ErrorAction SilentlyContinue) {
        throw 'Başlangıçta GoodbyeDPI hizmeti beklenmiyordu'
    }

    Wait-Until -Seconds 15 -ErrorMessage 'GoodbyeDPI güç düğmesi bulunamadı' -Condition {
        $script:mainSwitch = Find-ToggleButton -Root $script:mainWin -Name 'GoodbyeDPI'
        return ($null -ne $script:mainSwitch)
    }

    Write-Host 'OK (1) Hizmet yok, ana pencere açıldı ve zamanlanmış görev oluştu'

    # (2) Güç düğmesini aç ve hizmet/süreç/ImagePath/StartType doğrula
    Set-ToggleState -Element $script:mainSwitch -WantOn $true

    Wait-Until -Seconds 40 -ErrorMessage 'GoodbyeDPI hizmeti 40 sn içinde beklenen şekilde başlamadı' -Condition {
        $svc = Get-Service -Name 'GoodbyeDPI' -ErrorAction SilentlyContinue
        if (-not $svc -or $svc.Status -ne 'Running' -or $svc.StartType -ne 'Automatic') { return $false }
        $procs = @(Get-Process -Name 'goodbyedpi' -ErrorAction SilentlyContinue)
        if ($procs.Count -eq 0) { return $false }
        $parts = Split-ImagePath (Get-ServiceImagePath)
        return (($parts.Exe -ieq $expectedEngine) -and $parts.Args.Contains('-5 --set-ttl 5'))
    }

    $initialPids = @(Get-Process -Name 'goodbyedpi' -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Id)
    # Svc.Start() içindeki 1200 ms beklemenin tamamlanması için meşgul penceresini izle
    $busyUntil = (Get-Date).AddSeconds(2.5)
    Write-Host "OK (2) Hizmet Running (Automatic), goodbyedpi PID=$($initialPids -join ','), Standart profil aktif"

    # (3) Çalışırken internet erişimi
    $httpOk = $false
    $lastHttpErr = $null
    $okAttempt = 0
    for ($attempt = 1; $attempt -le 3; $attempt++) {
        try {
            $resp = Invoke-WebRequest -Uri 'https://github.com' -TimeoutSec 15
            if ($resp.StatusCode -eq 200) {
                $httpOk = $true
                $okAttempt = $attempt
                break
            }
            $lastHttpErr = "HTTP $($resp.StatusCode)"
        } catch {
            $lastHttpErr = $_.Exception.Message
        }
        if ($attempt -lt 3) { Start-Sleep -Seconds 2 }
    }
    if (-not $httpOk) {
        throw "https://github.com erişimi 3 denemede 200 dönmedi: $lastHttpErr"
    }
    Write-Host "OK (3) https://github.com 200 döndü (deneme $okAttempt)"

    # (4) "Alternatif 2" profilini seç: Running, yeni PID, parametreler tam "-5"
    $remMs = ($busyUntil - (Get-Date)).TotalMilliseconds
    if ($remMs -gt 0) { Start-Sleep -Milliseconds ([int]$remMs) }

    $alt2 = Find-RadioButton -Root $script:mainWin -Name 'Alternatif 2'
    if ($null -eq $alt2) {
        throw '"Alternatif 2" profil satırı bulunamadı'
    }

    Invoke-RadioSelect -Window $script:mainWin -Radio $alt2
    $retry = @{ At = Get-Date }

    Wait-Until -Seconds 40 -ErrorMessage '"Alternatif 2" profiline geçiş 40 sn içinde tamamlanmadı' -Condition {
        $parts = Split-ImagePath (Get-ServiceImagePath)
        if (($parts.Args -cne '-5') -and (((Get-Date) - $retry.At).TotalSeconds -ge 4)) {
            Invoke-RadioSelect -Window $script:mainWin -Radio $alt2
            $retry.At = Get-Date
        }
        $svc = Get-Service -Name 'GoodbyeDPI' -ErrorAction SilentlyContinue
        if (-not $svc -or $svc.Status -ne 'Running') { return $false }
        $procs = @(Get-Process -Name 'goodbyedpi' -ErrorAction SilentlyContinue)
        $pidChanged = ($procs.Count -gt 0) -and (@($procs | Where-Object { $initialPids -contains $_.Id }).Count -eq 0)
        return ($pidChanged -and ($parts.Exe -ieq $expectedEngine) -and ($parts.Args -ceq '-5'))
    }

    $newPids = @(Get-Process -Name 'goodbyedpi' -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Id)
    $busyUntil = (Get-Date).AddSeconds(2.5)
    Write-Host "OK (4) Alternatif 2 aktif, yeni PID=$($newPids -join ','), ImagePath parametreleri '-5'"

    # (5) "Windows ile başlat" kapat: StartType Manual, hizmet hâlâ Running
    $remMs = ($busyUntil - (Get-Date)).TotalMilliseconds
    if ($remMs -gt 0) { Start-Sleep -Milliseconds ([int]$remMs) }

    $autoSwitch = Find-ToggleButton -Root $script:mainWin -Name 'Windows ile başlat'
    if ($null -eq $autoSwitch) {
        throw '"Windows ile başlat" düğmesi bulunamadı'
    }

    Set-ToggleState -Element $autoSwitch -WantOn $false
    $retry = @{ At = Get-Date }

    Wait-Until -Seconds 15 -ErrorMessage '"Windows ile başlat" 15 sn içinde Manual olmadı' -Condition {
        if ((((Get-Date) - $retry.At).TotalSeconds -ge 3) -and ((Get-ToggleState $autoSwitch) -eq [System.Windows.Automation.ToggleState]::On)) {
            Set-ToggleState -Element $autoSwitch -WantOn $false
            $retry.At = Get-Date
        }
        $svc = Get-Service -Name 'GoodbyeDPI' -ErrorAction SilentlyContinue
        return ($svc -and $svc.StartType -eq 'Manual' -and $svc.Status -eq 'Running')
    }

    Write-Host 'OK (5) Windows ile başlat kapatıldı: StartType Manual, hizmet hâlâ Running'
    Start-Sleep -Milliseconds 300

    # (6) Güç düğmesini kapat: Stopped ve goodbyedpi süreci yok
    Set-ToggleState -Element $script:mainSwitch -WantOn $false
    $retry = @{ At = Get-Date }

    Wait-Until -Seconds 40 -ErrorMessage 'GoodbyeDPI 40 sn içinde durmadı' -Condition {
        if ((((Get-Date) - $retry.At).TotalSeconds -ge 5) -and ((Get-ToggleState $script:mainSwitch) -eq [System.Windows.Automation.ToggleState]::On)) {
            Set-ToggleState -Element $script:mainSwitch -WantOn $false
            $retry.At = Get-Date
        }
        $svc = Get-Service -Name 'GoodbyeDPI' -ErrorAction SilentlyContinue
        $procs = @(Get-Process -Name 'goodbyedpi' -ErrorAction SilentlyContinue)
        return ($svc -and $svc.Status -eq 'Stopped' -and $procs.Count -eq 0)
    }

    Write-Host 'OK (6) Hizmet Stopped ve goodbyedpi süreci yok'
    Start-Sleep -Milliseconds 1500

    # (7) Yeniden aç, pencereyi kapat; süreç biter, hizmet Running kalır
    Set-ToggleState -Element $script:mainSwitch -WantOn $true
    $retry = @{ At = Get-Date }

    Wait-Until -Seconds 40 -ErrorMessage 'GoodbyeDPI 40 sn içinde yeniden başlamadı' -Condition {
        if ((((Get-Date) - $retry.At).TotalSeconds -ge 5) -and ((Get-ToggleState $script:mainSwitch) -eq [System.Windows.Automation.ToggleState]::Off)) {
            Set-ToggleState -Element $script:mainSwitch -WantOn $true
            $retry.At = Get-Date
        }
        $svc = Get-Service -Name 'GoodbyeDPI' -ErrorAction SilentlyContinue
        $procs = @(Get-Process -Name 'goodbyedpi' -ErrorAction SilentlyContinue)
        return ($svc -and $svc.Status -eq 'Running' -and $procs.Count -gt 0)
    }

    Start-Sleep -Seconds 2
    $script:appProc.Refresh()
    $null = $script:appProc.CloseMainWindow()

    Wait-Until -Seconds 20 -ErrorMessage 'Pencere kapatılınca program 20 sn içinde sonlanmadı' -Condition {
        $script:appProc.Refresh()
        return $script:appProc.HasExited
    }

    Start-Sleep -Seconds 1
    $finalSvc = Get-Service -Name 'GoodbyeDPI' -ErrorAction SilentlyContinue
    if (-not $finalSvc -or $finalSvc.Status -ne 'Running') {
        throw "Pencere kapandıktan sonra GoodbyeDPI hizmeti Running kalmadı (durum: $($finalSvc.Status))"
    }

    Write-Host 'OK (7) Yeniden açıldı, pencere kapatılınca süreç bitti ve hizmet Running kaldı'
    exit 0
}
catch {
    Write-Host "HATA: $($_.Exception.Message)"
    Write-Diagnostics -Window $script:mainWin
    if ($null -ne $script:appProc) {
        try {
            $script:appProc.Refresh()
            if (-not $script:appProc.HasExited) {
                $script:appProc.Kill()
            }
        } catch {}
    }
    exit 1
}
