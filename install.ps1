# GoodbyeDPI Tray kurulumu (install.cmd bunu cagirir). Resmi GoodbyeDPI surumunu indirip dogrular,
# tray simgesini kaynak koddan derler, servisi kurar ve bu internet hattinda calisan ayari bulur.
# Tekrar calistirmak guvenli (gunceller). Ileri kullanim: -DpiArgs '<goodbyedpi parametreleri>' ayar aramayi atlar.
param([string]$DpiArgs, [switch]$Pause)

$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
    $a = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Pause"
    if ($DpiArgs) { $a += " -DpiArgs `"$DpiArgs`"" }
    try { Start-Process "$PSHOME\powershell.exe" -Verb RunAs -ArgumentList $a } catch { Write-Host 'Yonetici izni verilmedi, kurulum yapilmadi.'; exit 1 }
    exit
}

$ErrorActionPreference = 'Stop'
# Sadece resmi surum. GoodbyeDPI hash yayinlamadigi icin SHA256, resmi surumden indirilen dosyadan alinip buraya sabitlendi.
$pkg    = 'goodbyedpi-0.2.3rc3-2'
$zipUrl = "https://github.com/ValdikSS/GoodbyeDPI/releases/download/0.2.3rc3/$pkg.zip"
$zipSha = '37F96B32D050DADCC930A639EBA68E1CCD57ED5C04A5F77DFCA908F01905A4C5'
# Her sey (loglar dahil) sadece yoneticinin yazabildigi klasorde. Servis SYSTEM olarak calisiyor; yonetici olarak
# kullanicinin yazabildigi bir yere (TEMP gibi) yazmak, dosya degistirme ve symlink saldirilarina kapi acar.
$dst  = "$env:ProgramFiles\GoodbyeDPI"
$tray = "$dst\GoodbyeDPITray.exe"
$uninstallKey = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\GoodbyeDPITray'
New-Item -ItemType Directory -Force $dst | Out-Null
Start-Transcript "$dst\install.log" -Force | Out-Null

try {
    if ($env:PROCESSOR_ARCHITECTURE -ne 'AMD64') { throw 'Sadece 64-bit (x64) Windows destekleniyor.' }
    Stop-Process -Name GoodbyeDPITray -ErrorAction SilentlyContinue
    Stop-Service GoodbyeDPI -ErrorAction SilentlyContinue
    sc.exe stop WinDivert | Out-Null   # surucu yukluyse WinDivert64.sys kilitli kalir, uzerine yazilamaz

    Write-Host 'GoodbyeDPI resmi GitHub surumunden indiriliyor...'
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    # Diske ara dosya yok: hash'i dogrulanan baytlar, ayni baytlardan dogrudan $dst'ye acilir.
    $bytes = (New-Object Net.WebClient).DownloadData($zipUrl)
    $sha = -join ([Security.Cryptography.SHA256]::Create().ComputeHash($bytes) | ForEach-Object { $_.ToString('X2') })
    if ($sha -ne $zipSha) { throw "Indirilen dosya beklenen dosya degil (SHA256 $sha). Kurulum durduruldu." }
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    $zip = New-Object IO.Compression.ZipArchive (New-Object IO.MemoryStream (, $bytes))
    $n = 0
    foreach ($e in $zip.Entries) {
        if ($e.FullName.Replace('\', '/') -like "$pkg/x86_64/?*") {
            [IO.Compression.ZipFileExtensions]::ExtractToFile($e, "$dst\$($e.Name)", $true); $n++
        }
    }
    $zip.Dispose()
    if ($n -ne 3) { throw "Pakette beklenen dosyalar bulunamadi ($n/3)." }
    Copy-Item "$PSScriptRoot\find-mode.ps1", "$PSScriptRoot\uninstall.ps1" $dst -Force

    Write-Host 'Tray simgesi kaynak koddan derleniyor...'
    & "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /codepage:65001 /target:winexe /optimize `
        /r:System.ServiceProcess.dll /r:System.Windows.Forms.dll /r:System.Drawing.dll "/out:$tray" "$PSScriptRoot\GoodbyeDPITray.cs"
    if ($LASTEXITCODE) { throw "csc.exe hata verdi ($LASTEXITCODE)" }

    # Elle baslatilan servis: PC acilinca kendiliginden calismaz. Tray, istenirse oturum acilinca baslatir.
    $dns = '--dns-addr 77.88.8.8 --dns-port 1253 --dnsv6-addr 2a02:6b8::feed:0ff --dnsv6-port 1253'
    $bin = "`"$dst\goodbyedpi.exe`" " + $(if ($DpiArgs) { $DpiArgs } else { "-9 $dns" })
    $svc = Get-CimInstance Win32_Service -Filter "Name='GoodbyeDPI'"
    if ($svc) {
        $r = $svc | Invoke-CimMethod -MethodName Change -Arguments @{ PathName = $bin; StartMode = 'Manual' }
        if ($r.ReturnValue) { throw "Servis guncellenemedi ($($r.ReturnValue))" }
    } else {
        New-Service -Name GoodbyeDPI -BinaryPathName $bin -StartupType Manual -Description 'DPI bypass (GoodbyeDPI). Tray simgesinden acilip kapatilir.' | Out-Null
    }
    # Oturum acmis kullanici servisi baslatip durdurabilsin (RP,WP) ama ayarini degistiremesin. Tray bu yuzden yonetici istemez.
    sc.exe sdset GoodbyeDPI 'D:(A;;CCLCSWRPWPDTLOCRRC;;;SY)(A;;CCDCLCSWRPWPDTLOCRSDRCWDWO;;;BA)(A;;CCLCSWRPWPLOCRRC;;;IU)(A;;CCLCSWLOCRRC;;;SU)' | Out-Null
    if ($LASTEXITCODE) { throw "sc sdset hata verdi ($LASTEXITCODE)" }

    # Her oturum acilisinda gelen sey sadece simge; GoodbyeDPI'in kendisi degil.
    Set-ItemProperty 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run' 'GoodbyeDPI Tray' "`"$tray`""
    $lnk = (New-Object -ComObject WScript.Shell).CreateShortcut("$env:ProgramData\Microsoft\Windows\Start Menu\Programs\GoodbyeDPI.lnk")
    $lnk.TargetPath = $tray
    $lnk.Save()
    # Ayarlar > Uygulamalar listesinde gorunsun, oradan kaldirilabilsin.
    New-Item $uninstallKey -Force | Out-Null
    Set-ItemProperty $uninstallKey DisplayName 'GoodbyeDPI Tray'
    Set-ItemProperty $uninstallKey DisplayIcon $tray
    Set-ItemProperty $uninstallKey UninstallString "`"$PSHOME\powershell.exe`" -NoProfile -ExecutionPolicy Bypass -File `"$dst\uninstall.ps1`""
    Set-ItemProperty $uninstallKey NoModify 1 -Type DWord
    Set-ItemProperty $uninstallKey NoRepair 1 -Type DWord

    if (-not $DpiArgs) { & "$dst\find-mode.ps1" }

    Start-Process "$env:WINDIR\explorer.exe" "`"$tray`""   # explorer uzerinden: simge yonetici olarak degil, normal kullanici olarak calissin
    Write-Host "`nKURULUM TAMAM. Sag alttaki ^ panelindeki D simgesine tikla > Ac." -ForegroundColor Green
}
catch { Write-Host "`nHATA: $_" -ForegroundColor Red; $failed = $true }
finally { Stop-Transcript | Out-Null; if ($Pause) { Read-Host 'Kapatmak icin Enter' } }
if ($failed) { exit 1 }
