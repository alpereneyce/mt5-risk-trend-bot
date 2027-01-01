# Windows desktop setup for RiskTrend demo-only observation. No credentials or orders.
[CmdletBinding()]
param([switch]$SelfTest)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$payload = Join-Path $root "payload"
$state = Join-Path $env:LOCALAPPDATA "RiskTrend"
$taskName = "RiskTrend-Demo-Health"

function Assert-MetaQuotesSignature([string]$Path) {
    $sig = Get-AuthenticodeSignature -LiteralPath $Path
    if ($sig.Status -ne "Valid" -or !$sig.SignerCertificate -or $sig.SignerCertificate.Subject -notmatch "MetaQuotes") {
        throw "MetaQuotes dijital imzasi dogrulanamadi. Dosya calistirilmayacak."
    }
}
function Assert-Hash([string]$Path,[string]$Expected) {
    if ($Expected -notmatch '^[a-fA-F0-9]{64}$' -or (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -ne $Expected) {
        throw "SHA256 dogrulamasi basarisiz: $(Split-Path -Leaf $Path)"
    }
}
function Get-InstalledDemoTerminal {
    # Never start/stop an existing terminal or guess among concurrent installations.
    $processes = @(Get-Process terminal64 -ErrorAction SilentlyContinue)
    if ($processes.Count -ne 1 -or !$processes[0].Path) {
        throw "Yalnizca bir MT5 terminali acik olmali. Diger terminali gerekiyorsa kendin kapat."
    }
    $exe = $processes[0].Path
    Assert-MetaQuotesSignature $exe
    $install = Split-Path -Parent $exe
    $originRoot = Join-Path $env:APPDATA "MetaQuotes\Terminal"
    $matches = @()
    if (Test-Path -LiteralPath $originRoot) {
        foreach ($d in Get-ChildItem -LiteralPath $originRoot -Directory) {
            $origin = Join-Path $d.FullName "origin.txt"
            if (!(Test-Path -LiteralPath $origin -PathType Leaf)) { continue }
            try {
                $recorded = (Get-Content -LiteralPath $origin -Raw).Trim().TrimEnd('\')
                if ($recorded -eq $install.TrimEnd('\') -and (Test-Path -LiteralPath (Join-Path $d.FullName "MQL5") -PathType Container)) {
                    $matches += $d.FullName
                }
            } catch { continue }
        }
    }
    if (Test-Path -LiteralPath (Join-Path $install "MQL5") -PathType Container) { $matches += $install }
    $matches = @($matches | Select-Object -Unique)
    if (!$matches.Count) { throw "MT5 veri klasoru bulunamadi. MT5 File > Open Data Folder ac ve kurulumun tamamlandigini kontrol et." }
    if ($matches.Count -eq 1) { $data = $matches[0] } else {
        Write-Host "Birden fazla veri klasoru bulundu. MT5 File > Open Data Folder ile gercek klasoru kontrol et."
        for ($i=0; $i -lt $matches.Count; $i++) { Write-Host ("{0}: {1}" -f ($i+1),$matches[$i]) }
        $answer = Read-Host "Klasor numarasi (iptal icin ENTER)"
        $idx=0
        if (![int]::TryParse($answer,[ref]$idx) -or $idx -lt 1 -or $idx -gt $matches.Count) { throw "Klasor secilmedi." }
        $data=$matches[$idx-1]
    }
    Write-Host "Terminal: $exe"
    Write-Host "Veri klasoru: $data"
    if ((Read-Host "Bu klasor MT5 File > Open Data Folder ile ayni mi? EVET yaz") -cne "EVET") { throw "Klasor onaylanmadi." }
    return @{Terminal=$exe; DataDirectory=$data}
}
function Read-PayloadManifest {
    $manifestPath = Join-Path $payload "manifest.json"
    if (!(Test-Path -LiteralPath $manifestPath -PathType Leaf)) { throw "Dogrulanmis EX5 paketi eksik. ZIP paketinin tamamini cikart." }
    $manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
    if ($manifest.schema -ne 1 -or $manifest.scope -ne "demo_monitor_only" -or $manifest.source_commit -notmatch '^[a-f0-9]{40}$') {
        throw "Gecersiz paket manifesti."
    }
    Assert-Hash (Join-Path $payload "RiskTrend.ex5") $manifest.ex5_sha256
    return $manifest
}
function Install-OfficialMT5 {
    # The signed official web installer presents its own installation/licence UI.
    if ((Read-Host "Resmi ucretsiz MT5 kurulumunu acmak icin EVET yaz") -cne "EVET") { return }
    $temp = Join-Path ([IO.Path]::GetTempPath()) ("RiskTrend-MT5-" + [guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $temp | Out-Null
    try {
        $installer = Join-Path $temp "mt5setup.exe"
        Invoke-WebRequest -UseBasicParsing -Uri "https://download.terminal.free/cdn/web/metaquotes.ltd/mt5/mt5setup.exe" -OutFile $installer
        Assert-MetaQuotesSignature $installer
        Write-Host "Resmi kurulum imzasi dogrulandi. Lisans ve kurulum ekranini kendin onayla."
        $p=Start-Process -FilePath $installer -Wait -PassThru
        if ($p.ExitCode -ne 0) { throw "Kurucu cikis kodu: $($p.ExitCode). Kurulum tamamlandi denemez." }
        Write-Host "Kurucu kapandi. MT5'i ac ve mevcut DEMO hesabina yalniz yatirimci (investor) parolasi ile gir."
    } finally {
        Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
    }
}
function Install-RiskTrendFiles {
    $manifest=Read-PayloadManifest
    $target=Get-InstalledDemoTerminal
    Write-Host "Bu adim EA'yi grafikte baslatmaz ve emir iznini acmaz."
    $folder=Join-Path $target.DataDirectory "MQL5\Experts\RiskTrend"
    $dest=Join-Path $folder "RiskTrend.ex5"
    if (Test-Path -LiteralPath $dest) {
        Assert-Hash $dest $manifest.ex5_sha256
        Write-Host "Ayni dogrulanmis EX5 zaten mevcut."
    } else {
        New-Item -ItemType Directory -Force -Path $folder | Out-Null
        Copy-Item -LiteralPath (Join-Path $payload "RiskTrend.ex5") -Destination $dest
        Assert-Hash $dest $manifest.ex5_sha256
    }
    Write-Host "EX5 yuklendi. MT5 Navigator > Expert Advisors > Refresh > RiskTrend > RiskTrend."
    Write-Host "Sadece DEMO investor hesabi. EURUSD H4 grafigine bir kez ekle."
    Write-Host "Algo Trading KAPALI, Common > Allow Algo Trading KAPALI, Inputs > InpEnableEntries=false."
    Write-Host "MONITOR ONLY paneli gorunup heartbeat olustuktan sonra 3. adima gec."
}
function Start-DemoMonitor {
    $manifest=Read-PayloadManifest
    $target=Get-InstalledDemoTerminal
    $installed=Join-Path $target.DataDirectory "MQL5\Experts\RiskTrend\RiskTrend.ex5"
    Assert-Hash $installed $manifest.ex5_sha256
    if ((Read-Host "DEMO investor hesabi, Algo Trading KAPALI, InpEnableEntries=false ve tek EA dogru mu? EVET yaz") -cne "EVET") { return }
    . (Join-Path $PSScriptRoot "heartbeat_reader.ps1")
    $heartbeat=Join-Path $target.DataDirectory "MQL5\Files\RiskTrend\heartbeat.csv"
    $first=Read-RiskTrendHeartbeat -Heartbeat $heartbeat -Now ([DateTime]::UtcNow)
    if ($first.status -ne "demo_monitor_only" -or !$first.fresh) { throw "Gozlem baslamadi: $($first.status). DEMO EA'yi MONITOR ONLY durumunda calistir." }
    # A fresh, changing heartbeat is required rather than a potentially stale file.
    Start-Sleep -Seconds 35
    $second=Read-RiskTrendHeartbeat -Heartbeat $heartbeat -Now ([DateTime]::UtcNow)
    if ($second.status -ne "demo_monitor_only" -or !$second.fresh -or $second.timestamp_unix -le $first.timestamp_unix) {
        throw "Yeni saglikli heartbeat dogrulanamadi. Gozlem baslatilmadi."
    }
    if (Get-ScheduledTask -TaskName $taskName -TaskPath "\" -ErrorAction SilentlyContinue) {
        throw "Mevcut RiskTrend gorevi var. Once durumunu kontrol et; kayitlarin uzerine yazilmayacak."
    }
    $runDir=Join-Path $state ("week-" + (Get-Date -Format "yyyyMMdd-HHmmss") + "-" + [guid]::NewGuid().ToString("N").Substring(0,8))
    $toolDir=Join-Path $runDir "tools"
    New-Item -ItemType Directory -Path $toolDir -Force | Out-Null
    foreach ($name in @("heartbeat_reader.ps1","monitor_mt5.ps1","install_monitor_task.ps1","verify_demo_history.py")) {
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination $toolDir
    }
    $health=Join-Path $runDir "health.json"
    $history=Join-Path $runDir "demo-week.jsonl"
    & (Join-Path $toolDir "install_monitor_task.ps1") -Terminal $target.Terminal -DataDirectory $target.DataDirectory -OutputPath $health -HistoryPath $history
    $task=Get-ScheduledTask -TaskName $taskName -TaskPath "\"
    if (!$task -or $task.Description -notlike "RiskTrend read-only monitor*") { throw "Gorev dogrulanamadi." }
    Write-Host "Kayit gorevi olusturuldu. Ilk ornek yaklasik 1 dakika sonra, sonraki ornekler her 5 dakikada."
    Write-Host "168 saatlik gercek kayit olusana dek test tamamlandi sayilmaz."
    Write-Host "Kayit klasoru: $runDir"
    Write-Host "PC uykuya gecmemeli; Windows oturumu ve MT5 acik kalmali. Ekrani kapatabilirsin."
    Start-Process explorer.exe -ArgumentList ('"{0}"' -f $runDir)
}
function Show-Status {
    $task=Get-ScheduledTask -TaskName $taskName -TaskPath "\" -ErrorAction SilentlyContinue
    if ($task -and $task.Description -like "RiskTrend read-only monitor*") {
        Write-Host "RiskTrend gorevi: $($task.State)"
        Get-ScheduledTaskInfo -TaskName $taskName -TaskPath "\" | Select-Object LastRunTime,LastTaskResult,NextRunTime | Format-List
    } else { Write-Host "RiskTrend gozlem gorevi bulunamadi." }
    if (Test-Path -LiteralPath $state) { Start-Process explorer.exe -ArgumentList ('"{0}"' -f $state) }
}
function Stop-DemoMonitor {
    $task=Get-ScheduledTask -TaskName $taskName -TaskPath "\" -ErrorAction SilentlyContinue
    if (!$task -or $task.Description -notlike "RiskTrend read-only monitor*") { Write-Host "RiskTrend gorevi bulunamadi."; return }
    if ((Read-Host "Gozlem gorevini kaldirmak icin EVET yaz (kayitlar saklanir)") -cne "EVET") { return }
    Unregister-ScheduledTask -TaskName $taskName -TaskPath "\" -Confirm:$false
    Write-Host "Gozlem gorevi kaldirildi. MT5 ve kayit dosyalari degismedi."
}
if ($SelfTest) {
    $f=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString("N")+".txt")
    try {
        [IO.File]::WriteAllText($f,"RiskTrend-test")
        Assert-Hash $f (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash
        $rejected=$false
        try { Assert-Hash $f ("0"*64) } catch { $rejected=$true }
        if (!$rejected) { throw "Wrong hash was not rejected." }
        Write-Output "PASS: Windows desktop setup hash validation (no installer/task effects)."
    } finally { Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue }
    return
}
if ($PSVersionTable.PSEdition -ne "Desktop") { throw "Windows PowerShell 5.1 ile Baslat.cmd kullan." }
do {
    Write-Host ""
    Write-Host "RISK TREND v0.8 - DEMO KURULUM / GOZLEM" -ForegroundColor Cyan
    Write-Host "1. Resmi MT5 kurucusunu indir ve ac (MT5 zaten yukluyse atla)"
    Write-Host "2. Dogrulanmis RiskTrend EX5 dosyasini kur (MT5 ve demo oturumu acik)"
    Write-Host "3. EA paneli MONITOR ONLY iken 7 gunluk gozlemi baslat"
    Write-Host "4. Gozlem durumunu ve kayit klasorunu ac"
    Write-Host "5. Gozlem gorevini kaldir (kayitlar kalir)"
    Write-Host "0. Cikis"
    $choice=Read-Host "Secim"
    try {
        switch ($choice) {
            "1" { Install-OfficialMT5 }
            "2" { Install-RiskTrendFiles }
            "3" { Start-DemoMonitor }
            "4" { Show-Status }
            "5" { Stop-DemoMonitor }
            "0" { }
            default { Write-Host "Gecersiz secim." }
        }
    } catch { Write-Host ("DURDU: " + $_.Exception.Message) -ForegroundColor Yellow }
} while ($choice -ne "0")
