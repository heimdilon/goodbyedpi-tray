# Bu internet hattinda Discord'u acan GoodbyeDPI ayarini dener, ilk calisani servise yazar.
# Kurulum bunu calistirir; tray menusundeki "Discord acilmiyorsa: ayari yeniden bul" da bunu acar.
#Requires -RunAsAdministrator
param([switch]$Pause)
$ErrorActionPreference = 'Stop'
$dir = "$env:ProgramFiles\GoodbyeDPI"
Start-Transcript "$dir\find-mode.log" -Force | Out-Null   # yonetici-only klasor; kullanicinin yazabildigi TEMP'e degil
try {
    $exe = "$dir\goodbyedpi.exe"
    $dns = '--dns-addr 77.88.8.8 --dns-port 1253 --dnsv6-addr 2a02:6b8::feed:0ff --dnsv6-port 1253'
    # Sira: once resmi/yaygin modlar, sonra daha agresif hileler.
    $modes = '-9', '-5', '-5 --set-ttl 5', '-5 --set-ttl 3', '-9 --set-ttl 5', '-9 --set-ttl 3',
             '-9 --frag-by-sni', '-9 --fake-with-sni www.google.com', '-1 -q'
    function Get-Code($url) { curl.exe -s -o NUL -w '%{http_code}' --max-time 6 $url }

    $wasOn = (Get-Service GoodbyeDPI).Status -eq 'Running'
    Stop-Service GoodbyeDPI
    Write-Host 'Discord icin calisan GoodbyeDPI ayari araniyor (discord/gateway/cdn/google):'
    $winner = $null
    foreach ($m in $modes) {
        $p = Start-Process $exe "$m $dns" -WindowStyle Hidden -PassThru
        Start-Sleep -Seconds 2
        ipconfig /flushdns | Out-Null
        $codes = @(Get-Code 'https://discord.com/api/v9/gateway')
        if ($codes[0] -eq '200') {
            $codes += 'https://gateway.discord.gg', 'https://cdn.discordapp.com', 'https://www.google.com' | ForEach-Object { Get-Code $_ }
        }
        Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue   # hatali parametreyle zaten kapanmis olabilir
        Start-Sleep -Seconds 1
        $ok = $codes[0] -eq '200' -and $codes -notcontains '000'
        Write-Host ('  {0,-36} {1}  {2}' -f $m, ($codes -join '/'), $(if ($ok) { 'CALISIYOR' } else { '-' }))
        if ($ok) { $winner = $m; break }
    }
    if ($winner) {
        $r = Get-CimInstance Win32_Service -Filter "Name='GoodbyeDPI'" |
            Invoke-CimMethod -MethodName Change -Arguments @{ PathName = "`"$exe`" $winner $dns" }
        if ($r.ReturnValue) { throw "Servis guncellenemedi ($($r.ReturnValue))" }
        Write-Host "SECILEN AYAR: $winner" -ForegroundColor Green
    } else {
        Write-Warning 'Hicbir ayar Discord''u acamadi; servis ayari degistirilmedi.'
    }
    if ($wasOn) { Start-Service GoodbyeDPI }
}
finally {
    Stop-Transcript | Out-Null
    if ($Pause) { Read-Host 'Kapatmak icin Enter' }
}
