# GoodbyeDPI Tray'i tamamen kaldirir. Ayarlar > Uygulamalar > GoodbyeDPI Tray > Kaldir bunu calistirir.
param([switch]$Pause)

$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
    try { Start-Process "$PSHOME\powershell.exe" -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Pause" } catch { }
    exit
}

Stop-Process -Name GoodbyeDPITray -ErrorAction SilentlyContinue
Stop-Service GoodbyeDPI -ErrorAction SilentlyContinue
sc.exe delete GoodbyeDPI | Out-Null
sc.exe stop WinDivert | Out-Null; sc.exe delete WinDivert | Out-Null   # resmi service_remove.cmd ile ayni temizlik
Remove-ItemProperty 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run' 'GoodbyeDPI Tray' -ErrorAction SilentlyContinue
Remove-Item 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\GoodbyeDPITray' -Recurse -ErrorAction SilentlyContinue
Remove-Item "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\GoodbyeDPI.lnk" -ErrorAction SilentlyContinue
Remove-Item 'HKCU:\Software\GoodbyeDPITray' -Recurse -ErrorAction SilentlyContinue
Remove-Item "$env:ProgramFiles\GoodbyeDPI" -Recurse -Force -ErrorAction SilentlyContinue
Write-Host 'GoodbyeDPI Tray kaldirildi.' -ForegroundColor Green
if ($Pause) { Read-Host 'Kapatmak icin Enter' }
