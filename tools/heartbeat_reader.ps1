# Read a local demo EA heartbeat; no terminal or account action.
function Read-RiskTrendHeartbeat {
    param([string]$Heartbeat,[DateTime]$Now,[int]$HeartbeatMaxSeconds=120)
    $heartbeatAge=$null;$report=$null;$fresh=$false;$stampUnix=$null
    $status = "heartbeat_missing"
    if (Test-Path -LiteralPath $heartbeat) {
        $status = "heartbeat_invalid"
        try {
            $raw = @(Get-Content -LiteralPath $heartbeat -ErrorAction Stop)
            if ($raw.Count -ne 2 -or $raw[0] -ne "schema,utc_unix,connected,entries_enabled,state_ok,guard") { throw "Invalid heartbeat schema" }
            $rows = @($raw | ConvertFrom-Csv)
            if ($rows.Count -ne 1) { throw "Invalid row count" }
            $r = $rows[0]
            $guards = @("MONITOR ONLY","SCAN","TRADING NOT ALLOWED","FAULT / STATE UNAVAILABLE","ENTRY LOCK","PEAK LOCK","DAILY LOCK")
            if ($r.schema -ne "1" -or $r.utc_unix -notmatch '^\d{1,12}$' -or $r.connected -notmatch '^[01]$' -or
                $r.entries_enabled -notmatch '^[01]$' -or $r.state_ok -notmatch '^[01]$' -or $r.guard -notin $guards) { throw "Invalid heartbeat values" }
            $stamp = [DateTimeOffset]::FromUnixTimeSeconds([long]$r.utc_unix).UtcDateTime
            $heartbeatAge = [Math]::Round(($now-$stamp).TotalSeconds,1)
            $mtimeAge = ($now-(Get-Item -LiteralPath $heartbeat).LastWriteTimeUtc).TotalSeconds
            if ($heartbeatAge -lt -5 -or $mtimeAge -lt -5) { throw "Heartbeat is from the future" }
            if ($heartbeatAge -gt $HeartbeatMaxSeconds -or $mtimeAge -gt $HeartbeatMaxSeconds) {
                $status = "heartbeat_stale"
            } else {
                $fresh=$true;$stampUnix=[long]$r.utc_unix
                $report=@{connected=($r.connected -eq "1");entries_enabled=($r.entries_enabled -eq "1");state_ok=($r.state_ok -eq "1");guard=$r.guard}
                $status = if (!$report.connected) {"broker_disconnected_reported"} elseif (!$report.state_ok) {"risk_state_unavailable_reported"} elseif ($report.guard -eq "MONITOR ONLY" -and !$report.entries_enabled) {"demo_monitor_only"} elseif ($report.guard -eq "SCAN" -and $report.entries_enabled) {"demo_scan_reported"} else {"risk_guard_active_reported"}
            }
        } catch { $status="heartbeat_invalid";$fresh=$false;$report=$null }
    }
    return @{status=$status;age=$heartbeatAge;fresh=$fresh;report=$report;timestamp_unix=$(if ($fresh) {$stampUnix} else {$null})}
}
