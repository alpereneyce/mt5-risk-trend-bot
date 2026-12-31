param(
    [Parameter(Mandatory=$true)][string]$Terminal,
    [Parameter(Mandatory=$true)][string]$DataDirectory,
    [string]$OutputPath = (Join-Path $env:LOCALAPPDATA "RiskTrend\health.json"),
    [ValidateRange(1,1440)][int]$StaleMinutes=60
)
$ErrorActionPreference = "Stop"
# Read-only operator check: no account credentials, restarts, trades or risk-state resets.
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
$status = if (!$proc.Count) {"terminal_not_running"} elseif (!$latest) {"no_journal"} elseif ($age -gt $StaleMinutes) {"stale_journal"} else {"process_and_recent_journal"}
$result = @{timestamp_utc=$now.ToString("o");status=$status;process_count=$proc.Count;journal_age_minutes=$age;verified_broker_connection=$false;verified_ea_operation=$false}
$parent = Split-Path -Parent $OutputPath
if ($parent) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
$result | ConvertTo-Json | Set-Content -LiteralPath $OutputPath -Encoding utf8
$result | ConvertTo-Json
if ($status -ne "process_and_recent_journal") { exit 2 }
