param(
    [Parameter(Mandatory=$true)][string]$Terminal,
    [Parameter(Mandatory=$true)][string]$Expert,
    [string]$OutputDirectory=(Join-Path $PWD "native-tester-output"),
    [ValidateRange(100,600)][int]$DurationSeconds=110,
    [switch]$UseDemoSecrets
)
# Disposable Windows CI only. Real EA, read-only demo investor login, no entry or management permission.
$ErrorActionPreference="Stop"
. (Join-Path $PSScriptRoot "mt5_readiness.ps1")
. (Join-Path $PSScriptRoot "heartbeat_reader.ps1")
$terminal=(Resolve-Path -LiteralPath $Terminal).Path
$expert=(Resolve-Path -LiteralPath $Expert).Path
$root=Split-Path -Parent $terminal
New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null
$out=(Resolve-Path -LiteralPath $OutputDirectory).Path
$result=[ordered]@{schema=1;status="blocked_not_started";verified_monitor_only=$false;chart="EURUSD";duration_requested_seconds=$DurationSeconds;terminal_trading_disabled_configured=$true;entries_disabled_configured=$true;fresh_heartbeats=0;first_to_last_seconds=0;observed_seconds=0;process_survived=$false;unhealthy_heartbeat_seen=$false;proof_scope="bounded_monitor_smoke_not_forward_order_execution_or_24x7"}
$p=$null;$ownedHeartbeat=$false
$tag="RiskTrendObserve-"+[Guid]::NewGuid().ToString("N")
$eaDir=Join-Path $root "MQL5\Experts\$tag"
$presets=Join-Path $root "MQL5\Presets"
$set=Join-Path $presets "$tag.set"
$config=Join-Path ([IO.Path]::GetTempPath()) "$tag.ini"
$heartbeat=Join-Path $root "MQL5\Files\RiskTrend\heartbeat.csv"
$watch=[Diagnostics.Stopwatch]::new()
try {
    if (!$UseDemoSecrets -or $env:GITHUB_ACTIONS -ne "true" -or !$env:RUNNER_TEMP -or
        !$root.StartsWith($env:RUNNER_TEMP+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)) {
        throw "Observer requires isolated Actions installation and manual read-only demo credentials."
    }
    if (Get-Process terminal64 -ErrorAction SilentlyContinue) {throw "Another terminal is running."}
    $common=Get-Mt5BrokerCommon $true
    $diagnostic=Get-Content -LiteralPath (Join-Path $out "startup-diagnostics.json") -Raw | ConvertFrom-Json
    $window=Get-Mt5TestWindow $diagnostic.from $diagnostic.to
    $age=([DateTimeOffset]::UtcNow-([DateTimeOffset]$diagnostic.generated_utc)).TotalMinutes
    if ($age -lt -0.1 -or $age -gt 15 -or $diagnostic.schema -ne 6 -or $diagnostic.symbol -cne "EURUSD" -or
        $diagnostic.terminal_identity -ne (Get-Mt5TerminalIdentity $terminal) -or !$diagnostic.demo_secret_fields_supplied -or
        (Get-Mt5ReadinessBlocker $diagnostic.readiness (Get-Mt5ReadinessChecks $diagnostic.readiness "EURUSD" $window))) {
        $result.status="blocked_demo_readiness";throw "Fresh safe demo readiness is required."
    }
    New-Item -ItemType Directory -Force -Path $eaDir,$presets | Out-Null
    Copy-Item -LiteralPath $expert -Destination (Join-Path $eaDir "RiskTrend.ex5")
    $ownedHeartbeat=$true
    Remove-Item -LiteralPath $heartbeat -Force -ErrorAction SilentlyContinue
    if (Test-Path -LiteralPath $heartbeat) {throw "Could not clear previous heartbeat."}
    "InpEnableEntries=false||false||0||true||N" | Set-Content -LiteralPath $set -Encoding Unicode
    @"
$common
[Experts]
Enabled=0
AllowLiveTrading=0
AllowDllImport=0
[StartUp]
Expert=$tag\RiskTrend
ExpertParameters=$tag.set
Symbol=EURUSD
Period=H4
"@ | Set-Content -LiteralPath $config -Encoding Unicode
    $result.status="blocked_no_sustained_heartbeat"
    $started=[DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
    $first=$null;$last=$null
    $watch.Start()
    $p=Start-Process -FilePath $terminal -ArgumentList @("/portable","/config:`"$config`"") -WorkingDirectory $root -PassThru
    while ($watch.Elapsed.TotalSeconds -lt $DurationSeconds -and !$p.HasExited) {
        $read=Read-RiskTrendHeartbeat -Heartbeat $heartbeat -Now ([DateTime]::UtcNow) -HeartbeatMaxSeconds 45
        if ($read.fresh -and $read.timestamp_unix -ge $started) {
            if ($read.report.entries_enabled -or !$read.report.connected -or !$read.report.state_ok -or $read.status -ne "demo_monitor_only") {
                $result.unhealthy_heartbeat_seen=$true
            } elseif ($null -eq $last -or $read.timestamp_unix -gt $last) {
                if ($null -eq $first) {$first=$read.timestamp_unix}
                elseif ($read.timestamp_unix-$last -gt 45) {$result.unhealthy_heartbeat_seen=$true}
                $last=$read.timestamp_unix
                $result.fresh_heartbeats++
                $result.first_to_last_seconds=$last-$first
            }
        }
        Start-Sleep -Seconds 2
    }
    $result.process_survived=(!$p.HasExited -and $watch.Elapsed.TotalSeconds -ge $DurationSeconds)
    $final=Read-RiskTrendHeartbeat -Heartbeat $heartbeat -Now ([DateTime]::UtcNow) -HeartbeatMaxSeconds 45
    if ($result.process_survived -and !$result.unhealthy_heartbeat_seen -and $result.fresh_heartbeats -ge 3 -and
        $result.first_to_last_seconds -ge 60 -and $final.status -eq "demo_monitor_only" -and $final.timestamp_unix -ge $started) {
        $result.verified_monitor_only=$true;$result.status="verified_bounded_demo_monitor"
    }
} finally {
    $watch.Stop();$result.observed_seconds=[Math]::Round($watch.Elapsed.TotalSeconds,2)
    if ($p -and !$p.HasExited) {
        $null=$p.CloseMainWindow()
        if (!$p.WaitForExit(5000)) {Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue;$null=$p.WaitForExit(5000)}
    }
    Remove-Item -LiteralPath $config,$set -Force -ErrorAction SilentlyContinue
    if ($ownedHeartbeat) {Remove-Item -LiteralPath $heartbeat -Force -ErrorAction SilentlyContinue}
    Remove-Item -LiteralPath $eaDir -Recurse -Force -ErrorAction SilentlyContinue
    $result | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $out "demo-observation.json") -Encoding utf8
    $result | ConvertTo-Json -Depth 5
}
if (!$result.verified_monitor_only) {throw "Bounded demo observation not verified."}
