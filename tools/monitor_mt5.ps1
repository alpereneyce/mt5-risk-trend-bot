param(
    [Parameter(Mandatory=$true)][string]$Terminal,
    [Parameter(Mandatory=$true)][string]$DataDirectory,
    [string]$OutputPath = (Join-Path $env:LOCALAPPDATA "RiskTrend\health.json"),
    [string]$HistoryPath="",
    [ValidateRange(1,1440)][int]$StaleMinutes=60,
    [ValidateRange(45,600)][int]$HeartbeatMaxSeconds=120
)
$ErrorActionPreference = "Stop"
# Read-only: never start/stop a terminal, send orders, reset risk locks, or expose account data.
$terminal = (Resolve-Path -LiteralPath $Terminal).Path
$data = (Resolve-Path -LiteralPath $DataDirectory).Path
$now = [DateTime]::UtcNow
$proc = @(Get-Process terminal64 -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $terminal })
$latest = $null
foreach ($dir in @("Logs","MQL5\Logs")) {
    $path = Join-Path $data $dir
    if (Test-Path -LiteralPath $path) {
        $item = Get-ChildItem -LiteralPath $path -File -Filter "*.log" | Sort-Object LastWriteTimeUtc -Descending | Select-Object -First 1
        if ($item -and (!$latest -or $item.LastWriteTimeUtc -gt $latest.LastWriteTimeUtc)) { $latest=$item }
    }
}
$age = if ($latest) { [Math]::Round(($now - $latest.LastWriteTimeUtc).TotalMinutes,1) } else { $null }
. (Join-Path $PSScriptRoot "heartbeat_reader.ps1")
$heartbeat=Join-Path $data "MQL5\Files\RiskTrend\heartbeat.csv"
$read=@{status="terminal_not_running";age=$null;fresh=$false;report=$null}
if ($proc.Count) { $read=Read-RiskTrendHeartbeat -Heartbeat $heartbeat -Now $now -HeartbeatMaxSeconds $HeartbeatMaxSeconds }
$status=$read.status;$heartbeatAge=$read.age;$fresh=$read.fresh;$report=$read.report
$result = @{timestamp_utc=$now.ToString("o");status=$status;process_count=$proc.Count;journal_age_minutes=$age;journal_stale=($null -eq $age -or $age -gt $StaleMinutes);heartbeat_age_seconds=$heartbeatAge;heartbeat_fresh=$fresh;ea_self_report=$report;verified_broker_connection=$false;verified_ea_operation=$false}
$parent = Split-Path -Parent $OutputPath
if ($parent) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
if ($HistoryPath -and [IO.Path]::GetFullPath($HistoryPath) -eq [IO.Path]::GetFullPath($OutputPath)) {throw "HistoryPath must be separate from OutputPath."}
$result | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $OutputPath -Encoding utf8
if ($HistoryPath) {
    $historyParent=Split-Path -Parent $HistoryPath
    if ($historyParent) {New-Item -ItemType Directory -Force -Path $historyParent | Out-Null}
    # Only the existing sanitized self-report, including failed observations.
    $result | ConvertTo-Json -Depth 3 -Compress | Add-Content -LiteralPath $HistoryPath -Encoding utf8
}
$result | ConvertTo-Json -Depth 3
if ($status -notin @("demo_monitor_only","demo_scan_reported")) { exit 2 }
